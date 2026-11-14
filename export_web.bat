@echo off
rem Builds the browser version of the game into build\web.
rem Run this again after changing the game, so the iPads get the new version.
rem Needs Godot's export templates (Editor > Manage Export Templates).
set GODOT=%USERPROFILE%\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe
if not exist "%~dp0build\web" mkdir "%~dp0build\web"
"%GODOT%" --headless --path "%~dp0." --export-release "Web" "%~dp0build\web\index.html"
echo.
echo Done. The browser version is in build\web.
pause
