#!/usr/bin/env node
/* ============================================================
 * 镜配 · 网页版单文件打包脚本
 * ------------------------------------------------------------
 * 纯 Node（无 npm 依赖）：
 *   gear.json + engine.js + app.js + template.html
 *   -> 网页版/镜配.html（完全自包含、可离线双击打开）
 *
 * 用法：
 *   node src/build.js
 * ============================================================ */

'use strict';

const fs = require('fs');
const path = require('path');

// ---------------------------------------------------------------- 路径

const SRC_DIR = __dirname;
const WEB_DIR = path.resolve(SRC_DIR, '..');              // 网页版/
const PROJECT_DIR = path.resolve(WEB_DIR, '..');          // 镜配/

const TEMPLATE_FILE = path.join(SRC_DIR, 'template.html');
const ENGINE_FILE = path.join(SRC_DIR, 'engine.js');
const APP_FILE = path.join(SRC_DIR, 'app.js');
const GEAR_FILE = path.join(PROJECT_DIR, 'ios-build', 'assets', 'data', 'gear.json');
const OUT_FILE = path.join(WEB_DIR, '镜配.html');

const PLACEHOLDERS = ['<!--GEAR_JSON-->', '<!--ENGINE_JS-->', '<!--APP_JS-->'];

// ---------------------------------------------------------------- 工具

function readText(file, label) {
  if (!fs.existsSync(file)) {
    throw new Error(label + ' 不存在：' + file);
  }
  let text = fs.readFileSync(file, 'utf8');
  if (text.charCodeAt(0) === 0xFEFF) text = text.slice(1); // 去掉 BOM
  return text;
}

function kb(bytes) {
  if (bytes >= 1024 * 1024) return (bytes / 1024 / 1024).toFixed(2) + ' MB';
  return (bytes / 1024).toFixed(1) + ' KB';
}

function countOccurrences(haystack, needle) {
  return haystack.split(needle).length - 1;
}

/**
 * JSON 内联进 <script> 前必须转义 `</`：
 * 只有 `</script` 会真正提前闭合，但按规格统一替换成 `<\/`（合法 JSON 转义，
 * 解析结果不变）。另外把 U+2028/2029 转成 JSON 转义，避免老引擎当换行。
 */
function escapeJsonForInline(jsonText) {
  return jsonText
    .replace(/<\//g, '<\\/')
    .replace(/\u2028/g, '\\u2028')
    .replace(/\u2029/g, '\\u2029');
}

/**
 * JS 内联保护：`</script` 会提前闭合脚本。当前源文件没有，但为防以后改动
 * 加一层兜底（`<\/script` 在字符串/正则/注释里语义不变）。
 */
function escapeJsForInline(code) {
  return code.replace(/<\/script/gi, '<\\/script');
}

function replaceOnce(haystack, needle, value, label) {
  const n = countOccurrences(haystack, needle);
  if (n !== 1) {
    throw new Error('模板占位符 ' + label + ' 出现 ' + n + ' 次，应恰好 1 次');
  }
  // 用函数式替换，避免 value 里的 `$&`、`$1` 等被当成替换模式
  return haystack.replace(needle, () => value);
}

// ---------------------------------------------------------------- 主流程

function main() {
  const t0 = Date.now();

  const template = readText(TEMPLATE_FILE, '模板');
  const engineCode = readText(ENGINE_FILE, '引擎');
  const appCode = readText(APP_FILE, '界面');
  const gearRaw = readText(GEAR_FILE, '数据');

  for (const p of PLACEHOLDERS) {
    if (countOccurrences(template, p) !== 1) {
      throw new Error('模板里占位符 ' + p + ' 必须恰好出现 1 次');
    }
  }

  // 校验且复用原始 JSON 文本（保留紧凑格式，不重新序列化）
  let gear;
  try {
    gear = JSON.parse(gearRaw);
  } catch (err) {
    throw new Error('gear.json 不是合法 JSON：' + err.message);
  }
  if (!Array.isArray(gear.cameras) || !Array.isArray(gear.lenses)) {
    throw new Error('gear.json 缺少 cameras / lenses 数组');
  }
  if (!gear.mounts || typeof gear.mounts !== 'object') {
    throw new Error('gear.json 缺少 mounts 对象');
  }

  if (/<\/script/i.test(gearRaw)) {
    // 严格来说 replace 已处理，这里只提示
    console.warn('  ! gear.json 含 </script，已转义为 <\\/script');
  }

  const gearInline = escapeJsonForInline(gearRaw);
  const engineInline = escapeJsForInline(engineCode);
  const appInline = escapeJsForInline(appCode);

  let html = template;
  html = replaceOnce(html, '<!--GEAR_JSON-->', gearInline, 'GEAR_JSON');
  html = replaceOnce(html, '<!--ENGINE_JS-->', engineInline, 'ENGINE_JS');
  html = replaceOnce(html, '<!--APP_JS-->', appInline, 'APP_JS');

  // ------------------------------------------------------------ 产物自检

  const gearTag = '<script type="application/json" id="gear">';
  const gearTags = countOccurrences(html, gearTag);
  if (gearTags !== 1) {
    throw new Error('产物中 JSON 脚本标签出现 ' + gearTags + ' 次，应恰好 1 次');
  }
  if (!html.includes('"cameras"')) {
    throw new Error('产物内联 JSON 中没有 "cameras"（数据注入失败）');
  }
  if (!html.includes(gearRaw.slice(0, 40))) {
    throw new Error('产物中没有找到 gear.json 内容（JSON 注入失败）');
  }
  if (!html.includes('root.LF = {')) {
    throw new Error('产物中没有找到 engine.js 代码（引擎注入失败）');
  }
  if (!html.includes("getElementById('app')")) {
    throw new Error('产物中没有找到 app.js 代码（界面注入失败）');
  }
  if (html.includes('<!--APP_JS-->') || html.includes('<!--ENGINE_JS-->') || html.includes('<!--GEAR_JSON-->')) {
    throw new Error('产物里仍有未替换的占位符');
  }

  fs.writeFileSync(OUT_FILE, html, 'utf8');

  const outStat = fs.statSync(OUT_FILE);
  if (outStat.size <= 1.2 * 1024 * 1024) {
    throw new Error('产物只有 ' + kb(outStat.size) + '，应大于 1.2 MB');
  }

  // ------------------------------------------------------------ 报告

  console.log('镜配 · 单文件构建完成');
  console.log('  模板   ' + path.basename(TEMPLATE_FILE) + '   ' + kb(Buffer.byteLength(template, 'utf8')));
  console.log('  引擎   ' + path.basename(ENGINE_FILE) + '    ' + kb(Buffer.byteLength(engineCode, 'utf8')));
  console.log('  界面   ' + path.basename(APP_FILE) + '      ' + kb(Buffer.byteLength(appCode, 'utf8')));
  console.log('  数据   gear.json   ' + kb(Buffer.byteLength(gearRaw, 'utf8')) +
    '（' + gear.cameras.length + ' 台机身 / ' + gear.lenses.length + ' 支镜头 / ' +
    Object.keys(gear.mounts).length + ' 种卡口 / ' + gear.adapters.length + ' 个转接环）');
  console.log('  输出   ' + OUT_FILE);
  console.log('  大小   ' + kb(outStat.size) + '（' + outStat.size.toLocaleString('en-US') + ' 字节）');
  console.log('  校验   1 处 JSON 脚本 · engine.js 已内联 · app.js 已内联 · 无残留占位符');
  console.log('  耗时   ' + (Date.now() - t0) + ' ms');
}

try {
  main();
} catch (err) {
  console.error('构建失败：' + err.message);
  process.exitCode = 1;
}
