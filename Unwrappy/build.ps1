<#
 Spiegelt das Projekt ins Linux-Dateisystem von WSL und baut dort mit xtool.
 Aufruf: .\build.ps1 [-Action ipa|dev|test]
   ipa   Release-IPA bauen und nach dist\Unwrappy.ipa kopieren (Signatur erfolgt bei der Installation)
   dev   bauen, signieren und auf dem angeschlossenen iPhone starten
   test  Tests der Ziehungslogik ausführen
#>
param([ValidateSet('ipa','dev','test')][string]$Action = 'ipa')
$ErrorActionPreference = 'Stop'
$src = $PSScriptRoot
$wslSrc = "/mnt/$($src.Substring(0,1).ToLower())" + ($src.Substring(2) -replace '\\','/')
$wslDst = '~/projekte/unwrappy'
$cmd = switch ($Action) {
  'ipa'  { 'xtool dev build -c release --ipa' }
  'dev'  { 'xtool dev' }
  'test' { 'cd Packages/GiftCore && swift test' }
}
wsl -e bash -lc "mkdir -p $wslDst && rsync -a --delete --exclude .build --exclude .bsp --exclude xtool --exclude dist --exclude Package.resolved '$wslSrc/' $wslDst/ && cd $wslDst && sed -i 's/\`$(MARKETING_VERSION)/1.0.0/; s/\`$(CURRENT_PROJECT_VERSION)/1/' Support/Info.plist && $cmd"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
if ($Action -eq 'ipa') {
  New-Item -ItemType Directory -Force "$src\dist" | Out-Null
  wsl -e bash -lc "cp $wslDst/xtool/Unwrappy.ipa '$wslSrc/dist/Unwrappy.ipa'"
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  Get-Item "$src\dist\Unwrappy.ipa" | Select-Object FullName, Length, LastWriteTime
}
