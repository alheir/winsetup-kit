# Run on the new PC at the first Audit Mode logon (elevated PowerShell, from the USB drive):
#   powershell -ExecutionPolicy Bypass -File D:\enable-access.ps1
Get-NetConnectionProfile | Set-NetConnectionProfile -NetworkCategory Private
Set-Date ((Invoke-WebRequest -UseBasicParsing -Method Head https://www.microsoft.com).Headers.Date) -EA 0 | Out-Null   # a wrong BIOS date breaks Windows Update (0x800B0101)
Add-WindowsCapability -Online -Name OpenSSH.Server~~~~0.0.1.0
Set-Service sshd -StartupType Automatic
Start-Service sshd
New-ItemProperty HKLM:\SOFTWARE\OpenSSH -Name DefaultShell -Value C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe -Force | Out-Null

# Public key: admins use administrators_authorized_keys, ACL limited to SYSTEM + Administrators (by SID, works in any language)
$pub = Join-Path $PSScriptRoot 'key.pub'
if (Test-Path $pub) {
  $ak = 'C:\ProgramData\ssh\administrators_authorized_keys'
  Get-Content $pub | Set-Content $ak -Encoding ascii
  icacls $ak /inheritance:r /grant '*S-1-5-18:F' /grant '*S-1-5-32-544:F' | Out-Null
  'SSH key authorized'
  "Connect with: ssh -i ~/.ssh/pc_setup $env:USERNAME@<IP>"
}
ipconfig | findstr IPv4
