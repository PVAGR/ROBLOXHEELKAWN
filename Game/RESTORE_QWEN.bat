@echo off
setlocal
call "%~dp0..\START_HEELKAWN.bat" --restore-qwen
if not errorlevel 1 pause
