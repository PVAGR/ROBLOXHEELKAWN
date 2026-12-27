@echo off
cd /d "%~dp0"
where py >nul 2>&1
if errorlevel 1 (
  python EXPORT_ADVICE.py
) else (
  py -3 EXPORT_ADVICE.py
)
pause
