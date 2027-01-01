@echo off
chcp 949 >nul
REM  폴더 이름의 ! 가 사라지지 않게, 경로는 지연 확장을 켜기 전에 담고 !SCRIPT_DIR! 로만 꺼냅니다.
setlocal DisableDelayedExpansion
for %%I in ("%~dp0..") do set "SCRIPT_DIR=%%~fI"
setlocal EnableDelayedExpansion
set "NoDefaultCurrentDirectoryInExePath=1"
set "CLOUDFLARE_ENV="
set "WRANGLER_SEND_METRICS=false"
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
title One-Click Kit for Cloudflare - Menu

REM ==================================================
REM   Cloudflare Wrangler - One-Click Menu
REM   English + Korean. Saved as CP949 + CRLF + chcp 949
REM   (the only combo that shows Korean in cmd safely).
REM   Edit Korean via PowerShell CP949, NOT plain tools.
REM ==================================================

REM  이 파일은 "고급" 폴더에 있습니다. lib 과 my-workers 는 한 칸 위(키트 폴더)에 있습니다.
cd /d "!SCRIPT_DIR!"

where node >nul 2>&1
if %ERRORLEVEL% NEQ 0 goto :NO_NODE

for /f "delims=" %%i in ('npm config get prefix 2^>nul') do set "NPM_PREFIX=%%i"
if defined NPM_PREFIX set "PATH=!NPM_PREFIX!;%PATH%"

set "WR=wrangler"
where wrangler >nul 2>&1
if %ERRORLEVEL% NEQ 0 goto :NO_WRANGLER

set "BASE=!SCRIPT_DIR!\my-workers"
if not exist "!BASE!" mkdir "!BASE!"

:MENU
cls
echo.
echo ==================================================
echo    WRANGLER TOOLKIT - MAIN MENU
echo    Cloudflare Workers made easy  /  쉽게 쓰는 Cloudflare
echo ==================================================
echo.
echo   First time? Do these in order:  3 -^> 6 -^> 7 -^> 8
echo   처음이면 이 순서대로:  3 -^> 6 -^> 7 -^> 8
echo   (Log in -^> New project -^> Test -^> Put on internet)
echo   (로그인 -^> 새 프로젝트 -^> 테스트 -^> 인터넷에 올리기)
echo.
echo   SET UP AND ACCOUNT  /  준비와 계정
echo    1) Check the Wrangler version             (버전 확인)
echo    2) Update Wrangler to the newest version  (최신 버전으로 업데이트)
echo    3) Log in to Cloudflare                   (로그인)
echo    4) Log out of Cloudflare                  (로그아웃)
echo    5) Show who I am (my account)             (내 계정 보기)
echo.
echo   BUILD AND RUN  /  만들고 실행하기
echo    6) Make a new Worker project              (새 프로젝트 만들기)
echo    7) Start a test server on my computer     (내 컴퓨터에서 테스트)
echo    8) Put my Worker on the internet (deploy) (인터넷에 올리기/배포)
echo    9) Show my past deploys                   (지난 배포 기록)
echo   10) Go back to an older deploy (rollback)  (이전 버전으로 되돌리기)
echo   11) Watch live logs                        (실시간 기록 보기)
echo   12) Delete a Worker from Cloudflare        (올린 것 삭제 - 주의)
echo.
echo   STORAGE AND SECRETS  /  저장소와 비밀값
echo   13) KV storage tools                       (간단 데이터 저장소)
echo   14) D1 database tools                       (데이터베이스)
echo   15) R2 file storage tools                   (파일 저장소)
echo   16) Secret value tools                      (비밀값 보관)
echo   17) Pages website tools                     (웹사이트 도구)
echo.
echo   MORE  /  더보기
echo   18) Type my own Wrangler command            (명령 직접 입력)
echo   19) Open the Wrangler help                  (도움말)
echo   20) Open the Cloudflare website             (Cloudflare 사이트 열기)
echo   21) Show my tool versions (Node, npm, Wrangler)  (도구 버전 보기)
echo    0) Exit                                    (나가기)
echo.
set "CHOICE="
set /p "CHOICE=Type a number and press ENTER  /  번호 입력 후 ENTER: "

if "!CHOICE!"=="1" goto :C_VERSION
if "!CHOICE!"=="2" goto :C_UPDATE
if "!CHOICE!"=="3" goto :C_LOGIN
if "!CHOICE!"=="4" goto :C_LOGOUT
if "!CHOICE!"=="5" goto :C_WHOAMI
if "!CHOICE!"=="6" goto :C_INIT
if "!CHOICE!"=="7" goto :C_DEV
if "!CHOICE!"=="8" goto :C_DEPLOY
if "!CHOICE!"=="9" goto :C_DEPLOYS
if "!CHOICE!"=="10" goto :C_ROLLBACK
if "!CHOICE!"=="11" goto :C_TAIL
if "!CHOICE!"=="12" goto :C_DELETE
if "!CHOICE!"=="13" goto :C_KV
if "!CHOICE!"=="14" goto :C_D1
if "!CHOICE!"=="15" goto :C_R2
if "!CHOICE!"=="16" goto :C_SECRET
if "!CHOICE!"=="17" goto :C_PAGES
if "!CHOICE!"=="18" goto :C_CUSTOM
if "!CHOICE!"=="19" goto :C_HELP
if "!CHOICE!"=="20" goto :C_WEB
if "!CHOICE!"=="21" goto :C_TOOLS
if "!CHOICE!"=="0" goto :BYE
goto :BADCHOICE

:BADCHOICE
echo.
echo That was not one of the choices. Please try again.
echo 목록에 없는 번호입니다. 다시 시도하세요.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:C_VERSION
cls
echo.
echo ===== Wrangler Version  /  버전 확인 =====
echo.
call !WR! --version
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:C_UPDATE
cls
echo.
echo ===== Update Wrangler  /  최신 버전으로 업데이트 =====
echo Checking the newest version online...  (최신 버전 확인 중...)
for /f "delims=" %%i in ('npm view wrangler version 2^>nul') do set "WR_LATEST=%%i"
if defined WR_LATEST echo Newest available  /  최신 버전: !WR_LATEST!
echo.
echo Updating now. Please wait...  (업데이트 중입니다. 잠시만요...)
echo.
call npm install -g wrangler@latest
echo.
echo Now your version is  /  현재 버전:
call !WR! --version
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:C_LOGIN
cls
echo.
echo ===== Log In  /  로그인 =====
echo A web page will open. Sign in to Cloudflare there.
echo 웹 페이지가 열립니다. 거기서 Cloudflare에 로그인하세요.
echo.
call !WR! login
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:C_LOGOUT
cls
echo.
echo ===== Log Out  /  로그아웃 =====
echo.
call !WR! logout
if !ERRORLEVEL! NEQ 0 goto :LOGOUT_FAIL
echo.
echo You are now logged out.  (로그아웃 되었습니다.)
goto :LOGOUT_END
:LOGOUT_FAIL
echo.
echo Log out did not finish. Check the message above.  /  로그아웃이 안 됐어요. 위 안내를 확인하세요.
:LOGOUT_END
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:C_WHOAMI
cls
echo.
echo ===== Who Am I  /  내 계정 보기 =====
echo.
call !WR! whoami
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:C_INIT
cls
echo.
echo ===== New Worker Project  /  새 프로젝트 만들기 =====
echo Your project will be made inside the "my-workers" folder.
echo 프로젝트는 "my-workers" 폴더 안에 만들어집니다.
echo.
"!PS!" -NoProfile -ExecutionPolicy Bypass -File "!SCRIPT_DIR!\lib\new_project.ps1"
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:C_DEV
set "WRCMD=dev"
goto :RUN_IN_PROJECT

:C_DEPLOY
set "WRCMD=deploy"
goto :RUN_IN_PROJECT

:C_DEPLOYS
set "WRCMD=deployments list"
goto :RUN_IN_PROJECT

:C_ROLLBACK
set "WRCMD=rollback"
goto :RUN_IN_PROJECT

:C_TAIL
set "WRCMD=tail"
goto :RUN_IN_PROJECT

:C_DELETE
cls
echo.
echo ===== Delete a Worker  /  올린 것(Worker) 삭제 =====
echo WARNING: This removes a Worker from Cloudflare for good.
echo 경고: Cloudflare에서 Worker를 영구히 지웁니다. (되돌릴 수 없음)
echo.
set "OKDEL="
set /p "OKDEL=Type DELETE to continue, ENTER to cancel  /  계속하려면 DELETE, 취소는 ENTER: "
if /I "!OKDEL!"=="DELETE" goto :DO_DELETE
echo.
echo Cancelled. Nothing was deleted.  (취소했습니다. 아무것도 지우지 않았습니다.)
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU
:DO_DELETE
set "WRCMD=delete"
goto :RUN_IN_PROJECT

:C_KV
set "WRCAT=kv"
goto :RUN_TOOL

:C_D1
set "WRCAT=d1"
goto :RUN_TOOL

:C_R2
set "WRCAT=r2"
goto :RUN_TOOL

:C_SECRET
set "WRCAT=secret"
goto :RUN_TOOL

:C_PAGES
set "WRCAT=pages"
goto :RUN_TOOL

:RUN_IN_PROJECT
cls
echo.
echo ===== Run: wrangler !WRCMD! =====
echo Pick which project folder to use.  (어느 프로젝트 폴더를 쓸지 고르세요.)
echo.
echo Folders inside "my-workers"  /  "my-workers" 안의 폴더:
dir /b /ad "!BASE!" 2>nul
echo.
echo (ENTER with no name = use the main "my-workers" folder.)
echo (이름 없이 ENTER = "my-workers" 기본 폴더 사용)
set "PROJ="
set /p "PROJ=Project folder name  /  프로젝트 폴더 이름: "
set "WORKDIR=!BASE!"
if not "!PROJ!"=="" set "WORKDIR=!BASE!\!PROJ!"
if not exist "!WORKDIR!" goto :PROJ_MISSING
cd /d "!WORKDIR!"
if "!WRCMD!"=="dev" goto :RUN_CHECK
if not "!WRCMD!"=="deploy" goto :RUN_NOW
:RUN_CHECK
set "KIT_CHECK_TASK=!WRCMD!"
set "KIT_CHECK_DIR=!WORKDIR!"
"!PS!" -NoProfile -ExecutionPolicy Bypass -File "!SCRIPT_DIR!\lib\check_deploy.ps1"
REM  음수 코드(파일을 못 찾음)도 멈춰야 합니다.
if !ERRORLEVEL! NEQ 0 goto :RUN_STOPPED
:RUN_NOW
echo.
echo Running  /  실행 중: wrangler !WRCMD!
echo.
call !WR! !WRCMD!
:RUN_STOPPED
cd /d "!SCRIPT_DIR!"
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:PROJ_MISSING
echo.
echo That folder was not found. Going back.  (그런 폴더가 없습니다. 돌아갑니다.)
cd /d "!SCRIPT_DIR!"
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:RUN_TOOL
cls
echo.
echo ===== !WRCAT! tools  /  !WRCAT! 도구 =====
echo Pick which project folder to use.  (어느 프로젝트 폴더를 쓸지 고르세요.)
echo.
echo Folders inside "my-workers"  /  "my-workers" 안의 폴더:
dir /b /ad "!BASE!" 2>nul
echo.
echo (ENTER with no name = use the main "my-workers" folder.)
echo (이름 없이 ENTER = "my-workers" 기본 폴더 사용)
set "PROJ="
set /p "PROJ=Project folder name  /  프로젝트 폴더 이름: "
set "WORKDIR=!BASE!"
if not "!PROJ!"=="" set "WORKDIR=!BASE!\!PROJ!"
if not exist "!WORKDIR!" goto :PROJ_MISSING
cd /d "!WORKDIR!"
echo.
echo Things you can do with !WRCAT!  /  !WRCAT! 로 할 수 있는 것:
echo.
call !WR! !WRCAT! --help
echo.
echo Now type the rest of the command.  (이제 나머지 명령을 입력하세요.)
echo Example for kv  /  kv 예시:  namespace list
set "REST="
set /p "REST=Type the rest (ENTER to skip)  /  나머지 입력 (건너뛰려면 ENTER): "
if "!REST!"=="" goto :RUN_TOOL_DONE
echo.
call !WR! !WRCAT! !REST!
:RUN_TOOL_DONE
cd /d "!SCRIPT_DIR!"
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:C_CUSTOM
cls
echo.
echo ===== Type Your Own Command  /  명령 직접 입력 =====
echo Type any Wrangler command WITHOUT the word "wrangler".
echo "wrangler" 라는 단어는 빼고 명령만 입력하세요.
echo Example  /  예시:  deploy --dry-run
echo.
set "CMDLINE="
set /p "CMDLINE=wrangler "
if "!CMDLINE!"=="" goto :C_CUSTOM_BACK
echo.
call !WR! !CMDLINE!
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:C_CUSTOM_BACK
echo.
echo Nothing was typed. Going back.  (입력이 없어 돌아갑니다.)
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:C_HELP
cls
echo.
echo ===== Wrangler Help  /  도움말 =====
echo.
call !WR! --help
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:C_WEB
echo.
echo Opening the Cloudflare website...  (Cloudflare 사이트를 엽니다...)
start "" "https://dash.cloudflare.com/"
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:C_TOOLS
cls
echo.
echo ===== My Tool Versions  /  도구 버전 보기 =====
echo.
echo Node.js:
call node -v
echo.
echo npm:
call npm -v
echo.
echo Wrangler:
call !WR! --version
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to go back  /  ENTER 누르면 메뉴로: "
goto :MENU

:BYE
cls
echo.
echo Goodbye. Thanks for using the One-Click Kit for Cloudflare.
echo 안녕히 가세요. 이용해 주셔서 고맙습니다.
echo.
exit /b 0

:NO_WRANGLER
cls
echo.
echo [PROBLEM] Wrangler is not installed yet.
echo [문제] 아직 Wrangler 가 설치되지 않았습니다.
echo Please run INSTALL.bat first.  /  먼저 고급 폴더의 INSTALL.bat 을 실행하세요.
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to close  /  ENTER 누르면 닫힘: "
exit /b 2

:NO_NODE
cls
echo.
echo [PROBLEM] Node.js is not on this computer yet.
echo [문제] 이 컴퓨터에 아직 Node.js 가 없습니다.
echo Please run INSTALL.bat first, or get Node.js from:
echo 먼저 고급 폴더의 INSTALL.bat 을 실행하거나, 여기서 Node.js 를 받으세요:
echo https://nodejs.org/
echo.
set "RET_KEY="
set /p "RET_KEY=Press ENTER to close  /  ENTER 누르면 닫힘: "
exit /b 2
