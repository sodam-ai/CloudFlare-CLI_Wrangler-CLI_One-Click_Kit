# =====================================================
#  Cloudflare 키트 공용 로직 (대시보드 · 검은 창 메뉴가 함께 씁니다)
#  인코딩: UTF-8 (BOM)
# =====================================================

$script:KitMinNode = [version]'22.19.0'
# 작업 폴더에 같은 이름의 실행 파일이 있어도 그것을 실행하지 않게 합니다.
$env:NoDefaultCurrentDirectoryInExePath = '1'
# 키트를 거쳐 실행할 때는 사용 정보 전송을 끕니다.
$env:WRANGLER_SEND_METRICS = 'false'
# 이 값이 남아 있으면 검사한 것과 다른 설정 구역이 배포될 수 있습니다.
$env:CLOUDFLARE_ENV = $null

# 방금 설치한 도구가 보이도록 PATH 를 다시 읽습니다. 지금 PATH 가 항상 먼저입니다.
function Get-KitFreshPath {
    $parts = @($env:Path -split ';')
    foreach ($scope in 'User', 'Machine') {
        $parts += @([Environment]::ExpandEnvironmentVariables([string][Environment]::GetEnvironmentVariable('Path', $scope)) -split ';')
    }
    if ($env:APPDATA) { $parts += (Join-Path $env:APPDATA 'npm') }
    $seen = New-Object System.Collections.Generic.HashSet[string]([StringComparer]::OrdinalIgnoreCase)
    return (@($parts | Where-Object { $_ -and $seen.Add($_) }) -join ';')
}

# PATH 의 절대 경로 폴더에서만 찾습니다(현재 폴더·상대 경로는 보지 않습니다).
function Find-KitFileIn([string]$pathList, [string]$name) {
    foreach ($d in ($pathList -split ';')) {
        $d = $d.Trim().Trim('"')
        if ($d -notmatch '^([A-Za-z]:\\|\\\\)') { continue }
        # 없어진 드라이브처럼 잘못된 항목 하나 때문에 전체 검색이 멈추지 않게 합니다.
        try {
            $p = [IO.Path]::Combine($d, $name)
            if (Test-Path -LiteralPath $p -PathType Leaf) { return $p }
        } catch {}
    }
    return $null
}

function Find-KitFile([string]$name) { return (Find-KitFileIn $env:Path $name) }

# 설치기는 새 Node 를 사용자 PATH 맨 앞에 넣습니다. 이미 떠 있는 창에서도 예전 것보다 먼저 잡히게 합니다.
function Get-KitPathWithNewNode([string]$userPath) {
    $first = @($userPath -split ';')[0]
    if ($first) { return ($first + ';' + $env:Path) }
    return $env:Path
}

function Get-KitNode {
    $exe = Find-KitFile 'node.exe'
    if (-not $exe) { return @{ path = $null; version = $null; ok = $false } }
    $text = ''
    try { $text = [string](& $exe -v) } catch {}
    $ok = $false
    $ver = $null
    if ($text -match '^v(\d+\.\d+\.\d+)') { $ver = $Matches[1]; $ok = ([version]$ver -ge $script:KitMinNode) }
    return @{ path = $exe; version = $ver; ok = $ok }
}

# npm 전역 설치된 도구의 진입 파일을 찾습니다. cmd 껍데기를 거치지 않고 node 로 직접 실행하기 위해서입니다.
function Find-KitJs([string]$cmdName, [string]$relative) {
    $cmd = Find-KitFile $cmdName
    $dirs = @()
    if ($cmd) { $dirs += (Split-Path -Parent $cmd) }
    $node = Find-KitFile 'node.exe'
    if ($node) { $dirs += (Split-Path -Parent $node) }
    foreach ($d in $dirs) {
        $js = Join-Path $d $relative
        if (Test-Path -LiteralPath $js -PathType Leaf) { return $js }
    }
    return $null
}

function Get-KitWrangler {
    $js = Find-KitJs 'wrangler.cmd' 'node_modules\wrangler\bin\wrangler.js'
    if (-not $js) { return $null }
    $pkgDir = Split-Path -Parent (Split-Path -Parent $js)
    $ver = $null
    try { $ver = [string](Get-Content -LiteralPath (Join-Path $pkgDir 'package.json') -Raw | ConvertFrom-Json).version } catch {}
    return @{ js = $js; dir = $pkgDir; version = $ver }
}

function Get-KitNpmJs { return (Find-KitJs 'npm.cmd' 'node_modules\npm\bin\npm-cli.js') }

function Get-KitProjectsDir([string]$kit) {
    $base = Join-Path $kit 'my-workers'
    if (-not (Test-Path -LiteralPath $base)) { [void](New-Item -ItemType Directory -Path $base) }
    return $base
}

# Cloudflare Worker 이름 규칙: 영어 소문자 · 숫자 · 붙임표, 63자까지.
function Test-KitName([string]$name) { return ($name -cmatch '^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\z') }

function Get-KitConfigFiles([string]$dir) {
    return @('wrangler.json', 'wrangler.jsonc', 'wrangler.toml' | Where-Object { Test-Path -LiteralPath (Join-Path $dir $_) })
}

# 'wrangler' 만 배포할 수 있습니다. 검사한 설정과 다른 설정이 쓰일 수 있는 폴더는 거절합니다.
function Get-KitConfigType([string]$dir) {
    $files = @(Get-KitConfigFiles $dir)
    if ($files.Count -gt 1) { return 'multi' }
    if (Test-Path -LiteralPath (Join-Path $dir '.wrangler\deploy\config.json')) { return 'redirect' }
    if ($files.Count -eq 1) { return 'wrangler' }
    if (Test-Path -LiteralPath (Join-Path $dir 'cloudflare.config.ts')) { return 'cf' }
    return 'none'
}

function Get-KitProjects([string]$kit) {
    $base = Get-KitProjectsDir $kit
    $list = @()
    foreach ($d in @(Get-ChildItem -LiteralPath $base -Directory -ErrorAction SilentlyContinue)) {
        if ($d.Name.StartsWith('.')) { continue }
        $list += @{ name = $d.Name; type = (Get-KitConfigType $d.FullName) }
    }
    return , $list
}

# 목록에 실제로 있는 폴더만 돌려줍니다(경로를 조합해 벗어날 수 없습니다).
function Resolve-KitProject([string]$kit, [string]$name) {
    foreach ($d in @(Get-ChildItem -LiteralPath (Get-KitProjectsDir $kit) -Directory -ErrorAction SilentlyContinue)) {
        # -ceq 는 눈에 안 보이는 문자를 무시하므로 글자 그대로 비교합니다.
        if ([string]::Equals($d.Name, $name, [StringComparison]::Ordinal)) { return $d.FullName }
    }
    return $null
}

# 새 프로젝트를 키트의 예제에서 만듭니다. 문제가 있으면 사유 코드를, 성공하면 $null 을 돌려줍니다.
function New-KitProject([string]$kit, [string]$kind, [string]$name) {
    if (@('hello', 'site') -cnotcontains $kind) { return 'kind' }
    if (-not (Test-KitName $name)) { return 'name' }
    # 윈도우가 장치 이름으로 쓰는 것은 폴더로 만들 수 없습니다(만들다 만 폴더가 남습니다).
    if ($name -match '^(con|prn|aux|nul|com\d|lpt\d)\z') { return 'reserved' }
    $dest = Join-Path (Get-KitProjectsDir $kit) $name
    if (Test-Path -LiteralPath $dest) { return 'exists' }
    $src = Join-Path $kit ('lib\templates\' + $kind)
    if (-not (Test-Path -LiteralPath $src)) { return 'template' }
    # 같은 이름으로 올린 기록이 남아 있으면 이 새 폴더는 '내가 올린 것'이 아닙니다. 덮어쓰기 전에 묻게 합니다.
    $rec = (Get-KitRecords $kit)[$name]
    if ($rec) {
        try { Set-KitRecord $kit $name @{ name = [string]$rec.name; url = [string]$rec.url; when = [string]$rec.when; account = [string]$rec.account; stale = $true } }
        catch { return 'record' }
    }
    Copy-Item -LiteralPath $src -Destination $dest -Recurse
    $config = Join-Path $dest 'wrangler.jsonc'
    $text = [IO.File]::ReadAllText($config, [Text.Encoding]::UTF8).Replace('__NAME__', $name)
    [IO.File]::WriteAllText($config, $text, (New-Object Text.UTF8Encoding($false)))
    return $null
}

# 인터넷에 올리면 안 되는 파일을 찾습니다. partial 이면 다 확인하지 못한 것입니다.
function Find-KitSecrets([string]$dir, [int]$limit = 20000) {
    $found = New-Object System.Collections.Generic.List[string]
    $files = New-Object System.Collections.Generic.List[string]
    $partial = $false
    $root = (Get-Item -LiteralPath $dir).FullName.TrimEnd('\')
    $stack = New-Object System.Collections.Generic.Stack[string]
    $stack.Push($root)
    $count = 0
    while ($stack.Count -gt 0) {
        $cur = $stack.Pop()
        try { $items = @(Get-ChildItem -LiteralPath $cur -Force -ErrorAction Stop) } catch { $partial = $true; continue }
        foreach ($i in $items) {
            $count++
            if ($count -gt $limit) { $partial = $true; $stack.Clear(); break }
            $rel = $i.FullName.Substring($root.Length + 1)
            if ($i.PSIsContainer) {
                if (@('.git', '.wrangler') -contains $i.Name) { $found.Add($rel + '\'); continue }
                if ($i.Attributes -band [IO.FileAttributes]::ReparsePoint) { $partial = $true; continue }
                $stack.Push($i.FullName)
                continue
            }
            # 맨 위의 .assetsignore 는 '올리지 않을 목록'이라 공개되지 않습니다.
            if ($rel -ne '.assetsignore') { $files.Add($rel) }
            # Wrangler 는 바로 가기 파일을 따라가서 올리므로, 폴더 밖의 내용이 공개될 수 있습니다.
            if ($i.LinkType -eq 'SymbolicLink') { $partial = $true }
            $n = $i.Name
            if ($n -eq '.env.example') { continue }
            if ($n -match '^(\.env(\..*)?|\.dev\.vars(\..*)?|\.npmrc|id_(rsa|ed25519|ecdsa)(\..*)?|.*\.(pem|key|pfx|p12)|.*(secret|credential|password).*\.(txt|json|env|ya?ml|ini|cfg|csv))\z') {
                $found.Add($rel)
            }
        }
    }
    return @{ secrets = @($found); files = @($files); partial = $partial }
}

# 설정 파일에서 이름 · 올릴 폴더 · 배포 전 명령을 읽습니다(읽지 못하면 $null).
function Get-KitConfig($node, $wrangler, [string]$projectDir, [string]$libDir) {
    if (-not $node.path -or -not $wrangler) { return $null }
    $file = @(Get-KitConfigFiles $projectDir)[0]
    if (-not $file) { return $null }
    # Node 가 경고를 한 줄 내보내도 설정 읽기가 실패하지 않게 합니다.
    $ErrorActionPreference = 'Continue'
    try {
        $out = & $node.path (Join-Path $libDir 'read_config.js') $wrangler.dir (Join-Path $projectDir $file) 2>$null
        if ($LASTEXITCODE -ne 0) { return $null }
        $line = @($out) | Where-Object { $_ -like 'KITCONFIG:*' } | Select-Object -Last 1
        if (-not $line) { return $null }
        $b64 = $line.Substring(10)
        return ([Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($b64)) | ConvertFrom-Json)
    } catch { return $null }
}

# 확인창에 보여 줄 글에서, 눈에 안 보이거나 글 순서를 바꾸는 문자를 드러냅니다.
function Get-KitShownText([string]$text) {
    return [regex]::Replace($text, '[\p{Cc}\p{Cf}\p{Cs}\p{Zl}\p{Zp}]', [Text.RegularExpressions.MatchEvaluator] { param($m) '\u{0:x4}' -f [int][char]$m.Value })
}

# Wrangler 는 프로젝트의 .env 파일도 읽습니다. 로그인·계정·설정 구역을 바꾸는 값이 있으면
# 확인한 것과 다르게 올라갈 수 있습니다. 읽지 못해도 있는 것으로 봅니다.
function Test-KitEnvOverride([string]$dir) {
    try {
        foreach ($f in @(Get-ChildItem -LiteralPath $dir -Force -File -ErrorAction Stop | Where-Object { $_.Name -match '^\.env(\..+)?\z' })) {
            if ($f.Name -eq '.env.example') { continue }
            # Wrangler 의 읽기 방식(여러 줄에 걸친 '=', 특수 줄바꿈)을 흉내 내지 않고,
            # 주석이 아닌 곳에 이름이 보이기만 하면 멈춥니다.
            # 파일 앞 표시(BOM)를 보고 다른 글자로 해석하지 않도록, Wrangler 처럼 UTF-8 로만 읽습니다.
            $text = (New-Object Text.UTF8Encoding($false)).GetString([IO.File]::ReadAllBytes($f.FullName)).TrimStart([char]0xFEFF)
            foreach ($line in ($text -split '[\r\n\u2028\u2029]')) {
                if ($line -match '^\s*#') { continue }
                if ($line -match '(?<![A-Za-z0-9_.-])(CLOUDFLARE_|CF_|WRANGLER_)') { return $true }
            }
        }
    } catch { return $true }
    return $false
}

# 경로가 폴더 안(또는 그 폴더 자체)에 있고, 중간에 밖으로 나가는 바로 가기가 없는지 봅니다.
function Test-KitInside([string]$dir, [string]$path) {
    try {
        $root = [IO.Path]::GetFullPath($dir).TrimEnd('\')
        $full = [IO.Path]::GetFullPath($path).TrimEnd('\')
        if (-not ($full + '\').StartsWith($root + '\', [StringComparison]::OrdinalIgnoreCase)) { return $false }
        for ($p = $full; $p.Length -gt $root.Length; $p = [IO.Path]::GetDirectoryName($p)) {
            if ((Test-Path -LiteralPath $p) -and (@('SymbolicLink', 'Junction') -contains (Get-Item -LiteralPath $p -Force).LinkType)) { return $false }
        }
        return $true
    } catch { return $false }
}

# 올리기(deploy)·연습(preview)·내 PC 테스트(dev)에서 무엇을 막고 무엇을 물을지 정하는 단 한 곳입니다.
# 창(cf_server.ps1)과 검은 창(check_deploy.ps1)은 이 결과를 따르기만 합니다.
#   block   = 하지 않음 (이유 코드)
#   run     = 내 PC에서 명령·빌드·연결이 일어나므로 먼저 동의
#   domains = 주소를 이 프로젝트에 연결하므로 먼저 동의
function Get-KitGate($check, [ValidateSet('preview', 'deploy', 'dev')][string]$task) {
    $gate = @{ block = ''; run = $false; domains = $false }
    # 내 PC 테스트는 아무것도 올리지 않으므로 막지 않고 묻기만 합니다.
    if ($task -eq 'dev') { $gate.run = [bool]($check.build -or $check.risks.Count -gt 0); return $gate }
    $gate.run = [bool]($check.build -or $check.containers)
    # 컨테이너 빌드는 연습에서도 일어나므로, 밖의 파일을 쓰면 연습도 막습니다.
    if ($check.blocked -eq 'outsidecontainer') { $gate.block = $check.blocked }
    if ($task -eq 'preview') { return $gate }
    if ($check.blocked) { $gate.block = $check.blocked }
    elseif ($check.secrets.Count -gt 0) { $gate.block = 'secrets' }
    elseif ($check.partial) { $gate.block = 'partial' }
    $gate.domains = ($check.domains.Count -gt 0)
    return $gate
}

# 배포·연습 전에 확인하는 것: 쓸 설정 파일, 공개될 파일, 비밀 파일, 배포 전 명령.
#   err     = 이 폴더로는 아무것도 하지 않음
#   blocked = 연습·테스트는 되지만 올리지 않음 (공개될 파일을 미리 확인할 수 없음)
function Get-KitProjectCheck([string]$dir, [string]$libDir) {
    $type = Get-KitConfigType $dir
    $codes = @{ multi = 'multiconfig'; redirect = 'redirect'; cf = 'cfproject'; none = 'noconfig' }
    if ($type -ne 'wrangler') { return @{ err = $codes[$type] } }
    if (Test-KitEnvOverride $dir) { return @{ err = 'envfile' } }
    $env:Path = Get-KitFreshPath
    $node = Get-KitNode
    $wr = Get-KitWrangler
    if (-not $node.ok) { return @{ err = 'node' } }
    if (-not $wr) { return @{ err = 'nowrangler' } }
    $cfg = Get-KitConfig $node $wr $dir $libDir
    if (-not $cfg) { return @{ err = 'config' } }
    if ($cfg.legacySite) { return @{ err = 'legacy' } }
    $check = @{ err = ''; blocked = ''; dir = $dir; node = $node; wr = $wr; name = [string]$cfg.name; build = [string]$cfg.build; account = [string]$cfg.accountId
        config = @(Get-KitConfigFiles $dir)[0]; assets = ''; files = @(); fileCount = 0; secrets = @(); partial = $false
        domains = @($cfg.domains | Where-Object { $_ } | ForEach-Object { Get-KitShownText $_ })
        risks = @($cfg.risks | Where-Object { $_ } | ForEach-Object { Get-KitShownText $_ })
        containers = [bool]$cfg.containers }
    if ($cfg.assetsDir) {
        $a = [string]$cfg.assetsDir
        $check.assets = $a
        # 프로젝트 밖의 폴더는 내 PC의 다른 파일일 수 있으므로 들여다보지도, 올리지도 않습니다.
        if (-not (Test-KitInside $dir $a)) {
            $check.blocked = 'outsideassets'
            # 로컬 실행에서도 프로젝트의 코드가 그 폴더를 읽을 수 있으므로 동의를 받습니다.
            $check.risks = @($check.risks) + ('프로젝트 밖의 폴더를 읽음: ' + (Get-KitShownText $a))
        }
        elseif (Test-Path -LiteralPath $a -PathType Container) {
            $s = Find-KitSecrets $a
            $check.fileCount = $s.files.Count
            $check.files = @($s.files | Select-Object -First 200)
            $check.secrets = @($s.secrets | Select-Object -First 20)
            $check.partial = $s.partial
        } else { $check.blocked = 'noassets' }
        # 배포 전 명령이 공개 폴더를 다시 만들 수 있으면 미리 본 파일이 올라간다는 보장이 없습니다.
        if ($check.build -and $check.blocked -ne 'outsideassets') { $check.blocked = 'buildassets' }
    }
    # 컨테이너 빌드는 밖의 파일을 이미지에 담을 수 있으므로, 프로젝트 밖이면 만들지도 않습니다.
    foreach ($p in @($cfg.containerPaths | Where-Object { $_ })) {
        if (-not (Test-KitInside $dir ([string]$p))) {
            $check.blocked = 'outsidecontainer'
            $check.risks = @($check.risks) + ('프로젝트 밖의 파일로 빌드함: ' + (Get-KitShownText ([string]$p)))
            break
        }
    }
    return $check
}

# 배포 기록: my-workers\.published.json (프로젝트 폴더 밖이라 함께 올라가지 않습니다).
# 읽을 수 없거나 반만 쓰인 파일이면 $null 입니다(빈 파일도 망가진 것으로 봅니다).
function Read-KitRecordFile([string]$f) {
    try {
        $o = [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8) | ConvertFrom-Json
        if ($o -isnot [Management.Automation.PSCustomObject]) { return $null }
        $map = @{}
        foreach ($p in $o.PSObject.Properties) { $map[$p.Name] = $p.Value }
        return $map
    } catch { return $null }
}

function Get-KitRecords([string]$kit) {
    $f = Join-Path (Get-KitProjectsDir $kit) '.published.json'
    if (-not (Test-Path -LiteralPath $f)) { return @{} }
    $map = Read-KitRecordFile $f
    # 망가졌으면 바로 전에 잘 저장된 사본을 씁니다.
    if ($null -eq $map) { $map = Read-KitRecordFile ($f + '.bak') }
    if ($null -eq $map) { return @{} }
    return $map
}

# 임시 파일에 다 쓴 뒤 바꿔 넣습니다. 저장하지 못하면 예외가 납니다.
function Save-KitRecords([string]$kit, $map) {
    $f = Join-Path (Get-KitProjectsDir $kit) '.published.json'
    $tmp = $f + '.tmp'
    [IO.File]::WriteAllText($tmp, (ConvertTo-Json -InputObject $map -Depth 5), (New-Object Text.UTF8Encoding($false)))
    try {
        if (-not (Test-Path -LiteralPath $f)) { [IO.File]::Move($tmp, $f) }
        elseif ($null -ne (Read-KitRecordFile $f)) { [IO.File]::Replace($tmp, $f, $f + '.bak') }
        else {
            # 망가진 파일은 사람이 볼 수 있게 남기고, 잘 저장된 사본은 건드리지 않습니다.
            Copy-Item -LiteralPath $f -Destination ($f + '.broken') -Force
            [IO.File]::Replace($tmp, $f, [NullString]::Value)
        }
    } finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue } }
}

function Set-KitRecord([string]$kit, [string]$project, $value) {
    $map = Get-KitRecords $kit
    $map[$project] = $value
    Save-KitRecords $kit $map
}

function Remove-KitRecord([string]$kit, [string]$project) {
    $map = Get-KitRecords $kit
    $map.Remove($project)
    Save-KitRecords $kit $map
}

# '고치기'에서 여는 파일 하나: 웹페이지는 올릴 폴더의 index.html, 프로그램은 설정의 main.
# 프로젝트 폴더 밖이거나 바로 가기(링크)를 거치는 파일, 글이 아닌 파일은 열지 않습니다.
function Get-KitEditFile([string]$dir, [string]$libDir) {
    if ((Get-KitConfigType $dir) -ne 'wrangler') { return $null }
    $env:Path = Get-KitFreshPath
    $cfg = Get-KitConfig (Get-KitNode) (Get-KitWrangler) $dir $libDir
    if (-not $cfg) { return $null }
    $root = [IO.Path]::GetFullPath($dir).TrimEnd('\') + '\'
    $wanted = @()
    if ($cfg.assetsDir) { $wanted += ([string]$cfg.assetsDir).TrimEnd('\', '/') + '\index.html' }
    if ($cfg.main) { $wanted += [string]$cfg.main }
    foreach ($w in $wanted) {
        try {
            $full = [IO.Path]::GetFullPath([IO.Path]::Combine($root, $w))
            if (-not $full.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) { continue }
            if ($full -notmatch '\.(html?|js|mjs|cjs|ts|mts|jsx|tsx|py|css|json|txt|md)\z') { continue }
            if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { continue }
            $linked = $false
            for ($p = $full; $p.Length -gt $root.Length; $p = [IO.Path]::GetDirectoryName($p)) {
                if (@('SymbolicLink', 'Junction') -contains (Get-Item -LiteralPath $p -Force).LinkType) { $linked = $true; break }
            }
            if (-not $linked) { return $full }
        } catch {}
    }
    return $null
}

# 이 이름이 계정에 이미 있는지 봅니다: free / taken / unknown.
function Get-KitNameState($check) {
    if (-not (Test-KitName $check.name)) { return 'unknown' }
    $ErrorActionPreference = 'Continue'
    Push-Location -LiteralPath $check.dir
    try {
        # 입력을 닫아 두면 질문이 나와도 사람이 친 글을 가져가지 않습니다.
        $out = ($null | & $check.node.path $check.wr.js deployments list --name $check.name --json --config $check.config 2>&1 | Out-String)
        if ($LASTEXITCODE -eq 0) { return 'taken' }
        if ($out -match '\[code: 10007\]') { return 'free' }
    } catch {} finally { Pop-Location }
    return 'unknown'
}

# 대시보드가 같은 계정으로 올린 기록이 있으면 '내가 올린 것'입니다. 계정이 확실하지 않으면 아닙니다.
function Test-KitOwnPublish($check, [string]$kit) {
    $rec = (Get-KitRecords $kit)[(Split-Path -Leaf $check.dir)]
    if (-not $rec -or $rec.stale -or [string]$rec.name -cne $check.name -or -not $rec.account) { return $false }
    $id = [string]$check.account
    if (-not $id) { $id = [string]$env:CLOUDFLARE_ACCOUNT_ID }
    if (-not $id) {
        $ErrorActionPreference = 'Continue'
        try {
            $text = ($null | & $check.node.path $check.wr.js whoami --json 2>$null | Out-String)
            $a = $text.IndexOf('{'); $b = $text.LastIndexOf('}')
            $list = @(($text.Substring($a, $b - $a + 1) | ConvertFrom-Json).accounts | Where-Object { $_ })
            if ($list.Count -eq 1) { $id = [string]$list[0].id }
        } catch {}
    }
    return [bool]($id -and [string]$rec.account -ceq $id)
}
