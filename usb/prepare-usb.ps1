# Prepares an already formatted Ventoy USB drive to install Windows 11 into Audit Mode.
# Usage: .\prepare-usb.ps1 -Drive E: -Iso D:\downloads\Win11.iso -Name JOHN-PC
#   -Password: temporary built-in admin password (removed in phase 4). Generated if omitted.
#   -Key:      SSH key whose public half gets authorized on the PC (created if missing).
#   -UILanguage must be a language the ISO ships. -InputLocale is a keyboard id (2c0a:0000080a = Spanish (Argentina)
#   on Latin American layout; 0409:00000409 = en-US). Time zone ids: tzutil /l.
#   -Edition must match an image name in the ISO (dism /Get-WimInfo /WimFile:<iso>\sources\install.wim).
param(
  [Parameter(Mandatory)][string]$Drive,
  [Parameter(Mandatory)][string]$Iso,
  [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9-]{1,15}$')][string]$Name,
  [string]$Password = ('Setup-' + -join ((48..57 + 65..90 + 97..122) | Get-Random -Count 10 | % { [char]$_ }) + '!'),
  [string]$Key = "$HOME\.ssh\pc_setup",
  [string]$UILanguage = 'es-MX',
  [string]$Locale = 'es-AR',
  [string]$InputLocale = '2c0a:0000080a',
  [string]$TimeZone = 'Argentina Standard Time',
  [string]$Edition = 'Windows 11 Pro'
)
$ErrorActionPreference = 'Stop'
if (-not (Test-Path "$Drive\ventoy")) { New-Item -ItemType Directory "$Drive\ventoy" | Out-Null }

if (-not (Test-Path $Key)) { cmd /c "ssh-keygen -t ed25519 -q -N `"`" -f `"$Key`"" }   # via cmd: from PowerShell, -N "" becomes a literal passphrase
Copy-Item "$Key.pub" "$Drive\key.pub"

$isoName = Split-Path $Iso -Leaf
if (-not (Test-Path "$Drive\$isoName")) { "Copying ISO..."; Copy-Item $Iso "$Drive\$isoName" }
"Verifying ISO on the USB drive (SHA256)..."
$a = (Get-FileHash $Iso).Hash; $b = (Get-FileHash "$Drive\$isoName").Hash
if ($a -ne $b) { throw "ISO on the USB drive does not match the original: copy it again" }

$xml = Get-Content "$PSScriptRoot\autounattend.xml" -Raw
$vals = @{ NAME = $Name.ToUpper(); PASSWORD = [Security.SecurityElement]::Escape($Password); UILANG = $UILanguage
           LOCALE = $Locale; INPUT = $InputLocale; TIMEZONE = $TimeZone; EDITION = $Edition }
foreach ($k in $vals.Keys) { $xml = $xml.Replace("__$($k)__", $vals[$k]) }
$xml | Set-Content "$Drive\ventoy\autounattend.xml" -Encoding utf8
@{ auto_install = @(@{ image = "/$isoName"; template = '/ventoy/autounattend.xml'; autosel = 1; timeout = 10 }) } |
  ConvertTo-Json -Depth 4 | Set-Content "$Drive\ventoy\ventoy.json" -Encoding utf8
Copy-Item "$PSScriptRoot\..\enable-access.ps1" "$Drive\"

"Done. Name: $($Name.ToUpper())  Temporary admin password: $Password"
"ISO SHA256: $a  (compare with the one Microsoft publishes)"
