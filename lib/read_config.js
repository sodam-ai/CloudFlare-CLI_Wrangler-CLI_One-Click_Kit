// Reads a project's Wrangler config with Wrangler's own reader and prints
// the few facts the dashboard needs. Usage: node read_config.js <wranglerDir> <configFile>
// The caller picks the file and later passes the same one to `--config`.
'use strict';
const fs = require('fs');
const path = require('path');

const [wranglerDir, file] = process.argv.slice(2);
if (!file || !fs.existsSync(file)) process.exit(2);
const projectDir = path.dirname(file);

try {
  const { unstable_readConfig } = require(wranglerDir);
  const config = unstable_readConfig({ config: file }, { hideWarnings: true });
  // Custom Domains: a deploy without a terminal moves them here without asking.
  const domains = [].concat(config.routes || [], config.route || [])
    .filter((route) => route && typeof route === 'object' && route.custom_domain)
    .map((route) => String(route.pattern));
  // What `wrangler dev` would do beyond this PC's sandbox.
  const risks = new Set();
  const scan = (value, section) => {
    if (!value || typeof value !== 'object') return;
    if (value.remote === true) risks.add('실제 계정의 데이터에 연결 (' + section + ')');
    if (value.dev && value.dev.plugin) risks.add('내 PC에서 코드를 불러옴: ' + value.dev.plugin.package);
    for (const [key, child] of Object.entries(value)) scan(child, section || key);
  };
  scan(config, '');
  const facts = {
    domains,
    risks: [...risks],
    name: config.name || '',
    assetsDir: config.assets && config.assets.directory ? path.resolve(projectDir, config.assets.directory) : '',
    build: config.build && config.build.command ? String(config.build.command) : '',
    main: config.main ? String(config.main) : '',
    legacySite: Boolean(config.site && config.site.bucket),
    accountId: config.account_id ? String(config.account_id) : '',
  };
  process.stdout.write('\nKITCONFIG:' + Buffer.from(JSON.stringify(facts), 'utf8').toString('base64') + '\n');
} catch (error) {
  process.stderr.write(String((error && error.message) || error));
  process.exit(3);
}
