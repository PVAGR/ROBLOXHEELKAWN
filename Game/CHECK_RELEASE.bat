@echo off
setlocal
call "%~dp0..\START_HEELKAWN.bat" --check
if not errorlevel 1 pause
