@echo off
chcp 65001 >nul
set "GODOT=%GODOT_BIN%"
if not defined GODOT if exist "%~dp0.godot-path" set /p GODOT=<"%~dp0.godot-path"
if not defined GODOT (
  echo [ERROR] Set GODOT_BIN or write dev\.godot-path
  pause
  exit /b 1
)
start "" "%GODOT%" --path "%~dp0.." --editor
