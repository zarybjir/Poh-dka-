# Vyzkouší hru na Windows: automat projde dvě úrovně bez obrazu a pak se uloží snímky na procesoru (WARP, bez grafické karty). Výsledky jsou v zkouska/.
param([string]$Zip = "ztracene-barvy-windows.zip")
$ErrorActionPreference = "Stop"; $D = Join-Path (Get-Location) "zkouska"; New-Item -ItemType Directory -Force $D | Out-Null
Expand-Archive $Zip -DestinationPath hra -Force; $E = (Get-ChildItem hra -Recurse -Filter *.exe | Select-Object -First 1).FullName; Write-Host $E
function Spust([string]$Jmeno, [string[]]$Arg, [int]$Limit) {
  $p = Start-Process $E -ArgumentList (@("--log-file", "$D\$Jmeno.log") + $Arg) -PassThru
  if (-not $p.WaitForExit($Limit * 1000)) { Write-Host "$Jmeno`: nestihlo se za $Limit s"; Stop-Process -Id $p.Id -Force }
  if (Test-Path "$D\$Jmeno.log") { Get-Content "$D\$Jmeno.log" -Encoding utf8 | Select-String "VYSLEDEK|SELHAL|SCRIPT ERROR|ERROR: |Vulkan|D3D12|OpenGL" | Select-Object -First 25 | ForEach-Object { Write-Host "  $_" } } else { Write-Host "$Jmeno`: chybí protokol" }
}
$chyba = 0
foreach ($u in "u11", "u12") {
  Spust "bot_$u" @("--headless", "--fixed-fps", "60", "--", "--bot=$u", "--obtiznost=0", "--limit=700") 300
  if (-not (Select-String -Path "$D\bot_$u.log" -Pattern "VYSLEDEK $u .* OK " -Quiet -ErrorAction SilentlyContinue)) { Write-Host "CHYBA: $u automat neprošel"; $chyba = 1 }
}
Spust "titul" @("--windowed", "--resolution", "960x600", "--", "--obrazovka=titul", "--snimek=$D\titul.png") 400
Spust "uroven" @("--windowed", "--resolution", "960x600", "--", "--uroven=u12", "--mista=46:-7", "--barva=1", "--snimek=$D\uroven.png") 600
foreach ($s in "titul", "uroven") { if (-not (Test-Path "$D\$s.png")) { Write-Host "CHYBA: chybí snímek $s"; $chyba = 1 } }
exit $chyba
