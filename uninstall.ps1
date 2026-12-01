# Dynamic Island entfernen
$Dst = Join-Path $env:LOCALAPPDATA "DynamicIsland"
Get-Process pythonw, python -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$Dst*" } | Stop-Process -Force
Remove-Item -Force -ErrorAction SilentlyContinue (Join-Path ([Environment]::GetFolderPath("Startup")) "Dynamic Island.lnk")
Remove-Item -Force -ErrorAction SilentlyContinue (Join-Path ([Environment]::GetFolderPath("Programs")) "Dynamic Island.lnk")
Remove-Item -Recurse -Force -ErrorAction SilentlyContinue $Dst
Write-Host "Entfernt. Einstellungen: $env:APPDATA\dynamic-island  -  Zwischenablage: $env:LOCALAPPDATA\dynamic-island"
