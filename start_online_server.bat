@echo off
rem Starts the Bloomville online server on this PC, and a secure link to it for iPads
rem and other devices away from home. Keep the game server window open while anyone plays.
rem If Godot lives somewhere else, change the line below.
set GODOT=%USERPROFILE%\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe
set TAILSCALE=%ProgramFiles%\Tailscale\tailscale.exe
title Bloomville online server

if not exist "%~dp0build\web\index.html" (
  echo The browser version has not been built yet. Run export_web.bat first.
  pause
  exit /b
)

start "Bloomville game server (keep open)" /min "%GODOT%" --headless --path "%~dp0." -- --relay

echo.
echo  The game server is running in a second, minimized window.
echo  To stop it, close that window.
echo  On this PC the game is at:  http://localhost:24843
schtasks /query /tn "Bloomville Profile Lookup" >nul 2>&1
if not errorlevel 1 (
  schtasks /run /tn "Bloomville Profile Lookup" >nul 2>&1
  echo  Profile lookup on this PC:  http://127.0.0.1:24844/
) else (
  where node >nul 2>&1
  if not errorlevel 1 (
    start "Bloomville profile lookup" /min node "%~dp0scripts\tools\profile_admin.mjs"
    echo  Profile lookup on this PC:  http://127.0.0.1:24844/
  )
)
echo.

rem First choice: Tailscale Funnel, a link that never changes.
if exist "%TAILSCALE%" (
  "%TAILSCALE%" funnel --bg 24843 >nul 2>&1
  echo  The link for iPads and other devices. It stays the same every time:
  echo.
  "%TAILSCALE%" funnel status | findstr /C:"https://" | findstr /C:"Funnel on"
  echo.
  echo  If no link shows above, open Tailscale from the system tray and sign in,
  echo  then run this file again.
  echo  You can close this window. The link stays on until you run:
  echo    tailscale funnel --https=443 off
  pause
  exit /b
)

rem Second choice: a Cloudflare quick tunnel. Its link is new every time.
if not exist "%~dp0server\cloudflared.exe" (
  echo  Tailscale is not installed and server\cloudflared.exe was not found,
  echo  so there is no link for devices away from home.
  pause
  exit /b
)
echo  Making the link for iPads away from home. It appears below in a few seconds.
echo  The link is new every time this is started. Keep this window open too.
echo.
"%~dp0server\cloudflared.exe" tunnel --no-autoupdate --url http://localhost:24843 2>&1 | findstr /C:"trycloudflare.com" /C:"ERR"
pause
