# Runs a script as SYSTEM through a throwaway service. Needed in Audit Mode: the WU API returns
# E_ACCESSDENIED over SSH, scheduled tasks stay "Queued", and sysprep dies with the SSH session.
param($Script)
$bin = 'cmd.exe /c start "" powershell.exe -NoProfile -ExecutionPolicy Bypass -File ' + $Script
New-Service -Name SetupRun -BinaryPathName $bin -StartupType Manual | Out-Null
Start-Service SetupRun -EA 0
Start-Sleep 5
sc.exe delete SetupRun | Out-Null
