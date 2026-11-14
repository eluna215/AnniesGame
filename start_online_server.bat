@echo off
rem Starts the Bloomville online play server on this PC (UDP port 24843).
rem Keep this window open while friends are playing. Close it to stop the server.
rem If Godot lives somewhere else, change the line below.
set GODOT=%USERPROFILE%\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe
title Bloomville online server
"%GODOT%" --headless --path "%~dp0." -- --relay
pause
