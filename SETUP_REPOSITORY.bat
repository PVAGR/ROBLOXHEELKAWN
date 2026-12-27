@echo off
setlocal
cd /d "%~dp0"
where git >nul 2>&1 || (echo Git for Windows is required. & goto failed)
if not exist "Game\MANIFEST_UNIFIED.json" goto failed
call START_HEELKAWN.bat --check
if errorlevel 1 goto failed
cd /d "%~dp0"
if exist ".git" goto existing
rem Refuse to create a nested repo inside another worktree.
git rev-parse --is-inside-work-tree >nul 2>&1
if not errorlevel 1 (echo This folder is inside another Git repository. Move it outside that repository first. & goto failed)
git init -b main || goto failed
:existing
if not exist ".git" goto failed
git config --local core.autocrlf false || goto failed
git remote get-url origin >nul 2>&1
if errorlevel 1 (
    git remote add origin https://github.com/PVAGR/ROBLOXHEELKAWN.git || goto failed
)
for /f "delims=" %%R in ('git remote get-url origin') do set "ORIGIN=%%R"
if /i not "%ORIGIN%"=="https://github.com/PVAGR/ROBLOXHEELKAWN.git" (
    echo Existing origin differs. No remote changed: %ORIGIN%
    goto failed
)
git rev-parse --verify HEAD >nul 2>&1
if not errorlevel 1 goto done
git symbolic-ref --short HEAD | findstr /x /c:"main" >nul
if errorlevel 1 (echo Initial branch is not main. No files committed. & goto failed)
git var GIT_AUTHOR_IDENT >nul 2>&1
if errorlevel 1 goto identity
git var GIT_COMMITTER_IDENT >nul 2>&1
if errorlevel 1 goto identity
git add --all || goto failed
git commit -m "Consolidated HeelKawn HK364 baseline" || goto failed
:done
echo.
git status --short
echo Local repository ready. No upload was performed.
echo IMPORTANT: make the GitHub repository PRIVATE before pushing.
echo After reviewing the files, you may run: git push -u origin main
pause
exit /b 0
:identity
echo Git author identity is not configured. Set your name and email in GitHub Desktop or Git, then rerun this file.
:failed
echo Setup stopped. No world saves were changed and no files were uploaded.
pause
exit /b 1
