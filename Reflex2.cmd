@echo off
setlocal
title VODKA + Reflex 2 Frame Warp
:menu
cls
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0reflex2.ps1" status
echo.
echo   [1] Play WITH Reflex 2
echo   [2] Play WITHOUT Reflex 2   (comparison)
echo   [3] Toggle Reflex 2 on/off
echo   [4] Install / repair the patch
echo   [5] Restore the original VODKA exe
echo   [6] Show the last Frame Warp log lines
echo   [0] Quit
echo.
choice /c 1234560 /n /m "  Choice: "
if errorlevel 7 goto end
if errorlevel 6 goto log
if errorlevel 5 goto restore
if errorlevel 4 goto install
if errorlevel 3 goto toggle
if errorlevel 2 goto off
if errorlevel 1 goto on
:on
color F0
mode con: cols=110 lines=60
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0reflex2.ps1" start-on
color 07
goto end
:off
color F0
mode con: cols=110 lines=60
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0reflex2.ps1" start-off
color 07
goto end
:toggle
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0reflex2.ps1" toggle
echo.
pause
goto menu
:install
color F0
mode con: cols=110 lines=60
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0reflex2.ps1" install
color 07
echo.
pause
goto menu
:restore
echo.
choice /c YN /n /m "  Restore the original vodka.exe? [Y/N] "
if errorlevel 2 goto menu
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0reflex2.ps1" restore
echo.
pause
goto menu
:log
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0reflex2.ps1" log
echo.
pause
goto menu
:end
endlocal