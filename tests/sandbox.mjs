// A throwaway copy of the kit with fake `wrangler` and `npm` first on PATH and a fake
// user profile, so tests cannot touch a real Cloudflare account or global install.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const repo = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

export function makeSandbox() {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'cfkit-test-'));
  const kit = path.join(root, 'kit 한글');
  const bin = path.join(root, 'bin');
  const home = path.join(root, 'home');
  const work = path.join(root, 'work');
  // AppData must exist: without it PowerShell writes its cache into the current folder.
  for (const d of [kit, bin, home, work, path.join(home, 'AppData/Local'), path.join(home, 'AppData/Roaming')]) fs.mkdirSync(d, { recursive: true });
  fs.cpSync(path.join(repo, 'lib'), path.join(kit, 'lib'), { recursive: true });
  for (const f of ['RUN.bat', 'INSTALL.bat', 'UNINSTALL.bat']) fs.copyFileSync(path.join(repo, f), path.join(kit, f));
  const write = (p, s) => { fs.mkdirSync(path.dirname(p), { recursive: true }); fs.writeFileSync(p, s); };
  write(path.join(bin, 'wrangler.cmd'), '@node "%~dp0node_modules\\wrangler\\bin\\wrangler.js" %*\r\n');
  write(path.join(bin, 'npm.cmd'), '@node "%~dp0node_modules\\npm\\bin\\npm-cli.js" %*\r\n');
  write(path.join(bin, 'node_modules/npm/bin/npm-cli.js'), `
    const fs = require('fs'), path = require('path'), root = ${JSON.stringify(root)}, args = process.argv.slice(2);
    if (args[0] === 'install' || args[0] === 'uninstall') {
      fs.appendFileSync(path.join(root, 'calls.log'), 'npm ' + args.join(' ') + '\\n');
      if (JSON.parse(fs.readFileSync(path.join(root, 'mode.json'), 'utf8')).npm === 'fail') process.exit(1);
    }`);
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
    if (args[0] === 'logout' && mode.logout === 'fail') process.exit(1);
    if (args[0] === 'whoami') console.log(JSON.stringify({ loggedIn: mode.loggedIn, email: 'tester@example.com', accounts: mode.accounts }));
    else if (args[0] === 'deployments') {
      if (mode.taken === 'error') { console.error('fetch failed: ENOTFOUND api.cloudflare.com'); process.exit(1); }
      if (mode.taken) console.log('[]');
      else { console.error('This Worker does not exist on your account. [code: 10007]'); process.exit(1); }
    } else if (args[0] === 'delete') {
      fs.appendFileSync(path.join(root, 'account.log'), 'delete ' + (process.env.CLOUDFLARE_ACCOUNT_ID || '') + '\\n');
      if (mode.delete === 'fail') { console.error('fetch failed'); process.exit(1); }
      if (mode.delete === 'gone') { console.error('This Worker does not exist on your account. [code: 10007]'); process.exit(1); }
      if (mode.delete === 'cancel') console.log('Nothing was deleted');
      else console.log('Successfully deleted ' + args[1]);
    } else if (args[0] === 'deploy') {
      fs.appendFileSync(path.join(root, 'account.log'), (process.env.CLOUDFLARE_ACCOUNT_ID || '') + '\\n');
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

// Environment for child processes: only the fake tools, Node and Windows on PATH.
export function sandboxEnv(box) {
  const sys = process.env.SystemRoot;
  const env = {
    ...process.env,
    USERPROFILE: box.home, APPDATA: path.join(box.home, 'AppData/Roaming'), LOCALAPPDATA: path.join(box.home, 'AppData/Local'),
    TEMP: box.root, TMP: box.root,
  };
  for (const k of Object.keys(env)) if (k.toUpperCase() === 'PATH') delete env[k];
  env.Path = [box.bin, path.dirname(process.execPath), path.join(sys, 'System32'), path.join(sys, 'System32/WindowsPowerShell/v1.0'), sys].join(';');
  return env;
}
