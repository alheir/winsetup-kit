Start-Transcript C:\setup\wu.log -Append
$s = New-Object -ComObject Microsoft.Update.Session
$r = $s.CreateUpdateSearcher().Search("IsInstalled=0 and IsHidden=0")
$c = New-Object -ComObject Microsoft.Update.UpdateColl
foreach ($u in $r.Updates) { $u.AcceptEula(); [void]$c.Add($u); "-> $($u.Title)" }
if ($c.Count) {
  $d = $s.CreateUpdateDownloader(); $d.Updates = $c; "Download: " + $d.Download().ResultCode
  $i = $s.CreateUpdateInstaller(); $i.Updates = $c; $res = $i.Install()
  "Install: $($res.ResultCode) RebootRequired: $($res.RebootRequired)"
}
"DONE"
Stop-Transcript
