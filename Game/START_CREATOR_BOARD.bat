@echo off
cd /d "%~dp0"
where py >nul 2>&1
if errorlevel 1 (
  python launch_heelkawn.py --bridge-only
) else (
  py -3 launch_heelkawn.py --bridge-only
)
pause
