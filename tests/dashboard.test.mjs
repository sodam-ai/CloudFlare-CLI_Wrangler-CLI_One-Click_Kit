// Dashboard server tests. A fake Wrangler and npm sit first on PATH, so nothing
// here can touch a real Cloudflare account. Run: node --test tests/dashboard.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const repo = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

export function makeSandbox() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'cfkit-test-'));
  const kit = path.join(root, 'kit 한글');
  const bin = path.join(root, 'bin');
  const home = path.join(root, 'home');
  const work = path.join(root, 'work');
  for (const d of [kit, bin, home, work]) fs.mkdirSync(d, { recursive: true });
  fs.cpSync(path.join(repo, 'lib'), path.join(kit, 'lib'), { recursive: true });
  const write = (p, s) => { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, s); };
  write(path.join(bin, 'wrangler.cmd'), '@exit /b 1\r\n');
  write(path.join(bin, 'npm.cmd'), '@exit /b 1\r\n');
  write(path.join(bin, 'node_modules/npm/bin/npm-cli.js'), 'console.log("fake npm", process.argv.slice(2).join(" "));\n');
  write(path.join(bin, 'node_modules/wrangler/package.json'), '{"name":"wrangler","version":"9.9.9","main":"index.js"}');
  write(path.join(bin, 'node_modules/wrangler/index.js'), `
    const fs = require('fs'), path = require('path');
    exports.unstable_readConfig = ({ config }) => {
      const c = JSON.parse(fs.readFileSync(config, 'utf8').split('\\n').filter(l => !l.trim().startsWith('//')).join('\\n'));
      return c;
    };`);
  write(path.join(bin, 'node_modules/wrangler/bin/wrangler.js'), `
    const fs = require('fs'), path = require('path');
    const args = process.argv.slice(2), root = ${JSON.stringify(root)};
    fs.appendFileSync(path.join(root, 'calls.log'), args.join(' ') + '\\n');
    const mode = JSON.parse(fs.readFileSync(path.join(root, 'mode.json'), 'utf8'));
    if (args[0] === 'whoami') console.log(JSON.stringify({ loggedIn: mode.loggedIn, email: 'tester@example.com', accounts: mode.accounts }));
    else if (args[0] === 'deployments') {
      if (mode.taken) console.log('[]');
      else { console.error('This Worker does not exist on your account. [code: 10007]'); process.exit(1); }
    } else if (args[0] === 'deploy') {
      if (mode.deploy === 'subdomain') { console.error('You need to register a workers.dev subdomain'); process.exit(1); }
      if (mode.deploy === 'ok') fs.appendFileSync(process.env.WRANGLER_OUTPUT_FILE_PATH,
        JSON.stringify({ type: 'deploy', version: 1, targets: ['https://my-hello.tester.workers.dev'] }) + '\\n');
      console.log('done');
    }`);
  const setMode = (m) => write(path.join(root, 'mode.json'), JSON.stringify({ loggedIn: true, accounts: [{ id: 'a'.repeat(32), name: 'one' }], taken: false, deploy: 'ok', ...m }));
  setMode({});
  const calls = () => (fs.existsSync(path.join(root, 'calls.log')) ? fs.readFileSync(path.join(root, 'calls.log'), 'utf8') : '');
  return { root, kit, bin, home, work, setMode, calls };
}

export async function startServer(box) {
  const sys = process.env.SystemRoot;
  const env = {
    ...process.env,
    KIT_NO_WINDOW: '1',
    USERPROFILE: box.home, APPDATA: box.home, LOCALAPPDATA: box.home, TEMP: box.root, TMP: box.root,
  };
  delete env.PATH;
  env.Path = [box.bin, path.dirname(process.execPath), path.join(sys, 'System32'), sys].join(';');
  const ps = path.join(sys, 'System32/WindowsPowerShell/v1.0/powershell.exe');
  const child = spawn(ps, ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path.join(box.kit, 'lib/cf_server.ps1'), '-WorkDir', box.work], { env, stdio: 'ignore' });
  const urlFile = path.join(box.work, 'url');
  for (let i = 0; i < 150 && !fs.existsSync(urlFile); i++) await new Promise((r) => setTimeout(r, 100));
  const url = new URL(fs.readFileSync(urlFile, 'utf8'));
  const token = url.searchParams.get('k');
  const call = async (route, body) => {
    const res = await fetch(url.origin + route, {
      method: body === undefined ? 'GET' : 'POST',
      headers: { 'X-Kit-Token': token },
      body: body === undefined ? undefined : JSON.stringify(body),
    });
    return { status: res.status, ...(await res.json()) };
  };
  const run = async (body) => {
    const started = await call('/api/run', body);
    if (!started.ok) return started;
    for (let i = 0; i < 200; i++) {
      const log = await call('/api/log');
      if (!log.running && log.result) return log.result;
      await new Promise((r) => setTimeout(r, 100));
    }
    throw new Error('job did not finish');
  };
  return { url, token, child, call, run };
}

const rawStatus = (port, pathName, headers) => new Promise((resolve, reject) => {
  http.get({ host: '127.0.0.1', port, path: pathName, headers }, (res) => { res.resume(); resolve(res.statusCode); }).on('error', reject);
});

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href || process.env.NODE_TEST_CONTEXT) {
  test('dashboard server', { timeout: 240000 }, async (t) => {
    const box = makeSandbox();
    const s = await startServer(box);
    t.after(() => { s.child.kill(); });

    await t.test('refuses a missing or wrong token and a foreign Host', async () => {
      assert.equal(await rawStatus(s.url.port, '/api/state', {}), 403);
      assert.equal(await rawStatus(s.url.port, '/api/state', { 'X-Kit-Token': 'wrong' }), 403);
      assert.notEqual(await rawStatus(s.url.port, '/api/state', { 'X-Kit-Token': s.token, Host: 'evil.example:80' }), 200);
    });

    await t.test('serves the page with a nonce policy', async () => {
      const res = await fetch(s.url.href);
      assert.equal(res.status, 200);
      assert.match(res.headers.get('content-security-policy'), /script-src 'nonce-/);
      assert.doesNotMatch(await res.text(), /__KIT_(TOKEN|NONCE)__/);
    });

    await t.test('reports tool versions', async () => {
      const st = await s.call('/api/state');
      assert.equal(st.wrangler.version, '9.9.9');
      assert.equal(st.node.ok, true);
      assert.deepEqual(st.projects, []);
    });

    await t.test('creates projects and rejects bad names', async () => {
      for (const name of ['Bad Name', '..', 'a&calc', '-x']) assert.equal((await s.call('/api/new', { kind: 'hello', name })).err, 'name');
      assert.equal((await s.call('/api/new', { kind: 'nope', name: 'x' })).err, 'kind');
      assert.equal((await s.call('/api/new', { kind: 'hello', name: 'my-hello' })).ok, true);
      assert.equal((await s.call('/api/new', { kind: 'hello', name: 'my-hello' })).err, 'exists');
    });

    await t.test('rejects unknown actions, projects and methods', async () => {
      assert.equal((await s.run({ act: 'rm -rf', project: 'my-hello' })).err, 'act');
      assert.equal((await s.run({ act: 'deploy', project: '..' })).err, 'project');
      assert.equal((await s.call('/api/console', { task: 'cmd' })).err, 'task');
      assert.equal((await s.call('/api/run')).status, 405);
    });

    await t.test('learns the login state', async () => {
      assert.equal((await s.run({ act: 'whoami' })).ok, true);
      const st = await s.call('/api/state');
      assert.equal(st.auth.loggedIn, true);
    });

    await t.test('will not deploy before checking the name, then deploys and records the address', async () => {
      assert.equal((await s.run({ act: 'deploy', project: 'my-hello' })).err, 'check');
      assert.doesNotMatch(box.calls(), /^deploy/m);
      assert.equal((await s.run({ act: 'exists', project: 'my-hello' })).exists, 'free');
      const done = await s.run({ act: 'deploy', project: 'my-hello' });
      assert.equal(done.ok, true);
      assert.equal(done.url, 'https://my-hello.tester.workers.dev');
      assert.match(box.calls(), /^deploy --strict$/m);
      assert.equal((await s.call('/api/state')).projects[0].url, done.url);
    });

    await t.test('asks before overwriting a name that already exists', async () => {
      box.setMode({ taken: true });
      assert.equal((await s.call('/api/new', { kind: 'hello', name: 'taken-one' })).ok, true);
      assert.equal((await s.run({ act: 'exists', project: 'taken-one' })).exists, 'taken');
      const r = await s.run({ act: 'deploy', project: 'taken-one' });
      assert.equal(r.err, 'check');
      assert.equal(r.state, 'taken');
      assert.equal((await s.run({ act: 'deploy', project: 'taken-one', overwrite: true })).ok, true);
    });

    await t.test('exit code 0 without a deploy result is not success', async () => {
      box.setMode({ deploy: 'silent' });
      assert.equal((await s.run({ act: 'deploy', project: 'my-hello' })).ok, false);
    });

    await t.test('explains a missing workers.dev address', async () => {
      box.setMode({ deploy: 'subdomain' });
      const r = await s.run({ act: 'deploy', project: 'my-hello' });
      assert.equal(r.ok, false);
      assert.equal(r.reason, 'subdomain');
    });

    await t.test('blocks secret files in the public folder', async () => {
      box.setMode({});
      assert.equal((await s.call('/api/new', { kind: 'site', name: 'my-site' })).ok, true);
      fs.writeFileSync(path.join(box.kit, 'my-workers/my-site/public/.env'), 'FAKE=1');
      const before = box.calls();
      const r = await s.run({ act: 'deploy', project: 'my-site', overwrite: true });
      assert.equal(r.err, 'secrets');
      assert.deepEqual(r.files, ['.env']);
      assert.equal(box.calls(), before);
    });

    await t.test('asks before running a build command', async () => {
      const cfg = path.join(box.kit, 'my-workers/my-hello/wrangler.jsonc');
      const c = JSON.parse(fs.readFileSync(cfg, 'utf8').split('\n').filter((l) => !l.trim().startsWith('//')).join('\n'));
      fs.writeFileSync(cfg, JSON.stringify({ ...c, build: { command: 'echo hi' } }));
      for (const act of ['preview', 'deploy']) {
        const r = await s.run({ act, project: 'my-hello' });
        assert.equal(r.err, 'build');
        assert.equal(r.command, 'echo hi');
      }
      assert.equal((await s.run({ act: 'preview', project: 'my-hello', allowBuild: true })).ok, true);
    });

    await t.test('needs confirmation to remove Wrangler', async () => {
      assert.equal((await s.run({ act: 'remove-wrangler' })).err, 'confirm');
    });

    await t.test('stops when asked', async () => {
      const exited = new Promise((r) => s.child.once('exit', r));
      assert.equal((await s.call('/api/quit', {})).ok, true);
      await exited;
    });
  });
}
