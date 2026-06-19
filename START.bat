@echo off
chcp 65001 >nul
title Cloudflare Wrangler - Start
REM ==================================================
REM   English-named entry point. Same as the Korean
REM   launcher. Just opens the menu below.
REM   ASCII only on purpose - keeps cmd safe.
REM ==================================================
set "HERE=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%HERE%lib\start.ps1"
