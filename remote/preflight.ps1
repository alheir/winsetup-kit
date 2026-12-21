$adminHome = "C:\Users\" + (Get-LocalUser | ? { $_.SID.Value -like '*-500' }).Name
"== OS"; (Get-CimInstance Win32_OperatingSystem) | select Caption, Version, @{n='UBR';e={(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').UBR}}, LastBootUpTime | fl
"== Latest hotfixes"; Get-HotFix | sort InstalledOn -Desc | select -First 4 HotFixID, InstalledOn | ft -a
"== Reboot pending"; Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'; Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
"== Users"; Get-LocalUser | ft Name, Enabled, LastLogon -a
"== Profiles"; Get-CimInstance Win32_UserProfile | ? { -not $_.Special } | ft LocalPath, Loaded -a
"== Public desktop"; Get-ChildItem C:\Users\Public\Desktop -Name
"== Built-in admin profile files"; Get-ChildItem "$adminHome\Desktop", "$adminHome\Documents", "$adminHome\Downloads" -EA 0 | select FullName, Length | ft -a
"== C:\setup"; Test-Path C:\setup
"== Disk"; Get-Volume C | select SizeRemaining, Size | fl
"== NVIDIA"; nvidia-smi --query-gpu=driver_version --format=csv,noheader
"== Defender exclusions"; (Get-MpPreference).ExclusionPath
"== Defender signatures"; (Get-MpComputerStatus) | select AntivirusSignatureLastUpdated, RealTimeProtectionEnabled | fl
"== Leftover temp service"; Get-Service SetupRun -EA 0
"== Root scheduled tasks"; Get-ScheduledTask | ? { $_.TaskPath -eq '\' -and $_.TaskName -notmatch 'MicrosoftEdge|Google|OneDrive|NVIDIA|NvTm|Steam|CreateExplorer' } | select TaskName, State | ft -a
"== Startup"; Get-CimInstance Win32_StartupCommand | select Name, Command | ft -a
"== BitLocker"; (Get-BitLockerVolume C: -EA 0).ProtectionStatus
"== Steam client"; Test-Path 'C:\Program Files (x86)\Steam\steamui.dll'
"== Office channel"; Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration' -EA 0 | select VersionToReport, UpdateChannel, UpdatesEnabled, CDNBaseUrl | fl
"== winget upgrades"; winget upgrade --accept-source-agreements --disable-interactivity 2>&1 | select -Last 15
"== Time"; Get-Date; (Get-TimeZone).Id
"== Exec policy"; Get-ExecutionPolicy -List | ft -a
