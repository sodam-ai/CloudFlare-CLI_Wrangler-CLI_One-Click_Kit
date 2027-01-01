# 검은 창 메뉴에서 새 프로젝트 만들기 (키트 안 템플릿 사용, 내려받기 없음). 인코딩: UTF-8 (BOM)
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
. (Join-Path $PSScriptRoot 'cf_core.ps1')
$kit = Split-Path -Parent $PSScriptRoot

Write-Host '무엇을 만들까요? / What to make?'
Write-Host '  1) 인사 프로그램 / Hello Worker'
Write-Host '  2) 웹페이지 / Web page'
$pick = Read-Host '번호 / Number (ENTER = 1)'
$kind = 'hello'
if ($pick -eq '2') { $kind = 'site' }
$name = Read-Host '프로젝트 이름 - 영어 소문자/숫자/붙임표(-) / Project name'
if (-not $name) { Write-Host '이름이 없어 취소했습니다. / Cancelled.' -ForegroundColor Yellow; exit 1 }

switch (New-KitProject $kit $kind $name) {
    'name'     { Write-Host '이름은 영어 소문자, 숫자, 붙임표(-)만 쓸 수 있어요. / Use a-z, 0-9 and - only.' -ForegroundColor Red; exit 1 }
    'reserved' { Write-Host '윈도우가 쓰는 이름(con, nul, com1 등)은 쓸 수 없어요. / That name is reserved by Windows.' -ForegroundColor Red; exit 1 }
    'exists'   { Write-Host '같은 이름의 폴더가 이미 있어요. / That folder already exists.' -ForegroundColor Red; exit 1 }
    'template' { Write-Host '키트의 템플릿 파일이 없어요. ZIP 을 다시 받아 주세요. / Template missing.' -ForegroundColor Red; exit 1 }
    'record'   { Write-Host '예전 배포 기록을 고치지 못해 만들지 않았어요. my-workers 폴더의 .published.json 이 잠겨 있지 않은지 확인해 주세요. / Could not update the publish record.' -ForegroundColor Red; exit 1 }
    'kind'     { Write-Host '종류를 고르지 못했어요. / Unknown kind.' -ForegroundColor Red; exit 1 }
    default    { Write-Host ("만들었어요: my-workers\" + $name + " / Created.") -ForegroundColor Green; exit 0 }
}
