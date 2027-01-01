@echo off
chcp 949 >nul
setlocal EnableDelayedExpansion
set "NoDefaultCurrentDirectoryInExePath=1"
title One-Click Kit for Cloudflare - Remove

REM ==================================================
REM   Cloudflare Wrangler - Safe Full Remove
REM   English + Korean. CP949 + CRLF + chcp 949.
REM ==================================================

REM  이 파일은 "고급" 폴더에 있습니다. lib 과 my-workers 는 한 칸 위(키트 폴더)에 있습니다.
for %%I in ("%~dp0..") do set "SCRIPT_DIR=%%~fI"
cd /d "%SCRIPT_DIR%"

cls
echo.
echo ==================================================
echo    WRANGLER TOOLKIT - REMOVE (UNINSTALL)
echo    Wrangler 도구 제거하기
echo ==================================================
echo.
echo This removes the Wrangler tool from this computer.
echo 이 컴퓨터에서 Wrangler 도구를 지웁니다.
echo.
echo It will NOT remove  /  다음은 지우지 않습니다:
echo    - Node.js (you may need it elsewhere)  /  Node.js (다른 곳에서도 씀)
echo    - Your projects in "my-workers"  /  "my-workers" 안의 내 프로젝트
echo.
set "SURE="
set /p "SURE=Type YES (big letters) to remove  /  제거하려면 YES 대문자 입력: "
if /I not "!SURE!"=="YES" goto :CANCELLED

for /f "delims=" %%i in ('npm config get prefix 2^>nul') do set "NPM_PREFIX=%%i"
if defined NPM_PREFIX set "PATH=!NPM_PREFIX!;%PATH%"

echo.
echo Removing Wrangler... please wait.  /  Wrangler 제거 중... 잠시만요.
call npm uninstall -g wrangler
if errorlevel 1 goto :REMOVE_FAIL
echo.
echo The Wrangler program has been removed.  /  Wrangler 프로그램을 지웠습니다.
echo.

set "DELDATA="
set /p "DELDATA=Also remove saved login data? Type YES  /  로그인 정보도 지울까요? YES 입력: "
if /I not "!DELDATA!"=="YES" goto :SKIP_DATA

if exist "%USERPROFILE%\.wrangler" rd /s /q "%USERPROFILE%\.wrangler"
if exist "%APPDATA%\.wrangler" rd /s /q "%APPDATA%\.wrangler"
if exist "%LOCALAPPDATA%\.wrangler" rd /s /q "%LOCALAPPDATA%\.wrangler"
if exist "%APPDATA%\xdg.config\.wrangler" rd /s /q "%APPDATA%\xdg.config\.wrangler"
echo Saved login data has been removed.  /  저장된 로그인 정보를 지웠습니다.
goto :DONE

:SKIP_DATA
echo Saved login data was kept.  /  로그인 정보는 그대로 두었습니다.
goto :DONE

:DONE
echo.
echo ==================================================
echo    ALL DONE. Wrangler has been removed safely.
echo    제거 완료. 안전하게 지웠습니다.
echo    Node.js and "my-workers" were kept.
echo    Node.js 와 "my-workers" 폴더는 그대로 있습니다.
echo ==================================================
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to close  /  ENTER 누르면 닫힘: "
exit /b 0

:REMOVE_FAIL
echo.
echo [PROBLEM] Wrangler was NOT removed. Check the message above.
echo [문제] Wrangler 를 지우지 못했습니다. 위 안내를 확인하세요. 로그인 정보도 그대로입니다.
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to close  /  ENTER 누르면 닫힘: "
exit /b 3

:CANCELLED
echo.
echo No changes were made. Nothing was removed.
echo 아무것도 바꾸거나 지우지 않았습니다.
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to close  /  ENTER 누르면 닫힘: "
exit /b 0
