@echo off
chcp 949 >nul
setlocal EnableDelayedExpansion
title Wrangler Toolkit - Install

REM ==================================================
REM   Cloudflare Wrangler - One-Click Install
REM   English + Korean. CP949 + CRLF + chcp 949.
REM   Edit Korean via PowerShell CP949, NOT plain tools.
REM ==================================================

set "SCRIPT_DIR=%~dp0"
set "SCRIPT_DIR=%SCRIPT_DIR:~0,-1%"
cd /d "%SCRIPT_DIR%"

cls
echo.
echo ==================================================
echo    WRANGLER TOOLKIT - INSTALL
echo    This sets up the Cloudflare Wrangler tool.
echo    Cloudflare Wrangler 도구를 설치합니다.
echo ==================================================
echo.
echo This folder  /  이 폴더: %SCRIPT_DIR%
echo.

echo [Step 1 of 4] Looking for Node.js...  (1/4 Node.js 확인)
where node >nul 2>&1
if %ERRORLEVEL% NEQ 0 goto :NO_NODE
for /f "delims=" %%i in ('node -v') do set "NODE_VER=%%i"
echo    Node.js found  /  찾음: !NODE_VER!   [OK]
echo.

echo [Step 2 of 4] Looking for npm...  (2/4 npm 확인)
where npm >nul 2>&1
if %ERRORLEVEL% NEQ 0 goto :NO_NPM
for /f "delims=" %%i in ('npm -v') do set "NPM_VER=%%i"
echo    npm found  /  찾음: v!NPM_VER!   [OK]
echo.

for /f "delims=" %%i in ('npm config get prefix 2^>nul') do set "NPM_PREFIX=%%i"
if defined NPM_PREFIX set "PATH=!NPM_PREFIX!;%PATH%"

echo [Step 3 of 4] Installing Wrangler (this can take a minute)...
echo (3/4 Wrangler 설치 중 - 1분 정도 걸릴 수 있어요)
for /f "delims=" %%i in ('npm view wrangler version 2^>nul') do set "WR_LATEST=%%i"
if defined WR_LATEST echo    Newest available  /  최신 버전: !WR_LATEST!
call npm install -g wrangler@latest
if %ERRORLEVEL% NEQ 0 goto :INSTALL_FAIL
echo    Wrangler installed.  /  설치 완료.   [OK]
echo.

echo [Step 4 of 4] Checking the Wrangler version...  (4/4 버전 확인)
set "WR=wrangler"
where wrangler >nul 2>&1
if %ERRORLEVEL% NEQ 0 set "WR=npx -y wrangler"
call !WR! --version
echo.

if not exist "%SCRIPT_DIR%\my-workers" mkdir "%SCRIPT_DIR%\my-workers"

echo ==================================================
echo    ALL DONE. Wrangler is ready to use.
echo    설치 완료. 이제 바로 쓸 수 있어요.
echo    Your projects live in the "my-workers" folder.
echo    프로젝트는 "my-workers" 폴더에 저장됩니다.
echo ==================================================
echo.
echo Opening the menu now. This window will close by itself.
echo 잠시 후 메뉴가 열리고, 이 창은 저절로 닫힙니다.
start "" powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT_DIR%\lib\start.ps1"
exit /b 0

:NO_NODE
echo.
echo [PROBLEM] Node.js is not on this computer yet.
echo [문제] 이 컴퓨터에 아직 Node.js 가 없습니다.
echo Wrangler needs Node.js to work.  /  Wrangler 는 Node.js 가 있어야 합니다.
echo.
echo Trying to install Node.js for you automatically...
echo Node.js 를 자동으로 설치해 보겠습니다...
where winget >nul 2>&1
if %ERRORLEVEL% NEQ 0 goto :NO_WINGET
winget install -e --id OpenJS.NodeJS.LTS --accept-source-agreements --accept-package-agreements
echo.
echo If it finished, CLOSE this window and run INSTALL.bat again.
echo 설치가 끝났으면, 이 창을 닫고 INSTALL.bat 을 한 번 더 실행하세요.
echo (The window must restart so it can see Node.js.)
echo (창을 새로 열어야 Node.js 를 인식합니다.)
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to close  /  ENTER 누르면 닫힘: "
exit /b 2

:NO_WINGET
echo.
echo Automatic install is not available here.  (자동 설치를 쓸 수 없습니다.)
echo Opening the Node.js download page...  (Node.js 다운로드 페이지를 엽니다...)
start "" "https://nodejs.org/en/download"
echo.
echo Click the big "LTS" button, install, then run INSTALL.bat again.
echo 큰 "LTS" 버튼을 눌러 설치한 뒤, INSTALL.bat 을 다시 실행하세요.
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to close  /  ENTER 누르면 닫힘: "
exit /b 2

:NO_NPM
echo.
echo [PROBLEM] npm was not found.  /  [문제] npm 을 찾지 못했습니다.
echo npm normally comes with Node.js.  /  npm 은 보통 Node.js 와 함께 설치됩니다.
echo Reinstall Node.js from https://nodejs.org/ and try again.
echo https://nodejs.org/ 에서 Node.js 를 다시 설치한 뒤 시도하세요.
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to close  /  ENTER 누르면 닫힘: "
exit /b 2

:INSTALL_FAIL
echo.
echo [PROBLEM] The install did not finish.  /  [문제] 설치를 끝내지 못했습니다.
echo Please check  /  다음을 확인하세요:
echo    1. Internet connected?    (인터넷 연결됐나요?)
echo    2. Run this file again.   (이 파일을 한 번 더 실행)
echo    3. Still failing? Restart the PC and retry.  (안 되면 재시작 후 시도)
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to close  /  ENTER 누르면 닫힘: "
exit /b 3
