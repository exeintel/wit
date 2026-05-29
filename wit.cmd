@echo off
setlocal enabledelayedexpansion

set "WIT_ROOT=%~dp0"

if not exist "%WIT_ROOT%data\Witshell.cmd" (
    echo [Wit] Error: Core module not found at "%WIT_ROOT%data\Witshell.cmd"
    echo [Wit] Please check your installation.
    pause
    exit /b 1
)

call "%WIT_ROOT%data\Witshell.cmd" %*
exit /b %ERRORLEVEL%
