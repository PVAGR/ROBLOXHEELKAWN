@echo off
cd /d "%~dp0"
echo Read-only snapshot. No game, model or driver changes.
where py >nul 2>&1
if errorlevel 1 (python CHECK_RECOVERY_READY.py) else (py -3 CHECK_RECOVERY_READY.py)
pause
