# Phase 4: cleanup + sysprep /oobe /shutdown (NO /generalize: keeps drivers and activation).
# Copy to C:\setup and launch as SYSTEM with C:\setup\svc.ps1, since it removes the sshd
# we are connected through. Log at C:\Windows\Temp\close.log (no secrets).
param([switch]$RemoveTools)   # without it, HWiNFO/GPU-Z/OCCT stay installed for the owner

Start-Transcript C:\Windows\Temp\close.log
$adminHome = "C:\Users\" + (Get-LocalUser | ? { $_.SID.Value -like '*-500' }).Name   # built-in admin, any language

if ($RemoveTools) {
  foreach ($id in 'REALiX.HWiNFO', 'TechPowerUp.GPU-Z', 'OCBase.OCCT.Personal') {
    winget uninstall --id $id -e --silent --disable-interactivity --accept-source-agreements
  }
}

# The cached unattend has Reseal=Audit (would go back to audit) and the password in plain text.
Remove-Item C:\Windows\Panther\unattend*.xml, C:\Windows\Panther\Unattend\*.xml, C:\Windows\System32\Sysprep\unattend.xml -Force -EA 0
$wl = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon'   # audit autologon
Set-ItemProperty $wl AutoAdminLogon 0
Remove-ItemProperty $wl DefaultUserName, DefaultPassword, AutoLogonCount -EA 0

# RDP: doesn't work in audit mode and the owner doesn't need it.
Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' fDenyTSConnections 1
Disable-NetFirewallRule -Group '@FirewallAPI.dll,-28752'
Set-Service TermService -StartupType Manual

Set-ExecutionPolicy Restricted -Scope LocalMachine -Force   # Windows client default

# SSH: keys, service and the feature. The session drops after this.
Remove-Item C:\ProgramData\ssh\administrators_authorized_keys, "$adminHome\.ssh" -Recurse -Force -EA 0
Stop-Service sshd -Force -EA 0
Remove-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
Remove-NetFirewallRule -Name OpenSSH-Server-In-TCP -EA 0
Remove-Item C:\ProgramData\ssh -Recurse -Force -EA 0
Start-Sleep 5   # let the test user's SSH processes exit before deleting its profile

# OOBE test user (test) and the OOBE temp user (defaultuser0)
foreach ($u in 'test', 'defaultuser0') {
  $lu = Get-LocalUser $u -EA 0
  if ($lu) {
    Get-CimInstance Win32_UserProfile | ? SID -eq $lu.SID.Value | Remove-CimInstance -EA 0
    Remove-LocalUser $u
  }
}

# Installers and scripts (this one is already in memory).
Remove-Item C:\setup -Recurse -Force -EA 0
Remove-Item C:\Users\Public\Desktop\OCCT.exe, "$adminHome\Documents\power*.csv" -Force -EA 0

Stop-Transcript
# On next power-on the owner sees the Windows welcome and creates their account. The built-in admin ends up disabled.
& C:\Windows\System32\Sysprep\sysprep.exe /oobe /shutdown /quiet
