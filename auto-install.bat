@echo off
setlocal enabledelayedexpansion
title Football Manager 2024 - All-in-One Toolkit

:: --- Relative database folder inside FM24 installation ---
set "REL=data\database\db\2430"
set "FM_PATH="
set "DOCS="

:: --- Name of fix files ---
set "SRC1=%~dp0FM24 Fix by FMScout.lnc"
set "SRC2=%~dp0FM24 Club Names by FMScout.lnc"

:: --- lnc files to delete from lnc\all ---
set FILES[1]=fake.lnc
set FILES[2]=acc Inter unlic 24.lnc
set FILES[3]=acmilan unlic 24.lnc
set FILES[4]=inter unlic 24.lnc
set FILES[5]=japanese names.lnc
set FILES[6]=lic_dan_swe_fra.lnc
set FILES[7]=licensing club name_fm24.lnc
set FILES[8]=roma.lnc
set FILES[9]=nleague.lnc
set FILES[10]=FM27 Fix by FMScout.lnc
set FILES[11]=FM27 Club Names by FMScout.lnc
set NFILES=11

:: --- Name of DBC files in dbc\permanent ---
set DBC[1]=1_japan_removed_clubs.dbc
set DBC[2]=brazil_kits.dbc
set DBC[3]=forbidden names.dbc
set DBC[4]=italy.dbc
set DBC[5]=japan_fake.dbc
set DBC[6]=j league non player.dbc
set NDBC=6

:: --- Name of DBC files in dbc\permanent\language ---
set LANG[1]=Licensing2.dbc
set LANG[2]=Licensing2_chn.dbc

:: --- Skin details ---
set "SKIN_FILE=Buildup24 v2.fmf"
set "SKIN_URL=https://drive.usercontent.google.com/download?id=1yq95keqgnejXMPyGzVYZ9bYiWI3bxi6e&export=download"

:menu
cls
echo ===================================================================
echo           Football Manager 2024 - All-in-One Toolkit
echo ===================================================================
echo.
echo   [1] Real Names ^& License Fix  (Competitions, Clubs, Awards, Teams)
echo   [2] Install Skin              (Download ^& Install Buildup24 v2)
echo   [3] Clear Game Cache          (Fix skin/graphic cache glitches)
echo   [4] Backup Saves ^& Tactics    (Create zip backup of games/tactics)
echo   [5] Full Setup (All-in-One)   (License Fix + Skin + Clear Cache)
echo.
echo   -----------------------------------------------------------------
echo   [0] Exit
echo ===================================================================
choice /c 123450 /n /m "Select an option [0-5]: "
if errorlevel 6 goto :opt_exit
if errorlevel 5 goto :opt_full
if errorlevel 4 goto :opt_backup
if errorlevel 3 goto :opt_cache
if errorlevel 2 goto :opt_skin
if errorlevel 1 goto :opt_fix
goto :menu

:opt_fix
cls
echo ===================================================================
echo              Running Real Names ^& License Fix
echo ===================================================================
call :check_fm_running
call :check_sources
if errorlevel 1 ( pause & goto :menu )
call :find_fm_path
if not defined FM_PATH (
    echo [ERROR] FM24 installation not found. Cannot apply fix.
    pause
    goto :menu
)
call :apply_license_fix
echo.
echo Operation complete.
pause
goto :menu

:opt_skin
cls
echo ===================================================================
echo                Installing Skin (Buildup24 v2)
echo ===================================================================
call :install_skin
echo.
pause
goto :menu

:opt_cache
cls
echo ===================================================================
echo                   Clearing Game Cache
echo ===================================================================
call :clear_cache
echo.
pause
goto :menu

:opt_backup
cls
echo ===================================================================
echo                 Backup Saves ^& Tactics
echo ===================================================================
call :do_backup
echo.
pause
goto :menu

:opt_full
cls
echo ===================================================================
echo                 Full Setup (All-in-One)
echo ===================================================================
call :check_fm_running
call :check_sources
if errorlevel 1 ( pause & goto :menu )
call :find_fm_path
if not defined FM_PATH (
    echo [ERROR] FM24 installation not found. Cannot apply fix.
    pause
    goto :menu
)
call :apply_license_fix
call :install_skin
call :clear_cache
echo.
echo ===================================================================
echo                 FULL SETUP COMPLETE^^!
echo.
echo [1] Real Names ^& Licenses: applied to all database folders.
echo     (Start a NEW save to see real Brazilian club names and
echo      real German/Japanese national team players).
echo.
echo [2] Skin Buildup24 v2: installed in your skins folder.
echo     Activate in FM24: Preferences -^> Interface -^> Skin: Buildup24 v2.
echo.
echo [3] Cache: cleared. FM24 will load fresh assets on startup.
echo ===================================================================
pause
goto :menu

:opt_exit
exit /b

:: =====================================================================
:: Subroutines
:: =====================================================================

:check_fm_running
tasklist /fi "imagename eq fm.exe" 2>nul | findstr /i "fm.exe" >nul
if not errorlevel 1 (
    echo.
    echo [WARNING] Football Manager 2024 is currently running^^!
    echo Please save your game and close FM24 before continuing.
    echo.
    pause
)
exit /b 0

:check_sources
if not exist "%SRC1%" goto :nosource
if not exist "%SRC2%" goto :nosource
exit /b 0

:nosource
echo.
echo [ERROR] Fix files not found:
echo   - "%SRC1%"
echo   - "%SRC2%"
echo Both files must be in the same folder as this .bat file.
exit /b 1

:find_docs
if defined DOCS exit /b 0
for /f "tokens=2,*" %%a in ('reg query "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders" /v Personal 2^>nul ^| find "Personal"') do set "DOCS=%%b"
if defined DOCS (
    call set "DOCS=!DOCS!"
)
if not defined DOCS set "DOCS=%USERPROFILE%\Documents"
if not exist "%DOCS%" if exist "%OneDrive%\Documents" set "DOCS=%OneDrive%\Documents"
if not exist "%DOCS%" set "DOCS=%USERPROFILE%\Documents"
exit /b 0

:find_fm_path
if defined FM_PATH exit /b 0
echo Checking for Football Manager 2024 database folders...

:: 1. Steam registry & libraryfolders.vdf
set "STEAM="
for /f "tokens=2,*" %%a in ('reg query "HKCU\Software\Valve\Steam" /v SteamPath 2^>nul ^| find "SteamPath"') do set "STEAM=%%b"
if not defined STEAM for /f "tokens=2,*" %%a in ('reg query "HKLM\SOFTWARE\WOW6432Node\Valve\Steam" /v InstallPath 2^>nul ^| find "InstallPath"') do set "STEAM=%%b"
if defined STEAM (
    set "STEAM=!STEAM:/=\!"
    call :checksteam "!STEAM!"
    if exist "!STEAM!\steamapps\libraryfolders.vdf" (
        for /f "usebackq tokens=1,*" %%a in (`findstr /i "path" "!STEAM!\steamapps\libraryfolders.vdf"`) do (
            if /i "%%~a"=="path" (
                set "LIB=%%~b"
                set "LIB=!LIB:\\=\!"
                call :checksteam "!LIB!"
            )
        )
    )
)
if defined FM_PATH ( echo Found Steam installation. & exit /b 0 )

:: 2. Epic Games manifests
set "EPIC_MAN=%ProgramData%\Epic\EpicGamesLauncher\Data\Manifests"
if exist "%EPIC_MAN%" (
    for %%f in ("%EPIC_MAN%\*.item") do (
        for /f "usebackq delims=" %%l in (`findstr /i "InstallLocation" "%%~f"`) do (
            set "LOC=%%l"
            set "LOC=!LOC:*InstallLocation=!"
            set "LOC=!LOC:~4,-2!"
            set "LOC=!LOC:\\=\!"
            call :checkdir "!LOC!"
        )
    )
)
if defined FM_PATH ( echo Found Epic Games installation. & exit /b 0 )

:: 3. Usual folders on every drive
for %%d in (C D E F G H I J K L M N O P Q R S T U V W X Y Z) do (
    if not defined FM_PATH if exist "%%d:\" (
        call :checksteam "%%d:\Program Files (x86)\Steam"
        call :checksteam "%%d:\Program Files\Steam"
        call :checksteam "%%d:\Steam"
        call :checksteam "%%d:\SteamLibrary"
        call :checksteam "%%d:\Games\Steam"
        call :checksteam "%%d:\Games\SteamLibrary"
        call :checkdir "%%d:\Program Files\Epic Games\FootballManager2024"
        call :checkdir "%%d:\Program Files\Epic Games\Football Manager 2024"
        call :checkdir "%%d:\Epic Games\FootballManager2024"
        call :checkdir "%%d:\Epic Games\Football Manager 2024"
        call :checkdir "%%d:\Games\Epic Games\FootballManager2024"
        call :checkdir "%%d:\Games\Epic Games\Football Manager 2024"
        call :checkdir "%%d:\XboxGames\Football Manager 2024\Content"
        call :checkdir "%%d:\XboxGames\Football Manager 2024 Console\Content"
    )
)
if defined FM_PATH ( echo Found installation. & exit /b 0 )

:: 4. Prompt user
echo Could not find Football Manager 2024 automatically.
echo Paste the folder where Football Manager 2024 is installed and press Enter
echo (for example D:\SteamLibrary\steamapps\common\Football Manager 2024):
set "USERDIR="
set /p "USERDIR="
if defined USERDIR (
    set "USERDIR=!USERDIR:"=!"
    if "!USERDIR:~-1!"=="\" set "USERDIR=!USERDIR:~0,-1!"
    call :checkdir "!USERDIR!"
    if not defined FM_PATH if exist "!USERDIR!\dbc" if exist "!USERDIR!\lnc" set "FM_PATH=!USERDIR!"
    if not defined FM_PATH if exist "!USERDIR!\2430\dbc" set "FM_PATH=!USERDIR!\2430"
    if not defined FM_PATH if exist "!USERDIR!\2400\dbc" set "FM_PATH=!USERDIR!\2400"
)
exit /b 0

:checksteam
call :checkdir "%~1\steamapps\common\Football Manager 2024"
exit /b

:checkdir
if defined FM_PATH exit /b
if exist "%~1\data\database\db\2430\dbc" set "FM_PATH=%~1\data\database\db\2430"
if not defined FM_PATH if exist "%~1\data\database\db\2400\dbc" set "FM_PATH=%~1\data\database\db\2400"
if not defined FM_PATH if exist "%~1\data\database\db\dbc" set "FM_PATH=%~1\data\database\db"
if not defined FM_PATH if exist "%~1\%REL%\dbc" set "FM_PATH=%~1\%REL%"
exit /b

:apply_license_fix
echo Using FM24 path: "%FM_PATH%"
set "ERRORS=0"
if exist "%FM_PATH%\lnc" (
    for %%v in ("%FM_PATH%\..") do set "DB_ROOT=%%~fv"
) else (
    set "DB_ROOT=%FM_PATH%"
)
for /d %%v in ("%DB_ROOT%\*") do if exist "%%~v\lnc" call :fixdb "%%~v"
echo.
if "%ERRORS%"=="0" (
    echo =========================================================
    echo License Fix applied successfully^^!
    echo NOTE: Start a NEW save to see real Brazilian club names
    echo and real German/Japanese national team players.
    echo =========================================================
) else (
    echo =========================================================
    echo %ERRORS% file^(s^) could not be changed.
    echo Right-click auto-install.bat and choose "Run as administrator".
    echo =========================================================
)
exit /b 0

:fixdb
set "DB=%~1"
echo.
echo ===== Database %~nx1 =====
for /L %%i in (1,1,%NFILES%) do call :remove "%DB%\lnc\all\!FILES[%%i]!"
if not exist "%DB%\lnc\all" mkdir "%DB%\lnc\all"
call :copyfix "%SRC1%" "%DB%\lnc\all"
call :copyfix "%SRC2%" "%DB%\lnc\all"
call :remove "%DB%\edt\permanent\fake.edt"
call :remove "%DB%\dbc\germany.dbc"
call :remove "%DB%\dbc\permanent\germany.dbc"
for /L %%i in (1,1,%NDBC%) do call :remove "%DB%\dbc\permanent\!DBC[%%i]!"
for /L %%i in (1,1,2) do (
    call :remove "%DB%\dbc\permanent\language\!LANG[%%i]!"
    call :remove "%DB%\dbc\permanent\!LANG[%%i]!"
)
exit /b

:remove
if not exist "%~1" exit /b
set "NAME=%~nx1"
del "%~1" >nul 2>nul
if exist "%~1" (
    echo Could not delete: !NAME!
    set /a ERRORS+=1
) else (
    echo Deleted: !NAME!
)
exit /b

:copyfix
set "NAME=%~nx1"
copy /y "%~1" "%~2" >nul 2>nul
if errorlevel 1 (
    echo Could not copy: !NAME!
    set /a ERRORS+=1
) else (
    echo Copied: !NAME!
)
exit /b

:install_skin
call :find_docs
set "SKINS_DIR=%DOCS%\Sports Interactive\Football Manager 2024\skins"
if not exist "%SKINS_DIR%" mkdir "%SKINS_DIR%" 2>nul

if exist "%~dp0%SKIN_FILE%" (
    echo Found local "%SKIN_FILE%", copying to skins folder...
    copy /y "%~dp0%SKIN_FILE%" "%SKINS_DIR%\" >nul 2>nul
    if not errorlevel 1 (
        echo Skin installed to: "%SKINS_DIR%\%SKIN_FILE%"
    ) else (
        echo Could not copy skin to "%SKINS_DIR%".
    )
    exit /b 0
)

if exist "%SKINS_DIR%\%SKIN_FILE%" (
    for %%F in ("%SKINS_DIR%\%SKIN_FILE%") do set "SKIN_SIZE=%%~zF"
    if !SKIN_SIZE! gtr 1000000 (
        echo Skin "%SKIN_FILE%" is already installed in:
        echo "%SKINS_DIR%"
        exit /b 0
    )
)

echo Downloading skin "%SKIN_FILE%"...
where curl.exe >nul 2>nul
if not errorlevel 1 (
    curl.exe -L --progress-bar -o "%SKINS_DIR%\%SKIN_FILE%" "%SKIN_URL%"
) else (
    powershell -NoProfile -Command "[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; (New-Object System.Net.WebClient).DownloadFile('%SKIN_URL%', '%SKINS_DIR%\%SKIN_FILE%')"
)

if exist "%SKINS_DIR%\%SKIN_FILE%" (
    for %%F in ("%SKINS_DIR%\%SKIN_FILE%") do set "SKIN_SIZE=%%~zF"
    if !SKIN_SIZE! gtr 1000000 (
        echo Skin successfully downloaded and installed to:
        echo "%SKINS_DIR%\%SKIN_FILE%"
        exit /b 0
    ) else (
        del "%SKINS_DIR%\%SKIN_FILE%" >nul 2>nul
    )
)

echo [WARNING] Could not download skin automatically.
echo You can download it manually from:
echo https://drive.google.com/file/d/1yq95keqgnejXMPyGzVYZ9bYiWI3bxi6e/view?usp=sharing
echo and place it into: "%SKINS_DIR%"
exit /b 0

:clear_cache
call :check_fm_running
set "CACHE_DIR=%LOCALAPPDATA%\Sports Interactive\Football Manager 2024\Caches"
if not exist "%CACHE_DIR%" (
    echo Cache directory not found: "%CACHE_DIR%"
    echo Nothing to clear.
    exit /b 0
)

echo Clearing cache folder: "%CACHE_DIR%"...
del /q /f "%CACHE_DIR%\*.*" >nul 2>nul
for /d %%p in ("%CACHE_DIR%\*") do rmdir /s /q "%%p" >nul 2>nul
echo Game cache cleared successfully^^!
echo FM24 will reload all skins and graphic assets freshly upon next launch.
exit /b 0

:do_backup
call :find_docs
set "FM_DOCS=%DOCS%\Sports Interactive\Football Manager 2024"
if not exist "%FM_DOCS%" (
    echo FM24 user directory not found at: "%FM_DOCS%"
    exit /b 0
)

set "BACKUP_DIR=%FM_DOCS%\Backups"
if not exist "%BACKUP_DIR%" mkdir "%BACKUP_DIR%" 2>nul

echo Creating backup of saves, tactics, shortlists, and editor data...
powershell -NoProfile -Command ^
    "$docs = '%FM_DOCS%';" ^
    "$dst = '%BACKUP_DIR%';" ^
    "$ts = Get-Date -Format 'yyyyMMdd_HHmmss';" ^
    "$zip = Join-Path $dst \"FM24_Backup_$ts.zip\";" ^
    "$folders = @('games', 'tactics', 'shortlists', 'views', 'editor data');" ^
    "$items = $folders | ForEach-Object { Join-Path $docs $_ } | Where-Object { Test-Path $_ };" ^
    "if ($items.Count -gt 0) {" ^
    "    Write-Host 'Compressing files into archive...';" ^
    "    Compress-Archive -Path $items -DestinationPath $zip -CompressionLevel Optimal;" ^
    "    $size = (Get-Item $zip).Length / 1MB;" ^
    "    Write-Host \"Backup created: $zip ($('{0:N2}' -f $size) MB)\" -ForegroundColor Green;" ^
    "} else {" ^
    "    Write-Host 'No items found to backup.' -ForegroundColor Yellow;" ^
    "}"
exit /b 0
