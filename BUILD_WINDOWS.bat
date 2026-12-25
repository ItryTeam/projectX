@echo off
rem Usage: BUILD_WINDOWS.bat "C:\Godot\Godot_v4.x-stable_win64_console.exe"
rem Export templates must be installed: Editor - Manage Export Templates.
if "%~1"=="" (
  echo Drag the Godot executable onto this file, or pass its path as an argument.
  pause
  exit /b 1
)
cd /d "%~dp0"
if not exist build mkdir build
"%~1" --headless --path . --import
"%~1" --headless --path . --export-release "Windows Desktop" build/projectX.exe
if exist build\projectX.exe (echo Build ready: build\projectX.exe) else (echo Build failed, see messages above.)
pause
