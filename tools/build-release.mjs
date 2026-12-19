#!/usr/bin/env node
/**
 * 发布构建:产出 Release 附件产物并校验(参考 homocalc 方案)。
 *
 * 用法(仓库根或 paint 均可用):
 *   node tools/build-release.mjs
 *
 * 机制:
 * - build-profile.json5(Git 忽略,机器本地)可配置多个 product:
 *   default 绑本机调试证书,release 绑发布证书(可选)。
 * - 已配置 release product 且 signingConfigs 非空时,走
 *   `devecocli build --product release --build-mode release`,校验签名 HAP + App Pack。
 * - 否则走模块路径 `devecocli build`(assembleHap);若 default product 配了签名配置,
 *   产物即签名 HAP(本机调试证书),否则为未签名 HAP(发布说明必须注明)。
 * - 版本号取自 AppScope/app.json5(日期制 YY.MM.DD.NNN),发布标签 = v<versionName>。
 */
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const projectRoot = path.resolve(here, '..');

/**
 * 从 build-profile.json5(JSON5,含注释)中提取 products 数组的产品名。
 * 只扫描 "products": [ ... ] 区间——避免把 buildModeSet / signingConfigs 里的
 * "name": "release" 误判为 release product。
 */
function productNames(raw) {
  const start = raw.indexOf('"products"');
  if (start < 0) return [];
  const open = raw.indexOf('[', start);
  if (open < 0) return [];
  // 用括号深度扫描找到 products 数组的结尾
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

// 读取机器本地 build-profile.json5,判断签名与 product 形态
let product = 'default';
let hasSigningConfigs = false;
let useReleaseProduct = false;
const profilePath = path.join(projectRoot, 'build-profile.json5');
if (fs.existsSync(profilePath)) {
  const raw = fs.readFileSync(profilePath, 'utf8');
  hasSigningConfigs = /"signingConfigs"\s*:\s*\[\s*\{/.test(raw);
  const names = productNames(raw);
  useReleaseProduct = hasSigningConfigs && names.includes('release');
  if (useReleaseProduct) product = 'release';
}

// 版本号(用于打印与发布提示)
let versionName = 'unknown';
try {
  const appJson = fs.readFileSync(path.join(projectRoot, 'AppScope/app.json5'), 'utf8');
  const m = appJson.match(/"versionName"\s*:\s*"([^"]+)"/);
  if (m) versionName = m[1];
} catch { /* 打印用,缺失不致命 */ }

/** 在 product 输出目录里取最新构建的 HAP(签名/未签名文件名皆可) */
function newestHap(productName) {
  const dir = path.join(projectRoot, `entry/build/${productName}/outputs/default`);
  if (!fs.existsSync(dir)) return null;
  const haps = fs.readdirSync(dir)
    .filter((f) => f.toLowerCase().endsWith('.hap'))
    .map((f) => {
      const full = path.join(dir, f);
      return { full, mtime: fs.statSync(full).mtimeMs };
    })
    .sort((a, b) => b.mtime - a.mtime);
  return haps.length > 0 ? haps[0].full : null;
}

// release product → 产品路径(assembleApp,出 HAP+APP);否则模块路径(assembleHap)
const buildMode = 'release';
const command = useReleaseProduct
  ? `devecocli build --product ${product} --build-mode ${buildMode}`
  : 'devecocli build';
const signingLabel = useReleaseProduct
  ? 'release product(发布签名)'
  : (hasSigningConfigs ? 'default product(本机调试签名)' : '未签名回退');
console.log(`build-release: ${command}  (cwd ${projectRoot})`);
console.log(`build-release: version ${versionName}, ${signingLabel}`);

const result = spawnSync(command, {
  cwd: projectRoot,
  stdio: 'inherit',
  shell: true,
});

if (result.error) {
  console.error(`\nbuild could not start: ${result.error.message}`);
  process.exit(1);
}
if (result.status !== 0) {
  console.error(`\nbuild FAILED (exit ${result.status})`);
  process.exit(result.status === null ? 1 : result.status);
}

const hap = newestHap(product);
if (!hap) {
  console.error(`\n构建成功但 ${product} product 输出目录下没有 HAP`);
  process.exit(1);
}

const size = (file) => `${(fs.statSync(file).size / 1024 / 1024).toFixed(2)} MB`;
const hapSigned = /signed\.hap$/i.test(hap) && !/unsigned\.hap$/i.test(hap);
console.log('\n发布产物:');
console.log(`  HAP  ${hap}  (${size(hap)}, ${hapSigned ? '签名' : '未签名'})`);

if (useReleaseProduct) {
  const appDir = path.join(projectRoot, `build/outputs/${product}`);
  const apps = fs.existsSync(appDir)
    ? fs.readdirSync(appDir).filter((f) => f.toLowerCase().endsWith('.app'))
    : [];
  if (apps.length === 0) {
    console.error(`\n已配置 release product 但 App Pack 缺失: ${appDir}`);
    process.exit(1);
  }
  for (const f of apps) console.log(`  APP  ${path.join(appDir, f)}  (${size(path.join(appDir, f))})`);
  console.log('\n两个产物都要作为 Release 附件上传(见 .dsh/skills/gitee-release.md)。');
} else if (!hapSigned) {
  console.log('\n⚠️ 未签名包:需 DevEco Studio 自动签名或本地证书签名后才能安装。');
  console.log('   发布说明必须注明"未签名,需自行签名"。');
} else {
  console.log('\nℹ️ 本机调试证书签名:仅覆盖签名机器已注册的调试设备;对外分发需自签。');
  console.log('   发布说明需注明"调试签名"。');
}
console.log(`\n发布标签: v${versionName}`);
