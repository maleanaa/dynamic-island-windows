# Dynamic Island – Build: PyInstaller -> dist\DynamicIsland, optional Inno Setup -> dist\DynamicIsland-Setup.exe
# Aufruf:  powershell -ExecutionPolicy Bypass -File build.ps1
$ErrorActionPreference = "Stop"
$Src = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Src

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

# ------------------------------------------------------------ Build-Umgebung
$Bdir = Join-Path $Src "build"
$bv   = Join-Path $Bdir "venv"
if (-not (Test-Path "$bv\Scripts\python.exe")) {
    Say "Build-Umgebung anlegen ($Bdir\venv)"
    & cmd /c "$py -m venv `"$bv`""
}
$bp = "$bv\Scripts\python.exe"
Say "Build-Pakete installieren (PyInstaller, PySide6, psutil, winrt)"
& $bp -m pip install --upgrade pip --quiet
& $bp -m pip install --quiet pyinstaller PySide6 psutil pyaudiowpatch `
    winrt-runtime winrt-Windows.Foundation winrt-Windows.Foundation.Collections `
    winrt-Windows.Media.Control winrt-Windows.Storage.Streams

# ------------------------------------------------------------ Schriften (OFL, wie install.ps1)
Say "Schriften nach app\fonts laden"
$fonts = Join-Path $Src "app\fonts"
New-Item -ItemType Directory -Force -Path $fonts | Out-Null
try {
    Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/google/fonts/raw/main/ofl/spacemono/SpaceMono-Regular.ttf" -OutFile "$fonts\SpaceMono-Regular.ttf"
} catch { Warn "Space Mono konnte nicht geladen werden" }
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
    try { Invoke-WebRequest -UseBasicParsing -Uri $f.Url -OutFile (Join-Path $fonts $f.File) }
    catch { Warn ("{0} konnte nicht geladen werden" -f $f.File) }
}

# ------------------------------------------------------------ PyInstaller
Say "DynamicIsland.exe bauen (PyInstaller)"
& $bp -m PyInstaller --noconfirm --clean dynamic_island.spec
if ($LASTEXITCODE -ne 0) { throw "PyInstaller fehlgeschlagen" }
$dist = Join-Path $Src "dist\DynamicIsland"
if (-not (Test-Path "$dist\DynamicIsland.exe")) { throw "dist\DynamicIsland\DynamicIsland.exe fehlt" }
Write-Host "Fertig: $dist" -ForegroundColor Green

# ------------------------------------------------------------ Inno Setup
$iscc = $null
foreach ($c in @("${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe", "$env:ProgramFiles\Inno Setup 6\ISCC.exe", "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe")) {
    if ($c -and (Test-Path $c)) { $iscc = $c; break }
}
if ($iscc) {
    Say "Installer bauen (Inno Setup)"
    & $iscc (Join-Path $Src "installer.iss")
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Fertig: $(Join-Path $Src 'dist\DynamicIsland-Setup.exe')" -ForegroundColor Green
    } else { Warn "Inno Setup fehlgeschlagen (Exitcode $LASTEXITCODE)" }
} else {
    Warn "Inno Setup 6 nicht gefunden - nur der Ordner dist\DynamicIsland wurde gebaut."
    Warn "Installer nachinstallieren: https://jrsoftware.org/isdl.php"
}
