@echo off
cd /d "%~dp0"
echo Read-only crash evidence collection. No game or AI will start.
where py >nul 2>&1
if errorlevel 1 (
  python COLLECT_CRASH_EVIDENCE.py
) else (
  py -3 COLLECT_CRASH_EVIDENCE.py
)
pause
