# -*- coding: utf-8 -*-
# Cloudflare Wrangler 원클릭 키트 - 한국어 시작 화면 (화살표 선택식 / 단일 입구)
# (이 파일은 UTF-8 BOM으로 저장해야 한글이 안 깨집니다)

try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
$ErrorActionPreference = 'Continue'

$KitRoot = Split-Path $PSScriptRoot -Parent
Set-Location $KitRoot
$Base = Join-Path $KitRoot 'my-workers'
if (-not (Test-Path $Base)) { New-Item -ItemType Directory -Path $Base | Out-Null }

$script:UseTyping = $false   # 화살표 입력이 막힌 환경이면 자동으로 번호 입력으로 바뀜
$script:WrExe = 'npx'; $script:WrPre = @('-y','wrangler')

function Setup-NpmPath {
    try {
        $prefix = (& npm config get prefix 2>$null | Select-Object -First 1)
        if ($prefix -and (Test-Path $prefix)) { $env:PATH = "$prefix;$env:PATH" }
    } catch {}
}

function Resolve-Wrangler {
    if (Get-Command wrangler -ErrorAction SilentlyContinue) { $script:WrExe = 'wrangler'; $script:WrPre = @() }
    else { $script:WrExe = 'npx'; $script:WrPre = @('-y','wrangler') }
}

function Invoke-Wr { param([Parameter(ValueFromRemainingArguments=$true)][string[]]$WrArgs)
    & $script:WrExe @($script:WrPre + $WrArgs)
}

function Test-HasNode { [bool](Get-Command node -ErrorAction SilentlyContinue) }

function Test-HasWrangler {
    try { $null = & $script:WrExe @($script:WrPre + @('--version')) 2>&1; return ($LASTEXITCODE -eq 0) } catch { return $false }
}

function Test-LoggedIn {
    try {
        $out = & $script:WrExe @($script:WrPre + @('whoami')) 2>&1 | Out-String
        if ($out -match 'not authenticated|not logged in|You are not|로그인되') { return $false }
        if ($out -match '@|Account ID|account') { return $true }
        return $false
    } catch { return $false }
}

function Pause-Back { Write-Host ''; Read-Host '계속하려면 ENTER 키를 누르세요 / Press ENTER'; Write-Host '' }

function Confirm-YesNo { param([string]$Message)
    Write-Host ''
    $a = Read-Host ($Message + ' (예=Y / 아니오=N)')
    return ($a -match '^(y|yes|예|ㅇ)$')
}

function Pick-Project {
    $folders = @(Get-ChildItem -Path $Base -Directory -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name)
    Write-Host '내 프로젝트 폴더 / Your project folders:' -ForegroundColor Cyan
    if ($folders.Count -eq 0) {
        Write-Host '   (아직 없습니다. 먼저 [4] 새 프로젝트를 만드세요.)' -ForegroundColor Yellow
        return $null
    }
    foreach ($f in $folders) { Write-Host "   - $f" }
    Write-Host ''
    $p = Read-Host '사용할 폴더 이름 / Folder name'
    if ([string]::IsNullOrWhiteSpace($p)) { return $null }
    $wd = Join-Path $Base $p
    if (-not (Test-Path $wd)) { Write-Host '그런 폴더가 없습니다. / Not found.' -ForegroundColor Red; return $null }
    return $wd
}

# ── 화살표 선택식 메뉴 ─────────────────────────────────────────────
function Show-Menu {
    param([array]$Items, [string]$RecommendedId, [scriptblock]$Header)
    if ($script:UseTyping) { return (Show-Menu-Typed -Items $Items -RecommendedId $RecommendedId -Header $Header) }
    $cursor = 0
    while ($true) {
        Clear-Host
        & $Header
        Write-Host ''
        Write-Host '  ↑ ↓ 화살표로 고르고 ENTER · 또는 번호키 · Q=닫기 / Arrow+ENTER or number' -ForegroundColor DarkGray
        Write-Host ''
        $lastSection = $null
        for ($i = 0; $i -lt $Items.Count; $i++) {
            $it = $Items[$i]
            if ($it.Section -ne $lastSection) { Write-Host ''; Write-Host ('   ' + $it.Section) -ForegroundColor White; $lastSection = $it.Section }
            $isSel = ($i -eq $cursor)
            $star  = if ($it.Id -eq $RecommendedId) { '★' } else { ' ' }
            $line  = ("{0} {1,2}) {2}" -f $star, $it.Num, $it.Label)
            if ($isSel) {
                if ($it.Kind -eq 'danger') { Write-Host ("  ▶ " + $line) -ForegroundColor White -BackgroundColor DarkRed }
                else { Write-Host ("  ▶ " + $line) -ForegroundColor Black -BackgroundColor Gray }
            } elseif ($it.Kind -eq 'danger') { Write-Host ("    " + $line) -ForegroundColor Red }
            elseif ($it.Id -eq $RecommendedId) { Write-Host ("    " + $line) -ForegroundColor Green }
            else { Write-Host ("    " + $line) }
        }
        try { $key = [Console]::ReadKey($true) }
        catch { $script:UseTyping = $true; return (Show-Menu-Typed -Items $Items -RecommendedId $RecommendedId -Header $Header) }
        switch ($key.Key) {
            'UpArrow'   { $cursor = ($cursor - 1 + $Items.Count) % $Items.Count }
            'DownArrow' { $cursor = ($cursor + 1) % $Items.Count }
            'Enter'     { return $Items[$cursor].Id }
            'Escape'    { return 'quit' }
            default {
                $ch = $key.KeyChar
                if ($ch -match '^[Qq]$') { return 'quit' }
                if ($ch -match '^\d$') { $hit = $Items | Where-Object { $_.Num -eq [string]$ch } | Select-Object -First 1; if ($hit) { return $hit.Id } }
            }
        }
    }
}

function Show-Menu-Typed {
    param([array]$Items, [string]$RecommendedId, [scriptblock]$Header)
    Clear-Host; & $Header; Write-Host ''
    $lastSection = $null
    foreach ($it in $Items) {
        if ($it.Section -ne $lastSection) { Write-Host ''; Write-Host ('   ' + $it.Section) -ForegroundColor White; $lastSection = $it.Section }
        $star = if ($it.Id -eq $RecommendedId) { '★' } else { ' ' }
        $line = ("    {0} {1,2}) {2}" -f $star, $it.Num, $it.Label)
        if ($it.Kind -eq 'danger') { Write-Host $line -ForegroundColor Red }
        elseif ($it.Id -eq $RecommendedId) { Write-Host $line -ForegroundColor Green }
        else { Write-Host $line }
    }
    Write-Host ''
    $sel = Read-Host '번호를 적고 ENTER / Type a number (Q=닫기)'
    if ($sel -match '^[Qq]$') { return 'quit' }
    $hit = $Items | Where-Object { $_.Num -eq $sel.Trim() } | Select-Object -First 1
    if ($hit) { return $hit.Id }
    return 'invalid'
}

function Open-Bat { param([string]$Name)
    $f = Join-Path $KitRoot $Name
    if (Test-Path $f) { Start-Process -FilePath $f } else { Write-Host ("$Name 을 찾지 못했습니다.") -ForegroundColor Red; Pause-Back }
}

# ── 시작: npm 경로 잡고 Wrangler 실행기 결정 ──────────────────────
Setup-NpmPath
Resolve-Wrangler

# ── 메인 ───────────────────────────────────────────────────────────
:main while ($true) {

    # 상태 1: Node 없음 -> 설치 도우미 한 줄
    if (-not (Test-HasNode)) {
        $h = {
            Write-Host ''
            Write-Host '==================================================' -ForegroundColor DarkCyan
            Write-Host '   Cloudflare Wrangler 시작 화면' -ForegroundColor White
            Write-Host '==================================================' -ForegroundColor DarkCyan
            Write-Host ''
            Write-Host '  [상태] Node.js 가 없습니다. 먼저 설치가 필요해요.' -ForegroundColor Yellow
            Write-Host '  [State] Node.js is missing. Install is needed first.' -ForegroundColor DarkGray
        }
        $items = @(
            @{ Id='installer'; Num='1'; Label='설치 도우미 열기 (Node.js부터 자동) / Open installer'; Section='준비 / Setup'; Kind='normal' },
            @{ Id='quit';      Num='0'; Label='닫기 / Close';                                          Section='준비 / Setup'; Kind='normal' }
        )
        $c = Show-Menu -Items $items -RecommendedId 'installer' -Header $h
        if ($c -eq 'installer') { Open-Bat 'INSTALL.bat'; break }
        break
    }

    # 상태 2: Node 있으나 Wrangler 없음 -> 지금 바로 설치 한 줄
    if (-not (Test-HasWrangler)) {
        $h = {
            Write-Host ''
            Write-Host '==================================================' -ForegroundColor DarkCyan
            Write-Host '   Cloudflare Wrangler 시작 화면' -ForegroundColor White
            Write-Host '==================================================' -ForegroundColor DarkCyan
            Write-Host ''
            Write-Host '  [상태] Wrangler 가 아직 설치되지 않았습니다.' -ForegroundColor Yellow
            Write-Host '  ★ = 지금 추천' -ForegroundColor Green
        }
        $items = @(
            @{ Id='setup';     Num='1'; Label='Wrangler 지금 바로 설치 / Install Wrangler now'; Section='준비 / Setup'; Kind='normal' },
            @{ Id='installer'; Num='2'; Label='설치 도우미로 설치 (더 안전) / Use installer';   Section='준비 / Setup'; Kind='normal' },
            @{ Id='quit';      Num='0'; Label='닫기 / Close';                                   Section='준비 / Setup'; Kind='normal' }
        )
        $c = Show-Menu -Items $items -RecommendedId 'setup' -Header $h
        if ($c -eq 'setup') {
            Clear-Host
            Write-Host '===== Wrangler 설치 / Install =====' -ForegroundColor Cyan
            Write-Host '인터넷에서 내려받아 설치합니다. 1분 정도 걸릴 수 있어요.'
            Write-Host 'Downloading and installing. This can take a minute.'; Write-Host ''
            & npm install -g wrangler@latest
            Setup-NpmPath; Resolve-Wrangler
            if (Test-HasWrangler) { Write-Host ''; Write-Host '설치 완료! / Done.' -ForegroundColor Green }
            else { Write-Host ''; Write-Host '설치가 안 된 듯해요. 인터넷 확인 후 다시 시도하거나, [2] 설치 도우미를 쓰세요.' -ForegroundColor Yellow }
            Pause-Back
            continue
        }
        elseif ($c -eq 'installer') { Open-Bat 'INSTALL.bat'; break }
        else { break }
    }

    # 상태 3: 준비 완료 -> 전체 메뉴
    $loggedIn = Test-LoggedIn
    $recommended = if (-not $loggedIn) { 'login' } else { 'new' }

    $header = {
        Write-Host ''
        Write-Host '==================================================' -ForegroundColor DarkCyan
        Write-Host '   Cloudflare Wrangler 한국어 시작 화면' -ForegroundColor White
        Write-Host '   (처음 쓰는 분도 순서대로 고르면 됩니다)' -ForegroundColor Gray
        Write-Host '==================================================' -ForegroundColor DarkCyan
        Write-Host ''
        if ($loggedIn) {
            Write-Host '  [상태] 설치됨 · 로그인됨 — 바로 쓸 수 있어요.  (★ = 지금 추천)' -ForegroundColor Green
        } else {
            Write-Host '  [상태] 설치됨 · 로그인 안 됨 — 먼저 로그인하세요.  (★ = 지금 추천)' -ForegroundColor Yellow
        }
        Write-Host ''
        Write-Host '  처음이면 이 순서대로 →  2 로그인  ·  4 새 프로젝트  ·  5 테스트  ·  6 인터넷에 올리기' -ForegroundColor Cyan
    }

    $items = @(
        @{ Id='version'; Num='1'; Label='버전 확인 / Check version';              Section='준비하기 / Setup';        Kind='normal' },
        @{ Id='login';   Num='2'; Label='로그인 / Log in';                        Section='준비하기 / Setup';        Kind='normal' },
        @{ Id='whoami';  Num='3'; Label='내 계정 보기 / My account';              Section='준비하기 / Setup';        Kind='normal' },
        @{ Id='logout';  Num='7'; Label='로그아웃 / Log out';                     Section='준비하기 / Setup';        Kind='normal' },
        @{ Id='new';     Num='4'; Label='새 프로젝트 만들기 / New project';        Section='만들고 올리기 / Build';   Kind='normal' },
        @{ Id='dev';     Num='5'; Label='내 컴퓨터에서 테스트 / Test (dev)';       Section='만들고 올리기 / Build';   Kind='normal' },
        @{ Id='deploy';  Num='6'; Label='인터넷에 올리기 / Deploy';                Section='만들고 올리기 / Build';   Kind='normal' },
        @{ Id='full';    Num='8'; Label='전체 메뉴 (KV·D1·R2·비밀값) / Full menu'; Section='더보기 / More';          Kind='normal' },
        @{ Id='remove';  Num='9'; Label='이 도구 제거하기 / Remove';              Section='더보기 / More';          Kind='danger' },
        @{ Id='quit';    Num='0'; Label='닫기 / Close';                          Section='더보기 / More';          Kind='normal' }
    )

    $choice = Show-Menu -Items $items -RecommendedId $recommended -Header $header

    switch ($choice) {
        'version' { Clear-Host; Write-Host '===== 버전 확인 / Version =====' -ForegroundColor Cyan; Write-Host ''; Invoke-Wr '--version'; Pause-Back }
        'login' {
            Clear-Host; Write-Host '===== 로그인 / Log in =====' -ForegroundColor Cyan
            Write-Host '잠시 후 웹 브라우저가 열립니다. 거기서 Cloudflare에 로그인하세요.'
            Write-Host '브라우저가 안 열리면, 화면에 나온 주소(http 로 시작)를 복사해 직접 열면 됩니다.'; Write-Host ''
            Invoke-Wr 'login'
            Write-Host ''
            Write-Host '로그인이 끝났으면 → 다음은 [4] 새 프로젝트 만들기 입니다.' -ForegroundColor Green
            Pause-Back
        }
        'whoami' { Clear-Host; Write-Host '===== 내 계정 / Account =====' -ForegroundColor Cyan; Write-Host ''; Invoke-Wr 'whoami'; Pause-Back }
        'logout' { Clear-Host; Write-Host '===== 로그아웃 / Log out =====' -ForegroundColor Cyan; Write-Host ''; Invoke-Wr 'logout'; Write-Host '로그아웃 되었습니다.'; Pause-Back }
        'new' {
            Clear-Host; Write-Host '===== 새 프로젝트 / New project =====' -ForegroundColor Cyan
            Write-Host '프로젝트는 my-workers 폴더 안에 만들어집니다.'
            Write-Host ''
            Write-Host '잠시 뒤 영어 질문이 몇 개 나옵니다. 이렇게 하면 안전합니다:' -ForegroundColor Yellow
            Write-Host '  - 화살표(↑↓)로 고르고 ENTER. 잘 모르면 맨 위 기본값을 고르세요.'
            Write-Host '  - 종류(template)는 "Hello World", 언어(language)는 "JavaScript" 를 추천.'
            Write-Host '  - 마지막에 "Deploy?(지금 올릴까요?)" 가 나오면 No(아니오) 를 고르세요.'
            Write-Host '    → 나중에 이 메뉴 [6] 으로 직접 올릴 거예요.'
            Write-Host ''
            $name = Read-Host '프로젝트 이름 / Project name (영어·숫자만, 띄어쓰기 없이)'
            if (-not [string]::IsNullOrWhiteSpace($name)) {
                Push-Location $Base
                & npm create cloudflare@latest -- "$name"
                Pop-Location
                Write-Host ''
                Write-Host ("만들기가 끝났으면 → 다음은 [5] 테스트 입니다. (이 프로젝트 폴더 이름: " + $name + ")") -ForegroundColor Green
            } else { Write-Host '이름이 없어 취소했습니다.' -ForegroundColor Yellow }
            Pause-Back
        }
        'dev' {
            Clear-Host; Write-Host '===== 테스트 / Test =====' -ForegroundColor Cyan
            $wd = Pick-Project
            if ($wd) {
                Push-Location $wd
                Write-Host ''
                Write-Host '내 컴퓨터에서만 미리 켜 봅니다 (아직 인터넷에 올리는 게 아닙니다).' -ForegroundColor Yellow
                Write-Host '  - 화면에 http://localhost:8787 같은 주소가 나오면, 그 주소를 브라우저에 넣어 확인.'
                Write-Host '  - 켜져 있는 동안 키보드 b = 브라우저 바로 열기.'
                Write-Host '  - 멈추려면 키보드 x (또는 Ctrl+C). 멈춰야 다음으로 넘어갑니다.'
                Write-Host ''
                Invoke-Wr 'dev'
                Pop-Location
                Write-Host ''
                Write-Host '테스트가 잘 됐으면 → 다음은 [6] 인터넷에 올리기 입니다.' -ForegroundColor Green
            }
            Pause-Back
        }
        'deploy' {
            Clear-Host; Write-Host '===== 인터넷에 올리기 / Deploy =====' -ForegroundColor Cyan
            Write-Host '내 작은 프로그램을 진짜 인터넷 주소에 올립니다.' -ForegroundColor Yellow
            Write-Host '끝나면 화면에 "https://...workers.dev" 같은 내 주소가 나옵니다. 그게 완성입니다.'
            $wd = Pick-Project
            if ($wd) {
                Push-Location $wd
                Invoke-Wr 'deploy'
                Pop-Location
                Write-Host ''
                Write-Host '축하합니다! 화면에 나온 https 주소를 브라우저에 넣으면 누구나 볼 수 있어요.' -ForegroundColor Green
            }
            Pause-Back
        }
        'full' { Open-Bat 'RUN.bat' }
        'remove' {
            Clear-Host
            Write-Host '===== 이 도구 제거 / Remove =====' -ForegroundColor Red
            Write-Host '주의: Wrangler 프로그램을 지웁니다. (Node.js·내 프로젝트는 남습니다)' -ForegroundColor Yellow
            if (Confirm-YesNo '정말 제거 화면을 열까요? / Open remove screen?') { Open-Bat 'UNINSTALL.bat' }
            else { Write-Host '취소했습니다.' -ForegroundColor Green; Start-Sleep -Seconds 1 }
        }
        'quit' { Clear-Host; Write-Host '안녕히 가세요. / Goodbye.' -ForegroundColor Green; break main }
        'invalid' { Write-Host '그 번호는 목록에 없습니다.' -ForegroundColor Red; Start-Sleep -Seconds 1 }
        default { Start-Sleep -Milliseconds 200 }
    }
}
