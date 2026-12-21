# Downloads and installs the latest NVIDIA Game Ready driver. Run it from the SSH session, NOT as SYSTEM via svc.ps1:
# as SYSTEM, or with -noeula/-clean, the installer exits with code 9.
# -Psid/-Pfid: series and product ids in NVIDIA's API (120/965 = RTX 3070 Ti). For another card, look them up at
#   https://gfwsl.geforce.com/services_toolkit/services/com/nvidia/services/AjaxDriverService.php?func=DriverManualLookup...
#   or in the nvidia.com/drivers URL after picking the model.
param([int]$Psid = 120, [int]$Pfid = 965)
$ProgressPreference = 'SilentlyContinue'
$api = "https://gfwsl.geforce.com/services_toolkit/services/com/nvidia/services/AjaxDriverService.php?func=DriverManualLookup&psid=$Psid&pfid=$Pfid&osID=57&languageCode=1033&isWHQL=1&dch=1&sort1=0&numberOfResults=1"
$d = (Invoke-RestMethod $api).IDS[0].downloadInfo
$current = (nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>$null)
"Installed: $current  Latest: $($d.Version)"
if ($current -eq $d.Version) { return }
Invoke-WebRequest $d.DownloadURL -OutFile C:\setup\nvidia.exe
if ((Get-AuthenticodeSignature C:\setup\nvidia.exe).Status -ne 'Valid') { throw 'Invalid signature' }
$p = Start-Process C:\setup\nvidia.exe -ArgumentList '-s', '-noreboot' -Wait -PassThru
"exit $($p.ExitCode); now: " + (nvidia-smi --query-gpu=driver_version --format=csv,noheader)
