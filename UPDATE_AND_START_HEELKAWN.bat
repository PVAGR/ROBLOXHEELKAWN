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

where git >nul 2>&1
if errorlevel 1 (
    echo Git was not found. Install Git for Windows before updating.
    pause
    exit /b 8
)

powershell.exe -NoProfile -Command "try { $ps=Get-CimInstance Win32_Process -ErrorAction Stop; foreach ($p in $ps) { if ($p.Name -eq 'RobloxStudioBeta.exe' -or (($p.Name -eq 'python.exe' -or $p.Name -eq 'py.exe') -and $p.CommandLine -match 'launch_unified\.py|launch_heelkawn\.py')) { exit 7 } }; exit 0 } catch { exit 9 }"
if errorlevel 9 goto process_check_failed
if errorlevel 7 goto running

echo Checking the permanent HeelKawn checkout against private GitHub...
git fetch origin main
if errorlevel 1 (
    echo.
    echo GitHub could not be fetched. No local files were overwritten.
    echo Checking the installed build for offline play.
    goto release_check
)

rem If this checkout already contains origin/main, preserve local work and play it.
git merge-base --is-ancestor origin/main HEAD
if not errorlevel 1 (
    echo Local checkout is current or ahead of origin/main. Local work will be preserved.
    goto release_check
)

rem Only fast-forward when GitHub is strictly ahead. Never auto-merge divergent histories.
git merge-base --is-ancestor HEAD origin/main
if errorlevel 1 (
    echo.
    echo Local and GitHub histories have diverged. Nothing was overwritten.
    echo Reconcile the histories explicitly before updating this checkout.
    git status --short
    pause
    exit /b 2
)

set "HK_LOCAL_DIRTY=0"
for /f "delims=" %%S in ('git status --porcelain') do set "HK_LOCAL_DIRTY=1"
set "HK_STASH_REF="
if "%HK_LOCAL_DIRTY%"=="1" (
    echo GitHub is newer. Temporarily preserving local tracked and untracked work in Git stash...
    git stash push --include-untracked -m "HeelKawn updater temporary preservation"
    if errorlevel 1 goto stash_failed
    for /f "delims=" %%S in ('git rev-parse --verify refs/stash 2^>nul') do set "HK_STASH_REF=%%S"
    if not defined HK_STASH_REF goto stash_failed
)

echo Fast-forwarding the permanent checkout from origin/main...
git merge --ff-only origin/main
if errorlevel 1 (
    echo.
    echo GitHub could not be fast-forwarded. Local work remains in the stash if it was stashed.
    pause
    exit /b 3
)

if defined HK_STASH_REF (
    echo Restoring preserved local work...
    git stash apply --index "%HK_STASH_REF%"
    if errorlevel 1 goto stash_conflict
    set "HK_CUR_STASH="
    for /f "delims=" %%S in ('git rev-parse --verify refs/stash 2^>nul') do set "HK_CUR_STASH=%%S"
    if /i not "%HK_CUR_STASH%"=="%HK_STASH_REF%" goto stash_drop_failed
    git stash drop "stash@{0}"
    if errorlevel 1 goto stash_drop_failed
)

echo HeelKawn checkout update complete. Local work was preserved.

goto release_check

:stash_failed
echo.
echo Could not preserve local work in Git stash. Nothing was updated.
git status --short
pause
exit /b 8

:stash_conflict
echo.
echo The GitHub update applied, but restoring local work has conflicts.
echo The preservation stash was retained. Resolve the conflicts before launching.
git status --short
pause
exit /b 8

:stash_drop_failed
echo.
echo Warning: local work was restored, but Git could not remove the temporary stash.
echo The checkout is usable; continuing to release verification and launch...
goto release_check

:release_check

cd /d "%REPO_ROOT%Game" || goto failed
where py >nul 2>&1
if not errorlevel 1 (
    py -3 -B launch_unified.py --check
    if errorlevel 1 goto integrity_failed
    goto launch
)

where python >nul 2>&1
if errorlevel 1 goto no_python
python -B launch_unified.py --check
if errorlevel 1 goto integrity_failed
:launch
call "%REPO_ROOT%START_HEELKAWN.bat" %*
exit /b %ERRORLEVEL%

:running
echo An existing HeelKawn Studio or launcher process is already running.
echo Stop Play safely and close that launcher before updating this checkout.
pause
exit /b 7

:process_check_failed
echo Could not safely inspect running HeelKawn processes. Nothing was updated.
pause
exit /b 9

:integrity_failed
echo.
echo Installed files differ from the verified release. No files were discarded.
git status --short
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
