@echo off
chcp 65001 >nul
title One-Click Kit for Cloudflare - Start
REM  Opens the dashboard window. If that is not possible,
REM  the keyboard menu (lib\start.ps1) opens instead.
REM  ASCII only on purpose - keeps cmd safe.
set "NoDefaultCurrentDirectoryInExePath=1"
set "HERE=%~dp0"
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%HERE%lib\open_dashboard.ps1"
if not errorlevel 1 exit /b 0
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%HERE%lib\start.ps1"
