# Dynamic Island fuer Windows 10/11 (Nothing-OS-Design) - Installer
$ErrorActionPreference = "Stop"
$Src = Split-Path -Parent $MyInvocation.MyCommand.Path
$Dst = Join-Path $env:LOCALAPPDATA "DynamicIsland"

function Say($t)  { Write-Host "==> $t" -ForegroundColor Cyan }
function Warn($t) { Write-Host "!!  $t" -ForegroundColor Yellow }

# ------------------------------------------------------------ Python
Say "Python suchen"
$py = $null
foreach ($c in @("py -3", "python")) {
    try {
        $v = & cmd /c "$c --version" 2>$null
        if ($LASTEXITCODE -eq 0 -and $v -match "Python 3\.(1[0-9])") { $py = $c; break }
    } catch {}
}
if (-not $py) {
    Say "Python 3.12 wird installiert (winget)"
    winget install -e --id Python.Python.3.12 --scope user --accept-package-agreements --accept-source-agreements
    $env:Path = [Environment]::GetEnvironmentVariable("Path", "User") + ";" + [Environment]::GetEnvironmentVariable("Path", "Machine")
    $py = "py -3"
}

# ------------------------------------------------------------ Dateien
Say "Dateien nach $Dst kopieren"
Get-Process pythonw -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$Dst*" } | Stop-Process -Force
New-Item -ItemType Directory -Force -Path $Dst | Out-Null
# Fonts vorher wegsichern - sie werden nicht bei jedem Update neu geladen
$fontsDir = "$Dst\app\fonts"
$fontCache = "$Dst\font-cache"
if (Test-Path $fontsDir) {
    New-Item -ItemType Directory -Force -Path $fontCache | Out-Null
    Copy-Item "$fontsDir\*" $fontCache -Recurse -Force
}
if (Test-Path "$Dst\app") { Remove-Item -Recurse -Force "$Dst\app" }
Copy-Item -Recurse -Force "$Src\app" "$Dst\app"
# alten Zwischenablage-Verlauf entfernen (Tab wurde durch den Stundenplan ersetzt)
$oldClip = Join-Path $env:LOCALAPPDATA "dynamic-island\clipboard"
if (Test-Path $oldClip) { Remove-Item -Recurse -Force $oldClip }

# ------------------------------------------------------------ Umgebung
if (-not (Test-Path "$Dst\venv\Scripts\python.exe")) {
    Say "Virtuelle Python-Umgebung anlegen"
    & cmd /c "$py -m venv `"$Dst\venv`""
}
$vpy = "$Dst\venv\Scripts\python.exe"
# Pakete nur installieren, wenn sie fehlen (Marker loeschen = Neuinstallation erzwingen)
$depsOk = "$Dst\.deps-ok"
$needPip = $true
if ((Test-Path $depsOk) -and (Test-Path $vpy)) {
    & $vpy -c "import PySide6, psutil, pyaudiowpatch, certifi, winrt.windows.media.control, winrt.windows.storage.streams" 2>$null
    if ($LASTEXITCODE -eq 0) { $needPip = $false }
}
if ($needPip) {
    Say "Pakete installieren (PySide6, psutil, Audio-Loopback, Windows-Medien-API)"
    & $vpy -m pip install --upgrade pip --quiet
    & $vpy -m pip install --upgrade --quiet PySide6 psutil pyaudiowpatch certifi `
        winrt-runtime winrt-Windows.Foundation winrt-Windows.Foundation.Collections `
        winrt-Windows.Media.Control winrt-Windows.Storage.Streams
    New-Item -ItemType File -Force -Path $depsOk | Out-Null
} else {
    Say "Pakete bereits aktuell - uebersprungen"
}

# ------------------------------------------------------------ Schriften (Space Mono, Space Grotesk, Orbitron, Roboto Flex, OFL)
Say "Schriften pruefen"
$fonts = "$Dst\app\fonts"
New-Item -ItemType Directory -Force -Path $fonts | Out-Null
# zwischengespeicherte Fonts zurueckspielen (Update-Fall)
if (Test-Path $fontCache) { Copy-Item "$fontCache\*" $fonts -Recurse -Force }
function Get-Font($file, $url, $was) {
    $dst = Join-Path $fonts $file
    if ((Test-Path $dst) -and (Get-Item $dst).Length -gt 1000) { return }
    try { Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $dst }
    catch { Warn "$file konnte nicht geladen werden - es wird $was benutzt" }
}
Get-Font "SpaceMono-Regular.ttf" "https://github.com/google/fonts/raw/main/ofl/spacemono/SpaceMono-Regular.ttf" "Consolas"
# Schriften fuer die Designs (Material You, One UI, Neo-Brutal, Aero, Neon, E-Ink, Aurora), alle OFL
$more = @(
    @{ File = "SpaceGrotesk.ttf"; Url = "https://github.com/google/fonts/raw/main/ofl/spacegrotesk/SpaceGrotesk%5Bwght%5D.ttf" },
    @{ File = "Orbitron.ttf"; Url = "https://github.com/google/fonts/raw/main/ofl/orbitron/Orbitron%5Bwght%5D.ttf" },
    @{ File = "Manrope.ttf"; Url = "https://github.com/google/fonts/raw/main/ofl/manrope/Manrope%5Bwght%5D.ttf" },
    @{ File = "Nunito.ttf"; Url = "https://github.com/google/fonts/raw/main/ofl/nunito/Nunito%5Bwght%5D.ttf" },
    @{ File = "Literata.ttf"; Url = "https://github.com/google/fonts/raw/main/ofl/literata/Literata%5Bopsz%2Cwght%5D.ttf" },
    @{ File = "PressStart2P.ttf"; Url = "https://github.com/google/fonts/raw/main/ofl/pressstart2p/PressStart2P-Regular.ttf" },
    @{ File = "Rajdhani.ttf"; Url = "https://github.com/google/fonts/raw/main/ofl/rajdhani/Rajdhani-SemiBold.ttf" },
    @{ File = "NixieOne.ttf"; Url = "https://github.com/google/fonts/raw/main/ofl/nixieone/NixieOne-Regular.ttf" },
    @{ File = "Caveat.ttf"; Url = "https://github.com/google/fonts/raw/main/ofl/caveat/Caveat%5Bwght%5D.ttf" },
    @{ File = "Bangers.ttf"; Url = "https://github.com/google/fonts/raw/main/ofl/bangers/Bangers-Regular.ttf" },
    @{ File = "Fredoka.ttf"; Url = "https://github.com/google/fonts/raw/main/ofl/fredoka/Fredoka%5Bwdth%2Cwght%5D.ttf" },
    @{ File = "RobotoFlex.ttf"; Url = "https://github.com/google/fonts/raw/main/ofl/robotoflex/RobotoFlex%5BGRAD%2CXOPQ%2CXTRA%2CYOPQ%2CYTAS%2CYTDE%2CYTFI%2CYTLC%2CYTUC%2Copsz%2Cslnt%2Cwdth%2Cwght%5D.ttf" }
)
foreach ($f in $more) {
    Get-Font $f.File $f.Url "die Systemschrift"
}
# Cache fuer das naechste Update aktualisieren
New-Item -ItemType Directory -Force -Path $fontCache | Out-Null
Copy-Item "$fonts\*" $fontCache -Recurse -Force

# ------------------------------------------------------------ Verknuepfungen
Say "Autostart und Startmenue einrichten"
$shell = New-Object -ComObject WScript.Shell
$targets = @(
    (Join-Path ([Environment]::GetFolderPath("Startup")) "Dynamic Island.lnk"),
    (Join-Path ([Environment]::GetFolderPath("Programs")) "Dynamic Island.lnk")
)
foreach ($t in $targets) {
    $l = $shell.CreateShortcut($t)
    $l.TargetPath = "$Dst\venv\Scripts\pythonw.exe"
    $l.Arguments = "`"$Dst\app\dynamic_island.py`""
    $l.WorkingDirectory = "$Dst\app"
    $l.Description = "Dynamic Island (Clay)"
    $l.Save()
}

# ------------------------------------------------------------ Start
Say "Starten"
Start-Process -FilePath "$Dst\venv\Scripts\pythonw.exe" -ArgumentList "`"$Dst\app\dynamic_island.py`"" -WorkingDirectory "$Dst\app"

Write-Host ""
Write-Host "Fertig. Die Island startet ab jetzt automatisch mit Windows." -ForegroundColor Green
Write-Host "  Einstellungen:   Rechtsklick auf die Island"
Write-Host "  Fehlersuche:     $Dst\venv\Scripts\python.exe `"$Dst\app\dynamic_island.py`""
Write-Host "  Tipp: Windows 'Nicht stoeren' einschalten - Mitteilungen erscheinen dann nur in der Island."
