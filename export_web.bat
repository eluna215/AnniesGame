@echo off
rem Builds the browser version of the game into build\web.
rem Run this again after changing the game to build the next web version.
rem Needs Node.js and Godot's export templates (Editor > Manage Export Templates).
where node >nul 2>&1
if errorlevel 1 (
  echo Install Node.js to build the offline web app.
  exit /b 1
)
set GODOT=%USERPROFILE%\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe
if not exist "%~dp0build\web" mkdir "%~dp0build\web"
"%GODOT%" --headless --path "%~dp0." --export-release "Web" "%~dp0build\web\index.html"
if errorlevel 1 exit /b 1
copy /Y "%~dp0fonts\NotoColorEmoji.ttf" "%~dp0build\web\NotoColorEmoji.ttf" >nul
if errorlevel 1 exit /b 1
copy /Y "%~dp0fonts\OFL.txt" "%~dp0build\web\OFL.txt" >nul
if errorlevel 1 exit /b 1
node "%~dp0scripts\tools\prepare_web.mjs" "%~dp0build\web"
if errorlevel 1 exit /b 1
echo.
echo Done. The browser version is in build\web.
pause
