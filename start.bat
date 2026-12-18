@echo off
title YT Music Remote - Desktop Server
color 0A
cls

echo ======================================================
echo    YT MUSIC REMOTE - DESKTOP SERVER
echo ======================================================
echo.

cd /d "%~dp0\server"

where node >nul 2>nul
if %ERRORLEVEL% neq 0 (
    echo [ERROR] Node.js is not found on your system!
    echo Please install Node.js from https://nodejs.org/
    pause
    exit /b 1
)

if not exist "node_modules\.bin\tsx.cmd" (
    echo [INFO] Installing required dependencies...
    call npm install
    if errorlevel 1 (
        echo [ERROR] npm install failed.
        pause
        exit /b 1
    )
    echo.
)

if defined PORT (
    set "SERVER_PORT=%PORT%"
) else (
    set "SERVER_PORT=8765"
)

echo [INFO] Starting server on http://localhost:%SERVER_PORT% (Ctrl+C to stop)...
echo.
call node_modules\.bin\tsx.cmd src\index.ts
echo.
echo [INFO] Server stopped.
pause
