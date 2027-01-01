# =====================================================
#  사람이 직접 보고 눌러야 하는 일만 검은 창에서 합니다(로그인 · 내 PC에서 보기 · 내리기).
#  인코딩: UTF-8 (BOM)
# =====================================================
param(
    [Parameter(Mandatory = $true)][ValidateSet('login', 'dev', 'delete')][string]$Task,
    [string]$Project = '',
    [string]$Name = '',
    [string]$Account = '',
    [string]$Config = ''
)
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
. (Join-Path $PSScriptRoot 'cf_core.ps1')
$kit = Split-Path -Parent $PSScriptRoot
$env:Path = Get-KitFreshPath
$node = Get-KitNode
$wr = Get-KitWrangler
if (-not $node.ok -or -not $wr) {
    Write-Host 'Node.js 또는 Wrangler 가 없어요. 대시보드에서 먼저 설치해 주세요.' -ForegroundColor Yellow
    return
}
if ($Task -eq 'login') {
    Write-Host '브라우저가 열리면 Cloudflare 에 로그인하고 "Allow(허용)"를 눌러 주세요.' -ForegroundColor Cyan
    Write-Host '브라우저가 안 열리면 아래에 나오는 http 주소를 복사해 직접 여세요.'
    Write-Host ''
    Set-Location -LiteralPath (Get-KitProjectsDir $kit)
    & $node.path $wr.js login
    Write-Host ''
    Write-Host '끝났으면 이 창을 닫고, 대시보드에서 [로그인했어요] 를 누르세요.' -ForegroundColor Green
    return
}
if ($Task -eq 'delete') {
    if (-not (Test-KitName $Name) -or $Account -notmatch '^[0-9a-f]{32}\z' -or -not (Test-Path -LiteralPath $Config -PathType Leaf)) {
        Write-Host '내릴 대상을 확인하지 못해 아무것도 하지 않았어요.' -ForegroundColor Red
        return
    }
    # Wrangler 는 사람이 답할 수 없는 곳에서는 스스로 '예'를 고릅니다. 그런 곳에서는 실행하지 않습니다.
    if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected) {
        Write-Host '직접 답할 수 있는 창이 아니라서 아무것도 하지 않았어요.' -ForegroundColor Red
        return
    }
    $env:CI = $null
    $env:CLOUDFLARE_ACCOUNT_ID = $Account
    Write-Host ('"' + $Name + '" 를 인터넷에서 내립니다. 되돌릴 수 없어요.') -ForegroundColor Cyan
    Write-Host '  - 영어로 "Are you sure you want to delete ...?" 라고 물으면: 지우려면 y, 그만두려면 n'
    Write-Host '  - "currently in use by other Workers" 라는 말이 나오면 다른 프로그램이 이것을 쓰고 있다는 뜻입니다. n 을 누르세요.' -ForegroundColor Yellow
    Write-Host '  - 그냥 Enter 를 누르면 "예"가 됩니다. y 나 n 을 눌러 주세요.' -ForegroundColor Yellow
    Write-Host ''
    Set-Location -LiteralPath (Split-Path -Parent $Config)
    & $node.path $wr.js delete $Name --config $Config
    Write-Host ''
    Write-Host '끝났으면 이 창을 닫고, 대시보드에서 [지워졌는지 확인] 을 누르세요.' -ForegroundColor Green
    return
}
$dir = Resolve-KitProject $kit $Project
if (-not $dir) { Write-Host '프로젝트 폴더를 찾지 못했어요.' -ForegroundColor Red; return }
if ((Get-KitConfigType $dir) -ne 'wrangler') { Write-Host '이 폴더의 설정으로는 켤 수 없어요.' -ForegroundColor Red; return }
$config = @(Get-KitConfigFiles $dir)[0]
Set-Location -LiteralPath $dir
Write-Host ('내 PC에서만 켜 봅니다: ' + $Project) -ForegroundColor Cyan
Write-Host '  - 화면에 http://localhost:... 주소가 나오면 b 를 눌러 브라우저로 여세요.'
Write-Host '  - 멈추려면 x (또는 이 창 닫기).'
Write-Host ''
& $node.path $wr.js dev --config $config
