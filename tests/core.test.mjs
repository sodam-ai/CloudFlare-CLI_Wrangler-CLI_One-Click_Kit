// Shared PowerShell logic (lib/cf_core.ps1). Run: node --test tests/core.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { makeSandbox, sandboxEnv } from './sandbox.mjs';

const ps = path.join(process.env.SystemRoot, 'System32/WindowsPowerShell/v1.0/powershell.exe');

function runPs(box, script) {
  const file = path.join(box.root, 'probe.ps1');
  fs.writeFileSync(file, '\ufeff' + "$ErrorActionPreference = 'Stop'\r\n. '" + path.join(box.kit, 'lib/cf_core.ps1') + "'\r\n" + script);
  return execFileSync(ps, ['-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', file], { env: sandboxEnv(box), cwd: box.root, encoding: 'utf8' }).trim();
}

const missingDrive = 'QZYXW'.split('').find((d) => !fs.existsSync(d + ':\\'));

test('one broken PATH entry does not stop the search', () => {
  const box = makeSandbox();
  const old = path.join(box.root, 'old');
  const fresh = path.join(box.root, 'new');
  for (const d of [old, fresh]) { fs.mkdirSync(d); fs.writeFileSync(path.join(d, 'probe-tool.exe'), ''); }
  const out = runPs(box, `
    $env:Path = '${missingDrive}:\\gone;relative;bad|<>chars;"${old}"'
    Find-KitFile 'probe-tool.exe'
    [string](Find-KitFile 'not-there.exe')
    $env:Path = Get-KitPathWithNewNode '${fresh};C:\\Other'
    Find-KitFile 'probe-tool.exe'
  `);
  const lines = out.split(/\r?\n/).filter(Boolean);
  assert.deepEqual(lines, [path.join(old, 'probe-tool.exe'), path.join(fresh, 'probe-tool.exe')]);
});

test('a warning from Node does not break reading the config', () => {
  const box = makeSandbox();
  const lib = path.join(box.bin, 'node_modules/wrangler/index.js');
  fs.writeFileSync(lib, "process.stderr.write('DeprecationWarning: something\\n');\n" + fs.readFileSync(lib, 'utf8'));
  const project = path.join(box.root, 'p');
  fs.mkdirSync(project);
  fs.writeFileSync(path.join(project, 'wrangler.jsonc'), '{ "name": "warned" }');
  const out = runPs(box, `
    $c = Get-KitConfig (Get-KitNode) (Get-KitWrangler) '${project}' '${path.join(box.kit, 'lib')}'
    [string]$c.name
  `);
  assert.equal(out, 'warned');
});

test('a local run asks for every setting that reaches past this PC', () => {
  const box = makeSandbox();
  const project = path.join(box.root, 'p');
  fs.mkdirSync(project);
  const file = path.join(project, 'wrangler.jsonc');
  const risksOf = (config) => {
    fs.writeFileSync(file, JSON.stringify(config));
    const out = execFileSync(process.execPath, [path.join(box.kit, 'lib/read_config.js'), path.join(box.bin, 'node_modules/wrangler'), file], { encoding: 'utf8' });
    return JSON.parse(Buffer.from(/KITCONFIG:(\S+)/.exec(out)[1], 'base64').toString('utf8')).risks.join(' | ');
  };
  // No local simulator exists for these, so `remote` is not needed to use the real account.
  for (const key of ['ai', 'media']) assert.match(risksOf({ [key]: { binding: 'X' } }), new RegExp(`\\(${key}\\)`), key);
  for (const key of ['ai_search', 'ai_search_namespaces', 'agent_memory', 'vpc_services', 'vpc_networks']) assert.match(risksOf({ [key]: [{ binding: 'X' }] }), new RegExp(`\\(${key}\\)`), key);
  assert.match(risksOf({ containers: [{ class_name: 'C', image: './Dockerfile' }] }), /Docker/);
  const db = (url) => ({ hyperdrive: [{ binding: 'H', id: 'x', localConnectionString: url }] });
  assert.match(risksOf(db('postgres://db.example.com:5432/app')), /hyperdrive/);
  assert.match(risksOf(db('postgres://localhost@db.example.com/app')), /hyperdrive/);
  assert.equal(risksOf(db('postgres://127.0.0.1:5432/app')), '');
  assert.equal(risksOf({ kv_namespaces: [{ binding: 'K', id: 'x' }], ai_search: [], vpc_services: [] }), '', 'plain local settings do not ask');
});
