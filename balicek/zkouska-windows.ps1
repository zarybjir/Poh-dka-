# Vyzkouší hru na Windows: automat projde dvě úrovně bez obrazu a pak se uloží snímky na procesoru (WARP, bez grafické karty). Výsledky jsou v zkouska/.
param([string]$Zip = "ztracene-barvy-windows.zip")
$ErrorActionPreference = "Stop"; $D = Join-Path (Get-Location) "zkouska"; New-Item -ItemType Directory -Force $D | Out-Null
Expand-Archive $Zip -DestinationPath hra -Force; $E = (Get-ChildItem hra -Recurse -Filter *.exe | Select-Object -First 1).FullName; Write-Host $E
# Spustí hru, počká na konec a vypíše důležité řádky protokolu. Opakované hlášky se vypíšou jednou s počtem.
function Spust([string]$Jmeno, [string[]]$Arg, [int]$Limit) {
  $L = "$D\$Jmeno.log"; $t = Get-Date
  $p = Start-Process $E -ArgumentList (@("--log-file", $L) + $Arg) -PassThru -RedirectStandardOutput "$D\$Jmeno.out.txt" -RedirectStandardError "$D\$Jmeno.err.txt"; $null = $p.Handle
  if ($p.WaitForExit($Limit * 1000)) { $kod = $p.ExitCode } else { $kod = "nestihlo se za $Limit s"; Stop-Process -Id $p.Id -Force }
  Write-Host ("== {0}: kód {1}, {2:n0} s" -f $Jmeno, $kod, ((Get-Date) - $t).TotalSeconds)
  $script:kod = $kod
  foreach ($f in $L, "$D\$Jmeno.err.txt") {
    if (-not (Test-Path $f)) { Write-Host "  chybí $f"; continue }
    $r = @(Get-Content $f -Encoding utf8); Write-Host "  $(Split-Path $f -Leaf): $($r.Count) řádků"
    $r | Select-String "VYSLEDEK|SELHAL|ERROR|WARNING|Vulkan|D3D12|OpenGL|crash" | Group-Object Line | Select-Object -First 15 | ForEach-Object { Write-Host ("  {0}x {1}" -f $_.Count, $_.Name) }
    $r | Select-Object -Last 6 | ForEach-Object { Write-Host "    | $_" }
  }
}
# Popíše snímek mřížkou 24 × 12 průměrných barev (RRGGBB), aby byl obsah poznat i ze záznamu zkoušky.
function Popis([string]$Soubor) {
  Add-Type -AssemblyName System.Drawing; $b = [System.Drawing.Image]::FromFile($Soubor); $m = New-Object System.Drawing.Bitmap 24, 12
  $g = [System.Drawing.Graphics]::FromImage($m); $g.InterpolationMode = "HighQualityBicubic"; $g.DrawImage($b, 0, 0, 24, 12); $barvy = @{}
  Write-Host "  $(Split-Path $Soubor -Leaf) $($b.Width)x$($b.Height)"
  for ($y = 0; $y -lt 12; $y++) { $r = ""; for ($x = 0; $x -lt 24; $x++) { $c = $m.GetPixel($x, $y); $h = "{0:X2}{1:X2}{2:X2}" -f $c.R, $c.G, $c.B; $barvy[$h] = 1; $r += "$h " }; Write-Host "  # $r" }
  $b.Dispose(); return $barvy.Count
}
# Když hra spadne, najde, ve kterém modulu, a spustí ji znovu s hlídáním paměti pod ladicím programem.
function Pad([string]$Jmeno, [string[]]$Arg) {
  Get-WinEvent -FilterHashtable @{LogName = "Application"; ProviderName = "Application Error"} -MaxEvents 3 -ErrorAction SilentlyContinue | ForEach-Object { ($_.Message -split "`n")[0..6] | ForEach-Object { Write-Host "  @ $_" } }
  $K = "${env:ProgramFiles(x86)}\Windows Kits\10\Debuggers\x64"; if (-not (Test-Path "$K\cdb.exe")) { Write-Host "  cdb není k dispozici"; return }
  & "$K\gflags.exe" /p /enable (Split-Path $E -Leaf) /full | Out-Null
  $p = Start-Process "$K\cdb.exe" -ArgumentList (@("-g", "-G", "-logo", "$D\$Jmeno.cdb.txt", "-c", "`"!analyze -v; ~*kn 40; lm; q`"", $E) + $Arg) -PassThru; $null = $p.Handle
  if (-not $p.WaitForExit(420000)) { Write-Host "  ladění nestihlo doběhnout"; Stop-Process -Id $p.Id -Force; Get-Process ztracene-barvy -ErrorAction SilentlyContinue | Stop-Process -Force }
  & "$K\gflags.exe" /p /disable (Split-Path $E -Leaf) | Out-Null
  Get-Content "$D\$Jmeno.cdb.txt" -ErrorAction SilentlyContinue | Where-Object { $_ -notmatch "^ModLoad|^\*\*\*|^$" } | Select-Object -First 160 | ForEach-Object { Write-Host "  @ $_" }
}
$chyba = 0
foreach ($u in "u11", "u12") {
  Spust "bot_$u" @("--headless", "--fixed-fps", "60", "--", "--bot=$u", "--obtiznost=0", "--limit=700") 300
  if (-not (Select-String -Path "$D\bot_$u.log" -Pattern "VYSLEDEK $u .* OK " -Quiet -ErrorAction SilentlyContinue) -or $kod -ne 0) { Write-Host "CHYBA: $u automat neprošel nebo hra spadla"; $chyba = 1; Pad "bot_$u" @("--headless", "--fixed-fps", "60", "--", "--bot=$u", "--obtiznost=0", "--limit=700") }
}
Spust "titul" @("--windowed", "--resolution", "960x600", "--", "--obrazovka=titul", "--snimek=$D\titul.png") 400; if ($kod -ne 0) { Write-Host "CHYBA: titul skončil s kódem $kod"; $chyba = 1 }
Spust "uroven" @("--windowed", "--resolution", "960x600", "--", "--uroven=u12", "--mista=46:-7", "--barva=1", "--snimek=$D\uroven.png") 600; if ($kod -ne 0) { Write-Host "CHYBA: uroven skončil s kódem $kod"; $chyba = 1 }
# Zavření okna křížkem jako u hráče: hra se uloží a skončí bez pádu.
$p = Start-Process $E -ArgumentList @("--windowed", "--resolution", "960x600", "--log-file", "$D\okno.log") -PassThru; $null = $p.Handle
for ($i = 0; $i -lt 60 -and $p.MainWindowHandle -eq 0 -and -not $p.HasExited; $i++) { Start-Sleep 1; $p.Refresh() }
Start-Sleep 30; $zavreno = $p.CloseMainWindow(); $konec = $p.WaitForExit(60000); $ulozeno = @(Get-ChildItem "$env:APPDATA\ztracene-barvy" -Filter *.json -ErrorAction SilentlyContinue).Name -join " "
if ($konec) { $kod = $p.ExitCode } else { $kod = "neskončila"; Stop-Process -Id $p.Id -Force }
Write-Host "== okno: zavřeno $zavreno, kód $kod, uloženo: $ulozeno"; if ($kod -ne 0 -or -not $ulozeno) { Write-Host "CHYBA: zavření okna"; $chyba = 1; Get-Content "$D\okno.log" -Encoding utf8 | Select-Object -Last 20 | ForEach-Object { Write-Host "    | $_" } }
foreach ($s in "titul", "uroven") { if (-not (Test-Path "$D\$s.png")) { Write-Host "CHYBA: chybí snímek $s"; $chyba = 1; continue }; $n = Popis "$D\$s.png"; if ($n -lt 60) { Write-Host "CHYBA: snímek $s je skoro jednobarevný ($n)"; $chyba = 1 } }
exit $chyba
