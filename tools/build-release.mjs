#!/usr/bin/env node
/**
 * 发布构建：产出 Release 的两个附件（HAP + App Pack），默认优先取未签名产物。
 *
 * 用法（仓库根或 paint 均可用）：
 *   node tools/build-release.mjs
 *
 * 说明：
 * - 走产品级构建 `devecocli build --product <name>`，一次产出 HAP 与 .app；
 * - 附件优先选 `*-unsigned.*`：签名包只对签名机器上已注册的调试设备有效，
 *   对外分发必须让使用者用自己的证书签名；
 * - 版本号取自 AppScope/app.json5（日期制 YY.MM.DD.NNN），发布标签 = v<versionName>。
 */
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const projectRoot = path.resolve(here, '..');

/** 从 build-profile.json5（JSON5，含注释）中提取 products 数组的产品名 */
function productNames(raw) {
  const start = raw.indexOf('"products"');
  if (start < 0) return [];
  const open = raw.indexOf('[', start);
  if (open < 0) return [];
  let depth = 0;
  let end = -1;
  for (let i = open; i < raw.length; i++) {
    const ch = raw[i];
    if (ch === '[') depth++;
    else if (ch === ']') {
      depth--;
      if (depth === 0) { end = i; break; }
    }
  }
  if (end < 0) return [];
  const section = raw.slice(open, end);
  const names = [];
  const re = /"name"\s*:\s*"([^"]+)"/g;
  let m;
  while ((m = re.exec(section)) !== null) names.push(m[1]);
  return names;
}

let products = ['default'];
let hasSigningConfigs = false;
const profilePath = path.join(projectRoot, 'build-profile.json5');
if (fs.existsSync(profilePath)) {
  const raw = fs.readFileSync(profilePath, 'utf8');
  hasSigningConfigs = /"signingConfigs"\s*:\s*\[\s*\{/.test(raw);
  const names = productNames(raw);
  if (names.length > 0) products = names;
}
const product = products.includes('release') ? 'release' : products[0];

let versionName = 'unknown';
try {
  const appJson = fs.readFileSync(path.join(projectRoot, 'AppScope/app.json5'), 'utf8');
  const m = appJson.match(/"versionName"\s*:\s*"([^"]+)"/);
  if (m) versionName = m[1];
} catch { /* 打印用 */ }

/** 目录里取最新文件；优先未签名（publishing=true） */
function newestFile(dir, ext, preferUnsigned) {
  if (!fs.existsSync(dir)) return null;
  let files = fs.readdirSync(dir)
    .filter((f) => f.toLowerCase().endsWith(ext))
    .map((f) => ({ full: path.join(dir, f), mtime: fs.statSync(path.join(dir, f)).mtimeMs }));
  if (files.length === 0) return null;
  if (preferUnsigned) {
    const unsigned = files.filter((f) => /unsigned/i.test(path.basename(f.full)));
    if (unsigned.length > 0) files = unsigned;
  }
  files.sort((a, b) => b.mtime - a.mtime);
  return files[0].full;
}

const command = `devecocli build --product ${product}`;
console.log(`build-release: ${command}  (cwd ${projectRoot})`);
console.log(`build-release: version ${versionName}, product ${product}${hasSigningConfigs ? '(含本机签名配置)' : ''}`);

const result = spawnSync(command, { cwd: projectRoot, stdio: 'inherit', shell: true });
if (result.error) {
  console.error(`\nbuild could not start: ${result.error.message}`);
  process.exit(1);
}
if (result.status !== 0) {
  console.error(`\nbuild FAILED (exit ${result.status})`);
  process.exit(result.status === null ? 1 : result.status);
}

const hap = newestFile(path.join(projectRoot, `entry/build/${product}/outputs/default`), '.hap', true);
const app = newestFile(path.join(projectRoot, `build/outputs/${product}`), '.app', true);
if (!hap) {
  console.error(`\n构建成功但找不到 HAP: entry/build/${product}/outputs/default`);
  process.exit(1);
}
if (!app) {
  console.error(`\n构建成功但找不到 App Pack: build/outputs/${product}`);
  process.exit(1);
}

const size = (f) => `${(fs.statSync(f).size / 1024 / 1024).toFixed(2)} MB`;
const isUnsigned = (f) => /unsigned/i.test(path.basename(f));
console.log('\n发布产物（两个附件都上传）:');
console.log(`  HAP  ${hap}  (${size(hap)}, ${isUnsigned(hap) ? '未签名' : '签名'})`);
console.log(`  APP  ${app}  (${size(app)}, ${isUnsigned(app) ? '未签名' : '签名'})`);
if (!isUnsigned(hap) || !isUnsigned(app)) {
  console.log('\n⚠️ 存在签名产物：签名只对签名机器上已注册的调试设备有效，建议改用未签名包发布。');
} else {
  console.log('\nℹ️ 未签名包：使用者需用 DevEco Studio 自动签名或本地证书签名后安装。');
}
console.log(`\n发布标签: v${versionName}`);
