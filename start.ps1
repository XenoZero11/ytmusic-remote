Write-Host "======================================================" -ForegroundColor Cyan
Write-Host "   YT MUSIC REMOTE - DESKTOP SERVER" -ForegroundColor Green
Write-Host "======================================================" -ForegroundColor Cyan
Write-Host ""

Set-Location "$PSScriptRoot\server"

if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    Write-Host "[ERROR] Node.js is not installed or not in PATH." -ForegroundColor Red
    Write-Host "Please install Node.js from https://nodejs.org/" -ForegroundColor Yellow
    Read-Host "Press Enter to close"
    exit 1
}

if (-not (Test-Path "node_modules\.bin\tsx.cmd")) {
    Write-Host "[INFO] Installing dependencies..." -ForegroundColor Yellow
    npm install
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[ERROR] npm install failed." -ForegroundColor Red
        Read-Host "Press Enter to close"
        exit 1
    }
}

$port = if ($env:PORT) { $env:PORT } else { "8765" }
Write-Host "[INFO] Starting server on http://localhost:$port (Ctrl+C to stop)..." -ForegroundColor Green
Write-Host ""

& ".\node_modules\.bin\tsx.cmd" "src\index.ts"

if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "[ERROR] Server exited with code $LASTEXITCODE." -ForegroundColor Red
    Read-Host "Press Enter to close"
}
