# Dynamic Island - GitHub einmalig einrichten (Repo anlegen, pushen, Update-Repo setzen)
# Danach Releases mit "Release.bat" herausgeben - die Island aktualisiert sich selbst.
$ErrorActionPreference = "Stop"
$Src = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Src

function Say($t)  { Write-Host "==> $t" -ForegroundColor Cyan }
function Warn($t) { Write-Host "!!  $t" -ForegroundColor Yellow }

$repo = Split-Path $Src -Leaf
if (-not $repo) { $repo = "dynamic-island-windows" }

# ------------------------------------------------------------ gh CLI
Say "GitHub CLI (gh) pruefen"
$env:Path = [Environment]::GetEnvironmentVariable("Path", "User") + ";" + [Environment]::GetEnvironmentVariable("Path", "Machine")
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    Say "gh wird installiert (winget)"
    cmd /c "winget install -e --id GitHub.cli --accept-package-agreements --accept-source-agreements 2>&1" | Out-Null
    $env:Path = [Environment]::GetEnvironmentVariable("Path", "User") + ";" + [Environment]::GetEnvironmentVariable("Path", "Machine")
}
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw "gh(cli) wurde nicht gefunden - bitte manuell installieren: https://cli.github.com" }

# ------------------------------------------------------------ Anmeldung
Say "GitHub-Anmeldung pruefen"
cmd /c "gh auth status >nul 2>&1"
if ($LASTEXITCODE -ne 0) {
    Say "Anmeldung (Browser oeffnet sich einmalig)"
    $prev = $ErrorActionPreference; $ErrorActionPreference = "Continue"
    & gh auth login --git-protocol https --web
    $ErrorActionPreference = $prev
    if ($LASTEXITCODE -ne 0) { throw "gh auth login fehlgeschlagen" }
}
$login = (cmd /c "gh api user --jq .login 2>nul" | Out-String).Trim()
if (-not $login) { throw "Konnte GitHub-Benutzernamen nicht ermitteln" }
Write-Host "   Angemeldet als: $login" -ForegroundColor DarkGray

# ------------------------------------------------------------ git + .gitignore
if (-not (Test-Path "$Src\.git")) {
    Say "Git-Repository initialisieren"
    cmd /c "git init -b main >nul 2>&1"
}
if (-not (Test-Path "$Src\.gitignore")) {
    @"
# Build-Artefakte
dist/
build/
__pycache__/
*.pyc
.venv/
app/fonts/
*.log
Thumbs.db
"@ | Set-Content "$Src\.gitignore" -Encoding ASCII
}

# ------------------------------------------------------------ Commit
Say "Dateien committen"
cmd /c "git add -A >nul 2>&1"
cmd /c "git diff --cached --quiet >nul 2>&1"
if ($LASTEXITCODE -ne 0) {
    cmd /c "git rev-parse --verify HEAD >nul 2>&1"
    $hasCommit = ($LASTEXITCODE -eq 0)
    $msg = if ($hasCommit) { "Update" } else { "Dynamic Island fuer Windows" }
    cmd /c "git -c user.name=$login -c user.email=$login@users.noreply.github.com commit -m `"$msg`" >nul 2>&1"
    if ($LASTEXITCODE -ne 0) { throw "git commit fehlgeschlagen" }
} else {
    Say "Keine Aenderungen zum Committen"
}

# ------------------------------------------------------------ Remote + Push
$remote = (cmd /c "git remote get-url origin 2>nul" | Out-String).Trim()
if (-not $remote) {
    Say "Repository '$repo' auf GitHub anlegen (public - noetig fuer Updates)"
    cmd /c "gh repo create $repo --public --source=. --remote=origin --push 2>&1"
    if ($LASTEXITCODE -ne 0) { throw "gh repo create fehlgeschlagen (Name evtl. schon vergeben?)" }
} else {
    Say "Zu origin pushen"
    cmd /c "git push -u origin HEAD 2>&1" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "git push fehlgeschlagen" }
}

# ------------------------------------------------------------ Island-Config
Say "Update-Repo in den Island-Einstellungen setzen"
$cfg = Join-Path $env:APPDATA "dynamic-island\config.json"
try {
    if (Test-Path $cfg) {
        $j = Get-Content $cfg -Raw | ConvertFrom-Json
        $j | Add-Member -NotePropertyName updateRepo -NotePropertyValue "$login/$repo" -Force
        [IO.File]::WriteAllText($cfg, ($j | ConvertTo-Json -Depth 10), [Text.UTF8Encoding]::new($false))
        Write-Host "   updateRepo = $login/$repo" -ForegroundColor DarkGray
    } else {
        Warn "Config noch nicht vorhanden - Repo ggf. spaeter in den Einstellungen eintragen"
    }
} catch { Warn "Config konnte nicht aktualisiert werden: $_" }

Write-Host ""
Write-Host "Fertig. Naechstes Release mit 'Release.bat' herausgeben." -ForegroundColor Green
Write-Host "  Repo: https://github.com/$login/$repo"
