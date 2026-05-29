@echo off
setlocal enabledelayedexpansion

echo ========================================================================
echo   Wit - Installer
echo   Adds Wit to system PATH for global access
echo ========================================================================
echo.

set "WIT_DIR=%~dp0"

if exist "%WIT_DIR%..\wit.cmd" (
    set "WIT_ROOT=%WIT_DIR%..\"
) else (
    echo [Wit] Error: wit.cmd not found in parent directory.
    echo [Wit] Please run this installer from the Wit\data\ folder.
    pause
    exit /b 1
)

for %%i in ("%WIT_ROOT%") do set "WIT_ROOT=%%~fi"
echo [Wit] Installing from: %WIT_ROOT%

echo [Wit] Checking for administrator rights...
net session >nul 2>&1
if errorlevel 1 (
    echo [Wit] Warning: Not running as administrator.
    echo [Wit] PATH installation may fail. Please run as administrator.
    echo.
    set /p "usermode=Install for current user only? (Y/N): "
    if /i "!usermode!"=="Y" (
        goto :InstallUser
    ) else (
        echo [Wit] Installation cancelled.
        pause
        exit /b 1
    )
)

:InstallSystem
echo [Wit] Installing for all users...
set "TARGET_PATH=%WIT_ROOT%"
for /f "skip=2 tokens=3*" %%a in ('reg query "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment" /v Path 2^>nul') do set "CURRENT_PATH=%%a %%b"
if "!CURRENT_PATH:!TARGET_PATH!=!"=="!CURRENT_PATH!" (
    reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Environment" /v Path /t REG_EXPAND_SZ /d "!CURRENT_PATH!;!TARGET_PATH!" /f >nul
    echo [Wit] Added to system PATH.
)
goto :Finalize

:InstallUser
echo [Wit] Installing for current user...
set "TARGET_PATH=%WIT_ROOT%"
for /f "skip=2 tokens=3*" %%a in ('reg query "HKCU\Environment" /v Path 2^>nul') do set "CURRENT_PATH=%%a %%b"
if "!CURRENT_PATH!"=="" set "CURRENT_PATH=%PATH%"
if "!CURRENT_PATH:!TARGET_PATH!=!"=="!CURRENT_PATH!" (
    reg add "HKCU\Environment" /v Path /t REG_EXPAND_SZ /d "!CURRENT_PATH!;!TARGET_PATH!" /f >nul
    echo [Wit] Added to user PATH.
)

:Finalize
echo.
echo [Wit] Installation complete!
echo [Wit] You may need to restart your terminal for PATH changes to take effect.
echo [Wit] After installation, you can use 'Wit' from any directory.
echo.
echo [Wit] Try: Wit help
echo.
pause
exit /b 0
