$s = "${env:ProgramFiles(x86)}\Steam"
"Steam client downloaded: {0} ({1:N0} MB)" -f (Test-Path "$s\steamui.dll"), ((Get-ChildItem $s -Recurse -File -EA 0 | Measure-Object Length -Sum).Sum/1MB)
$mp = Get-MpComputerStatus; "Defender signatures: {0} (v{1})" -f $mp.AntivirusSignatureLastUpdated, $mp.AntivirusSignatureVersion
$r = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher().Search("IsInstalled=0 and IsHidden=0").Updates
"WU pending: " + $r.Count; $r | % { "  - " + $_.Title }
"Enabled local users:"; Get-LocalUser | ? Enabled | select -Expand Name
