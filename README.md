# winsetup-kit

Unattended Windows 11 install that lands in Audit Mode with SSH, so a new PC can be set up from another
machine over a direct cable. At the end `sysprep /oobe` seals it and the owner gets the normal Windows welcome.
Used on Windows 11 Pro 26H2 es-MX, Nov-Dec 2026.

## What you need
- PowerShell 7 on your machine (`find-ip.ps1` and `monitor-gpu.ps1` use `ForEach-Object -Parallel`).
- A Ventoy USB drive and the official Microsoft ISO. Check its SHA256 against the download page.
- A network cable to the new PC, with Internet Connection Sharing enabled on your Ethernet adapter.
  The PC gets a 192.168.137.x address.

Run `pwsh .\test.ps1` after changing anything. It parses every script and dry-runs `prepare-usb.ps1`
into a temp folder.

## Language
Defaults are Spanish (es-MX UI, es-AR locale and keyboard, Argentina time zone). For anything else:

```powershell
.\usb\prepare-usb.ps1 ... -UILanguage en-US -Locale en-US -InputLocale 0409:00000409 -TimeZone 'Pacific Standard Time'
```

`-UILanguage` must be a language the ISO ships. `-Edition` must match an image name in `install.wim`.
The built-in admin account is localized: `Administrador` on Spanish, `Administrator` on English.
`enable-access.ps1` prints the right name. Remote scripts find it by SID.

## Phase 1: install
1. `usb\prepare-usb.ps1 -Drive E: -Iso <path.iso> -Name OWNER-PC`
   Fills in the autounattend (name, temporary password, language), copies and verifies the ISO, and puts the
   SSH public key and `enable-access.ps1` on the drive. It prints the password: write it down.
2. BIOS: correct date and time (a wrong year makes Windows Update fail with 0x800B0101), XMP on,
   Resizable BAR, Secure Boot. Boot from the USB drive. Ventoy picks the ISO and the autounattend.
   **The autounattend wipes disk 0.**
3. Windows starts in Audit Mode, logged in as the built-in admin. With the USB drive plugged in, run in PowerShell:
   `powershell -ExecutionPolicy Bypass -File D:\enable-access.ps1`
   It installs OpenSSH Server, authorizes the key and fixes the clock.
4. On your machine: `local\find-ip.ps1`, then `ssh -i ~/.ssh/pc_setup <admin>@<IP>`.

## Phase 2: drivers and apps (over SSH)
Copy `remote\*` to `C:\setup`: `scp -i ~/.ssh/pc_setup remote\* <admin>@<IP>:C:/setup/`

- **Windows Update**: `& C:\setup\svc.ps1 C:\setup\wu.ps1`, reboot if asked, repeat until nothing is left
  (`pending.ps1` lists what's pending). The WU API returns E_ACCESSDENIED over SSH and scheduled tasks stay
  "Queued" in Audit Mode, so `svc.ps1` runs it as SYSTEM through a temporary service.
- **NVIDIA**: run `C:\setup\nvidia.ps1` straight from SSH, not through `svc.ps1`. Set `-Psid/-Pfid` for the card.
- **AMD chipset**: download it from amd.com (the download needs an amd.com Referer header) and install it.
  If a device is still missing a driver (e.g. GPIO `ACPI\AMDIF030`), run `pnputil /add-driver <inf> /install`
  from the folder the installer extracts.
- **Apps**: edit the list in `apps.ps1` and run it from SSH. Steam needs to be opened once by hand to download
  its client.
- **Cleanup**: `debloat.ps1` removes preinstalled apps and blocks suggested apps in the Default profile.
- **Office and Windows activation**: use the owner's own licenses (Office Deployment Tool for Office).
- General check: `check.ps1` (devices with errors, WHEA, RAM, ReBAR, Secure Boot, services).

## Phase 3: stability tests
- OCCT Personal (portable, ocbase.com; no CLI, no CSV export): 3D extreme ~20 min, Memory ~30 min,
  Power ~11 min. Save screenshots with the camera button.
- On your machine: `local\monitor-gpu.ps1 -User <admin>` logs the GPU over SSH to CSV (temp, W, MHz, limit reason).
- HWiNFO64 Sensors, Start Logging: CPU, +12V, fan RPM and GPU temps to CSV.
- Expect 0 WHEA events at the end (`check.ps1`).
- Fans controlled by motherboard temperature barely ramp up under load. Use the CPU temperature as the source.

## Optional: OOBE test
`& C:\setup\svc.ps1 C:\setup\sysprep-oobe.ps1`, create a user called `test` (26H2 requires a Microsoft account:
press Shift+F10 and run `start ms-cxh:localonly` for a local one), then as that admin run `sysprep-audit.ps1`
to go back to Audit Mode. Move `C:\Windows\Panther\unattend*.xml` out of the way first. After this the built-in
admin is disabled for SSH ("Connection reset"): use `ssh test@<IP>`, which is an admin.

## Phase 4: close (irreversible)
Review first with `preflight.ps1` (updates, users, desktop, Defender exclusions, startup items).
Copy `phase4-close.ps1` to `C:\setup` and run `& C:\setup\svc.ps1 C:\setup\phase4-close.ps1`.
It removes the unattend (it holds the password), autologon, SSH, the key, the test users and `C:\setup`, then
shuts down with `sysprep /oobe` (no `/generalize`, so drivers stay). `-RemoveTools` also uninstalls HWiNFO, GPU-Z and OCCT.

## Known issues
| Symptom | Cause / fix |
|---|---|
| Install fails around 30% (0x80070570) | Corrupt ISO: check SHA256 |
| "Couldn't parse the answer file" | A RunSynchronous `Path` is over 259 characters |
| Asks for a product key / PidGenX error | Pick the edition with `InstallFrom /IMAGE/NAME`, not a generic key |
| WU 0x800B0101 | Wrong BIOS date |
| NVIDIA exit 9 | Install from the SSH session with only `-s -noreboot` |
| Remote Desktop refuses logons | Expected in Audit Mode: use a monitor |
| sysprep started over SSH gets killed | It dies with the session: launch it through `svc.ps1` |
| `shutdown /r /fw` error 203 | Some BIOSes don't support it: press F2/Del at boot |
| Can't find the PC anymore | The IP changed: `find-ip.ps1 -WaitMinutes 20` |
