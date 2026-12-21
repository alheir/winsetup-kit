$ids = 'Google.Chrome','Valve.Steam','REALiX.HWiNFO','TechPowerUp.GPU-Z','OCBase.OCCT.Personal'
foreach ($id in $ids) {
  winget install --id $id -e --scope machine --silent --disable-interactivity --accept-package-agreements --accept-source-agreements *> $null
  if ($LASTEXITCODE -ne 0) { winget install --id $id -e --silent --disable-interactivity --accept-package-agreements --accept-source-agreements *> $null }
  "{0,-22} exit {1}" -f $id, $LASTEXITCODE
}
