# 배포 전 확인. 확인할 수 없거나 위험하면 멈춥니다. 종료 코드 1 = 멈춤.
# 확인할 폴더는 환경 변수 KIT_CHECK_DIR 로 받습니다. 인코딩: UTF-8 (BOM)
try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}
. (Join-Path $PSScriptRoot 'cf_core.ps1')

function Stop-Deploy([string]$why) { Write-Host $why -ForegroundColor Red; exit 1 }

# 설정에 적힌 명령은 내 PC 에서 실행됩니다. y 를 입력해야 계속합니다.
function Confirm-Run([string]$why) {
    Write-Host $why -ForegroundColor Yellow
    Write-Host '믿는 프로젝트일 때만 y 를 입력하세요. / Type y only if you trust this project.'
    if ((Read-Host '>') -ne 'y') { Stop-Deploy '취소했어요. / Cancelled.' }
}

$dir = $env:KIT_CHECK_DIR
if (-not $dir) { Stop-Deploy '확인할 폴더가 없어 멈췄어요. / No folder to check.' }
$c = Get-KitProjectCheck $dir $PSScriptRoot
# 내 PC 테스트(dev)는 올리지 않으므로, 명령이 실행될 때만 묻습니다.
if ($env:KIT_CHECK_TASK -eq 'dev') {
    # 설정을 읽어 '실행할 명령이 없다'고 확인된 때에만 묻지 않고 지나갑니다.
    if ($c.err) { Confirm-Run '설정을 미리 확인할 수 없어요. 설정에 적힌 명령이 실행될 수 있습니다. / Could not check the config; a command in it may run.' }
    elseif ((Get-KitGate $c 'dev').run) {
        if ($c.build) { Confirm-Run ('켜면 이 명령이 실행돼요 / This command will run: ' + (Get-KitShownText $c.build)) }
        if ($c.risks.Count -gt 0) { Confirm-Run ('켜면 이런 일이 일어나요 / This run will: ' + ($c.risks -join ' | ')) }
    }
    exit 0
}
switch ($c.err) {
    ''            {}
    'noconfig'    { Stop-Deploy '설정 파일(wrangler.jsonc)이 없는 폴더예요. 프로젝트 폴더를 골라 주세요. / No config file in this folder.' }
    'cfproject'   { Stop-Deploy '새 도구(cf) 방식 프로젝트라 여기서는 올리지 않아요. / This is a cf project.' }
    'envfile'     { Stop-Deploy '.env 파일에 CLOUDFLARE_ / WRANGLER_ 값이 있어 확인한 것과 다르게 올라갈 수 있어요. / .env overrides Cloudflare settings.' }
    'multiconfig' { Stop-Deploy '설정 파일이 두 개 이상이에요. 하나만 남겨 주세요. / More than one config file.' }
    'redirect'    { Stop-Deploy '다른 설정으로 바꿔 배포하는 파일(.wrangler\deploy\config.json)이 있어 멈췄어요. / Redirected config.' }
    'legacy'      { Stop-Deploy '옛 방식(site) 설정이라 파일을 확인할 수 없어요. / Legacy "site" setting.' }
    'node'        { Stop-Deploy 'Node.js 가 없거나 오래됐어요. / Node.js missing or too old.' }
    'nowrangler'  { Stop-Deploy 'Wrangler 가 없어요. / Wrangler is not installed.' }
    default       { Stop-Deploy '설정 파일을 읽지 못해 멈췄어요. / Could not read the config file.' }
}
$gate = Get-KitGate $c 'deploy'
switch ($gate.block) {
    ''                 {}
    'buildassets'      { Stop-Deploy '배포 전 명령이 공개 파일을 만드는 프로젝트라 미리 확인할 수 없어요. 명령 직접 입력(18번)을 쓰세요. / Built assets cannot be checked here.' }
    'outsideassets'    { Stop-Deploy '올릴 폴더가 프로젝트 폴더 밖이라 멈췄어요. 내 PC의 다른 파일이 공개될 수 있어요. / The assets folder is outside the project.' }
    'outsidecontainer' { Stop-Deploy '컨테이너 빌드에 프로젝트 폴더 밖의 파일이 쓰여 멈췄어요. / The container build reads files outside the project.' }
    'noassets'         { Stop-Deploy '올릴 폴더가 없어요. / The assets folder does not exist.' }
    'secrets' {
        Write-Host '올릴 폴더에 비밀 파일이 있어 멈췄어요. 인터넷에 공개될 수 있습니다. / Secret files would be published:' -ForegroundColor Red
        $c.secrets | ForEach-Object { Write-Host ('   - ' + $_) }
        Stop-Deploy '폴더 밖으로 옮긴 뒤 다시 하세요. / Move them out of the folder, then retry.'
    }
    'partial'          { Stop-Deploy '파일을 다 확인하지 못해 멈췄어요(바로 가기 파일이나 너무 많은 파일). / Could not check every file (links or too many files).' }
    default            { Stop-Deploy '확인할 수 없는 이유로 멈췄어요. / Stopped.' }
}
if ($gate.run) {
    if ($c.build) { Confirm-Run ('올리기 전에 이 명령이 실행돼요 / This command runs first: ' + (Get-KitShownText $c.build)) }
    if ($c.containers) { Confirm-Run '올리기 전에 Docker 로 이 프로젝트의 파일을 빌드해 실행해요. / Docker builds and runs files from this project first.' }
}
if ($gate.domains) { Confirm-Run ('아래 주소를 이 프로젝트에 연결해요. 이미 운영 중인 사이트라면 화면이 바뀝니다. / These addresses will point to this project: ' + ($c.domains -join ', ')) }
# 같은 이름이 이미 있으면 덮어쓰게 되므로 묻습니다. 확인하지 못해도 묻습니다(대시보드와 같은 기준).
Write-Host '같은 이름이 이미 있는지 확인하는 중... / Checking the name...'
$state = Get-KitNameState $c
if ($state -ne 'free' -and -not ($state -eq 'taken' -and (Test-KitOwnPublish $c (Split-Path -Parent $PSScriptRoot)))) {
    if ($state -eq 'taken') { Write-Host ('내 계정에 "' + $c.name + '" 이름이 이미 있어요. 올리면 그 내용을 덮어씁니다. / This name already exists and will be overwritten.') -ForegroundColor Yellow }
    else { Write-Host ('"' + (Get-KitShownText $c.name) + '" 이름이 이미 있는지 확인하지 못했어요. 있다면 덮어씁니다. / Could not check the name.') -ForegroundColor Yellow }
    Write-Host '덮어써도 괜찮을 때만 y 를 입력하세요. / Type y to overwrite.'
    if ((Read-Host '>') -ne 'y') { Stop-Deploy '취소했어요. / Cancelled.' }
}
exit 0
