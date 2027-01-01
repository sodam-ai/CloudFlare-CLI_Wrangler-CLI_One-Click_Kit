# =====================================================
#  대시보드 창 서버 - 이 PC 안(127.0.0.1)에서만 돌고, 창을 닫으면 끝납니다.
#  open_dashboard.ps1 이 숨겨서 실행합니다.  인코딩: UTF-8 (BOM)
# =====================================================
param(
    [Parameter(Mandatory = $true)][string]$WorkDir,
    [string]$Browser = ''
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'cf_core.ps1')
$kit = Split-Path -Parent $PSScriptRoot

$script:child = $null
$script:run = $null          # 지금/마지막 작업 정보
$script:seq = 0
$script:auth = $null         # whoami 결과
$script:account = ''         # 고른 계정 ID
$script:checked = @{}        # Worker 이름 -> free / taken / unknown
$script:authAt = $null       # whoami 를 확인한 시각
$script:mutex = New-Object Threading.Mutex($false, 'Local\SoDamCloudflareKitJob')
$script:held = $false
$script:connected = $false
$script:startedAt = Get-Date
$script:lastTick = Get-Date
$script:lastPing = Get-Date
$script:byeAt = $null
$script:browserProc = $null
$script:quit = $false
$script:listener = $null

function Test-Running { return [bool]($script:child -and -not $script:child.HasExited) }

function Stop-Tree($p) {
    if ($p -and -not $p.HasExited) {
        try { & "$env:SystemRoot\System32\taskkill.exe" /PID $p.Id /T /F 2>$null | Out-Null } catch {}
    }
}

function Read-LogText([string]$file) {
    if (-not $file -or -not (Test-Path -LiteralPath $file)) { return '' }
    $fs = New-Object IO.FileStream($file, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
    try { $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8); $t = $sr.ReadToEnd() } finally { $fs.Close() }
    return ([regex]::Replace($t, "\x1B\[[0-9;?]*[A-Za-z]", ''))
}

function Get-FailReason([string]$text) {
    if ($text -match 'workers\.dev subdomain') { return 'subdomain' }
    if ($text -match '10034|verify your email|verify the email') { return 'email' }
    if ($text -match 'CLOUDFLARE_API_TOKEN|not authenticated|Authentication error|\[code: 10000\]') { return 'login' }
    if ($text -match 'More than one account') { return 'account' }
    if ($text -match 'Unknown argument|Unknown arguments') { return 'oldwrangler' }
    if ($text -match 'Wrangler requires at least Node|requires Node\.js') { return 'node' }
    if ($text -match 'strict mode|--strict') { return 'conflict' }
    if ($text -match 'ENOTFOUND|ETIMEDOUT|ECONNRESET|ECONNREFUSED|fetch failed|getaddrinfo') { return 'network' }
    return 'other'
}

# 읽기만 하는 조회가 대답이 없으면 끊습니다. 올리기·설치·제거는 끊지 않습니다.
function Stop-SlowQuery {
    $r = $script:run
    if (-not $r -or $r.done -or -not (Test-Running)) { return }
    if (@('whoami', 'exists', 'gone', 'history') -cnotcontains $r.act) { return }
    $limit = 90
    if ($env:KIT_QUERY_SECONDS) { $limit = [int]$env:KIT_QUERY_SECONDS }
    if (((Get-Date) - $r.started).TotalSeconds -gt $limit) { $r.timedOut = $true; Stop-Tree $script:child }
}

# 작업이 끝나면 한 번만 결과를 판정합니다. 종료 코드만 믿지 않고 실제 결과를 확인합니다.
function Complete-Run {
    Stop-SlowQuery
    if (-not $script:run -or $script:run.done -or (Test-Running)) { return }
    $r = $script:run
    $r.done = $true
    $rc = $script:child.ExitCode
    $text = Read-LogText $r.log
    $res = @{ ok = ($rc -eq 0); rc = $rc; reason = ''; url = '' }
    # 결과를 정리하다 문제가 생겨도 창이 꺼지거나 '진행 중'에 갇히면 안 됩니다.
    try {
    switch ($r.act) {
        'whoami' {
            $script:auth = @{ known = $true; loggedIn = $false; email = ''; accounts = @() }
            # 로그인이 바뀌었을 수 있으니, 예전에 확인한 이름 결과는 버립니다.
            $script:checked = @{}
            $script:authAt = $null
            $a = $text.IndexOf('{'); $b = $text.LastIndexOf('}')
            $o = $null
            if ($a -ge 0 -and $b -gt $a) { try { $o = $text.Substring($a, $b - $a + 1) | ConvertFrom-Json } catch {} }
            if ($o -and ($o.loggedIn -is [bool])) {
                $script:auth.loggedIn = $o.loggedIn
                if ($o.loggedIn) {
                    $script:auth.email = [string]$o.email
                    $script:auth.accounts = @(@($o.accounts) | Where-Object { $_ } | ForEach-Object { @{ id = [string]$_.id; name = [string]$_.name } })
                }
                if (@($script:auth.accounts | ForEach-Object { $_.id }) -cnotcontains $script:account) { $script:account = '' }
                $script:authAt = Get-Date
                $res.ok = $true
            } else {
                # 인터넷 문제 등으로 확인하지 못한 것은 '로그아웃'으로 보이지 않게 합니다.
                $script:auth.known = $false
                # 계정 목록을 모르는 동안 예전에 고른 계정을 붙들고 있지 않습니다.
                $script:account = ''
                $res.ok = $false
                $res.reason = Get-FailReason $text
            }
        }
        'exists' {
            $state = 'unknown'
            if ($rc -eq 0) { $state = 'taken' } elseif ($text -match '\[code: 10007\]') { $state = 'free' }
            $script:checked[$r.name] = $state
            $res.ok = ($state -ne 'unknown')
            $res.exists = $state
            if (-not $res.ok) { $res.reason = Get-FailReason $text }
        }
        'deploy' {
            $entry = $null
            foreach ($line in ((Read-LogText $r.out) -split "`n")) {
                if (-not $line.Trim()) { continue }
                try { $j = $line | ConvertFrom-Json } catch { continue }
                if ($j.type -eq 'deploy') { $entry = $j }
            }
            $res.ok = ($rc -eq 0 -and $null -ne $entry)
            if ($res.ok) {
                foreach ($t in @($entry.targets)) {
                    $u = ([string]$t -split ' ')[0]
                    if ($u -notmatch '^https?://') { $u = 'https://' + $u }
                    if ($u -match '^https://[A-Za-z0-9.-]+\.[A-Za-z]{2,}(/[^\s"<>]*)?\z') { $res.url = $u; break }
                }
                try { Set-KitRecord $kit $r.project @{ name = $r.name; url = $res.url; when = (Get-Date).ToString('yyyy-MM-dd HH:mm'); account = $r.account } }
                catch { $res.reason = 'record' }
                $script:checked.Remove($r.name)
            } else { $res.reason = Get-FailReason $text }
        }
        'install-wrangler' {
            $env:Path = Get-KitFreshPath
            $res.ok = ($rc -eq 0 -and $null -ne (Get-KitWrangler))
            if (-not $res.ok) { $res.reason = Get-FailReason $text }
        }
        'install-node' {
            if ($rc -eq 0) { $env:Path = Get-KitPathWithNewNode ([string][Environment]::GetEnvironmentVariable('Path', 'User')) }
            $env:Path = Get-KitFreshPath
            $res.ok = ($rc -eq 0 -and (Get-KitNode).ok)
        }
        'remove-wrangler' {
            $env:Path = Get-KitFreshPath
            $res.ok = ($null -eq (Get-KitWrangler))
            if ($res.ok -and $r.data) {
                $left = $false
                foreach ($d in @("$env:USERPROFILE\.wrangler", "$env:APPDATA\.wrangler", "$env:LOCALAPPDATA\.wrangler", "$env:APPDATA\xdg.config\.wrangler")) {
                    if (Test-Path -LiteralPath $d) {
                        Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue
                        if (Test-Path -LiteralPath $d) { $left = $true }
                    }
                }
                if ($left) { $res.reason = 'dataleft' }
                $script:auth = $null
                $script:account = ''
            }
        }
        'gone' {
            # '그런 것이 없다'(10007)고 할 때만 내려간 것으로 봅니다.
            $res.ok = ($text -match '\[code: 10007\]')
            if ($res.ok) {
                try { Remove-KitRecord $kit $r.project } catch { $res.reason = 'record' }
                $script:checked.Remove($r.name)
            }
            elseif ($rc -eq 0) { $res.reason = 'stillthere' }
            else { $res.reason = Get-FailReason $text }
        }
        'logout' {
            $res.ok = ($rc -eq 0)
            if ($res.ok) { $script:auth = @{ known = $true; loggedIn = $false; email = ''; accounts = @() }; $script:account = ''; $script:checked = @{}; $script:authAt = $null }
        }
        default {
            if ($rc -ne 0) { $res.reason = Get-FailReason $text }
            if ($rc -ne 0 -and $r.act -eq 'history' -and $text -match '\[code: 10007\]') { $res.reason = 'neverdeployed' }
        }
    }
    if ($r.timedOut) { $res.ok = $false; $res.reason = 'timeout' }
    if ($r.warn -and $res.ok) { $res.warn = $r.warn }
    } catch {
        $res.ok = $false; $res.reason = 'other'
        try { Add-Content -LiteralPath (Join-Path $env:TEMP 'sodam-cf-kit-error.txt') -Value ((Get-Date).ToString('s') + ' ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.PositionMessage) } catch {}
    }
    $r.result = $res
    if ($script:held) { try { $script:mutex.ReleaseMutex() } catch {}; $script:held = $false }
}

# 지금 로그인에서 실제로 배포될 계정입니다. 확실하지 않으면 빈 값입니다.
function Get-KitAccountId {
    if ($script:account) { return $script:account }
    $list = @($script:auth.accounts)
    if ($list.Count -eq 1) { return [string]$list[0].id }
    return ''
}

# cmd 줄 하나를 만듭니다. 값은 모두 고정 문자열이거나 형식을 검사한 값입니다.
# 내리기 대상: 이 창에서 올린 기록이 있고, 지금 로그인한 계정이 올렸던 계정일 때만.
# 이름은 설정 파일이 아니라 올릴 때 적어 둔 것을 씁니다.
function Get-DownTarget([string]$project) {
    if (-not (Resolve-KitProject $kit $project)) { return @{ err = 'project' } }
    $rec = (Get-KitRecords $kit)[$project]
    if (-not $rec -or -not (Test-KitName ([string]$rec.name))) { return @{ err = 'norecord' } }
    if (-not ($script:auth -and $script:auth.loggedIn)) { return @{ err = 'login' } }
    if (@($script:auth.accounts).Count -gt 1 -and -not $script:account) { return @{ err = 'account' } }
    $id = Get-KitAccountId
    $fresh = ($script:authAt -and ((Get-Date) - $script:authAt).TotalSeconds -lt 120)
    if (-not ($fresh -and $id -and [string]$rec.account -ceq $id)) { return @{ err = 'otheraccount' } }
    return @{ project = $project; name = [string]$rec.name; account = $id }
}

function New-Line([string]$exe, [string]$js, [string]$tail) {
    $s = '"' + $exe + '"'
    if ($js) { $s += ' "' + $js + '"' }
    return ($s + ' ' + $tail)
}

function Start-Run([string]$act, [string[]]$lines, [string]$dir, [hashtable]$meta) {
    try { if (-not $script:mutex.WaitOne(0)) { return $false } }
    catch [Threading.AbandonedMutexException] {}
    $script:held = $true
    $script:seq++
    $log = Join-Path $WorkDir ("run-$($script:seq).log")
    $out = Join-Path $WorkDir ("out-$($script:seq).ndjson")
    $parts = @()
    for ($i = 0; $i -lt $lines.Count; $i++) {
        $op = '>>'; if ($i -eq 0) { $op = '>' }
        $parts += ($lines[$i] + ' ' + $op + '"' + $log + '" 2>&1')
    }
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $env:ComSpec
    $psi.Arguments = '/d /s /c "' + ($parts -join ' & ') + '"'
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardInput = $true
    $psi.WorkingDirectory = $dir
    $psi.EnvironmentVariables['WRANGLER_OUTPUT_FILE_PATH'] = $out
    $psi.EnvironmentVariables['FORCE_COLOR'] = '0'
    # 확인할 때 쓴 계정을 그대로 못 박습니다(프로젝트에 남은 예전 계정 선택이 쓰이지 않게).
    $acct = $script:account
    if ($meta -and $meta.account) { $acct = $meta.account }
    if ($acct) { $psi.EnvironmentVariables['CLOUDFLARE_ACCOUNT_ID'] = $acct }
    $script:run = @{ act = $act; id = $script:seq; log = $log; out = $out; done = $false; result = $null; started = (Get-Date) }
    if ($meta) { foreach ($k in $meta.Keys) { $script:run[$k] = $meta[$k] } }
    $script:child = [Diagnostics.Process]::Start($psi)
    # 입력을 닫아 두면 질문이 나와도 멈추지 않습니다.
    $script:child.StandardInput.Close()
    return $true
}

function Send-Reply($ctx, [string]$body, [string]$type, [int]$code, [string]$csp) {
    $b = [Text.Encoding]::UTF8.GetBytes($body)
    $r = $ctx.Response
    $r.StatusCode = $code
    $r.ContentType = $type + '; charset=utf-8'
    $r.Headers.Add('Cache-Control', 'no-store')
    $r.Headers.Add('X-Content-Type-Options', 'nosniff')
    $r.Headers.Add('Referrer-Policy', 'no-referrer')
    if ($csp) { $r.Headers.Add('Content-Security-Policy', $csp) }
    $r.ContentLength64 = $b.Length
    $r.OutputStream.Write($b, 0, $b.Length)
    $r.OutputStream.Close()
}

function Send-Json($ctx, $obj, [int]$code = 200) {
    Send-Reply $ctx (ConvertTo-Json -InputObject $obj -Compress -Depth 8) 'application/json' $code ''
}
function Send-Err($ctx, [string]$err, [int]$code = 409) { Send-Json $ctx @{ err = $err } $code }

function Get-State {
    $env:Path = Get-KitFreshPath
    $node = Get-KitNode
    $wr = Get-KitWrangler
    $records = Get-KitRecords $kit
    $projects = @()
    foreach ($p in (Get-KitProjects $kit)) {
        $rec = $records[$p.name]
        $url = ''; $when = ''; $worker = ''
        if ($rec) { $url = [string]$rec.url; $when = [string]$rec.when; $worker = [string]$rec.name }
        $projects += @{ name = $p.name; type = $p.type; url = $url; when = $when; published = [bool]$rec; worker = $worker; old = [bool]($rec -and $rec.stale) }
    }
    $auth = $script:auth
    if (-not $auth) { $auth = @{ known = $false; loggedIn = $false; email = ''; accounts = @() } }
    $act = ''; $id = 0
    if ($script:run) { $act = $script:run.act; $id = $script:run.id }
    return @{
        node = @{ version = $node.version; ok = $node.ok; min = [string]$script:KitMinNode }
        wrangler = $(if ($wr) { @{ version = $wr.version } } else { $null })
        auth = $auth; account = $script:account; projects = @($projects)
        running = (Test-Running); act = $act; runId = $id; kitDir = $kit
    }
}

# 공용 검사에 대시보드의 조건(목록에 있는 프로젝트 · 올바른 이름)을 더합니다.
function Get-ProjectFacts([string]$project) {
    $dir = Resolve-KitProject $kit $project
    if (-not $dir) { return @{ err = 'project' } }
    $facts = Get-KitProjectCheck $dir $PSScriptRoot
    if (-not $facts.err -and -not (Test-KitName $facts.name)) { return @{ err = 'name' } }
    return $facts
}

function Handle-Run($ctx, $body) {
    $act = [string]$body.act
    if (Test-Running) { Send-Err $ctx 'busy'; return }
    Complete-Run
    $env:Path = Get-KitFreshPath
    $node = Get-KitNode
    $base = Get-KitProjectsDir $kit
    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $acc = [string]$body.account
    if ($acc) {
        $known = @($script:auth.accounts | ForEach-Object { $_.id })
        if ($acc -cnotmatch '^[0-9a-f]{32}\z' -or $known -cnotcontains $acc) { Send-Err $ctx 'account' 400; return }
        if ($acc -cne $script:account) { $script:account = $acc; $script:checked = @{} }
    }

    if ($act -ceq 'install-node') {
        $line = New-Line $ps '' ('-NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $PSScriptRoot 'install_node.ps1') + '"')
        if (Start-Run $act @($line) $env:SystemRoot $null) { Send-Json $ctx @{ ok = $true } } else { Send-Err $ctx 'busy' }
        return
    }
    if (-not $node.ok) { Send-Err $ctx 'node'; return }

    if ($act -ceq 'install-wrangler') {
        $npm = Get-KitNpmJs
        if (-not $npm) { Send-Err $ctx 'nonpm'; return }
        $line = New-Line $node.path $npm 'install -g wrangler@latest'
        if (Start-Run $act @($line) $env:SystemRoot $null) { Send-Json $ctx @{ ok = $true } } else { Send-Err $ctx 'busy' }
        return
    }

    $wr = Get-KitWrangler
    if (-not $wr) { Send-Err $ctx 'nowrangler'; return }

    switch -CaseSensitive ($act) {
        'whoami' { $ok = Start-Run $act @(New-Line $node.path $wr.js 'whoami --json') $base $null }
        'logout' { $ok = Start-Run $act @(New-Line $node.path $wr.js 'logout') $base $null }
        'remove-wrangler' {
            $npm = Get-KitNpmJs
            if (-not $npm) { Send-Err $ctx 'nonpm'; return }
            if (-not (($body.confirm -is [bool]) -and $body.confirm)) { Send-Err $ctx 'confirm' 400; return }
            $data = (($body.data -is [bool]) -and $body.data)
            $lines = @()
            if ($data) { $lines += (New-Line $node.path $wr.js 'logout') }
            $lines += (New-Line $node.path $npm 'uninstall -g wrangler')
            $ok = Start-Run $act $lines $env:SystemRoot @{ data = $data }
        }
        'gone' {
            $t = Get-DownTarget ([string]$body.project)
            if ($t.err) { Send-Err $ctx $t.err; return }
            [IO.File]::WriteAllText((Join-Path $WorkDir 'empty.json'), '{}')
            $ok = Start-Run $act @(New-Line $node.path $wr.js ('deployments list --name ' + $t.name + ' --json --config empty.json')) $WorkDir @{ project = $t.project; name = $t.name; account = $t.account }
        }
        { $_ -ceq 'preview' -or $_ -ceq 'deploy' -or $_ -ceq 'exists' -or $_ -ceq 'history' } {
            $f = Get-ProjectFacts ([string]$body.project)
            if ($f.err) { Send-Err $ctx $f.err; return }
            $meta = @{ project = [string]$body.project; name = $f.name; account = (Get-KitAccountId) }
            # 검사한 설정 파일을 그대로 쓰게 합니다(파일 이름은 정해진 세 가지 중 하나).
            $conf = ' --config ' + $f.config
            # 로그아웃이 확인된 상태에서는 올리거나 조회하지 않습니다(연습은 로그인 없이 됩니다).
            if ($act -cne 'preview' -and $script:auth -and $script:auth.known -and -not $script:auth.loggedIn) { Send-Err $ctx 'login'; return }
            if ($act -ceq 'history') { $ok = Start-Run $act @(New-Line $node.path $wr.js ('deployments list --name ' + $f.name + $conf)) $f.dir $meta; break }
            if ($script:auth -and @($script:auth.accounts).Count -gt 1 -and -not $script:account -and $act -cne 'preview') { Send-Err $ctx 'account'; return }
            # 설정 파일의 account_id 는 고른 계정보다 우선하므로, 다르면 진행하지 않습니다.
            if ($f.account -and $act -cne 'preview' -and $f.account -cne (Get-KitAccountId)) { Send-Err $ctx 'accountconfig'; return }
            if ($act -ceq 'exists') { $ok = Start-Run $act @(New-Line $node.path $wr.js ('deployments list --name ' + $f.name + ' --json' + $conf)) $f.dir $meta; break }
            # 연습 배포와 배포는 설정에 적힌 '배포 전 명령'을 실제로 실행하므로 동의가 필요합니다.
            $gate = Get-KitGate $f $act
            if ($gate.block -ceq 'secrets') { Send-Json $ctx @{ err = 'secrets'; files = @($f.secrets) } 409; return }
            if ($gate.block) { Send-Err $ctx $gate.block; return }
            if ($gate.run -and -not (($body.allowBuild -is [bool]) -and $body.allowBuild)) { Send-Json $ctx @{ err = 'build'; command = (Get-KitShownText $f.build); risks = @($f.risks) } 409; return }
            # 연습은 돼도 올리기는 거절될 상태라면 결과에 함께 알립니다.
            if ($act -ceq 'preview') { $meta.warn = (Get-KitGate $f 'deploy').block }
            if ($act -ceq 'preview') { $ok = Start-Run $act @(New-Line $node.path $wr.js ('deploy --dry-run' + $conf)) $f.dir $meta; break }
            # 화면 없이 올리면 Wrangler 가 묻지 않고 도메인을 가져오므로, 여기서 먼저 동의를 받습니다.
            if ($gate.domains -and -not (($body.allowDomain -is [bool]) -and $body.allowDomain)) { Send-Json $ctx @{ err = 'domain'; domains = @($f.domains) } 409; return }
            $rec = (Get-KitRecords $kit)[[string]$body.project]
            # '내가 올린 것'은 방금 확인한 계정과 기록의 계정이 같을 때만 인정합니다.
            $id = Get-KitAccountId
            $fresh = ($script:authAt -and ((Get-Date) - $script:authAt).TotalSeconds -lt 120)
            $own = ($fresh -and $id -and $rec -and -not $rec.stale -and [string]$rec.name -ceq $f.name -and [string]$rec.account -ceq $id)
            if (-not $own -and $script:checked[$f.name] -cne 'free' -and -not (($body.overwrite -is [bool]) -and $body.overwrite)) {
                Send-Json $ctx @{ err = 'check'; state = [string]$script:checked[$f.name]; name = $f.name } 409; return
            }
            # 전에 올린 이름이나 계정과 다르면 예전 주소는 인터넷에 남고, 기록은 새 것으로 바뀝니다.
            $otherName = ($rec -and $rec.name -and [string]$rec.name -cne $f.name)
            $otherAccount = ($rec -and $rec.account -and $id -and [string]$rec.account -cne $id)
            if (($otherName -or $otherAccount) -and -not (($body.allowMove -is [bool]) -and $body.allowMove)) {
                Send-Json $ctx @{ err = 'moved'; oldName = [string]$rec.name; oldUrl = [string]$rec.url; otherAccount = [bool]$otherAccount } 409; return
            }
            $ok = Start-Run $act @(New-Line $node.path $wr.js ('deploy --strict' + $conf)) $f.dir $meta
        }
        default { Send-Err $ctx 'act' 400; return }
    }
    if ($ok) { Send-Json $ctx @{ ok = $true } } else { Send-Err $ctx 'busy' }
}

function Handle-Api($ctx, [string]$path, $req) {
    switch -CaseSensitive ($path) {
        '/api/ping' { Send-Json $ctx @{ ok = $true }; return }
        '/api/bye' { $script:byeAt = Get-Date; Send-Json $ctx @{ ok = $true }; return }
        '/api/state' { Complete-Run; Send-Json $ctx (Get-State); return }
        '/api/log' {
            Complete-Run
            $text = ''; $result = $null; $act = ''; $id = 0; $project = ''
            if ($script:run) {
                $text = Read-LogText $script:run.log
                if ($text.Length -gt 60000) { $text = $text.Substring($text.Length - 60000) }
                $result = $script:run.result; $act = $script:run.act; $id = $script:run.id; $project = [string]$script:run.project
            }
            Send-Json $ctx @{ text = $text; running = (Test-Running); act = $act; id = $id; project = $project; result = $result }; return
        }
    }
    if ($req.HttpMethod -ne 'POST') { Send-Err $ctx 'method' 405; return }
    if ($req.ContentLength64 -gt 8192 -or $req.ContentLength64 -lt 0) { Send-Err $ctx 'size' 413; return }
    $body = $null
    $raw = (New-Object IO.StreamReader($req.InputStream, [Text.Encoding]::UTF8)).ReadToEnd()
    if ($raw) { try { $body = ConvertFrom-Json -InputObject $raw } catch { Send-Err $ctx 'json' 400; return } }

    switch -CaseSensitive ($path) {
        '/api/run' { Handle-Run $ctx $body; return }
        '/api/stop' { Stop-Tree $script:child; Send-Json $ctx @{ ok = $true }; return }
        '/api/new' {
            $why = New-KitProject $kit ([string]$body.kind) ([string]$body.name)
            if ($why) { Send-Err $ctx $why 400 } else { Send-Json $ctx @{ ok = $true } }
            return
        }
        '/api/project' {
            $f = Get-ProjectFacts ([string]$body.project)
            if ($f.err) { Send-Err $ctx $f.err; return }
            Send-Json $ctx @{ name = $f.name; build = $f.build; blocked = $f.blocked; assets = $f.assets; fileCount = $f.fileCount
                files = @($f.files); secrets = @($f.secrets); partial = $f.partial; domains = @($f.domains) }
            return
        }
        '/api/console' {
            $task = [string]$body.task
            $env:Path = Get-KitFreshPath
            $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
            if ($task -ceq 'full') {
                # Start-Process 는 작업 폴더의 [ ] 를 와일드카드로 읽으므로 그대로 읽게 바꿉니다.
                Start-Process -FilePath (Join-Path $kit '고급\RUN.bat') -WorkingDirectory ([Management.Automation.WildcardPattern]::Escape($kit))
                Send-Json $ctx @{ ok = $true }; return
            }
            if (@('login', 'dev', 'delete') -cnotcontains $task) { Send-Err $ctx 'task' 400; return }
            if (-not (Get-KitWrangler)) { Send-Err $ctx 'nowrangler'; return }
            $argLine = '-NoProfile -ExecutionPolicy Bypass -NoExit -File "' + (Join-Path $PSScriptRoot 'console_task.ps1') + '" -Task ' + $task
            if ($task -ceq 'delete') {
                $t = Get-DownTarget ([string]$body.project)
                if ($t.err) { Send-Err $ctx $t.err; return }
                # 되돌릴 수 없으므로 이름을 그대로 입력해야 합니다.
                if (-not (($body.confirm -is [string]) -and $body.confirm -ceq $t.name)) { Send-Err $ctx 'confirm' 400; return }
                # 설정 파일이나 .env 가 대상을 바꾸지 못하게, 빈 작업 폴더와 빈 설정을 씁니다.
                $empty = Join-Path $WorkDir 'empty.json'
                [IO.File]::WriteAllText($empty, '{}')
                # 지울지 묻는 것은 검은 창의 Wrangler 가 합니다(창 뒤에서 돌리면 스스로 '예'를 고릅니다).
                $argLine += ' -Name ' + $t.name + ' -Account ' + $t.account + ' -Config "' + $empty + '"'
            }
            if ($task -ceq 'dev') {
                $project = [string]$body.project
                $f = Get-ProjectFacts $project
                if ($f.err) { Send-Err $ctx $f.err; return }
                # 'dev' 도 설정에 적힌 명령을 실행하므로 같은 동의가 필요합니다.
                if ((Get-KitGate $f 'dev').run -and -not (($body.allowBuild -is [bool]) -and $body.allowBuild)) { Send-Json $ctx @{ err = 'build'; command = (Get-KitShownText $f.build); risks = @($f.risks) } 409; return }
                $argLine += ' -Project "' + $project + '"'
            }
            if ($env:KIT_NO_WINDOW -eq '1') { Send-Json $ctx @{ ok = $true }; return }
            Start-Process -FilePath $ps -ArgumentList $argLine -WorkingDirectory $env:SystemRoot
            Send-Json $ctx @{ ok = $true }; return
        }
        '/api/open' {
            switch -CaseSensitive ([string]$body.kind) {
                'edit' {
                    $d = Resolve-KitProject $kit ([string]$body.project)
                    if (-not $d) { Send-Err $ctx 'project'; return }
                    $file = Get-KitEditFile $d $PSScriptRoot
                    if (-not $file) { Send-Err $ctx 'nofile' 404; return }
                    # 메모장은 파일을 실행하지 않고 글로만 엽니다.
                    if ($env:KIT_NO_WINDOW -ne '1') { Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\notepad.exe') -ArgumentList ('"' + $file + '"') }
                    Send-Json $ctx @{ ok = $true; file = $file.Substring([IO.Path]::GetFullPath($d).TrimEnd('\').Length + 1) }; return
                }
                'folder' {
                    $d = Get-KitProjectsDir $kit
                    if ([string]$body.project) { $d = Resolve-KitProject $kit ([string]$body.project) }
                    if (-not $d) { Send-Err $ctx 'project'; return }
                    Start-Process -FilePath 'explorer.exe' -ArgumentList ('"' + $d + '"')
                }
                'site' {
                    $rec = (Get-KitRecords $kit)[[string]$body.project]
                    $u = ''
                    if ($rec) { $u = [string]$rec.url }
                    if ($u -notmatch '^https://[A-Za-z0-9.-]+\.[A-Za-z]{2,}(/[^\s"<>]*)?\z') { Send-Err $ctx 'nourl' 404; return }
                    Start-Process -FilePath $u
                }
                'workers' { Start-Process -FilePath 'https://dash.cloudflare.com/?to=/:account/workers-and-pages' }
                'dashboard' { Start-Process -FilePath 'https://dash.cloudflare.com/' }
                default { Send-Err $ctx 'kind' 400; return }
            }
            Send-Json $ctx @{ ok = $true }; return
        }
        '/api/quit' { $script:quit = $true; Send-Json $ctx @{ ok = $true }; return }
    }
    Send-Err $ctx 'route' 404
}

# 작업 중에는 끝나지 않습니다. 창을 닫아도 작업은 마저 합니다.
function Test-Exit {
    if (Test-Path -LiteralPath (Join-Path $WorkDir 'abort')) { return $true }
    Stop-SlowQuery
    if (Test-Running) { return $false }
    Complete-Run
    if ($script:quit) { return $true }
    $now = Get-Date
    # PC 가 잠들었다 깨면 시계를 다시 잽니다.
    if (($now - $script:lastTick).TotalSeconds -gt 30) { $script:lastPing = $now }
    $script:lastTick = $now
    if (-not $script:connected) {
        if ($script:browserProc -and $script:browserProc.HasExited -and ($now - $script:startedAt).TotalSeconds -gt 8) {
            [IO.File]::WriteAllText((Join-Path $WorkDir 'fail'), 'no-window')
            return $true
        }
        return (($now - $script:startedAt).TotalSeconds -gt 120)
    }
    $idle = ($now - $script:lastPing).TotalSeconds
    if ($script:byeAt -and ($now - $script:byeAt).TotalSeconds -gt 6) { return $true }
    if ($script:browserProc -and $script:browserProc.HasExited -and $idle -gt 15) { return $true }
    return ($idle -gt 300)
}

try {
    $page = [IO.File]::ReadAllText((Join-Path $PSScriptRoot 'dashboard.html'), [Text.Encoding]::UTF8)
    $tb = New-Object byte[] 16
    [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($tb)
    $token = -join ($tb | ForEach-Object { $_.ToString('x2') })
    $port = 0
    for ($i = 0; $i -lt 40 -and -not $script:listener; $i++) {
        $try = Get-Random -Minimum 20000 -Maximum 60000
        $l = New-Object Net.HttpListener
        $l.Prefixes.Add("http://127.0.0.1:$try/")
        try { $l.Start(); $script:listener = $l; $port = $try } catch { $l.Close() }
    }
    if (-not $script:listener) { throw 'no-port' }
    $url = "http://127.0.0.1:$port/?k=$token"
    if (Test-Path -LiteralPath (Join-Path $WorkDir 'abort')) { throw 'aborted' }
    if ($env:KIT_NO_WINDOW -eq '1') {
        # 자동 시험용: 창을 열지 않고 주소만 남깁니다.
        [IO.File]::WriteAllText((Join-Path $WorkDir 'url'), $url)
    } else {
        # msImplicitSignin 끄기: 없으면 Edge 가 Microsoft 계정으로 임시 프로필에 자동 로그인해 동기화합니다.
        $argStr = "--app=$url --user-data-dir=`"$(Join-Path $WorkDir 'profile')`" --no-first-run --no-default-browser-check --disable-features=msImplicitSignin --window-size=1080,900"
        $script:browserProc = Start-Process -FilePath $Browser -ArgumentList $argStr -PassThru
    }
    $script:startedAt = Get-Date

    while ($true) {
        $ar = $script:listener.BeginGetContext($null, $null)
        $got = $false
        while (-not $got) {
            $got = $ar.AsyncWaitHandle.WaitOne(500)
            if (-not $got -and (Test-Exit)) { break }
        }
        if (-not $got) { break }
        $ctx = $script:listener.EndGetContext($ar)
        try {
            $req = $ctx.Request
            $path = $req.Url.AbsolutePath
            $k = $req.QueryString['k']
            if (-not $k) { $k = $req.Headers['X-Kit-Token'] }
            if ($req.Headers['Host'] -cne "127.0.0.1:$port" -or $k -cne $token) {
                Send-Err $ctx 'auth' 403
            } else {
                # 새로고침처럼 bye 뒤에 다시 요청이 오면 창이 살아 있는 것입니다.
                if ($path -cne '/api/bye') { $script:lastPing = Get-Date; $script:byeAt = $null }
                if ($path -ceq '/') {
                    $nonce = [Guid]::NewGuid().ToString('N')
                    $csp = "default-src 'none'; script-src 'nonce-$nonce'; style-src 'unsafe-inline'; img-src data:; connect-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'"
                    Send-Reply $ctx ($page.Replace('__KIT_TOKEN__', $token).Replace('__KIT_NONCE__', $nonce)) 'text/html' 200 $csp
                } elseif ($path.StartsWith('/api/')) {
                    Handle-Api $ctx $path $req
                } else {
                    Send-Reply $ctx '' 'text/plain' 404 ''
                }
                # 화면이 실제로 열린 것을 확인한 뒤에 '성공'을 알립니다.
                if (-not $script:connected) {
                    $script:connected = $true
                    [IO.File]::WriteAllText((Join-Path $WorkDir 'ready'), '1')
                }
            }
        } catch {
            try { Add-Content -LiteralPath (Join-Path $env:TEMP 'sodam-cf-kit-error.txt') -Value ((Get-Date).ToString('s') + ' ' + $_.Exception.Message + ' @ ' + $_.InvocationInfo.PositionMessage) } catch {}
            try { Send-Err $ctx 'server' 500 } catch {}
        }
        if ($script:quit -and -not (Test-Running)) { break }
    }
} catch {
    try { [IO.File]::WriteAllText((Join-Path $WorkDir 'fail'), [string]$_.Exception.Message) } catch {}
} finally {
    try { if ($script:listener) { $script:listener.Stop(); $script:listener.Close() } } catch {}
    try { Stop-Tree $script:child } catch {}
    try { Stop-Tree $script:browserProc } catch {}
    # 로그에는 명령 결과가 남으므로 작업 폴더는 지웁니다. 실패 표시는 시작기가 읽도록 남깁니다.
    if (-not (Test-Path -LiteralPath (Join-Path $WorkDir 'fail'))) {
        try { Start-Sleep -Milliseconds 800; Remove-Item -LiteralPath $WorkDir -Recurse -Force -ErrorAction SilentlyContinue } catch {}
    }
}
