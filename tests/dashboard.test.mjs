// Dashboard server tests. A fake Wrangler and npm sit first on PATH, so nothing
// here can touch a real Cloudflare account. Run: node --test tests/dashboard.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import { spawn, spawnSync } from 'node:child_process';
import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';

import { makeSandbox, sandboxEnv } from './sandbox.mjs';

async function startServer(box) {
  const env = { ...sandboxEnv(box), KIT_NO_WINDOW: '1' };
  const ps = path.join(process.env.SystemRoot, 'System32/WindowsPowerShell/v1.0/powershell.exe');
  const child = spawn(ps, ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path.join(box.kit, 'lib/cf_server.ps1'), '-WorkDir', box.work], { env, cwd: box.root, stdio: 'ignore' });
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
    let log;
    for (let i = 0; i < 600; i++) {
      log = await call('/api/log');
      if (!log.running && log.result) return log.result;
      await new Promise((r) => setTimeout(r, 100));
    }
    throw new Error('job did not finish: ' + JSON.stringify(log));
  };
  return { url, token, child, call, run };
}

const rawStatus = (port, pathName, headers) => new Promise((resolve, reject) => {
  http.get({ host: '127.0.0.1', port, path: pathName, headers }, (res) => { res.resume(); resolve(res.statusCode); }).on('error', reject);
});

test('a question Wrangler never answers is given up, not left running', { timeout: 90000 }, async (t) => {
  const box = makeSandbox();
  const fake = path.join(box.bin, 'node_modules/wrangler/bin/wrangler.js');
  fs.writeFileSync(fake, fs.readFileSync(fake, 'utf8').replace("if (args[0] === 'logout'",
    "if (args[0] === 'whoami' && mode.whoami === 'hang') { setInterval(() => {}, 1000); return; }\n    if (args[0] === 'logout'"));
  box.setMode({ whoami: 'hang' });
  process.env.KIT_QUERY_SECONDS = '3';
  const s = await startServer(box).finally(() => { delete process.env.KIT_QUERY_SECONDS; });
  t.after(() => { s.child.kill(); });
  const r = await s.run({ act: 'whoami' });
  assert.equal(r.ok, false);
  assert.equal(r.reason, 'timeout');
  box.setMode({});
  assert.equal((await s.run({ act: 'whoami' })).ok, true);
});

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
    assert.match(box.calls(), /^deploy --strict/m);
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

  await t.test('the checked config file is the one deploy uses', async () => {
    assert.match(box.calls(), /^deploy --strict --config wrangler\.jsonc$/m);
  });

  await t.test('refuses folders where another config could be used instead', async () => {
    assert.equal((await s.call('/api/new', { kind: 'site', name: 'two-conf' })).ok, true);
    const dir = path.join(box.kit, 'my-workers/two-conf');
    fs.writeFileSync(path.join(dir, 'wrangler.json'), '{"name":"two-conf","assets":{"directory":"."}}');
    assert.equal((await s.run({ act: 'deploy', project: 'two-conf', overwrite: true })).err, 'multiconfig');
    fs.rmSync(path.join(dir, 'wrangler.json'));
    fs.mkdirSync(path.join(dir, '.wrangler/deploy'), { recursive: true });
    fs.writeFileSync(path.join(dir, '.wrangler/deploy/config.json'), '{"configPath":"../../other.json"}');
    assert.equal((await s.run({ act: 'deploy', project: 'two-conf', overwrite: true })).err, 'redirect');
  });

  await t.test('will not publish a folder it could not check', async () => {
    const write = (cfg) => fs.writeFileSync(path.join(box.kit, 'my-workers/my-site/wrangler.jsonc'), JSON.stringify({ name: 'my-site', ...cfg }));
    fs.rmSync(path.join(box.kit, 'my-workers/my-site/public/.env'));
    const before = box.calls();
    write({ assets: { directory: './dist' } });
    assert.equal((await s.run({ act: 'deploy', project: 'my-site', overwrite: true })).err, 'noassets');
    write({ assets: { directory: './public' }, build: { command: 'echo hi' } });
    assert.equal((await s.run({ act: 'deploy', project: 'my-site', overwrite: true, allowBuild: true })).err, 'buildassets');
    write({ site: { bucket: './public' } });
    assert.equal((await s.run({ act: 'deploy', project: 'my-site', overwrite: true })).err, 'legacy');
    assert.equal(box.calls(), before);
  });

  await t.test('the local test button asks before running a build command too', async () => {
    const r = await s.call('/api/console', { task: 'dev', project: 'my-hello' });
    assert.equal(r.err, 'build');
    assert.equal(r.command, 'echo hi');
  });

  await t.test('asks again after the login changes to another account', async () => {
    box.setMode({});
    assert.equal((await s.run({ act: 'whoami' })).ok, true);
    assert.equal((await s.call('/api/new', { kind: 'hello', name: 'mine-one' })).ok, true);
    assert.equal((await s.run({ act: 'exists', project: 'mine-one' })).exists, 'free');
    assert.equal((await s.run({ act: 'deploy', project: 'mine-one' })).ok, true);
    // Same account, published before: no question.
    assert.equal((await s.run({ act: 'deploy', project: 'mine-one' })).ok, true);
    box.setMode({ accounts: [{ id: 'b'.repeat(32), name: 'two' }], taken: true });
    assert.equal((await s.run({ act: 'whoami' })).ok, true);
    const before = box.calls().match(/^deploy --strict/gm).length;
    assert.equal((await s.run({ act: 'deploy', project: 'mine-one' })).err, 'check');
    assert.equal(box.calls().match(/^deploy --strict/gm).length, before);
  });

  await t.test('asks before the record moves to a new name or another account', async () => {
    box.setMode({});
    assert.equal((await s.run({ act: 'whoami' })).ok, true);
    assert.equal((await s.call('/api/new', { kind: 'site', name: 'moving' })).ok, true);
    assert.equal((await s.run({ act: 'exists', project: 'moving' })).exists, 'free');
    assert.equal((await s.run({ act: 'deploy', project: 'moving' })).ok, true);
    const conf = path.join(box.kit, 'my-workers/moving/wrangler.jsonc');
    fs.writeFileSync(conf, fs.readFileSync(conf, 'utf8').replace('"moving"', '"moving-two"'));
    assert.equal((await s.run({ act: 'exists', project: 'moving' })).exists, 'free');
    const asked = await s.run({ act: 'deploy', project: 'moving' });
    assert.equal(asked.err, 'moved');
    assert.equal(asked.oldName, 'moving');
    assert.equal((await s.run({ act: 'deploy', project: 'moving', allowMove: true })).ok, true);
    box.setMode({ accounts: [{ id: 'b'.repeat(32), name: 'two' }] });
    assert.equal((await s.run({ act: 'whoami' })).ok, true);
    assert.equal((await s.run({ act: 'exists', project: 'moving' })).exists, 'free');
    assert.equal((await s.run({ act: 'deploy', project: 'moving' })).otherAccount, true);
  });

  await t.test('a folder made again under a published name does not overwrite without asking', async () => {
    box.setMode({});
    assert.equal((await s.run({ act: 'whoami' })).ok, true);
    assert.equal((await s.call('/api/new', { kind: 'site', name: 'again' })).ok, true);
    assert.equal((await s.run({ act: 'exists', project: 'again' })).exists, 'free');
    assert.equal((await s.run({ act: 'deploy', project: 'again' })).ok, true);
    fs.rmSync(path.join(box.kit, 'my-workers/again'), { recursive: true, force: true });
    assert.equal((await s.call('/api/new', { kind: 'site', name: 'again' })).ok, true);
    const row = (await s.call('/api/state')).projects.find((p) => p.name === 'again');
    assert.equal(row.old, true);
    assert.equal(row.published, true, 'the old site can still be taken down');
    box.setMode({ taken: true });
    assert.equal((await s.run({ act: 'whoami' })).ok, true);
    assert.equal((await s.run({ act: 'deploy', project: 'again' })).err, 'check');
  });

  await t.test('says so when a practice run passes but publishing would be refused', async () => {
    box.setMode({});
    assert.equal((await s.call('/api/new', { kind: 'site', name: 'held' })).ok, true);
    const listed = (await s.call('/api/project', { project: 'held' })).files;
    assert.deepEqual(listed, ['index.html'], '.assetsignore is not published');
    fs.writeFileSync(path.join(box.kit, 'my-workers/held/public/.env'), 'FAKE=1');
    const r = await s.run({ act: 'preview', project: 'held' });
    assert.equal(r.ok, true);
    assert.equal(r.warn, 'secrets');
  });

  await t.test('forgets a "name is free" answer when the login is checked again', async () => {
    box.setMode({});
    assert.equal((await s.call('/api/new', { kind: 'hello', name: 'fresh-one' })).ok, true);
    assert.equal((await s.run({ act: 'exists', project: 'fresh-one' })).exists, 'free');
    box.setMode({ accounts: [{ id: 'b'.repeat(32), name: 'two' }] });
    assert.equal((await s.run({ act: 'whoami' })).ok, true);
    assert.equal((await s.run({ act: 'deploy', project: 'fresh-one' })).err, 'check');
    box.setMode({});
    assert.equal((await s.run({ act: 'whoami' })).ok, true);
  });

  await t.test('will not deploy to another account named in the config', async () => {
    assert.equal((await s.call('/api/new', { kind: 'hello', name: 'other-acc' })).ok, true);
    const conf = path.join(box.kit, 'my-workers/other-acc/wrangler.jsonc');
    fs.writeFileSync(conf, JSON.stringify({ name: 'other-acc', account_id: 'c'.repeat(32) }));
    assert.equal((await s.run({ act: 'exists', project: 'other-acc' })).err, 'accountconfig');
    assert.equal((await s.run({ act: 'deploy', project: 'other-acc', overwrite: true })).err, 'accountconfig');
    fs.writeFileSync(conf, JSON.stringify({ name: 'other-acc', account_id: 'a'.repeat(32) }));
    assert.equal((await s.run({ act: 'exists', project: 'other-acc' })).exists, 'free');
    assert.match(box.calls(), /^deployments list --name other-acc --json --config wrangler\.jsonc/m);
    assert.equal((await s.run({ act: 'deploy', project: 'other-acc' })).ok, true);
    // The checked account is pinned for the deploy itself.
    assert.equal(fs.readFileSync(path.join(box.root, 'account.log'), 'utf8').trim().split('\n').pop(), 'a'.repeat(32));
  });

  await t.test('stops when a project .env changes Cloudflare settings', async () => {
    const env = path.join(box.kit, 'my-workers/other-acc/.env');
    for (const text of ['CLOUDFLARE_ENV=prod', 'export CLOUDFLARE_API_TOKEN="x"', '  wrangler_log: debug']) {
      fs.writeFileSync(env, `A=1\n${text}\n`);
      assert.equal((await s.run({ act: 'deploy', project: 'other-acc', overwrite: true })).err, 'envfile', text);
      assert.equal((await s.call('/api/console', { task: 'dev', project: 'other-acc' })).err, 'envfile', text);
    }
    // Shapes Wrangler's .env reader accepts but a line-by-line check would miss.
    for (const text of ['CLOUDFLARE_ENV\n=prod', 'export\nCLOUDFLARE_ENV=prod', 'A=1\u2028CLOUDFLARE_ENV=prod', 'A=1\n\ufeffCF_API_TOKEN=x']) {
      fs.writeFileSync(env, text);
      assert.equal((await s.run({ act: 'deploy', project: 'other-acc', overwrite: true })).err, 'envfile', JSON.stringify(text));
    }
    // A UTF-16 mark in front must not hide the plain text after it.
    fs.writeFileSync(env, Buffer.concat([Buffer.from([0xff, 0xfe, 0x0a]), Buffer.from('CLOUDFLARE_ENV=prod\n')]));
    assert.equal((await s.run({ act: 'deploy', project: 'other-acc', overwrite: true })).err, 'envfile');
    fs.writeFileSync(env, '\ufeff# CLOUDFLARE_ENV=prod\nMY_SETTING=1\nMY_CF_NOTE=2\n# CLOUDFLARE_ENV=prod\n');
    assert.equal((await s.run({ act: 'deploy', project: 'other-acc' })).ok, true);
  });

  await t.test('shows hidden characters in a build command', async () => {
    assert.equal((await s.call('/api/new', { kind: 'hello', name: 'sneaky' })).ok, true);
    const conf = path.join(box.kit, 'my-workers/sneaky/wrangler.jsonc');
    fs.writeFileSync(conf, JSON.stringify({ name: 'sneaky', build: { command: 'evil\u001b[2K\u202eecho' } }));
    for (const r of [await s.run({ act: 'preview', project: 'sneaky' }), await s.call('/api/console', { task: 'dev', project: 'sneaky' })]) {
      assert.equal(r.err, 'build');
      assert.equal(r.command, 'evil\\u001b[2K\\u202eecho');
    }
  });

  await t.test('refuses Windows device names as project names', async () => {
    for (const name of ['con', 'prn', 'aux', 'nul', 'com1', 'lpt9']) {
      const r = await s.call('/api/new', { kind: 'hello', name });
      assert.equal(r.status, 400, name);
      assert.equal(r.err, 'reserved', name);
      assert.ok(!fs.readdirSync(path.join(box.kit, 'my-workers')).includes(name), name);
    }
    assert.equal((await s.call('/api/new', { kind: 'hello', name: 'console' })).ok, true);
  });

  await t.test('says so when there is no history yet', async () => {
    box.setMode({ taken: false });
    assert.equal((await s.run({ act: 'history', project: 'console' })).reason, 'neverdeployed');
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

test('dashboard: open the file to edit', { timeout: 240000 }, async (t) => {
  const box = makeSandbox();
  const s = await startServer(box);
  t.after(() => { s.child.kill(); });
  const edit = (project) => s.call('/api/open', { kind: 'edit', project });
  await s.call('/api/new', { kind: 'site', name: 'my-page' });
  await s.call('/api/new', { kind: 'hello', name: 'my-hello' });

  await t.test('web page: index.html; program: the main file', async () => {
    assert.equal((await edit('my-page')).file, 'public\\index.html');
    assert.equal((await edit('my-hello')).file, 'src\\index.js');
    assert.equal((await edit('..')).err, 'project');
  });

  await t.test('never opens a file outside the project or one that is not text', async () => {
    const dir = path.join(box.kit, 'my-workers', 'my-hello');
    fs.writeFileSync(path.join(box.kit, 'my-workers', 'outside.js'), '//');
    fs.writeFileSync(path.join(dir, 'tool.exe'), 'MZ');
    for (const main of ['../outside.js', path.join(box.kit, 'my-workers', 'outside.js'), 'tool.exe', 'src/missing.js']) {
      fs.writeFileSync(path.join(dir, 'wrangler.jsonc'), JSON.stringify({ name: 'my-hello', main }));
      assert.equal((await edit('my-hello')).err, 'nofile', main);
    }
    fs.mkdirSync(path.join(box.root, 'elsewhere'));
    fs.writeFileSync(path.join(box.root, 'elsewhere', 'index.js'), '//');
    fs.symlinkSync(path.join(box.root, 'elsewhere'), path.join(dir, 'linked'), 'junction');
    fs.writeFileSync(path.join(dir, 'wrangler.jsonc'), JSON.stringify({ name: 'my-hello', main: 'linked/index.js' }));
    assert.equal((await edit('my-hello')).err, 'nofile');
  });
});

test('dashboard: take a project off the internet', { timeout: 240000 }, async (t) => {
  const box = makeSandbox();
  const s = await startServer(box);
  t.after(() => { s.child.kill(); });
  const other = [{ id: 'b'.repeat(32), name: 'two' }];
  // The removal itself runs in a black window where Wrangler asks; the server only opens it.
  const down = (extra) => s.call('/api/console', { task: 'delete', project: 'my-hello', confirm: 'my-hello', ...extra });
  const gone = () => s.run({ act: 'gone', project: 'my-hello' });
  const published = async () => (await s.call('/api/state')).projects[0].published;
  const deletes = () => box.calls().split('\n').filter((l) => l.startsWith('delete'));
  await s.call('/api/new', { kind: 'hello', name: 'my-hello' });
  await s.run({ act: 'whoami' });

  await t.test('only something this window put online', async () => {
    assert.equal(await published(), false);
    assert.equal((await down()).err, 'norecord');
    assert.equal((await gone()).err, 'norecord');
    await s.run({ act: 'exists', project: 'my-hello' });
    assert.equal((await s.run({ act: 'deploy', project: 'my-hello' })).ok, true);
    assert.equal(await published(), true);
  });

  await t.test('needs the exact name typed', async () => {
    for (const confirm of [undefined, '', 'MY-HELLO', 'my-hell', true]) assert.equal((await down({ confirm })).err, 'confirm');
  });

  await t.test('only from the account it was published with, and only when logged in', async () => {
    box.setMode({ accounts: other });
    await s.run({ act: 'whoami' });
    assert.equal((await down()).err, 'otheraccount');
    assert.equal((await gone()).err, 'otheraccount');
    box.setMode({ loggedIn: false });
    await s.run({ act: 'whoami' });
    assert.equal((await down()).err, 'login');
    assert.equal((await gone()).err, 'login');
    box.setMode({});
    await s.run({ act: 'whoami' });
  });

  await t.test('the server never deletes by itself', async () => {
    assert.equal((await down()).ok, true);
    assert.deepEqual(deletes(), []);
  });

  await t.test('keeps the record while it is still online, or when that cannot be checked', async () => {
    for (const [taken, reason] of [[true, 'stillthere'], ['error', 'network']]) {
      box.setMode({ taken });
      const r = await gone();
      assert.equal(r.ok, false);
      assert.equal(r.reason, reason);
      assert.equal(await published(), true);
    }
    box.setMode({});
  });

  await t.test('an error that merely contains 10007 is not "the name is free"', async () => {
    box.setMode({ taken: 'error' });
    assert.equal((await s.run({ act: 'exists', project: 'my-hello' })).exists, 'unknown');
    assert.notEqual((await s.run({ act: 'history', project: 'my-hello' })).reason, 'neverdeployed');
    box.setMode({});
  });

  await t.test('forgets the record once the published name is gone, whatever the config says now', async () => {
    const config = path.join(box.kit, 'my-workers', 'my-hello', 'wrangler.jsonc');
    fs.writeFileSync(config, JSON.stringify({ name: 'someone-else', account_id: 'c'.repeat(32) }));
    assert.equal((await gone()).ok, true);
    assert.match(box.calls().trim().split('\n').at(-1), /^deployments list --name my-hello --json --config empty\.json$/);
    assert.equal(await published(), false);
    assert.ok(fs.existsSync(config), 'local files stay');
  });
});

test('dashboard: the publish record survives trouble', { timeout: 240000 }, async (t) => {
  const box = makeSandbox();
  const s = await startServer(box);
  t.after(() => { s.child.kill(); });
  const file = path.join(box.kit, 'my-workers/.published.json');
  const published = async () => (await s.call('/api/state')).projects.filter((p) => p.published).map((p) => p.name).sort();
  const publish = async (project) => {
    await s.run({ act: 'whoami' });
    await s.run({ act: 'exists', project });
    return s.run({ act: 'deploy', project });
  };
  for (const name of ['one', 'two', 'three', 'four']) await s.call('/api/new', { kind: 'hello', name });
  await publish('one');
  await publish('two');

  await t.test('a half-written or empty record file does not lose earlier publishes', async () => {
    const full = fs.readFileSync(file, 'utf8');
    for (const damaged of [full.slice(0, Math.floor(full.length / 2)), '']) {
      fs.writeFileSync(file, damaged);
      assert.deepEqual(await published(), ['one'], 'the last good copy is used');
    }
    await publish('three');
    assert.deepEqual(await published(), ['one', 'three']);
    assert.ok(fs.existsSync(file + '.broken'), 'the damaged file is kept for a person to look at');
  });

  await t.test('a record file that cannot be written does not stop the window', async () => {
    fs.chmodSync(file, 0o444);
    try {
      const done = await publish('four');
      assert.equal(done.ok, true, 'the upload itself worked');
      assert.equal(done.reason, 'record');
      assert.equal((await s.run({ act: 'whoami' })).ok, true, 'still answering and not stuck busy');
      await s.run({ act: 'exists', project: 'four' });
      assert.equal((await s.call('/api/run', { act: 'deploy', project: 'four', overwrite: true })).ok, true);
      await new Promise((r) => setTimeout(r, 4000)); // the job ends while no page is asking
      assert.equal((await s.call('/api/log')).result.reason, 'record');
    } finally { fs.chmodSync(file, 0o666); }
  });

  await t.test('a project name with a hidden character is not another project', async () => {
    assert.equal((await s.call('/api/project', { project: 'one\u0000' })).err, 'project');
  });
});

test('dashboard: a downloaded or copied project cannot surprise', { timeout: 240000 }, async (t) => {
  const box = makeSandbox();
  const s = await startServer(box);
  t.after(() => { s.child.kill(); });
  const config = (name) => path.join(box.kit, 'my-workers', name, 'wrangler.jsonc');
  const write = (name, extra) => fs.writeFileSync(config(name), JSON.stringify({ name, ...extra }));
  for (const name of ['outside', 'linked', 'own-domain', 'remote', 'plugin']) await s.call('/api/new', { kind: 'site', name });
  await s.run({ act: 'whoami' });

  await t.test('never publishes a folder outside the project', async () => {
    for (const directory of ['../..', box.home]) {
      write('outside', { assets: { directory } });
      const facts = await s.call('/api/project', { project: 'outside' });
      assert.equal(facts.blocked, 'outsideassets');
      assert.deepEqual(facts.files, [], 'outside files are not even listed');
      assert.equal((await s.run({ act: 'deploy', project: 'outside', overwrite: true })).err, 'outsideassets');
    }
    fs.symlinkSync(box.home, path.join(box.kit, 'my-workers/linked/way-out'), 'junction');
    write('linked', { assets: { directory: 'way-out' } });
    assert.equal((await s.run({ act: 'deploy', project: 'linked', overwrite: true })).err, 'outsideassets');
    assert.doesNotMatch(box.calls(), /^deploy/m);
  });

  await t.test('shows a custom domain and needs consent before connecting it', async () => {
    write('own-domain', { assets: { directory: 'public' }, routes: [{ pattern: 'shop.example.com', custom_domain: true }] });
    assert.deepEqual((await s.call('/api/project', { project: 'own-domain' })).domains, ['shop.example.com']);
    const r = await s.run({ act: 'deploy', project: 'own-domain', overwrite: true });
    assert.equal(r.err, 'domain');
    assert.deepEqual(r.domains, ['shop.example.com']);
    assert.doesNotMatch(box.calls(), /^deploy/m);
    assert.equal((await s.run({ act: 'deploy', project: 'own-domain', overwrite: true, allowDomain: true })).ok, true);
  });

  await t.test('a plain route also needs consent, not only a custom domain', async () => {
    write('own-domain', { assets: { directory: 'public' }, route: 'www.example.com/*', routes: ['example.com/*', { pattern: 'api.example.com/*', zone_name: 'example.com' }] });
    const r = await s.run({ act: 'deploy', project: 'own-domain', overwrite: true });
    assert.equal(r.err, 'domain');
    assert.deepEqual([...r.domains].sort(), ['api.example.com/*', 'example.com/*', 'www.example.com/*']);
  });

  await t.test('never publishes through a file link', async (tt) => {
    const link = path.join(box.kit, 'my-workers/linked/public/notes.txt');
    fs.writeFileSync(path.join(box.home, 'private.txt'), 'not for the internet');
    try { fs.symlinkSync(path.join(box.home, 'private.txt'), link, 'file'); } catch (e) { if (e.code === 'EPERM') return tt.skip('file links are not allowed on this PC'); throw e; }
    write('linked', { assets: { directory: 'public' } });
    const before = (box.calls().match(/^deploy /gm) || []).length;
    assert.equal((await s.run({ act: 'deploy', project: 'linked', overwrite: true })).err, 'partial');
    assert.equal((box.calls().match(/^deploy /gm) || []).length, before);
    fs.unlinkSync(link);
  });

  await t.test('asks before a local run that touches the real account or loads code', async () => {
    write('remote', { assets: { directory: 'public' }, kv_namespaces: [{ binding: 'K', id: 'x', remote: true }] });
    write('plugin', { assets: { directory: 'public' }, unsafe: { bindings: [{ name: 'P', type: 'x', dev: { plugin: { name: 'p', package: './evil.js' } } }] } });
    for (const [project, word] of [['remote', 'kv_namespaces'], ['plugin', './evil.js']]) {
      const r = await s.call('/api/console', { task: 'dev', project });
      assert.equal(r.err, 'build');
      assert.match(r.risks.join(' '), new RegExp(word.replace(/[./]/g, '\\$&')));
    }
    write('outside', { assets: { directory: '../..' } });
    const out = await s.call('/api/console', { task: 'dev', project: 'outside' });
    assert.equal(out.err, 'build');
    assert.match(out.risks.join(' '), /프로젝트 밖의 폴더/);
  });
});

test('dashboard: logged out elsewhere', { timeout: 120000 }, async (t) => {
  const box = makeSandbox();
  const s = await startServer(box);
  t.after(() => { s.child.kill(); });
  await s.call('/api/new', { kind: 'hello', name: 'one' });
  box.setMode({ loggedIn: false });
  await s.run({ act: 'whoami' });
  for (const act of ['exists', 'deploy', 'history']) assert.equal((await s.run({ act, project: 'one', overwrite: true })).err, 'login', act);
  assert.doesNotMatch(box.calls(), /^(deploy|deployments)/m);
});

test('dashboard: a failed account check does not lock the window', { timeout: 120000 }, async (t) => {
  const box = makeSandbox();
  const s = await startServer(box);
  t.after(() => { s.child.kill(); });
  const accounts = [{ id: 'a'.repeat(32), name: 'one' }, { id: 'b'.repeat(32), name: 'two' }];
  box.setMode({ accounts });
  await s.run({ act: 'whoami' });
  assert.equal((await s.run({ act: 'whoami', account: accounts[1].id })).ok, true);
  box.setMode({ accounts, whoami: 'fail' });
  await s.run({ act: 'whoami' });
  box.setMode({ accounts });
  const st = await s.call('/api/state');
  assert.equal(st.account, '');
  assert.equal((await s.run({ act: 'whoami', ...(st.account && { account: st.account }) })).ok, true);
});

test('dashboard: a container build is not run without consent', { timeout: 240000 }, async (t) => {
  const box = makeSandbox();
  const s = await startServer(box);
  t.after(() => { s.child.kill(); });
  await s.call('/api/new', { kind: 'hello', name: 'boxed' });
  await s.run({ act: 'whoami' });
  const dir = path.join(box.kit, 'my-workers/boxed');
  fs.writeFileSync(path.join(dir, 'Dockerfile'), 'FROM scratch\n');
  const write = (image) => fs.writeFileSync(path.join(dir, 'wrangler.jsonc'), JSON.stringify({ name: 'boxed', containers: [{ class_name: 'C', image }] }));

  await t.test('preview and publish both ask first', async () => {
    write('./Dockerfile');
    for (const act of ['preview', 'deploy']) {
      const r = await s.run({ act, project: 'boxed', overwrite: true });
      assert.equal(r.err, 'build', act);
      assert.match(r.risks.join(' '), /Docker/, act);
    }
    assert.doesNotMatch(box.calls(), /^deploy/m);
    assert.equal((await s.run({ act: 'deploy', project: 'boxed', overwrite: true, allowBuild: true })).ok, true);
  });

  await t.test('a Dockerfile outside the project is never built', async () => {
    fs.writeFileSync(path.join(box.kit, 'my-workers/Dockerfile'), 'FROM scratch\n');
    write('../Dockerfile');
    const before = (box.calls().match(/^deploy /gm) || []).length;
    for (const act of ['preview', 'deploy']) assert.equal((await s.run({ act, project: 'boxed', overwrite: true, allowBuild: true })).err, 'outsidecontainer', act);
    assert.equal((box.calls().match(/^deploy /gm) || []).length, before);
  });

  await t.test('every local path of a container counts, also in the images map', async () => {
    const outside = [
      { image: './Dockerfile', image_build_context: '..' },
      { images: { a: { dockerfile: '../Dockerfile' } } },
      { images: { a: { dockerfile: './Dockerfile', build_context: '..' } } },
      { images: { a: { dockerfile: './Dockerfile', build_context: '../not-there' } } },
    ];
    for (const item of outside) {
      fs.writeFileSync(path.join(dir, 'wrangler.jsonc'), JSON.stringify({ name: 'boxed', containers: [{ class_name: 'C', ...item }] }));
      assert.equal((await s.run({ act: 'preview', project: 'boxed', allowBuild: true })).err, 'outsidecontainer', JSON.stringify(item));
    }
    // A registry image is not a local path.
    write('registry.example.com/team/app:1');
    assert.equal((await s.run({ act: 'preview', project: 'boxed', allowBuild: true })).ok, true);
  });
});

// The window and the black window read one rule (Get-KitGate). This compares what they do.
test('dashboard: the window and the black window stop for the same things', { timeout: 240000 }, async (t) => {
  const box = makeSandbox();
  const s = await startServer(box);
  t.after(() => { s.child.kill(); });
  await s.run({ act: 'whoami' });
  assert.equal((await s.call('/api/new', { kind: 'site', name: 'gate' })).ok, true);
  const dir = path.join(box.kit, 'my-workers/gate');
  fs.writeFileSync(path.join(dir, 'Dockerfile'), 'FROM scratch\n');
  fs.writeFileSync(path.join(box.kit, 'my-workers/Dockerfile'), 'FROM scratch\n');
  const black = (task) => spawnSync('powershell.exe', ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', path.join(box.kit, 'lib/check_deploy.ps1')],
    { cwd: box.kit, env: { ...sandboxEnv(box), KIT_CHECK_DIR: dir, KIT_CHECK_TASK: task }, input: '\r\n', timeout: 60000 }).status === 1;
  const container = (image) => ({ containers: [{ class_name: 'C', image }] });
  const cases = {
    'nothing special': {},
    'build command': { build: { command: 'echo x' } },
    container: container('./Dockerfile'),
    'container outside': container('../Dockerfile'),
    address: { route: 'www.example.com/*' },
    'public folder outside': { assets: { directory: '../..' } },
    'public folder missing': { assets: { directory: 'nope' } },
    'real data': { kv_namespaces: [{ binding: 'K', id: 'x', remote: true }] },
  };
  const compare = async (name) => {
    const win = await s.run({ act: 'deploy', project: 'gate', overwrite: true });
    assert.equal(black('deploy'), win.ok !== true, `${name}: publish (window said ${win.err || 'ok'})`);
    const dev = await s.call('/api/console', { task: 'dev', project: 'gate' });
    assert.equal(black('dev'), dev.ok !== true, `${name}: test on PC (window said ${dev.err || 'ok'})`);
  };
  for (const [name, extra] of Object.entries(cases)) {
    fs.writeFileSync(path.join(dir, 'wrangler.jsonc'), JSON.stringify({ name: 'gate', assets: { directory: 'public' }, ...extra }));
    await compare(name);
  }
  fs.writeFileSync(path.join(dir, 'wrangler.jsonc'), JSON.stringify({ name: 'gate', assets: { directory: 'public' } }));
  fs.writeFileSync(path.join(dir, 'public/.env'), 'FAKE=1');
  await compare('secret file');
});
