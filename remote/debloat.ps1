$remove = 'Clipchamp.Clipchamp','Microsoft.BingNews','Microsoft.BingWeather','Microsoft.BingSearch',
  'Microsoft.MicrosoftSolitaireCollection','Microsoft.PowerAutomateDesktop','Microsoft.Windows.DevHome',
  'Microsoft.Todos','MSTeams','Microsoft.WindowsFeedbackHub','Microsoft.GetHelp'
foreach ($n in $remove) {
  Get-AppxPackage -AllUsers -Name $n | Remove-AppxPackage -AllUsers -EA 0
  Get-AppxProvisionedPackage -Online | ? DisplayName -eq $n | Remove-AppxProvisionedPackage -Online -EA 0 | Out-Null
  "{0,-42} {1}" -f $n, $(if (Get-AppxProvisionedPackage -Online | ? DisplayName -eq $n) {'FAILED'} else {'ok'})
}

# "Suggested" apps (Spotify, TikTok, etc.) for the user the owner creates: Default profile
reg load HKU\Def C:\Users\Default\NTUSER.DAT | Out-Null
$k = 'Registry::HKU\Def\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
New-Item $k -Force | Out-Null
foreach ($v in 'SilentInstalledAppsEnabled','PreInstalledAppsEnabled','PreInstalledAppsEverEnabled','OemPreInstalledAppsEnabled','SubscribedContent-338388Enabled','SystemPaneSuggestionsEnabled') {
  Set-ItemProperty $k $v 0 -Type DWord
}
[gc]::Collect(); Start-Sleep 1
reg unload HKU\Def | Out-Null
New-Item 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' -Force | Out-Null
Set-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' DisableWindowsConsumerFeatures 1 -Type DWord
"suggested apps: blocked in Default profile"

"HAGS (2=on): " + (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -EA 0).HwSchMode
"GameMode (empty or 1=on): " + (Get-ItemProperty 'HKCU:\Software\Microsoft\GameBar' -EA 0).AutoGameModeEnabled
