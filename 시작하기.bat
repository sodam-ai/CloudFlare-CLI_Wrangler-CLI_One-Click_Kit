@echo off
chcp 65001 >nul
title One-Click Kit for Cloudflare - Start
REM  Opens the dashboard window. If that is not possible,
REM  the keyboard menu (lib\start.ps1) opens instead.
REM  ASCII only on purpose - keeps cmd safe.
set "NoDefaultCurrentDirectoryInExePath=1"
set "HERE=%~dp0"
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%HERE%lib\start.ps1" goto :NOFILES
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%HERE%lib\open_dashboard.ps1"
REM  A negative exit code means PowerShell could not run the file, so compare with 0.
if %ERRORLEVEL% EQU 0 exit /b 0
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%HERE%lib\start.ps1"
exit /b %ERRORLEVEL%

:NOFILES
echo.
echo  Some files are missing. Please EXTRACT the ZIP first:
echo  right-click the ZIP file, choose "Extract All", then run this again.
echo.
"%PS%" -NoProfile -Command "Write-Host ([regex]::Unescape('\uBA3C\uC800 ZIP \uD30C\uC77C\uC758 \uC555\uCD95\uC744 \uD480\uC5B4 \uC8FC\uC138\uC694. (ZIP \uC744 \uB9C8\uC6B0\uC2A4 \uC624\uB978\uCABD \uD074\uB9AD - \uBAA8\uB450 \uC555\uCD95 \uD480\uAE30) \uADF8\uB2E4\uC74C \uD480\uB9B0 \uD3F4\uB354\uC5D0\uC11C \uB2E4\uC2DC \uB354\uBE14\uD074\uB9AD\uD558\uC138\uC694.'))"
echo.
pause
exit /b 1
