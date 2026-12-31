# =====================================================
#  대시보드 창 시작기 (시작하기.bat 가 부릅니다)
#  종료 코드 0 = 창이 떴음 / 1 = 못 띄움(.bat 가 검은 창 메뉴로 이어감)
#  인코딩: UTF-8 (BOM)
# =====================================================
param([int]$TimeoutSec = 30)
$ErrorActionPreference = 'Stop'
try {
    $kit = Split-Path -Parent $PSScriptRoot

    # 인터넷에서 받은 ZIP 의 차단 표시를 이 키트의 파일에서만 풉니다.
    Get-ChildItem -LiteralPath $PSScriptRoot -Recurse -File -ErrorAction SilentlyContinue | Unblock-File -ErrorAction SilentlyContinue

    # Edge 를 먼저 찾고, 없으면 Chrome.
    $browser = $null
    foreach ($rel in 'Microsoft\Edge\Application\msedge.exe', 'Google\Chrome\Application\chrome.exe') {
        foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA)) {
            if (-not $base) { continue }
            $p = Join-Path $base $rel
            if (-not $browser -and (Test-Path -LiteralPath $p)) { $browser = $p }
        }
    }
    if (-not $browser) {
        Write-Host '  Edge 나 Chrome 을 찾지 못해 검은 창 메뉴로 엽니다.'
        exit 1
    }

    $work = Join-Path $env:TEMP ('sodam-cf-kit-' + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $work | Out-Null
    Write-Host ''
    Write-Host '  창을 여는 중입니다... 잠시만 기다려 주세요.'

    $server = Join-Path $PSScriptRoot 'cf_server.ps1'
    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $argStr = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$server`" -WorkDir `"$work`" -Browser `"$browser`""
    Start-Process -FilePath $ps -ArgumentList $argStr -WindowStyle Hidden -WorkingDirectory $env:SystemRoot

    $until = (Get-Date).AddSeconds($TimeoutSec)
    while ((Get-Date) -lt $until) {
        if (Test-Path -LiteralPath (Join-Path $work 'ready')) { exit 0 }
        if (Test-Path -LiteralPath (Join-Path $work 'fail')) { break }
        Start-Sleep -Milliseconds 200
    }
    Set-Content -LiteralPath (Join-Path $work 'abort') -Value '1'
    Write-Host '  창을 열지 못해 검은 창 메뉴로 엽니다.'
    exit 1
} catch {
    Write-Host ('  창을 열지 못해 검은 창 메뉴로 엽니다. (' + $_.Exception.Message + ')')
    exit 1
}
