@echo off
rem Double-click to start the long unattended session. If Linux goes down, this window starts it again (at most 6 times).
rem Leaving the session yourself (/exit) also ends this window's loop.
title Gameboy night shift
set tries=0
:again
wsl.exe -d Ubuntu --cd /mnt/f/Projects/gameboy -- bash -lic "tools/night.sh %1"
if %errorlevel%==0 goto done
set /a tries+=1
if %tries% geq 6 goto done
echo The session stopped (try %tries% of 6). Starting it again in 90 seconds. Close this window to stop.
timeout /t 90 /nobreak >nul
goto again
:done
echo The session has ended.
pause
