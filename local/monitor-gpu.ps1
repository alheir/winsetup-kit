# Logs the PC's NVIDIA GPU over SSH while a stress test runs.
# Usage (PowerShell 7):  .\monitor-gpu.ps1 -User Administrador        -> finds the IP by itself
#                        .\monitor-gpu.ps1 -User Administrador -Ip 192.168.137.93 -Interval 1
# Ctrl+C to stop. Writes a CSV next to this script.
# Hot spot and VRAM (GDDR6X) temps are not exposed by nvidia-smi on GeForce: read them in HWiNFO64/GPU-Z.
# -User: built-in admin name depends on the install language ('Administrador' on Spanish, 'Administrator' on English).
#   After an OOBE test the built-in admin is disabled for SSH: use the account created there.
param([string]$Ip, [int]$Interval = 2, [Parameter(Mandatory)][string]$User, [string]$Key = "$HOME\.ssh\pc_setup")

if (-not $Ip) { $Ip = & "$PSScriptRoot\find-ip.ps1" }

# clocks_event_reasons bits that matter under load
$reasons = @{ 0x1 = 'idle'; 0x4 = 'POWER-CAP'; 0x20 = 'THERMAL-SW'; 0x40 = 'THERMAL-HW'; 0x80 = 'POWER-BRAKE-HW'; 0x8 = 'HW-slowdown' }
$csv = Join-Path $PSScriptRoot ("gpu-{0:yyyyMMdd-HHmm}.csv" -f (Get-Date))
$q = 'timestamp,temperature.gpu,power.draw,clocks.gr,clocks.mem,fan.speed,utilization.gpu,clocks_event_reasons.active'
"Connecting to $Ip, logging to $csv"
'time,temp_C,watts,core_MHz,mem_MHz,fan_pct,util_pct,limited_by' | Set-Content $csv
$max = 0

ssh -i $Key -o BatchMode=yes "$User@$Ip" "nvidia-smi --query-gpu=$q --format=csv,noheader,nounits -l $Interval" 2>$null | ForEach-Object {
  $f = $_ -split ',\s*'
  if ($f.Count -lt 8) { return }
  $bits = [Convert]::ToInt64($f[7], 16)
  $lim = ($reasons.Keys | Where-Object { $bits -band $_ } | ForEach-Object { $reasons[$_] }) -join '+'
  $t = [double]$f[1]; if ($t -gt $max) { $max = $t }
  $time = ($f[0] -split ' ')[1].Split('.')[0]
  "$time,$($f[1]),$($f[2]),$($f[3]),$($f[4]),$($f[5]),$($f[6]),$lim" | Add-Content $csv
  $color = if ($t -ge 83) { 'Red' } elseif ($t -ge 75) { 'Yellow' } else { 'Green' }
  Write-Host ("{0}  {1,5:N1}C (max {2:N0})  {3,6:N1}W  core {4,4}  mem {5,5}  fan {6,3}%  util {7,3}%  {8}" -f $time, $t, $max, [double]$f[2], $f[3], $f[4], $f[5], $f[6], $lim) -ForegroundColor $color
}
