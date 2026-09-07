# Pod1um.ai - full rebuild script
# Rebuilds the Flutter web app and the Node.js bridge .exe, and stages
# everything ready to ship to stakeholders.
#
# Usage:  powershell -File .\rebuild.ps1

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot

function Step($msg) {
    Write-Host ""
    Write-Host "==> $msg" -ForegroundColor Cyan
}

function Ok($msg) {
    Write-Host "    $msg" -ForegroundColor Green
}

# 1. Flutter web build ---------------------------------------------
Step "1/4  Flutter - pub get"
Push-Location $root
flutter pub get
Pop-Location
Ok "Dependencies resolved"

Step "2/4  Flutter - build web (release)"
Push-Location $root
# Wipe stale build output so a failing dart2js can't be masked by a leftover
# index.html from a previous successful build (the .exe would otherwise
# silently bundle old code).
if (Test-Path "$root\build\web") {
    Remove-Item "$root\build\web" -Recurse -Force -ErrorAction SilentlyContinue
}
flutter build web --release
$flutterExit = $LASTEXITCODE
Pop-Location
if ($flutterExit -ne 0) {
    throw "flutter build web failed with exit code $flutterExit"
}
if (-not (Test-Path "$root\build\web\index.html")) {
    throw "Flutter web build did not produce build\web\index.html"
}
Ok "Web build complete"

# 2. Stage web build into bridge\dist\web --------------------------
Step "3/4  Copy build\web -> bridge\dist\web"
$webDest = Join-Path $root "bridge\dist\web"
if (Test-Path $webDest) {
    Remove-Item $webDest -Recurse -Force
}
New-Item -ItemType Directory -Path $webDest -Force | Out-Null
Copy-Item "$root\build\web\*" -Destination $webDest -Recurse -Force
Ok "Web assets staged at $webDest"

# 3. Bridge build --------------------------------------------------
Step "4/4  Bridge - npm install + pkg build"
Push-Location (Join-Path $root "bridge")
npm install --silent
npm run build
Pop-Location

$exePath = Join-Path $root "bridge\dist\Pod1umBridge.exe"
if (-not (Test-Path $exePath)) {
    throw "Bridge build did not produce $exePath"
}
$exeBytes = (Get-Item $exePath).Length
$exeSizeMb = [math]::Round($exeBytes / 1MB, 1)
Ok ("Bridge .exe rebuilt ({0} MB)" -f $exeSizeMb)

# 4. Cleanup of stale artifacts so the dist folder is shippable ----
$staleExe = Join-Path $root "bridge\dist\Pod1um Bridge.exe"
if (Test-Path $staleExe) {
    Remove-Item $staleExe -Force
    Ok "Removed stale 'Pod1um Bridge.exe' (with space)"
}
$obsoleteCfg = Join-Path $root "bridge\dist\config.json"
if (Test-Path $obsoleteCfg) {
    Remove-Item $obsoleteCfg -Force
    Ok "Removed obsolete bridge\dist\config.json (auto-config replaces it)"
}

# Done -------------------------------------------------------------
Write-Host ""
Write-Host "================================================="  -ForegroundColor Green
Write-Host " Build complete." -ForegroundColor Green
Write-Host "================================================="  -ForegroundColor Green
Write-Host ""
Write-Host " Stakeholder package - zip these from bridge\dist\:" -ForegroundColor White
Write-Host "    Pod1umBridge.exe"
Write-Host "    web\"
Write-Host ""
Write-Host " To test locally now:" -ForegroundColor White
Write-Host "    Start ACC, load any session"
Write-Host "    Run:  bridge\dist\Pod1umBridge.exe"
Write-Host "    Browser:  http://<your-LAN-IP>:3000/"
Write-Host ""
