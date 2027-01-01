# =====================================================
#  사람이 직접 보고 눌러야 하는 일만 검은 창에서 합니다(로그인 · 내 PC에서 보기).
#  인코딩: UTF-8 (BOM)
# =====================================================
param(
    [Parameter(Mandatory = $true)][ValidateSet('login', 'dev')][string]$Task,
    [string]$Project = ''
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
