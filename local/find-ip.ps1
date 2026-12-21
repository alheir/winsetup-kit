# Finds the PC by port 22 on the Internet Connection Sharing (ICS) subnet. The IP changes on every reboot.
# Usage (PowerShell 7): .\find-ip.ps1                 -> prints the IP
#                       .\find-ip.ps1 -WaitMinutes 20 -> keeps retrying up to 20 minutes (while it reboots)
param([string]$Subnet = '192.168.137', [int]$WaitMinutes = 0)
$until = (Get-Date).AddMinutes($WaitMinutes)
do {
  $ip = 2..254 | ForEach-Object -Parallel {
    $c = [Net.Sockets.TcpClient]::new()
    try { if ($c.ConnectAsync("$using:Subnet.$_", 22).Wait(400)) { "$using:Subnet.$_" } } catch {}
    $c.Dispose()
  } -ThrottleLimit 128 | Select-Object -First 1
  if (-not $ip -and $WaitMinutes) { Start-Sleep 10 }
} until ($ip -or (Get-Date) -gt $until)
if (-not $ip) { throw "No PC with SSH found on $Subnet.x" }
$ip
