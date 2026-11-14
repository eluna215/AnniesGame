@echo off
rem Starts the Bloomville online server on this PC, and a secure link to it for iPads
rem and other devices away from home. Keep this window open while anyone is playing.
rem If Godot lives somewhere else, change the line below.
set GODOT=%USERPROFILE%\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe
title Bloomville online server

if not exist "%~dp0build\web\index.html" (
  echo The browser version has not been built yet. Run export_web.bat first.
  pause
  exit /b
)

start "Bloomville game server (keep open)" /min "%GODOT%" --headless --path "%~dp0." -- --relay

echo.
echo  The game server is running in a second, minimized window.
echo  On this PC or your home Wi-Fi the game is at:  http://localhost:24843
echo.
if not exist "%~dp0server\cloudflared.exe" (
  echo  server\cloudflared.exe was not found, so there is no link for devices away from home.
  pause
  exit /b
)
echo  Making the link for iPads away from home. It appears below in a few seconds.
echo  Open that link in Safari. The link is new every time this is started.
echo  To stop everything: close this window AND the minimized game server window.
echo.
"%~dp0server\cloudflared.exe" tunnel --no-autoupdate --url http://localhost:24843 2>&1 | findstr /C:"trycloudflare.com" /C:"ERR"
pause
