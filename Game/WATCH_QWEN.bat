@echo off
if "%~1"=="" (echo Usage: WATCH_QWEN.bat WorldName & exit /b 1)
call "%~dp0..\START_HEELKAWN.bat" --verify "%~1"
