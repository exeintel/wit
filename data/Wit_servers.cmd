@echo off
setlocal enabledelayedexpansion

if "%1"=="" exit /b 1

set "ACTION=%1"
shift

if /i "%ACTION%"=="init"    goto :Init
if /i "%ACTION%"=="list"    goto :List
if /i "%ACTION%"=="help"    goto :Help
if /i "%ACTION%"=="info"    goto :Info
if /i "%ACTION%"=="log"     goto :Log
if /i "%ACTION%"=="clean"   goto :Clean
if /i "%ACTION%"=="backup"  goto :Backup
if /i "%ACTION%"=="verify"  goto :Verify
if /i "%ACTION%"=="status"  goto :Status
if /i "%ACTION%"=="find"    goto :Find
if /i "%ACTION%"=="rename"  goto :Rename
if /i "%ACTION%"=="tag"     goto :Tag
if /i "%ACTION%"=="history" goto :History
if /i "%ACTION%"=="vr"      goto :VrDispatcher
if /i "%ACTION%"=="rl"      goto :RlDispatcher

echo [Wit] Unknown command: %ACTION%
exit /b 1

rem ============================================================
rem  SECTION: COMMAND IMPLEMENTATIONS
rem ============================================================

rem ==================== INIT ====================
:Init
set "PROJECT_DIR=%CD%"
set "PROJECT_NAME=%~1"
if "%PROJECT_NAME%"=="" for %%f in ("%PROJECT_DIR%") do set "PROJECT_NAME=%%~nxf"

if exist "%PROJECT_DIR%\.witconfig" (
    echo [Wit] Error: Project already initialized in this directory.
    exit /b 1
)

echo [Wit] Initializing project '%PROJECT_NAME%' in %PROJECT_DIR%...

if not exist "%WIT_CENTRAL%" mkdir "%WIT_CENTRAL%"

call :EnsurePaths "%PROJECT_DIR%"
if errorlevel 1 exit /b 1

echo project=%PROJECT_NAME%>"%PROJECT_DIR%\.witconfig"
echo path=%PROJECT_DIR%>>"%PROJECT_DIR%\.witconfig"
echo created=%DATE% %TIME%>>"%PROJECT_DIR%\.witconfig"

call :RegisterProject "%PROJECT_NAME%" "%PROJECT_DIR%"
call :CreateVersion "%PROJECT_NAME%" "%PROJECT_DIR%" "v1" >nul 2>&1

echo [Wit] Project '%PROJECT_NAME%' initialized successfully.
echo [Wit] Run 'Wit help' for available commands.
exit /b 0

rem ==================== LIST ====================
:List
if not exist "%WIT_CENTRAL%\projects.txt" (
    echo [Wit] No projects found. Use 'Wit init' to create one.
    exit /b 0
)

echo [Wit] Tracked projects:
echo.
for /f "usebackq tokens=1,2,3 delims=|" %%a in ("%WIT_CENTRAL%\projects.txt") do (
    echo   [%%a]  Path: %%b
)
echo.
exit /b 0

rem ==================== INFO ====================
:Info
set "PROJECT_NAME=%~1"
if "%PROJECT_NAME%"=="" (
    echo [Wit] Usage: Wit info "project_name"
    exit /b 1
)

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

if not exist "!project_path!\.witconfig" (
    echo [Wit] Error: .witconfig not found in project path.
    exit /b 1
)

echo [Wit] Project: %PROJECT_NAME%
echo   Path: !project_path!
echo.

call :CountVersions "!project_path!" version_count
call :CountReleases "!project_path!" release_count

echo   Versions: !version_count!
echo   Releases: !release_count!

if exist "!project_path!\.Wit\versions\metadata.txt" (
    for /f "usebackq tokens=1,2 delims=|" %%a in ("!project_path!\.Wit\versions\metadata.txt") do set "last_ver=%%a" & set "last_date=%%b"
    echo   Latest version: !last_ver!
)

for /f "usebackq tokens=1,* delims==" %%a in ("!project_path!\.witconfig") do (
    if "%%a"=="created" set "created_date=%%b"
)
echo   Created: !created_date!
echo.
exit /b 0

rem ==================== RENAME ====================
:Rename
set "OLD_NAME=%~1"
set "NEW_NAME=%~2"
if "%OLD_NAME%"=="" goto :RenameUsage
if "%NEW_NAME%"=="" goto :RenameUsage

call :FindProject "%OLD_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%OLD_NAME%' not found.
    exit /b 1
)

call :UnregisterProject "%OLD_NAME%"
call :RegisterProject "%NEW_NAME%" "!project_path!"

if exist "!project_path!\.witconfig" (
    for /f "usebackq tokens=1,* delims==" %%a in ("!project_path!\.witconfig") do (
        if "%%a"=="created" set "cfg_created=%%b"
    )
    echo project=%NEW_NAME%>"!project_path!\.witconfig"
    echo path=!project_path!>>"!project_path!\.witconfig"
    echo created=!cfg_created!>>"!project_path!\.witconfig"
)

echo [Wit] Project '%OLD_NAME%' renamed to '%NEW_NAME%'.
exit /b 0

:RenameUsage
echo [Wit] Usage: Wit rename "old_name" "new_name"
exit /b 1

rem ==================== VR DISPATCHER ====================
:VrDispatcher
set "VR_SUBCMD=%1"
if "%VR_SUBCMD%"=="" (
    echo [Wit] Missing vr subcommand. Available: list, diff, rollback, export, comment
    exit /b 1
)
shift

if /i "%VR_SUBCMD%"=="list"     goto :VrList
if /i "%VR_SUBCMD%"=="diff"     goto :VrDiff
if /i "%VR_SUBCMD%"=="rollback" goto :VrRollback
if /i "%VR_SUBCMD%"=="export"   goto :VrExport
if /i "%VR_SUBCMD%"=="comment"  goto :VrComment

echo [Wit] Unknown vr subcommand: %VR_SUBCMD%
echo [Wit] Available: list, diff, rollback, export, comment
exit /b 1

rem ==================== VR LIST ====================
:VrList
set "PROJECT_NAME=%~1"
if "%PROJECT_NAME%"=="" (
    echo [Wit] Usage: Wit vr list "project_name"
    exit /b 1
)

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

echo [Wit] Versions for '%PROJECT_NAME%':
echo.
if not exist "!project_path!\.Wit\versions\metadata.txt" (
    echo   ^(no versions found^)
    echo.
    exit /b 0
)

set "ver_count=0"
for /f "usebackq tokens=1-4 delims=|" %%a in ("!project_path!\.Wit\versions\metadata.txt") do (
    set /a ver_count+=1
    set "vtag=%%c"
    set "vcomment=%%d"
    if not "!vtag!"=="" (
        if not "!vcomment!"=="" (
            echo   %%a  ^|  %%b  ^|  tag: !vtag!  ^|  !vcomment!
        ) else (
            echo   %%a  ^|  %%b  ^|  tag: !vtag!
        )
    ) else (
        if not "!vcomment!"=="" (
            echo   %%a  ^|  %%b  ^|  !vcomment!
        ) else (
            echo   %%a  ^|  %%b
        )
    )
)
echo.
echo   Total: !ver_count! version(s)
echo.
exit /b 0

rem ==================== VR DIFF ====================
:VrDiff
set "VER1=%~1"
set "VER2=%~2"
set "PROJECT_NAME=%~3"

if "%VER1%"=="" goto :VrDiffUsage
if "%VER2%"=="" goto :VrDiffUsage

if "%PROJECT_NAME%"=="" (
    if not exist "%WIT_CENTRAL%\projects.txt" (
        echo [Wit] No projects found and no project specified.
        exit /b 1
    )
    for /f "usebackq tokens=1 delims=|" %%a in ("%WIT_CENTRAL%\projects.txt") do set "PROJECT_NAME=%%a" & goto :diff_found
)
:diff_found

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

set "VER1_FILE=!project_path!\.Wit\versions\%VER1%.tar.gz"
set "VER2_FILE=!project_path!\.Wit\versions\%VER2%.tar.gz"

if not exist "!VER1_FILE!" ( echo [Wit] Version '%VER1%' not found. & exit /b 1 )
if not exist "!VER2_FILE!" ( echo [Wit] Version '%VER2%' not found. & exit /b 1 )

set "TMP1=%TEMP%\wit_diff_%RANDOM%_1"
set "TMP2=%TEMP%\wit_diff_%RANDOM%_2"
mkdir "!TMP1!" 2>nul
mkdir "!TMP2!" 2>nul

call :ExtractArchive "!VER1_FILE!" "!TMP1!" >nul 2>&1
call :ExtractArchive "!VER2_FILE!" "!TMP2!" >nul 2>&1

echo [Wit] Comparing %VER1% vs %VER2%:
echo.

set "only1=0"
set "only2=0"
set "same=0"

for /f "delims=" %%f in ('dir /s /b /a-d "!TMP1!" 2^>nul') do (
    set "file1=%%f"
    set "rel=!file1:%TMP1%=!"
    if "!rel!"=="" set "rel=\"
    if exist "!TMP2!!rel!" (
        set /a same+=1
    ) else (
        echo   [REMOVED] !rel!
        set /a only1+=1
    )
)

for /f "delims=" %%f in ('dir /s /b /a-d "!TMP2!" 2^>nul') do (
    set "file2=%%f"
    set "rel=!file2:%TMP2%=!"
    if not "!rel!"=="" if not exist "!TMP1!!rel!" (
        echo   [ADDED]   !rel!
        set /a only2+=1
    )
)

echo.
echo   Summary: %only1% removed, %only2% added, %same% unchanged

rmdir /s /q "!TMP1!" 2>nul
rmdir /s /q "!TMP2!" 2>nul
echo.
exit /b 0

:VrDiffUsage
echo [Wit] Usage: Wit vr diff "version1" "version2" ["project_name"]
exit /b 1

rem ==================== VR ROLLBACK ====================
:VrRollback
set "PROJECT_NAME=%~1"
set "ROLLBACK_VER=%~2"

if "%PROJECT_NAME%"=="" goto :RollbackUsage
if "%ROLLBACK_VER%"=="" goto :RollbackUsage

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

set "VER_FILE=!project_path!\.Wit\versions\%ROLLBACK_VER%.tar.gz"
if not exist "!VER_FILE!" (
    echo [Wit] Version '%ROLLBACK_VER%' not found.
    exit /b 1
)

echo [Wit] Saving current state before rollback...
call :CreateVersionAuto "%PROJECT_NAME%" "!project_path!" >nul 2>&1
echo [Wit] Rolling back to version '%ROLLBACK_VER%'...

set "TMP_DIR=%TEMP%\wit_rollback_%RANDOM%"
mkdir "!TMP_DIR!" 2>nul

call :ExtractArchive "!VER_FILE!" "!TMP_DIR!" >nul 2>&1

robocopy "!TMP_DIR!" "!project_path!" /E /MOVE /NFL /NDL /NJH /NJS /nc /ns /np >nul 2>&1

rmdir /s /q "!TMP_DIR!" 2>nul

echo [Wit] Rollback to '%ROLLBACK_VER%' complete.
exit /b 0

:RollbackUsage
echo [Wit] Usage: Wit vr rollback "project_name" "version"
exit /b 1

rem ==================== VR EXPORT ====================
:VrExport
set "EXPORT_VER=%~1"
set "EXPORT_PATH=%~2"

if "%EXPORT_VER%"=="" goto :ExportUsage
if "%EXPORT_PATH%"=="" goto :ExportUsage

set "PROJECT_NAME=%~3"
if "%PROJECT_NAME%"=="" (
    if not exist "%WIT_CENTRAL%\projects.txt" (
        echo [Wit] No projects found.
        exit /b 1
    )
    for /f "usebackq tokens=1 delims=|" %%a in ("%WIT_CENTRAL%\projects.txt") do set "PROJECT_NAME=%%a" & goto :export_found
)
:export_found

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

set "VER_FILE=!project_path!\.Wit\versions\%EXPORT_VER%.tar.gz"
if not exist "!VER_FILE!" (
    echo [Wit] Version '%EXPORT_VER%' not found.
    exit /b 1
)

if not exist "!EXPORT_PATH!" mkdir "!EXPORT_PATH!"

call :ExtractArchive "!VER_FILE!" "!EXPORT_PATH!" >nul 2>&1

echo [Wit] Version '%EXPORT_VER%' exported to !EXPORT_PATH!.
exit /b 0

:ExportUsage
echo [Wit] Usage: Wit vr export "version" "C:\export_path" ["project_name"]
exit /b 1

rem ==================== VR COMMENT ====================
:VrComment
set "COMMENT_VER=%~1"
set "COMMENT_TEXT=%~2"

if "%COMMENT_VER%"=="" goto :CommentUsage
if "%COMMENT_TEXT%"=="" goto :CommentUsage

set "PROJECT_NAME=%~3"
if "%PROJECT_NAME%"=="" (
    if not exist "%WIT_CENTRAL%\projects.txt" (
        echo [Wit] No projects found.
        exit /b 1
    )
    for /f "usebackq tokens=1 delims=|" %%a in ("%WIT_CENTRAL%\projects.txt") do set "PROJECT_NAME=%%a" & goto :comment_found
)
:comment_found

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

set "META_FILE=!project_path!\.Wit\versions\metadata.txt"
if not exist "!META_FILE!" (
    echo [Wit] No versions found for this project.
    exit /b 1
)

set "found=0"
set "tempfile=%TEMP%\wit_comment_%RANDOM%.txt"
type nul > "!tempfile!"

for /f "usebackq tokens=1-4 delims=|" %%a in ("!META_FILE!") do (
    if "%%a"=="%COMMENT_VER%" (
        >>"!tempfile!" echo %%a^|%%b^|%%c^|%COMMENT_TEXT%
        set "found=1"
    ) else (
        >>"!tempfile!" echo %%a^|%%b^|%%c^|%%d
    )
)

if "!found!"=="1" (
    move /y "!tempfile!" "!META_FILE!" >nul
    echo [Wit] Comment added to version '%COMMENT_VER%'.
) else (
    del "!tempfile!" 2>nul
    echo [Wit] Version '%COMMENT_VER%' not found.
    exit /b 1
)
exit /b 0

:CommentUsage
echo [Wit] Usage: Wit vr comment "version" "comment text" ["project_name"]
exit /b 1

rem ==================== RL DISPATCHER ====================
:RlDispatcher
set "RL_SUBCMD=%1"
if "%RL_SUBCMD%"=="" (
    echo [Wit] Missing rl subcommand. Available: list, extract, rm, latest
    exit /b 1
)
shift

if /i "%RL_SUBCMD%"=="list"    goto :RlList
if /i "%RL_SUBCMD%"=="extract" goto :RlExtract
if /i "%RL_SUBCMD%"=="rm"      goto :RlRemove
if /i "%RL_SUBCMD%"=="latest"  goto :RlLatest

echo [Wit] Unknown rl subcommand: %RL_SUBCMD%
echo [Wit] Available: list, extract, rm, latest
exit /b 1

rem ==================== RL LIST ====================
:RlList
set "PROJECT_NAME=%~1"
if "%PROJECT_NAME%"=="" (
    echo [Wit] Usage: Wit rl list "project_name"
    exit /b 1
)

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

echo [Wit] Releases for '%PROJECT_NAME%':
echo.
if not exist "!project_path!\.Wit\release\metadata.txt" (
    echo   ^(no releases found^)
    echo.
    exit /b 0
)

set "rl_count=0"
for /f "usebackq tokens=1,2 delims=|" %%a in ("!project_path!\.Wit\release\metadata.txt") do (
    set /a rl_count+=1
    echo   [%%a]  %%b
)
echo.
echo   Total: !rl_count! release(s)
echo.
exit /b 0

rem ==================== RL EXTRACT ====================
:RlExtract
set "RL_NAME=%~1"
set "EXTRACT_PATH=%~2"

if "%RL_NAME%"=="" goto :RlExtractUsage
if "%EXTRACT_PATH%"=="" goto :RlExtractUsage

if not exist "%WIT_CENTRAL%\projects.txt" (
    echo [Wit] No projects found.
    exit /b 1
)
for /f "usebackq tokens=1,2 delims=|" %%a in ("%WIT_CENTRAL%\projects.txt") do set "PROJECT_NAME=%%a" & set "RL_BASE_PATH=%%b"

set "RL_FILE=!RL_BASE_PATH!\.Wit\release\%RL_NAME%.zip"
if not exist "!RL_FILE!" (
    echo [Wit] Release '%RL_NAME%' not found.
    exit /b 1
)

if not exist "!EXTRACT_PATH!" mkdir "!EXTRACT_PATH!"

call :ExtractZip "!RL_FILE!" "!EXTRACT_PATH!" >nul 2>&1

echo [Wit] Release '%RL_NAME%' extracted to !EXTRACT_PATH!.
exit /b 0

:RlExtractUsage
echo [Wit] Usage: Wit rl extract "release_name" "C:\extract_path"
exit /b 1

rem ==================== RL REMOVE ====================
:RlRemove
set "PROJECT_NAME=%~1"
set "RL_NAME=%~2"

if "%PROJECT_NAME%"=="" goto :RlRemoveUsage
if "%RL_NAME%"=="" goto :RlRemoveUsage

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

set "RL_FILE=!project_path!\.Wit\release\%RL_NAME%.zip"
if not exist "!RL_FILE!" (
    echo [Wit] Release '%RL_NAME%' not found.
    exit /b 1
)

del "!RL_FILE!" /f /q

set "META_FILE=!project_path!\.Wit\release\metadata.txt"
set "tempfile=%TEMP%\wit_rl_rm_%RANDOM%.txt"
if exist "!META_FILE!" (
    findstr /v /b /c:"%RL_NAME%|" "!META_FILE!" > "!tempfile!"
    move /y "!tempfile!" "!META_FILE!" >nul 2>&1
)

echo [Wit] Release '%RL_NAME%' deleted.
exit /b 0

:RlRemoveUsage
echo [Wit] Usage: Wit rl rm "project_name" "release_name"
exit /b 1

rem ==================== RL LATEST ====================
:RlLatest
set "PROJECT_NAME=%~1"
if "%PROJECT_NAME%"=="" (
    echo [Wit] Usage: Wit rl latest "project_name"
    exit /b 1
)

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

if not exist "!project_path!\.Wit\release\metadata.txt" (
    echo [Wit] No releases found for '%PROJECT_NAME%'.
    exit /b 0
)

set "latest_name="
for /f "usebackq tokens=1,2 delims=|" %%a in ("!project_path!\.Wit\release\metadata.txt") do (
    set "latest_name=%%a"
)

if not "!latest_name!"=="" (
    echo [Wit] Latest release for '%PROJECT_NAME%':
    echo   !latest_name!
) else (
    echo [Wit] No releases found for '%PROJECT_NAME%'.
)
echo.
exit /b 0

rem ==================== LOG ====================
:Log
set "PROJECT_NAME=%~1"
if "%PROJECT_NAME%"=="" (
    echo [Wit] Usage: Wit log "project_name"
    exit /b 1
)

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

echo [Wit] Full history for '%PROJECT_NAME%':
echo.

for /f "usebackq tokens=1,* delims==" %%a in ("!project_path!\.witconfig") do (
    if "%%a"=="project" echo   Project: %%b
    if "%%a"=="path"    echo   Path: %%b
    if "%%a"=="created" echo   Created: %%b
)
echo.

echo   --- Versions ---
if exist "!project_path!\.Wit\versions\metadata.txt" (
    for /f "usebackq tokens=1-4 delims=|" %%a in ("!project_path!\.Wit\versions\metadata.txt") do (
        set "vline=   %%a  [%%b]"
        if not "%%c"=="" set "vline=!vline!  tag: %%c"
        if not "%%d"=="" set "vline=!vline!  -- %%d"
        echo !vline!
    )
) else (
    echo   ^(no versions^)
)
echo.
echo   --- Releases ---
if exist "!project_path!\.Wit\release\metadata.txt" (
    for /f "usebackq tokens=1,2 delims=|" %%a in ("!project_path!\.Wit\release\metadata.txt") do (
        echo   %%a  [%%b]
    )
) else (
    echo   ^(no releases^)
)
echo.
exit /b 0

rem ==================== HISTORY ====================
:History
set "HIST_VER=%~1"
if "%HIST_VER%"=="" (
    echo [Wit] Usage: Wit history "version_name"
    exit /b 1
)

echo [Wit] Searching for version '%HIST_VER%' across all projects...

set "found=0"
if exist "%WIT_CENTRAL%\projects.txt" (
    for /f "usebackq tokens=1,2 delims=|" %%a in ("%WIT_CENTRAL%\projects.txt") do (
        if exist "%%b\.Wit\versions\metadata.txt" (
            for /f "usebackq tokens=1-4 delims=|" %%x in ("%%b\.Wit\versions\metadata.txt") do (
                if "%%x"=="%HIST_VER%" (
                    echo   Found in project '%%a'
                    echo   Path: %%b
                    echo   Date: %%y
                    if not "%%z"=="" echo   Tag: %%z
                    set "found=1"
                )
            )
        )
    )
)

if "%found%"=="0" echo   Version '%HIST_VER%' not found in any project.
echo.
exit /b 0

rem ==================== CLEAN ====================
:Clean
set "PROJECT_NAME=%~1"
if "%PROJECT_NAME%"=="" (
    echo [Wit] Usage: Wit clean "project_name"
    exit /b 1
)

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

echo [Wit] Cleaning temporary files for '%PROJECT_NAME%'...

set "KEEP_VER="
if exist "!project_path!\.Wit\versions\metadata.txt" (
    for /f "usebackq tokens=1 delims=|" %%a in ("!project_path!\.Wit\versions\metadata.txt") do set "KEEP_VER=%%a"
)

if not "!KEEP_VER!"=="" (
    for /f "usebackq tokens=1 delims=|" %%a in ("!project_path!\.Wit\versions\metadata.txt") do (
        set "vname=%%a"
        if not "!vname!"=="!KEEP_VER!" (
            if exist "!project_path!\.Wit\versions\!vname!.tar.gz" (
                del "!project_path!\.Wit\versions\!vname!.tar.gz" /f /q
                echo   Deleted version: !vname!
            )
        )
    )

    set "tempfile=%TEMP%\wit_clean_%RANDOM%.txt"
    for /f "usebackq tokens=1-4 delims=|" %%a in ("!project_path!\.Wit\versions\metadata.txt") do (
        if "%%a"=="!KEEP_VER!" (
            >>"!tempfile!" echo %%a^|%%b^|%%c^|%%d
        )
    )
    move /y "!tempfile!" "!project_path!\.Wit\versions\metadata.txt" >nul 2>&1
)

echo [Wit] Clean complete. Kept latest version only.
exit /b 0

rem ==================== BACKUP ====================
:Backup
set "PROJECT_NAME=%~1"
if "%PROJECT_NAME%"=="" (
    echo [Wit] Usage: Wit backup "project_name"
    exit /b 1
)

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

set "BACKUP_FILE=%CD%\%PROJECT_NAME%_backup_%DATE:/=-%.tar.gz"
set "BACKUP_FILE=!BACKUP_FILE: =_!"

echo [Wit] Creating full backup of '%PROJECT_NAME%'...

set "TMP_BACKUP=%TEMP%\wit_backup_%RANDOM%"
mkdir "!TMP_BACKUP!" 2>nul

if exist "!project_path!\.Wit" (
    robocopy "!project_path!\.Wit" "!TMP_BACKUP!\.Wit" /E /NFL /NDL /NJH /NJS /nc /ns /np >nul 2>&1
)

call :CreateTarGz "!TMP_BACKUP!" "!BACKUP_FILE!" >nul 2>&1

rmdir /s /q "!TMP_BACKUP!" 2>nul

echo [Wit] Backup saved to: !BACKUP_FILE!
exit /b 0

rem ==================== VERIFY ====================
:Verify
set "PROJECT_NAME=%~1"
if "%PROJECT_NAME%"=="" (
    echo [Wit] Usage: Wit verify "project_name"
    exit /b 1
)

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

echo [Wit] Verifying '%PROJECT_NAME%':
echo.

set "errors=0"

if exist "!project_path!\.witconfig" ( echo   [OK]   .witconfig ) else ( echo   [FAIL] .witconfig missing & set /a errors+=1 )
if exist "!project_path!\.Wit" ( echo   [OK]   .Wit directory ) else ( echo   [FAIL] .Wit directory missing & set /a errors+=1 )
if exist "!project_path!\.Wit\versions" ( echo   [OK]   .Wit\versions ) else ( echo   [FAIL] .Wit\versions missing & set /a errors+=1 )
if exist "!project_path!\.Wit\release" ( echo   [OK]   .Wit\release ) else ( echo   [FAIL] .Wit\release missing & set /a errors+=1 )

if exist "!project_path!\.Wit\versions\metadata.txt" (
    echo.
    echo   Checking version archives...
    for /f "usebackq tokens=1 delims=|" %%a in ("!project_path!\.Wit\versions\metadata.txt") do (
        if exist "!project_path!\.Wit\versions\%%a.tar.gz" (
            echo   [OK]   %%a
        ) else (
            echo   [FAIL] Missing archive: %%a.tar.gz
            set /a errors+=1
        )
    )
)

if exist "!project_path!\.Wit\release\metadata.txt" (
    echo.
    echo   Checking release archives...
    for /f "usebackq tokens=1 delims=|" %%a in ("!project_path!\.Wit\release\metadata.txt") do (
        if exist "!project_path!\.Wit\release\%%a.zip" (
            echo   [OK]   %%a
        ) else (
            echo   [FAIL] Missing release: %%a.zip
            set /a errors+=1
        )
    )
)

echo.
if %errors% equ 0 ( echo   All checks passed. ) else ( echo   %errors% issue^(s^) found. )
echo.
exit /b %errors%

rem ==================== STATUS ====================
:Status
set "PROJECT_NAME=%~1"
if "%PROJECT_NAME%"=="" (
    echo [Wit] Usage: Wit status "project_name"
    exit /b 1
)

call :FindProject "%PROJECT_NAME%" project_path
if errorlevel 1 (
    echo [Wit] Project '%PROJECT_NAME%' not found.
    exit /b 1
)

if not exist "!project_path!\.Wit\versions\metadata.txt" (
    echo [Wit] No versions found for '%PROJECT_NAME%'.
    exit /b 0
)

set "LATEST_VER="
for /f "usebackq tokens=1 delims=|" %%a in ("!project_path!\.Wit\versions\metadata.txt") do set "LATEST_VER=%%a"

if "!LATEST_VER!"=="" (
    echo [Wit] No versions found.
    exit /b 0
)

echo [Wit] Status for '%PROJECT_NAME%' (compared to version !LATEST_VER!):
echo.

set "VER_FILE=!project_path!\.Wit\versions\!LATEST_VER!.tar.gz"
if not exist "!VER_FILE!" (
    echo [Wit] Version archive not found: !LATEST_VER!
    exit /b 1
)

set "TMP_VER=%TEMP%\wit_status_%RANDOM%"
mkdir "!TMP_VER!" 2>nul
call :ExtractArchive "!VER_FILE!" "!TMP_VER!" >nul 2>&1

set "added=0"
set "removed=0"

for /f "delims=" %%f in ('dir /s /b /a-d "!project_path!" 2^>nul') do (
    set "cf=%%f"
    set "rel=!cf:%project_path%=!"
    echo "!rel!" | findstr /i /b /c:"\\.Wit" >nul 2>&1
    if errorlevel 1 (
        if not "!rel!"==".witconfig" (
            if not exist "!TMP_VER!!rel!" (
                echo   [NEW]  !rel!
                set /a added+=1
            )
        )
    )
)

for /f "delims=" %%f in ('dir /s /b /a-d "!TMP_VER!" 2^>nul') do (
    set "rel=%%f"
    set "rel=!rel:%TMP_VER%=!"
    if not exist "!project_path!!rel!" (
        if not "!rel!"=="" (
            echo   [DEL]  !rel!
            set /a removed+=1
        )
    )
)

echo.
echo   Summary: !added! new, !removed! deleted

rmdir /s /q "!TMP_VER!" 2>nul
echo.
exit /b 0

rem ==================== TAG ====================
:Tag
set "TAG_VER=%~1"
set "TAG_NAME=%~2"
if "%TAG_VER%"=="" goto :TagUsage
if "%TAG_NAME%"=="" goto :TagUsage

set "found_project="
set "found_path="
if exist "%WIT_CENTRAL%\projects.txt" (
    for /f "usebackq tokens=1,2 delims=|" %%a in ("%WIT_CENTRAL%\projects.txt") do (
        if exist "%%b\.Wit\versions\metadata.txt" (
            for /f "usebackq tokens=1 delims=|" %%x in ("%%b\.Wit\versions\metadata.txt") do (
                if "%%x"=="%TAG_VER%" set "found_project=%%a" & set "found_path=%%b"
            )
        )
    )
)

if "%found_project%"=="" (
    echo [Wit] Version '%TAG_VER%' not found in any project.
    exit /b 1
)

set "META_FILE=!found_path!\.Wit\versions\metadata.txt"
set "tempfile=%TEMP%\wit_tag_%RANDOM%.txt"

for /f "usebackq tokens=1-4 delims=|" %%a in ("!META_FILE!") do (
    if "%%a"=="%TAG_VER%" (
        >>"!tempfile!" echo %%a^|%%b^|%TAG_NAME%^|%%d
    ) else (
        >>"!tempfile!" echo %%a^|%%b^|%%c^|%%d
    )
)

move /y "!tempfile!" "!META_FILE!" >nul 2>&1

echo [Wit] Tag '%TAG_NAME%' assigned to version '%TAG_VER%' in project '!found_project!'.
exit /b 0

:TagUsage
echo [Wit] Usage: Wit tag "version" "tag_name"
exit /b 1

rem ==================== FIND ====================
:Find
set "TAG_QUERY=%~1"
if "%TAG_QUERY%"=="" (
    echo [Wit] Usage: Wit find "tag_name"
    exit /b 1
)

echo [Wit] Searching for tag '%TAG_QUERY%'...
echo.

set "found=0"
if exist "%WIT_CENTRAL%\projects.txt" (
    for /f "usebackq tokens=1,2 delims=|" %%a in ("%WIT_CENTRAL%\projects.txt") do (
        if exist "%%b\.Wit\versions\metadata.txt" (
            for /f "usebackq tokens=1-4 delims=|" %%x in ("%%b\.Wit\versions\metadata.txt") do (
                if /i "%%z"=="%TAG_QUERY%" (
                    echo   Project: %%a  ^|  Version: %%x  ^|  Date: %%y
                    set "found=1"
                )
            )
        )
    )
)

if "%found%"=="0" echo   No versions with tag '%TAG_QUERY%' found.
echo.
exit /b 0

rem ==================== HELP ====================
:Help
echo.
echo ========================================================================
echo   Wit - Version Control System for Windows
echo   Developer: ExEintel
echo ========================================================================
echo.
echo   Usage: Wit ^<command^> [arguments]
echo.
echo   --- Initialization ---
echo     init                    Initialize current directory as Wit project
echo     list                    Show all tracked projects
echo     info "name"             Show project details
echo     rename "old" "new"      Rename a project
echo.
echo   --- Versions (vr) ---
echo     vr list "name"          List all versions of a project
echo     vr diff "v1" "v2"       Compare two versions
echo     vr rollback "n" "v"     Rollback project to a version
echo     vr export "v" "path"    Export version to folder
echo     vr comment "v" "text"   Add comment to version
echo.
echo   --- Releases (rl) ---
echo     rl list "name"          List all releases
echo     rl extract "r" "path"   Extract release archive
echo     rl rm "name" "r"        Delete a release
echo     rl latest "name"        Show the latest release
echo.
echo   --- History ---
echo     log "name"              Show full project history
echo     history "version"       Find version across all projects
echo.
echo   --- Utilities ---
echo     clean "name"            Remove old versions, keep latest
echo     backup "name"           Create full backup archive
echo     verify "name"           Check project integrity
echo     status "name"           Show changed files since last version
echo     tag "version" "tag"     Assign a tag to a version
echo     find "tag"              Find versions by tag
echo.
echo   --- General ---
echo     help                    Show this help message
echo.
echo   Examples:
echo     Wit init
echo     Wit vr list "MyProject"
echo     Wit vr diff "v1" "v2"
echo     Wit rl latest "MyProject"
echo     Wit tag "v2.0" "stable"
echo.
exit /b 0


rem ============================================================
rem  SECTION: PROJECT MANAGEMENT HELPERS
rem ============================================================

:RegisterProject
set "reg_name=%~1"
set "reg_path=%~2"
set "reg_file=%WIT_CENTRAL%\projects.txt"

if not exist "%WIT_CENTRAL%" mkdir "%WIT_CENTRAL%"
if not exist "%reg_file%" type nul > "%reg_file%"

echo %reg_name%^|%reg_path%^|%DATE% %TIME%>> "%reg_file%"
goto :EOF

:UnregisterProject
set "unreg_name=%~1"
set "reg_file=%WIT_CENTRAL%\projects.txt"
set "tempfile=%TEMP%\wit_unreg_%RANDOM%.txt"

if not exist "%reg_file%" goto :EOF
findstr /v /b /c:"%unreg_name%|" "%reg_file%" > "%tempfile%"
move /y "%tempfile%" "%reg_file%" >nul 2>&1
goto :EOF

:FindProject
set "fp_name=%~1"
set "reg_file=%WIT_CENTRAL%\projects.txt"

if not exist "%reg_file%" exit /b 1

set "fp_result="
for /f "usebackq tokens=1,2 delims=|" %%a in ("%reg_file%") do (
    if /i "%%a"=="%fp_name%" set "fp_result=%%b"
)

if "%fp_result%"=="" exit /b 1
set "%2=%fp_result%"
exit /b 0

:CountVersions
set "cv_path=%~1"
set "cv_count=0"
if exist "%cv_path%\.Wit\versions\metadata.txt" (
    for /f %%a in ('type "%cv_path%\.Wit\versions\metadata.txt" 2^>nul ^| find /c /v ""') do set "cv_count=%%a"
)
set "%2=%cv_count%"
goto :EOF

:CountReleases
set "cr_path=%~1"
set "cr_count=0"
if exist "%cr_path%\.Wit\release\metadata.txt" (
    for /f %%a in ('type "%cr_path%\.Wit\release\metadata.txt" 2^>nul ^| find /c /v ""') do set "cr_count=%%a"
)
set "%2=%cr_count%"
goto :EOF

:EnsurePaths
set "ep_base=%~1"
if not exist "%ep_base%\.Wit" mkdir "%ep_base%\.Wit" 2>nul
if not exist "%ep_base%\.Wit\versions" mkdir "%ep_base%\.Wit\versions" 2>nul
if not exist "%ep_base%\.Wit\release" mkdir "%ep_base%\.Wit\release" 2>nul
exit /b 0


rem ============================================================
rem  SECTION: ARCHIVE OPERATIONS
rem ============================================================

:CreateVersion
set "cv_dir=%~2"
set "cv_name=%~3"
set "cv_verdir=%cv_dir%\.Wit\versions"
set "cv_file=%cv_verdir%\%cv_name%.tar.gz"

call :CreateProjectArchive "%cv_dir%" "%cv_file%"

set "meta_file=%cv_verdir%\metadata.txt"
echo %cv_name%^|%DATE% %TIME%^|^|>> "%meta_file%"
goto :EOF

:CreateVersionAuto
set "cva_proj=%~1"
set "cva_dir=%~2"
set "cva_verdir=%cva_dir%\.Wit\versions"
set "cva_count=0"

if exist "%cva_verdir%\metadata.txt" (
    for /f %%a in ('type "%cva_verdir%\metadata.txt" 2^>nul ^| find /c /v ""') do set "cva_count=%%a"
)

set /a cva_new_count=cva_count+1
for /f "tokens=1-3 delims=/: " %%a in ("%DATE%") do set "cva_d=%%a%%b%%c"
set "cva_name=auto_%cva_d%"

call :CreateVersion "%cva_proj%" "%cva_dir%" "!cva_name!"
goto :EOF

:CreateProjectArchive
set "cpa_src=%~1"
set "cpa_dest=%~2"
set "cpa_temp=%TEMP%\wit_arch_%RANDOM%"

mkdir "%cpa_temp%" 2>nul

robocopy "%cpa_src%" "%cpa_temp%" /E /XD ".Wit" /NFL /NDL /NJH /NJS /nc /ns /np >nul 2>&1

call :CreateTarGz "%cpa_temp%" "%cpa_dest%"

rmdir /s /q "%cpa_temp%" 2>nul
goto :EOF

:CreateTarGz
set "ctg_src=%~1"
set "ctg_dest=%~2"

if exist "%ctg_dest%" del "%ctg_dest%" /f /q 2>nul

tar -czf "%ctg_dest%" -C "%ctg_src%" . 2>nul
if errorlevel 1 (
    powershell -Command "Add-Type -Assembly 'System.IO.Compression.FileSystem'; [System.IO.Compression.ZipFile]::CreateFromDirectory('%ctg_src%', '%ctg_dest%', [System.IO.Compression.CompressionLevel]::Optimal, $false)" 2>nul
)
goto :EOF

:ExtractArchive
set "ext_src=%~1"
set "ext_dest=%~2"

if not exist "%ext_dest%" mkdir "%ext_dest%" 2>nul

tar -xzf "%ext_src%" -C "%ext_dest%" 2>nul
if errorlevel 1 (
    powershell -Command "Add-Type -Assembly 'System.IO.Compression.FileSystem'; [System.IO.Compression.ZipFile]::ExtractToDirectory('%ext_src%', '%ext_dest%')" 2>nul
)
goto :EOF

:ExtractZip
set "ez_src=%~1"
set "ez_dest=%~2"

powershell -Command "Expand-Archive -Path '%ez_src%' -DestinationPath '%ez_dest%' -Force" 2>nul
if errorlevel 1 (
    powershell -Command "Add-Type -Assembly 'System.IO.Compression.FileSystem'; [System.IO.Compression.ZipFile]::ExtractToDirectory('%ez_src%', '%ez_dest%')" 2>nul
)
goto :EOF
