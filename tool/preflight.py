#!/usr/bin/env python3
"""构建前自检：在 Windows 上把所有能验证的东西先验证一遍。

用法： python tool/preflight.py
CI 里也会跑（macOS runner 自带 python3）。
"""
import json
import os
import plistlib
import re
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
errors = []
warnings = []
checks = 0


def ok(msg):
    global checks
    checks += 1
    print('  ok   ' + msg)


def fail(msg):
    errors.append(msg)
    print('  FAIL ' + msg)


def warn(msg):
    warnings.append(msg)
    print('  warn ' + msg)


def png_size(path):
    with open(path, 'rb') as f:
        head = f.read(24)
    if head[:8] != b'\x89PNG\r\n\x1a\n':
        raise ValueError('not a png')
    w, h = struct.unpack('>II', head[16:24])
    return w, h


print('== pubspec ==')
pub_path = os.path.join(ROOT, 'pubspec.yaml')
if not os.path.exists(pub_path):
    fail('缺少 pubspec.yaml')
    sys.exit(1)
pub = open(pub_path, encoding='utf-8').read()

m = re.search(r'^version:\s*(\S+)', pub, re.M)
if m:
    ok('版本 %s' % m.group(1))
else:
    fail('pubspec 里没有 version')

m = re.search(r'sdk:\s*\^?([\d.]+)', pub)
if m:
    ok('Dart SDK 约束 ^%s' % m.group(1))
else:
    warn('pubspec 未声明 SDK 约束')

if 'shared_preferences' in pub:
    ok('依赖 shared_preferences（iOS 端走 NSUserDefaults）')
else:
    warn('缺少 shared_preferences 依赖，收藏与我的器材无法持久化')

print('== 资源 ==')
asset_path = os.path.join(ROOT, 'assets', 'data', 'gear.json')
if not os.path.exists(asset_path):
    fail('缺少 assets/data/gear.json')
else:
    if 'assets/data/gear.json' not in pub:
        fail('pubspec 没有声明 assets/data/gear.json')
    data = json.load(open(asset_path, encoding='utf-8'))
    counts = {
        'cameras': len(data.get('cameras', [])),
        'lenses': len(data.get('lenses', [])),
        'mounts': len(data.get('mounts', {})),
        'adapters': len(data.get('adapters', [])),
        'teleconverters': len(data.get('teleconverters', [])),
        'sharpness': len(data.get('sharpness', {})),
    }
    ok('gear.json 可解析 %s' % counts)
    if counts['cameras'] < 400:
        fail('机身数量异常：%d' % counts['cameras'])
    if counts['lenses'] < 1400:
        fail('镜头数量异常：%d' % counts['lenses'])
    if counts['mounts'] < 15:
        fail('卡口数量异常：%d' % counts['mounts'])
    size_mb = os.path.getsize(asset_path) / 1024 / 1024
    ok('资源体积 %.2f MB' % size_mb)
    if size_mb > 8:
        warn('资源偏大，考虑拆分或压缩')

print('== iOS 工程 ==')
plist_path = os.path.join(ROOT, 'ios', 'Runner', 'Info.plist')
if not os.path.exists(plist_path):
    fail('缺少 ios/Runner/Info.plist')
else:
    try:
        pl = plistlib.load(open(plist_path, 'rb'))
        ok('Info.plist 可解析')
    except Exception as e:  # noqa: BLE001
        fail('Info.plist 解析失败：%s' % e)
        pl = {}
    name = pl.get('CFBundleDisplayName', '')
    if name:
        ok('显示名 %r' % name)
    else:
        warn('没有 CFBundleDisplayName，桌面图标会是 Lensfit')
    if pl.get('CFBundleShortVersionString') != '$(FLUTTER_BUILD_NAME)':
        warn('CFBundleShortVersionString 未走 Flutter 变量')
    if 'UILaunchStoryboardName' not in pl:
        warn('缺少启动图配置')

pbx = os.path.join(ROOT, 'ios', 'Runner.xcodeproj', 'project.pbxproj')
if not os.path.exists(pbx):
    fail('缺少 Runner.xcodeproj')
else:
    txt = open(pbx, encoding='utf-8', errors='replace').read()
    if txt.count('{') != txt.count('}'):
        fail('project.pbxproj 大括号不平衡（疑似被改坏）')
    elif txt.count('(') != txt.count(')'):
        fail('project.pbxproj 圆括号不平衡')
    else:
        ok('project.pbxproj 结构平衡')
    m = re.search(r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);', txt)
    if m:
        ok('Bundle ID %s' % m.group(1))
    if 'IPHONEOS_DEPLOYMENT_TARGET' in txt:
        targets = sorted(set(re.findall(r'IPHONEOS_DEPLOYMENT_TARGET = ([\d.]+)', txt)))
        ok('部署目标 %s' % ', '.join(targets))

icons_dir = os.path.join(ROOT, 'ios', 'Runner', 'Assets.xcassets', 'AppIcon.appiconset')
contents_path = os.path.join(icons_dir, 'Contents.json')
if not os.path.exists(contents_path):
    fail('缺少 AppIcon.appiconset/Contents.json')
else:
    contents = json.load(open(contents_path, encoding='utf-8'))
    missing = []
    bad_size = []
    for img in contents.get('images', []):
        fn = img.get('filename')
        if not fn:
            continue
        fp = os.path.join(icons_dir, fn)
        if not os.path.exists(fp):
            missing.append(fn)
            continue
        try:
            w, h = png_size(fp)
        except Exception:
            bad_size.append(fn + ' 不是 PNG')
            continue
        base = img['size'].split('x')
        scale = int(img.get('scale', '1x').rstrip('x'))
        expect = int(round(float(base[0]) * scale))
        if abs(w - expect) > 1 or w != h:
            bad_size.append('%s 实际 %dx%d 期望 %d' % (fn, w, h, expect))
    if missing:
        fail('AppIcon 缺文件：%s' % ', '.join(missing))
    elif bad_size:
        fail('AppIcon 尺寸不对：%s' % '; '.join(bad_size))
    else:
        ok('AppIcon %d 个尺寸齐全且正确' % len(contents.get('images', [])))

print('== 构建流水线 ==')
wf = os.path.join(ROOT, '.github', 'workflows', 'ios-unsigned.yml')
if not os.path.exists(wf):
    fail('缺少 .github/workflows/ios-unsigned.yml')
else:
    y = open(wf, encoding='utf-8').read()
    ok('工作流存在')
    if 'flutter build ios --release --no-codesign' in y:
        ok('包含无签名 iOS 构建命令')
    else:
        fail('工作流里没有 flutter build ios --no-codesign')
    if 'upload-artifact' in y:
        ok('会上传 artifact')
    else:
        fail('没有上传 IPA 的 step')
    if 'Payload' in y and 'zip' in y:
        ok('打包 Payload 为 IPA')
    else:
        fail('没有把 Runner.app 打成 IPA')

print('== Dart 源码 ==')
lib = os.path.join(ROOT, 'lib')
dart_files = []
for root, _dirs, files in os.walk(lib):
    for f in files:
        if f.endswith('.dart'):
            dart_files.append(os.path.join(root, f))
ok('lib/ 下 %d 个 Dart 文件' % len(dart_files))
missing_imports = []
for path in dart_files:
    src = open(path, encoding='utf-8').read()
    for rel in re.findall(r"import '((?:\.\.?/)[^']+)'", src):
        target = os.path.normpath(os.path.join(os.path.dirname(path), rel))
        if not os.path.exists(target):
            missing_imports.append('%s -> %s' % (os.path.relpath(path, ROOT), rel))
if missing_imports:
    fail('相对 import 找不到文件：%s' % '; '.join(missing_imports))
else:
    ok('相对 import 全部有效')

print()
print('检查项 %d 个，错误 %d，警告 %d' % (checks, len(errors), len(warnings)))
if errors:
    for e in errors:
        print('  ERROR: ' + e)
    sys.exit(1)
print('PREFLIGHT OK')
