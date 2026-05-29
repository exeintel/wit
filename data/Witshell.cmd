@echo off
setlocal enabledelayedexpansion

set "WIT_HOME=%WIT_ROOT%"
set "WIT_DATA=%~dp0"
set "WIT_SERVERS=%WIT_DATA%Wit_servers.cmd"
set "WIT_CENTRAL=%USERPROFILE%\.wit"

if not exist "%WIT_SERVERS%" (
    echo [Wit] Error: System module not found at "%WIT_SERVERS%"
    exit /b 1
)

if "%1"=="" (
    call "%WIT_SERVERS%" help
    exit /b 0
)

if /i "%1"=="init"    call "%WIT_SERVERS%" init %2 %3 %4 %5 %6 %7 %8 %9 & exit /b 0
if /i "%1"=="list"    call "%WIT_SERVERS%" list %2 %3 %4 %5 %6 %7 %8 %9 & exit /b 0
if /i "%1"=="help"    call "%WIT_SERVERS%" help %2 %3 %4 %5 %6 %7 %8 %9 & exit /b 0
if /i "%1"=="info"    call "%WIT_SERVERS%" info %2 %3 %4 %5 %6 %7 %8 %9 & exit /b 0
if /i "%1"=="log"     call "%WIT_SERVERS%" log %2 %3 %4 %5 %6 %7 %8 %9 & exit /b 0
if /i "%1"=="clean"   call "%WIT_SERVERS%" clean %2 %3 %4 %5 %6 %7 %8 %9 & exit /b 0
if /i "%1"=="backup"  call "%WIT_SERVERS%" backup %2 %3 %4 %5 %6 %7 %8 %9 & exit /b 0
if /i "%1"=="verify"  call "%WIT_SERVERS%" verify %2 %3 %4 %5 %6 %7 %8 %9 & exit /b 0
if /i "%1"=="status"  call "%WIT_SERVERS%" status %2 %3 %4 %5 %6 %7 %8 %9 & exit /b 0
if /i "%1"=="find"    call "%WIT_SERVERS%" find %2 %3 %4 %5 %6 %7 %8 %9 & exit /b 0
if /i "%1"=="rename"  call "%WIT_SERVERS%" rename %2 %3 %4 %5 %6 %7 %8 %9 & exit /b 0
if /i "%1"=="tag"     call "%WIT_SERVERS%" tag %2 %3 %4 %5 %6 %7 %8 %9 & exit /b 0
if /i "%1"=="history" call "%WIT_SERVERS%" history %2 %3 %4 %5 %6 %7 %8 %9 & exit /b 0

if /i "%1"=="vr" (
    call "%WIT_SERVERS%" vr %2 %3 %4 %5 %6 %7 %8 %9
    exit /b 0
)

if /i "%1"=="rl" (
    call "%WIT_SERVERS%" rl %2 %3 %4 %5 %6 %7 %8 %9
    exit /b 0
)

echo [Wit] Unknown command: %1
echo [Wit] Type 'Wit help' for available commands.
exit /b 1
