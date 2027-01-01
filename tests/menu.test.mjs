// The black-window menus (.bat and lib/start.ps1), driven like a person typing,
// against the fake tools in sandbox.mjs. Run: node --test tests/
import test from 'node:test';
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { makeSandbox, sandboxEnv } from './sandbox.mjs';

// steps: [text to wait for, line(s) to type]. Input is sent only when asked for,
// because cmd and PowerShell share it and would otherwise swallow each other's.
// (PowerShell does not print Read-Host prompts when input is piped, so wait for
// the text printed just before them.)
function drive(box, command, args, steps) {
  return new Promise((resolve, reject) => {
    const child = spawn(command, args, { cwd: box.kit, env: sandboxEnv(box), windowsVerbatimArguments: command.endsWith('cmd.exe') });
    let out = '', from = 0, i = 0;
    const feed = () => {
      while (i < steps.length) {
        const at = out.indexOf(steps[i][0], from);
        if (at < 0) return;
        from = at + steps[i][0].length;
        const line = steps[i++][1];
        setTimeout(() => child.stdin.write(line + '\r\n'), 150);
      }
    };
    const onData = (d) => { out += d.toString('latin1'); feed(); };
    child.stdout.on('data', onData);
    child.stderr.on('data', onData);
    const timer = setTimeout(() => { child.kill(); reject(new Error(`stuck at step ${i} (${steps[i]?.[0]}):\n${out.slice(-1500)}`)); }, 60000);
    child.on('close', (code) => { clearTimeout(timer); resolve({ code, out }); });
  });
}
const bat = (box, name, steps) => drive(box, process.env.ComSpec, ['/d', '/c', '.\\고급\\' + name], steps);
const workers = (box, ...p) => path.join(box.kit, 'my-workers', ...p);
const BACK = 'Press ENTER to go back';
const MENU = 'Type a number and press ENTER';

test('RUN.bat: makes a project from the kit template', { timeout: 120000 }, async () => {
  const box = makeSandbox();
  await bat(box, 'RUN.bat', [[MENU, '6'], ['/ Web page', '2\r\nmy-page'], [BACK, ''], [MENU, '0']]);
  assert.ok(fs.existsSync(workers(box, 'my-page/public/index.html')));
  assert.match(fs.readFileSync(workers(box, 'my-page/wrangler.jsonc'), 'utf8'), /"name": "my-page"/);
});

test('RUN.bat: a failed log out is not reported as success', { timeout: 120000 }, async () => {
  const box = makeSandbox();
  box.setMode({ logout: 'fail' });
  const r = await bat(box, 'RUN.bat', [[MENU, '4'], [BACK, ''], [MENU, '0']]);
  assert.match(r.out, /Log out did not finish/);
  assert.doesNotMatch(r.out, /You are now logged out/);
});

test('RUN.bat: deploy stops on secret files and on folders without a config', { timeout: 180000 }, async () => {
  const box = makeSandbox();
  await bat(box, 'RUN.bat', [[MENU, '6'], ['/ Web page', '2\r\nmy-page'], [BACK, ''], [MENU, '0']]);
  fs.writeFileSync(workers(box, 'my-page/public/.env'), 'FAKE=1');
  const secret = await bat(box, 'RUN.bat', [[MENU, '8'], ['Project folder name', 'my-page'], [BACK, ''], [MENU, '0']]);
  assert.match(secret.out, /Secret files would be published/);
  const base = await bat(box, 'RUN.bat', [[MENU, '8'], ['Project folder name', ''], [BACK, ''], [MENU, '0']]);
  assert.match(base.out, /No config file in this folder/);
  assert.doesNotMatch(box.calls(), /^deploy/m);
  fs.rmSync(workers(box, 'my-page/public/.env'));
  await bat(box, 'RUN.bat', [[MENU, '8'], ['Project folder name', 'my-page'], [BACK, ''], [MENU, '0']]);
  assert.match(box.calls(), /^deploy/m);
});

test('RUN.bat: asks before a build command runs, for test and deploy', { timeout: 240000 }, async () => {
  const box = makeSandbox();
  await bat(box, 'RUN.bat', [[MENU, '6'], ['/ Web page', '1\r\nbuilt'], [BACK, ''], [MENU, '0']]);
  fs.writeFileSync(workers(box, 'built/wrangler.jsonc'), JSON.stringify({ name: 'built', build: { command: 'echo build-step' } }));
  for (const [choice, verb] of [['7', 'dev'], ['8', 'deploy']]) {
    const no = await bat(box, 'RUN.bat', [[MENU, choice], ['Project folder name', 'built'], ['trust this project', 'n'], [BACK, ''], [MENU, '0']]);
    assert.match(no.out, /echo build-step/);
    assert.doesNotMatch(box.calls(), new RegExp(`^${verb}`, 'm'));
    await bat(box, 'RUN.bat', [[MENU, choice], ['Project folder name', 'built'], ['trust this project', 'y'], [BACK, ''], [MENU, '0']]);
    assert.match(box.calls(), new RegExp(`^${verb}`, 'm'));
  }
});

test('text menu (lib/start.ps1): test (dev) asks before a build command runs', { timeout: 180000 }, () => {
  const box = makeSandbox();
  const dir = workers(box, 'built');
  fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(path.join(dir, 'wrangler.jsonc'), JSON.stringify({ name: 'built', build: { command: 'echo build-step' } }));
  // 5 = test, folder, answer to the question, Enter to go back, 0 = close.
  const run = (answer) => spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path.join(box.kit, 'lib/start.ps1')],
    { cwd: box.kit, env: sandboxEnv(box), input: ['5', 'built', answer, '', '0'].join('\r\n') + '\r\n', timeout: 90000 });
  run('n');
  assert.doesNotMatch(box.calls(), /^dev/m);
  run('y');
  assert.match(box.calls(), /^dev/m);
});

test('black window check: asks when it cannot read the config, and shows hidden characters', { timeout: 120000 }, () => {
  const box = makeSandbox();
  const check = (dir, task, answer) => spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path.join(box.kit, 'lib/check_deploy.ps1')],
    { cwd: box.kit, env: { ...sandboxEnv(box), KIT_CHECK_DIR: dir, KIT_CHECK_TASK: task }, input: answer + '\r\n', timeout: 60000 });
  const bare = workers(box, 'bare');
  fs.mkdirSync(bare, { recursive: true });
  assert.equal(check(bare, 'dev', 'n').status, 1);
  assert.equal(check(bare, 'dev', 'y').status, 0);
  // A local run lets the project's code read its assets folder, so an outside one needs consent.
  fs.writeFileSync(path.join(bare, 'wrangler.jsonc'), JSON.stringify({ name: 'bare', assets: { directory: '../..' } }));
  assert.equal(check(bare, 'dev', 'n').status, 1, 'a folder outside the project is not opened without consent');
  assert.equal(check(bare, 'dev', 'y').status, 0);
  fs.writeFileSync(path.join(bare, 'wrangler.jsonc'), 'not json');
  assert.equal(check(bare, 'dev', '').status, 1);
  fs.writeFileSync(path.join(bare, 'wrangler.jsonc'), JSON.stringify({ name: 'bare', build: { command: 'evil\u001b[2K\u202eecho' } }));
  const out = check(bare, 'deploy', 'n').stdout.toString('utf8');
  assert.ok(out.includes('evil\\u001b[2K\\u202eecho'), out);
  assert.ok(!out.includes('\u001b') && !out.includes('\u202e'));
});

test('INSTALL.bat: installs, then opens the dashboard; reports a failed install', { timeout: 120000 }, async () => {
  const box = makeSandbox();
  fs.writeFileSync(path.join(box.kit, 'lib/open_dashboard.ps1'), 'Set-Content -LiteralPath (Join-Path $PSScriptRoot "opened") -Value 1\nexit 0\n');
  const ok = await bat(box, 'INSTALL.bat', []);
  assert.equal(ok.code, 0);
  assert.ok(fs.existsSync(path.join(box.kit, 'lib/opened')));
  assert.match(box.calls(), /^npm install -g wrangler@latest$/m);
  box.setMode({ npm: 'fail' });
  const bad = await bat(box, 'INSTALL.bat', [['Press ENTER to close', '']]);
  assert.equal(bad.code, 3);
});

test('INSTALL.bat: the version check accepts 22.19 and later only', () => {
  const box = makeSandbox();
  const line = fs.readFileSync(path.join(box.kit, '고급/INSTALL.bat'), 'latin1').split('\r\n').find((l) => l.startsWith('node -e "'));
  const code = line.slice('node -e "'.length, -1);
  for (const [version, status] of [['18.20.0', 1], ['22.18.9', 1], ['22.19.0', 0], ['24.0.0', 0]]) {
    const r = spawnSync(process.execPath, ['-e', `Object.defineProperty(process.versions,'node',{value:'${version}'});${code}`]);
    assert.equal(r.status, status, version);
  }
});

test('UNINSTALL.bat: a failed removal is reported and login data is kept', { timeout: 120000 }, async () => {
  const box = makeSandbox();
  const data = path.join(box.home, '.wrangler');
  fs.mkdirSync(data);
  box.setMode({ npm: 'fail' });
  const bad = await bat(box, 'UNINSTALL.bat', [['to remove', 'YES'], ['Type YES', ''], ['Press ENTER to close', '']]);
  assert.equal(bad.code, 3);
  assert.match(bad.out, /Wrangler was NOT removed/);
  assert.ok(fs.existsSync(data));
});

test('UNINSTALL.bat: logs out before removing, and reports login data it could not delete', { timeout: 120000 }, async () => {
  const box = makeSandbox();
  const data = path.join(box.home, '.wrangler');
  fs.mkdirSync(data);
  // A process whose current folder is the data folder keeps Windows from deleting it.
  const holder = spawn(process.execPath, ['-e', 'setInterval(()=>{},1000)'], { cwd: data, stdio: 'ignore' });
  await new Promise((r) => setTimeout(r, 500));
  try {
    const r = await bat(box, 'UNINSTALL.bat', [['to remove', 'YES'], ['Type YES', 'YES'], ['Press ENTER to close', '']]);
    const calls = box.calls();
    assert.ok(calls.indexOf('logout') >= 0 && calls.indexOf('logout') < calls.indexOf('npm uninstall'), calls);
    assert.match(r.out, /could not be deleted/);
    assert.doesNotMatch(r.out, /Saved login data has been removed/);
  } finally {
    const done = new Promise((r) => holder.once('close', r));
    holder.kill();
    await done;
  }
});

// Folder names that cmd or PowerShell would otherwise read as something else.
function moveKit(box, name) {
  const dest = path.join(box.root, name, 'kit');
  fs.mkdirSync(path.dirname(dest), { recursive: true });
  fs.renameSync(box.kit, dest);
  box.kit = dest;
}

test('RUN.bat and INSTALL.bat keep "!" and "&" in the kit path', { timeout: 180000 }, async () => {
  const marked = makeSandbox();
  moveKit(marked, '!mine');
  await bat(marked, 'RUN.bat', [[MENU, '0']]);
  assert.ok(fs.existsSync(workers(marked)));
  assert.ok(!fs.existsSync(path.join(marked.root, 'mine')), 'no folder with the "!" stripped');

  const amp = makeSandbox();
  moveKit(amp, 'a & echo INJECTED_BY_FOLDER_NAME');
  fs.writeFileSync(path.join(amp.kit, 'lib/open_dashboard.ps1'), 'exit 0\n');
  const r = await bat(amp, 'INSTALL.bat', []);
  assert.equal(r.code, 0);
  assert.doesNotMatch(r.out, /^INJECTED_BY_FOLDER_NAME/m);
});

test('RUN.bat: does not deploy when the safety check cannot run', { timeout: 180000 }, async () => {
  const box = makeSandbox();
  await bat(box, 'RUN.bat', [[MENU, '6'], ['/ Web page', '2\r\nmy-page'], [BACK, ''], [MENU, '0']]);
  fs.rmSync(path.join(box.kit, 'lib/check_deploy.ps1'));
  await bat(box, 'RUN.bat', [[MENU, '8'], ['Project folder name', 'my-page'], [BACK, ''], [MENU, '0']]);
  assert.doesNotMatch(box.calls(), /^deploy/m);
});

test('the start file alone (ZIP not extracted) says so and fails', { timeout: 60000 }, async () => {
  const box = makeSandbox();
  const alone = path.join(box.root, 'alone');
  fs.mkdirSync(alone);
  fs.copyFileSync(new URL('../시작하기.bat', import.meta.url), path.join(alone, '시작하기.bat'));
  box.kit = alone;
  const r = await drive(box, process.env.ComSpec, ['/d', '/c', '.\\시작하기.bat'], [['EXTRACT', '']]);
  assert.equal(r.code, 1);
  assert.match(r.out, /Extract All/);
});

test('text menu (lib/start.ps1): works in a folder with [ ] in its name', { timeout: 120000 }, () => {
  const box = makeSandbox();
  moveKit(box, 'kit [1]');
  fs.mkdirSync(workers(box, 'seen-me'), { recursive: true });
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path.join(box.kit, 'lib/start.ps1')],
    { cwd: box.kit, env: sandboxEnv(box), input: ['5', 'seen-me', 'n', '', '0'].join('\r\n') + '\r\n', timeout: 60000 });
  assert.match(r.stdout.toString('utf8'), /- seen-me/);
  assert.equal(r.stderr.toString('utf8').trim(), '');
});

test('text menu (lib/start.ps1): new project, and a failed deploy says so', { timeout: 180000 }, () => {
  const box = makeSandbox();
  box.setMode({ deploy: 'subdomain' });
  // One PowerShell process reads everything here, so the whole session can be typed ahead:
  // 4 = new project (1 = hello, name), 6 = deploy (folder), 0 = close.
  const typed = ['4', '1', 'my-hello', '', '6', 'my-hello', '', '0'].join('\r\n') + '\r\n';
  const r = spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path.join(box.kit, 'lib/start.ps1')],
    { cwd: box.kit, env: sandboxEnv(box), input: typed, timeout: 90000 });
  assert.ok(fs.existsSync(workers(box, 'my-hello/src/index.js')));
  assert.match(box.calls(), /^deploy/m);
  assert.equal(r.status, 0);
  const out = r.stdout.toString('utf8');
  assert.match(out, /올리지 못했어요/);
  assert.doesNotMatch(out, /올렸어요/);
});

test('black window deploy: asks before overwriting an existing name', { timeout: 180000 }, () => {
  const box = makeSandbox();
  const dir = workers(box, 'my-hello');
  fs.mkdirSync(dir, { recursive: true });
  fs.writeFileSync(path.join(dir, 'wrangler.jsonc'), JSON.stringify({ name: 'my-hello' }));
  const check = (answer) => spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path.join(box.kit, 'lib/check_deploy.ps1')],
    { cwd: box.kit, env: { ...sandboxEnv(box), KIT_CHECK_DIR: dir, KIT_CHECK_TASK: 'deploy' }, input: answer + '\r\n', timeout: 60000 });
  assert.equal(check('').status, 0, 'a new name needs no question');
  const config = path.join(dir, 'wrangler.jsonc');
  const original = fs.readFileSync(config, 'utf8');
  fs.writeFileSync(config, JSON.stringify({ name: path.basename(dir), assets: { directory: '../..' } }));
  assert.equal(check('y').status, 1, 'a folder outside the project is never published');
  fs.writeFileSync(config, original);
  for (const taken of [true, 'error']) {
    box.setMode({ taken });
    assert.equal(check('').status, 1, String(taken));
    assert.equal(check('n').status, 1, String(taken));
    assert.equal(check('y').status, 0, String(taken));
  }
  // Published from this kit with the same account: no question. Another account: ask.
  const record = (account) => fs.writeFileSync(workers(box, '.published.json'), JSON.stringify({ 'my-hello': { name: 'my-hello', account } }));
  box.setMode({ taken: true });
  record('a'.repeat(32));
  assert.equal(check('').status, 0);
  record('b'.repeat(32));
  assert.equal(check('').status, 1);
});

test('black window removal: runs only where Wrangler can ask, with the pinned account', { timeout: 120000 }, () => {
  const box = makeSandbox();
  const config = path.join(box.work, 'empty.json');
  fs.mkdirSync(box.work, { recursive: true });
  fs.writeFileSync(config, '{}');
  const id = 'a'.repeat(32);
  const deletes = () => box.calls().split('\n').filter((l) => l.startsWith('delete'));
  const args = (name) => ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', 'lib\\console_task.ps1', '-Task', 'delete', '-Name', name, '-Account', id, '-Config', config];
  // Redirected input or output: Wrangler would answer its own questions with yes.
  spawnSync('powershell.exe', args('my-hello'), { cwd: box.kit, env: sandboxEnv(box), input: '', timeout: 60000 });
  assert.deepEqual(deletes(), []);
  // A real (minimized) console window of its own.
  const inWindow = (name) => spawnSync(process.env.ComSpec, ['/d', '/c', `start "" /min /wait powershell.exe -NoProfile -ExecutionPolicy Bypass -File lib\\console_task.ps1 -Task delete -Name ${name} -Account ${id} -Config "${config}"`],
    { cwd: box.kit, env: sandboxEnv(box), windowsVerbatimArguments: true, timeout: 60000 });
  inWindow('Bad_Name');
  assert.deepEqual(deletes(), []);
  inWindow('my-hello');
  assert.deepEqual(deletes(), [`delete my-hello --config ${config}`]);
  assert.match(fs.readFileSync(path.join(box.root, 'account.log'), 'utf8'), new RegExp('delete ' + id));
});

test('black window deploy: asks before connecting an address or building a container', { timeout: 180000 }, () => {
  const box = makeSandbox();
  const dir = workers(box, 'my-hello');
  fs.mkdirSync(dir, { recursive: true });
  const write = (extra) => fs.writeFileSync(path.join(dir, 'wrangler.jsonc'), JSON.stringify({ name: 'my-hello', ...extra }));
  const check = (answer) => spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path.join(box.kit, 'lib/check_deploy.ps1')],
    { cwd: box.kit, env: { ...sandboxEnv(box), KIT_CHECK_DIR: dir, KIT_CHECK_TASK: 'deploy' }, input: answer + '\r\n', timeout: 60000 });
  write({ route: 'www.example.com/*' });
  assert.equal(check('n').status, 1, 'an address is not connected without consent');
  const yes = check('y');
  assert.equal(yes.status, 0);
  assert.ok(yes.stdout.toString('utf8').includes('www.example.com/*'));
  fs.writeFileSync(path.join(dir, 'Dockerfile'), 'FROM scratch\n');
  write({ containers: [{ class_name: 'C', image: './Dockerfile' }] });
  assert.equal(check('n').status, 1, 'a container is not built without consent');
  assert.equal(check('y').status, 0);
  fs.writeFileSync(workers(box, 'Dockerfile'), 'FROM scratch\n');
  write({ containers: [{ class_name: 'C', image: '../Dockerfile' }] });
  assert.equal(check('y').status, 1, 'a Dockerfile outside the project is never built');
});

test('only one file to double-click at the top, and every launcher path exists', () => {
  const repo = path.join(import.meta.dirname, '..');
  assert.deepEqual(fs.readdirSync(repo).filter((f) => f.endsWith('.bat')), ['시작하기.bat']);
  const start = fs.readFileSync(path.join(repo, 'lib/start.ps1'), 'utf8');
  const server = fs.readFileSync(path.join(repo, 'lib/cf_server.ps1'), 'utf8');
  const targets = [...start.matchAll(/Open-Bat '([^']+)'/g), ...server.matchAll(/Join-Path \$kit '([^']+\.bat)'/g)].map((m) => m[1]);
  assert.equal(targets.length, 5);
  for (const t of targets) assert.ok(fs.existsSync(path.join(repo, ...t.split('\\'))), t);
});

test('the advanced menus keep projects at the top of the kit, not inside 고급', { timeout: 120000 }, async () => {
  const box = makeSandbox();
  await bat(box, 'RUN.bat', [[MENU, '6'], ['/ Web page', '2\r\nmy-page'], [BACK, ''], [MENU, '0']]);
  assert.ok(fs.existsSync(workers(box, 'my-page')));
  assert.ok(!fs.existsSync(path.join(box.kit, '고급/my-workers')));
});
