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
const bat = (box, name, steps) => drive(box, process.env.ComSpec, ['/d', '/c', '.\\' + name], steps);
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
  const line = fs.readFileSync(path.join(box.kit, 'INSTALL.bat'), 'latin1').split('\r\n').find((l) => l.startsWith('node -e "'));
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
  const bad = await bat(box, 'UNINSTALL.bat', [['to remove', 'YES'], ['Press ENTER to close', '']]);
  assert.equal(bad.code, 3);
  assert.match(bad.out, /Wrangler was NOT removed/);
  assert.ok(fs.existsSync(data));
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
