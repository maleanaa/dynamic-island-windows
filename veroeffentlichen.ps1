# Dynamic Island - Release auf GitHub veroeffentlichen
# Usage: veroeffentlichen.ps1 [-Version x.y.z] [-Notes "Text"]
# Ohne -Version wird die APP_VERSION aus app\di\updater.py genommen.
param(
    [string]$Version = "",
    [string]$Notes = ""
)
$ErrorActionPreference = "Stop"
$Src = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Src

function Say($t)  { Write-Host "==> $t" -ForegroundColor Cyan }
function Warn($t) { Write-Host "!!  $t" -ForegroundColor Yellow }

# ------------------------------------------------------------ gh + Repo
$env:Path = [Environment]::GetEnvironmentVariable("Path", "User") + ";" + [Environment]::GetEnvironmentVariable("Path", "Machine")
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw "gh fehlt - zuerst 'github-einrichten.bat' ausfuehren" }
$remote = (cmd /c "git remote get-url origin 2>nul" | Out-String).Trim()
if (-not $remote) { throw "Kein Git-Remote - zuerst 'github-einrichten.bat' ausfuehren" }
$repoInfo = (cmd /c "gh repo view --json nameWithOwner --jq .nameWithOwner 2>nul" | Out-String).Trim()
if (-not $repoInfo) { throw "Konnte Repo-Name nicht ermitteln (gh auth?)" }
$repo = $repoInfo

# ------------------------------------------------------------ Version
$upFile = Join-Path $Src "app\di\updater.py"
$issFile = Join-Path $Src "installer.iss"
$up = [IO.File]::ReadAllText($upFile)
if ($Version) {
    $Version = $Version.Trim().TrimStart("v", "V")
    if ($Version -notmatch '^\d+\.\d+\.\d+$') { throw "Version muss x.y.z sein (z. B. 1.2.0)" }
    $up = $up -replace 'APP_VERSION = "[^"]+"', "APP_VERSION = `"$Version`""
    [IO.File]::WriteAllText($upFile, $up, [Text.UTF8Encoding]::new($false))
    $iss = [IO.File]::ReadAllText($issFile)
    $iss = $iss -replace '#define AppVersion\s+"[^"]+"', "#define AppVersion   `"$Version`""
    [IO.File]::WriteAllText($issFile, $iss, [Text.UTF8Encoding]::new($false))
    Say "Version auf $Version gesetzt (updater.py + installer.iss)"
} else {
    if ($up -match 'APP_VERSION = "([^"]+)"') { $Version = $Matches[1] } else { throw "APP_VERSION nicht gefunden" }
}
Say "Release-Version: v$Version"

# ------------------------------------------------------------ Commit + Tag
Say "Aenderungen committen und Tag setzen"
cmd /c "git add -A >nul 2>&1"
cmd /c "git diff --cached --quiet >nul 2>&1"
if ($LASTEXITCODE -ne 0) {
    $login = (cmd /c "gh api user --jq .login 2>nul" | Out-String).Trim()
    cmd /c "git -c user.name=$login -c user.email=$login@users.noreply.github.com commit -m `"Release v$Version`" >nul 2>&1"
    if ($LASTEXITCODE -ne 0) { throw "git commit fehlgeschlagen" }
}
cmd /c "git rev-parse v$Version >nul 2>&1"
if ($LASTEXITCODE -ne 0) {
    cmd /c "git tag v$Version 2>&1" | Out-Null
    if ($LASTEXITCODE -ne 0) { throw "git tag fehlgeschlagen" }
} else {
    Warn "Tag v$Version existiert bereits"
}
cmd /c "git push 2>&1" | Out-Null
if ($LASTEXITCODE -ne 0) { throw "git push fehlgeschlagen" }
cmd /c "git push --tags 2>&1" | Out-Null
if ($LASTEXITCODE -ne 0) { throw "git push --tags fehlgeschlagen" }

# ------------------------------------------------------------ Build
Say "Setup bauen (build.ps1: PyInstaller + Inno Setup)"
$build = Join-Path $Src "build.ps1"
cmd /c "powershell -NoProfile -ExecutionPolicy Bypass -File `"$build`" 2>&1"
if ($LASTEXITCODE -ne 0) { throw "build.ps1 fehlgeschlagen" }
$setup = Join-Path $Src "dist\DynamicIsland-Setup.exe"
if (-not (Test-Path $setup)) { throw "dist\DynamicIsland-Setup.exe fehlt - Inno Setup 6 installiert?" }

# ------------------------------------------------------------ GitHub Release
if (-not $Notes) {
    # Commit-Titel seit dem vorherigen Tag als Release-Notes
    $tags = @(cmd /c "git tag --sort=-v:refname 2>nul" | Where-Object { $_ -match '^v\d+\.\d+\.\d+$' })
    $prev = if ($tags.Count -gt 1) { $tags[1].Trim() } else { "" }
    if ($prev) {
        $log = (cmd /c "git log $prev..HEAD --pretty=tformat:%s --no-merges 2>nul" | Out-String)
        $lines = @($log -split "`r?`n" | Where-Object { $_.Trim() -ne "" } | Select-Object -First 15 |
                  ForEach-Object { "- " + $_.Trim() })
        $Notes = "## Was ist neu`n`n" + ($lines -join "`n")
    } else {
        $Notes = "Dynamic Island v$Version"
    }
}
$notesFile = Join-Path $env:TEMP "di-release-notes.md"
[IO.File]::WriteAllText($notesFile, $Notes, [Text.UTF8Encoding]::new($false))
Say "GitHub Release v$Version wird erstellt"
cmd /c "gh release view v$Version --repo $repo >nul 2>&1"
if ($LASTEXITCODE -eq 0) {
    Warn "Release v$Version existiert - Asset wird ersetzt"
    cmd /c "gh release upload v$Version `"$setup`" --repo $repo --clobber 2>&1"
} else {
    cmd /c "gh release create v$Version `"$setup`" --repo $repo --title `"Dynamic Island v$Version`" --notes-file `"$notesFile`" 2>&1"
}
if ($LASTEXITCODE -ne 0) { throw "gh release fehlgeschlagen" }

Write-Host ""
Write-Host "Fertig: https://github.com/$repo/releases/tag/v$Version" -ForegroundColor Green
Write-Host "Die Island meldet das Update beim naechsten Check (max. 6 h, oder manuell in den Einstellungen)." -ForegroundColor DarkGray
