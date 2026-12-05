#!/usr/bin/env node
/**
 * 发布构建:产出 Release 附件产物并校验(参考 homocalc 方案)。
 *
 * 用法(仓库根或 paint 均可用):
 *   node tools/build-release.mjs
 *
 * 机制:
 * - build-profile.json5(Git 忽略,机器本地)配置 default/release 两个 product:
 *   default 绑本机调试证书,release 绑发布证书。
 * - 已配置 release product 且 signingConfigs 非空时,走
 *   `devecocli build --product release --build-mode release`,校验签名 HAP;
 *   尚未配置签名时自动回退 default product,产物为未签名 HAP(发布说明必须注明)。
 * - `devecocli build` 不带 `--product` 只走模块路径(assembleHap)仅出 HAP;
 *   带 `--product` 走产品路径(assembleApp)才额外产出 App Pack(.app)。
 * - 版本号取自 AppScope/app.json5(日期制 YY.MM.DD.NNN),发布标签 = v<versionName>。
 */
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const projectRoot = path.resolve(here, '..');

// 读取机器本地 build-profile.json5,判断是否已具备发布签名
let product = 'default';
let signed = false;
const profilePath = path.join(projectRoot, 'build-profile.json5');
if (fs.existsSync(profilePath)) {
  const raw = fs.readFileSync(profilePath, 'utf8');
  const hasReleaseProduct = /"name"\s*:\s*"release"/.test(raw);
  const hasSigningConfigs = /"signingConfigs"\s*:\s*\[\s*\{/.test(raw);
  if (hasReleaseProduct && hasSigningConfigs) {
    product = 'release';
    signed = true;
  }
}

const buildMode = 'release';
const hap = path.join(
  projectRoot,
  `entry/build/${product}/outputs/default/entry-default-${signed ? 'signed' : 'unsigned'}.hap`,
);
const app = path.join(projectRoot, `build/outputs/${product}/paint-${product}-${signed ? 'signed' : 'unsigned'}.app`);

// 版本号(用于打印与发布提示)
let versionName = 'unknown';
try {
  const appJson = fs.readFileSync(path.join(projectRoot, 'AppScope/app.json5'), 'utf8');
  const m = appJson.match(/"versionName"\s*:\s*"([^"]+)"/);
  if (m) versionName = m[1];
} catch { /* 打印用,缺失不致命 */ }

// 已配置签名走产品路径(assembleApp,出 HAP+APP);未签名回退走模块路径(assembleHap,
// 已验证可靠——产品路径会校验 signingConfig 引用,未配置时直接失败)。
const command = signed
  ? `devecocli build --product ${product} --build-mode ${buildMode}`
  : 'devecocli build';
console.log(`build-release: ${command}  (cwd ${projectRoot})`);
console.log(`build-release: version ${versionName}, product ${product} (${signed ? '发布签名' : '未签名回退'})`);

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

if (!fs.existsSync(hap)) {
  console.error(`\n构建成功但 HAP 缺失: ${hap}`);
  process.exit(1);
}

const size = (file) => `${(fs.statSync(file).size / 1024 / 1024).toFixed(2)} MB`;
console.log('\n发布产物:');
console.log(`  HAP  ${hap}  (${size(hap)})`);
if (signed) {
  if (!fs.existsSync(app)) {
    console.error(`\n已配置签名但 App Pack 缺失: ${app}`);
    process.exit(1);
  }
  console.log(`  APP  ${app}  (${size(app)})`);
  console.log('\n两个产物都要作为 Release 附件上传(见 .dsh/skills/gitee-release.md)。');
} else {
  console.log('\n⚠️ 未签名包:需 DevEco Studio 自动签名或本地证书签名后才能安装。');
  console.log('   发布说明必须注明"未签名,需自行签名"。配置发布证书后本脚本自动切换 release product。');
}
console.log(`\n发布标签: v${versionName}`);
