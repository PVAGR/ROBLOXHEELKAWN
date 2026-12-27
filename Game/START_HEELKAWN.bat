@echo off
setlocal
title HeelKawn - Start
set "PYTHONUTF8=1"
set "PYTHONDONTWRITEBYTECODE=1"
if exist "%~dp0Game\launch_unified.py" (
    cd /d "%~dp0Game"
) else if exist "%~dp0launch_unified.py" (
    cd /d "%~dp0"
) else (
    echo HeelKawn files are missing. Extract the ENTIRE ZIP to a new folder.
    echo Do not run this file directly from inside the ZIP.
    pause
    exit /b 1
)
if not exist "MANIFEST_UNIFIED.json" goto incomplete
if not exist "HeelKawn_315_BeyondTheVeil.rbxlx" goto incomplete
where py >nul 2>&1
if not errorlevel 1 (
    py -3 -B -c "import sys; assert sys.version_info >= (3,10)" >nul 2>&1
    if not errorlevel 1 goto usepy
)
where python >nul 2>&1
if errorlevel 1 goto nopython
python -B -c "import sys; assert sys.version_info >= (3,10)" >nul 2>&1
if errorlevel 1 goto nopython
python -B -u launch_unified.py %*
goto finished
:usepy
py -3 -B -u launch_unified.py %*
:finished
set "HK_EXIT=%ERRORLEVEL%"
if not "%HK_EXIT%"=="0" (
    echo.
    echo HeelKawn could not start. Read the error above.
    pause
)
exit /b %HK_EXIT%
:incomplete
echo Extraction is incomplete. Extract the ENTIRE ZIP into a new folder.
pause
exit /b 1
:nopython
echo The existing Python 3.10 or newer installation could not be found.
echo No software or model will be downloaded automatically.
pause
exit /b 1
