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
  // Every address this deploy would take over. A Custom Domain is moved here without
  // asking, and a plain route puts this Worker in front of whatever is already there.
  const domains = [].concat(config.routes || [], config.route || [])
    .filter(Boolean)
    .map((route) => String(typeof route === 'object' ? route.pattern : route));
  // What `wrangler dev` would do beyond this PC's sandbox.
  const risks = new Set();
  const scan = (value, section) => {
    if (!value || typeof value !== 'object') return;
    if (value.remote === true) risks.add('실제 계정의 데이터에 연결 (' + section + ')');
    if (value.dev && value.dev.plugin) risks.add('내 PC에서 코드를 불러옴: ' + value.dev.plugin.package);
    for (const [key, child] of Object.entries(value)) scan(child, section || key);
  };
  scan(config, '');
  // No local simulator exists for these: `wrangler dev` uses the real account without `remote`.
  const alwaysRemote = ['ai', 'ai_search', 'ai_search_namespaces', 'agent_memory', 'media', 'vpc_services', 'vpc_networks', 'analytics', 'k2'];
  const used = (value) => Boolean(value && Object.keys(value).length);
  for (const key of alwaysRemote) if (used(config[key])) risks.add('실제 계정을 사용하고 요금이 생길 수 있음 (' + key + ')');
  if (used(config.containers)) risks.add('Docker 로 이 프로젝트의 파일을 빌드해 실행 (containers)');
  // A local database connection string can point anywhere.
  const thisPc = (text) => {
    try {
      const url = new URL(text);
      return ['localhost', '127.0.0.1', '[::1]'].includes(url.hostname) && !url.searchParams.has('host');
    } catch { return false; }
  };
  for (const item of config.hyperdrive || []) {
    if (item.localConnectionString && !thisPc(item.localConnectionString)) risks.add('내 PC 밖의 데이터베이스에 직접 연결 (hyperdrive)');
  }
  // Container images are built by preview and publish too. Every local path Wrangler
  // would build from: `image` (a Dockerfile, or else a registry name), its build
  // context, and each entry of the `images` map of a Durable Object container.
  const containers = [].concat(config.containers || []);
  const containerPaths = containers
    .flatMap((item) => {
      const named = Object.values(item.images || {}).flatMap((image) => [image.dockerfile, image.build_context]);
      const main = item.image && fs.existsSync(path.resolve(projectDir, String(item.image))) ? item.image : '';
      return [main, item.image_build_context, ...named];
    })
    .filter(Boolean)
    .map((item) => path.resolve(projectDir, String(item)));
  const facts = {
    domains,
    containers: containers.length > 0,
    containerPaths,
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
