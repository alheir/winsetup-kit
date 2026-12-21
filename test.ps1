# Local check, touches nothing outside a temp folder: parses every script and dry-runs prepare-usb.ps1.
# Usage: pwsh .\test.ps1
$ErrorActionPreference = 'Stop'
$bad = Get-ChildItem $PSScriptRoot -Recurse -Filter *.ps1 | ForEach-Object {
  $err = $null; [void][Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$null, [ref]$err)
  if ($err) { "$($_.Name): $($err[0].Message)" }
}
if ($bad) { throw "Parse errors:`n$($bad -join "`n")" }

$tmp = Join-Path ([IO.Path]::GetTempPath()) "winsetup-test-$PID"
New-Item -ItemType Directory "$tmp\usb" | Out-Null
try {
  Set-Content "$tmp\fake.iso" 'not an iso'
  & "$PSScriptRoot\usb\prepare-usb.ps1" -Drive "$tmp\usb" -Iso "$tmp\fake.iso" -Name test-pc -Password 'a&b<c' `
    -Key "$tmp\key" -UILanguage en-US -Locale en-US -InputLocale '0409:00000409' -TimeZone 'UTC' | Out-Null
  $raw = Get-Content "$tmp\usb\ventoy\autounattend.xml" -Raw
  if ($raw -match '__[A-Z]{2,}__') { throw "Unfilled placeholder: $($Matches[0])" }
  $x = [xml]$raw
  $ns = @{ u = 'urn:schemas-microsoft-com:unattend' }
  $name = (Select-Xml -Xml $x -XPath '//u:ComputerName' -Namespace $ns).Node.InnerText
  $pw = (Select-Xml -Xml $x -XPath '//u:AdministratorPassword/u:Value' -Namespace $ns)[0].Node.InnerText
  $lang = (Select-Xml -Xml $x -XPath '//u:SetupUILanguage/u:UILanguage' -Namespace $ns).Node.InnerText
  if ($name -ne 'TEST-PC' -or $pw -ne 'a&b<c' -or $lang -ne 'en-US') { throw "Bad values: $name / $pw / $lang" }
  $j = Get-Content "$tmp\usb\ventoy\ventoy.json" -Raw | ConvertFrom-Json
  if ($j.auto_install[0].image -ne '/fake.iso') { throw 'Bad ventoy.json' }
  foreach ($f in 'key.pub', 'enable-access.ps1', 'fake.iso') { if (-not (Test-Path "$tmp\usb\$f")) { throw "Missing $f" } }
  'OK'
} finally { Remove-Item $tmp -Recurse -Force }
