@echo off
cd /d "%~dp0"
where py >nul 2>&1
if errorlevel 1 (python AUDIT_RESIDENT_LEDGER_250.py) else (py -3 AUDIT_RESIDENT_LEDGER_250.py)
pause
