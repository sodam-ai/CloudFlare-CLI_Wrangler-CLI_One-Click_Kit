@echo off
chcp 65001 >nul
title Cloudflare Wrangler - Korean Start
REM ==================================================
REM   Korean-friendly entry point.
REM   This only launches the PowerShell menu below.
REM   (No Korean text here on purpose - keeps cmd safe.)
REM ==================================================
set "HERE=%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%HERE%lib\start.ps1"
