$os = Get-CimInstance Win32_OperatingSystem
"Uptime: {0} min | Build {1}.{2}" -f [int]((Get-Date)-$os.LastBootUpTime).TotalMinutes, $os.BuildNumber, (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').UBR
"Devices with errors: " + @(Get-PnpDevice -PresentOnly | ? Status -ne 'OK').Count
"WHEA total: " + @(Get-WinEvent -FilterHashtable @{LogName='System';ProviderName='Microsoft-Windows-WHEA-Logger'} -EA 0).Count
$v = Get-CimInstance Win32_VideoController | ? Name -match NVIDIA
"GPU: {0} driver {1}" -f $v.Name, $v.DriverVersion
"HAGS: " + (Get-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers).HwSchMode
"ReBAR (nvidia-smi BAR1 MB): " + ((nvidia-smi -q -d MEMORY | Select-String 'Total' | select -Index 1) -replace '\s+',' ')
$m = Get-CimInstance Win32_PhysicalMemory; "RAM: {0} GB @ {1} MHz" -f (($m | Measure-Object Capacity -Sum).Sum/1GB), ($m[0].ConfiguredClockSpeed)
"Secure Boot: " + (Confirm-SecureBootUEFI)
$t = Get-Tpm; "TPM: present {0} ready {1}" -f $t.TpmPresent, $t.TpmReady
"BitLocker C: " + (Get-BitLockerVolume C: -EA 0).ProtectionStatus
"Defender: RT {0} signatures {1}" -f (Get-MpComputerStatus).RealTimeProtectionEnabled, (Get-MpComputerStatus).AntivirusSignatureLastUpdated
"Windows activation: " + ((Get-CimInstance SoftwareLicensingProduct -Filter "PartialProductKey IS NOT NULL AND Name LIKE 'Windows%'").LicenseStatus -replace '^1$','Activated' -replace '^[0-9]+$','Not activated')
"Stopped automatic services:"; Get-Service | ? { $_.StartType -eq 'Automatic' -and $_.Status -ne 'Running' } | select -Expand Name
"Critical/error events in System since boot:"; Get-WinEvent -FilterHashtable @{LogName='System';Level=1,2;StartTime=$os.LastBootUpTime} -EA 0 | group ProviderName,Id | select Count,Name | ft -AutoSize
"Disk C: {0:N0} GB free of {1:N0} GB" -f ((Get-Volume C).SizeRemaining/1GB), ((Get-Volume C).Size/1GB)
"Reboot pending: " + (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')
