@echo off
setlocal EnableExtensions
set "REPO_ROOT=%~dp0"
set "PYTHONUTF8=1"
set "PYTHONDONTWRITEBYTECODE=1"
title HeelKawn - Update and Start

cd /d "%REPO_ROOT%" || goto failed
if not exist ".git\" (
    echo This folder is not a Git checkout:
    echo %REPO_ROOT%
    echo Clone the private repository into this folder first.
    pause
    exit /b 1
)

for /f "delims=" %%P in ('powershell.exe -NoProfile -Command "Get-CimInstance Win32_Process ^| Where-Object { $_.Name -eq 'python.exe' -and $_.CommandLine -like '*launch_unified.py*' } ^| Select-Object -ExpandProperty ProcessId"') do (
    echo An existing HeelKawn launcher is already running with PID %%P.
    echo Stop Play safely and close that launcher before updating this checkout.
    pause
    exit /b 7
)

for /f "delims=" %%S in ('git status --porcelain') do (
    echo.
    echo Local changes or untracked files were found.
    echo Nothing was overwritten. Commit or move those files, then run this again.
    echo.
    git status --short
    pause
    exit /b 2
)

echo Updating the permanent HeelKawn checkout from private GitHub...
git pull --ff-only origin main
if errorlevel 1 (
    echo.
    echo Update stopped. No local files were overwritten.
    echo If Git requested credentials, sign in with your GitHub account and retry.
    pause
    exit /b 3
)

cd /d "%REPO_ROOT%Game" || goto failed
where py >nul 2>&1
if not errorlevel 1 (
    py -3 -B launch_unified.py --check
    if errorlevel 1 goto integrity_failed
    call "%REPO_ROOT%START_HEELKAWN.bat" %*
    exit /b %ERRORLEVEL%
)

where python >nul 2>&1
if errorlevel 1 goto no_python
python -B launch_unified.py --check
if errorlevel 1 goto integrity_failed
call "%REPO_ROOT%START_HEELKAWN.bat" %*
exit /b %ERRORLEVEL%

:integrity_failed
echo.
echo The pulled release failed its integrity check. HeelKawn was not started.
pause
exit /b 4

:no_python
echo Python 3.10 or newer was not found. HeelKawn was not started.
pause
exit /b 5

:failed
echo Could not access the permanent HeelKawn checkout.
pause
exit /b 6
