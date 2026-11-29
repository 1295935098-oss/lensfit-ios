#!/usr/bin/env python3
"""IPA 体检：确认包里真的有代码、有数据、架构对、能被签名。

用法：
    python tool/verify_ipa.py ../../LensFit-unsigned.ipa [--gear ../../assets/data/gear.json]
退出码 0 = 通过，1 = 有问题。
"""
import argparse
import hashlib
import os
import plistlib
import struct
import sys
import zipfile

CPU_ARM64 = 0x0100000C
CPU_ARM64E = 0x0100000C  # 同一 cputype，subtype 区分
MH_MAGIC_64 = 0xFEEDFACF


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('ipa')
    ap.add_argument('--gear', help='比对 flutter_assets 里的 gear.json 与本地源文件是否一致')
    args = ap.parse_args()

    errors, warns, checks = [], [], 0

    def ok(msg):
        nonlocal checks
        checks += 1
        print('  ok   ' + msg)

    def fail(msg):
        errors.append(msg)
        print('  FAIL ' + msg)

    def warn(msg):
        warns.append(msg)
        print('  warn ' + msg)

    if not os.path.exists(args.ipa):
        print('找不到文件: ' + args.ipa)
        return 1
    size_mb = os.path.getsize(args.ipa) / 1024 / 1024
    print('IPA: %s (%.2f MB)' % (os.path.basename(args.ipa), size_mb))
    print('sha256: ' + sha256(open(args.ipa, 'rb').read()))

    z = zipfile.ZipFile(args.ipa)
    names = z.namelist()

    print('== 结构 ==')
    apps = sorted({n.split('/')[1] for n in names if n.startswith('Payload/') and n.count('/') > 1})
    if not apps:
        print('  FAIL Payload/ 下没有 .app')
        return 1
    app_name = apps[0]
    prefix = 'Payload/%s/' % app_name
    ok('Payload/%s' % app_name)

    info_path = prefix + 'Info.plist'
    if info_path not in names:
        fail('缺少 Info.plist')
        info = {}
    else:
        info = plistlib.loads(z.read(info_path))
        ok('Info.plist 可解析')

    print('== 标识 ==')
    bid = info.get('CFBundleIdentifier', '')
    if bid and '$(' not in bid:
        ok('Bundle ID: %s' % bid)
    else:
        fail('Bundle ID 异常: %r' % bid)
    disp = info.get('CFBundleDisplayName', '')
    if disp:
        ok('显示名: %s' % disp)
    else:
        warn('没有 CFBundleDisplayName')
    ver = info.get('CFBundleShortVersionString', '')
    build = info.get('CFBundleVersion', '')
    if ver:
        ok('版本: %s (%s)' % (ver, build))
    else:
        fail('没有版本号')
    minos = info.get('MinimumOSVersion', '')
    ok('最低系统: %s' % (minos or '未声明'))

    exe = info.get('CFBundleExecutable', 'Runner')
    exe_path = prefix + exe
    print('== 可执行文件 ==')
    if exe_path not in names:
        fail('找不到可执行文件 %s' % exe_path)
    else:
        head = z.read(exe_path)[:32]
        magic = struct.unpack('<I', head[:4])[0]
        cputype = struct.unpack('<I', head[4:8])[0]
        if magic == MH_MAGIC_64:
            ok('64 位 Mach-O')
        else:
            fail('不是 64 位 Mach-O: 0x%08x' % magic)
        if cputype == CPU_ARM64:
            ok('CPU: arm64')
        else:
            fail('CPU 不是 arm64: 0x%08x' % cputype)

    print('== 数据 ==')
    gear_path = prefix + 'Frameworks/App.framework/flutter_assets/assets/data/gear.json'
    if gear_path not in names:
        fail('包里没有 gear.json（App 会是空壳）')
    else:
        data = z.read(gear_path)
        ok('gear.json 已打包 %.2f MB' % (len(data) / 1024 / 1024))
        if args.gear and os.path.exists(args.gear):
            src = open(args.gear, 'rb').read()
            if sha256(data) == sha256(src):
                ok('与源文件逐字节一致')
            else:
                fail('与源文件不一致')
        try:
            import json
            g = json.loads(data)
            ok('JSON 可解析：%d 机身 / %d 镜头' % (len(g.get('cameras', [])), len(g.get('lenses', []))))
        except Exception as e:  # noqa: BLE001
            fail('gear.json 解析失败: %s' % e)

    print('== 插件与框架 ==')
    fws = sorted({n[len(prefix + 'Frameworks/'):].split('/')[0]
                  for n in names if n.startswith(prefix + 'Frameworks/')} - {''})
    if fws:
        ok('Frameworks: ' + ', '.join(fws))
    else:
        warn('没有 Frameworks 目录（可能不是 Flutter 包）')
    has_flutter = any(f.startswith('Flutter.framework') for f in fws)
    if has_flutter:
        ok('包含 Flutter.framework')
    else:
        fail('缺少 Flutter.framework')
    bundled = [n for n in names if n.startswith(prefix) and n.count('/') == 2 and n.endswith('.bundle')]
    if bundled:
        ok('插件 bundle: ' + ', '.join(b.split('/')[-1] for b in bundled))

    print('== 签名状态 ==')
    if prefix + 'embedded.mobileprovision' in names:
        warn('包含 embedded.mobileprovision：这是已签名包，爱思助手需要重签')
    else:
        ok('未签名（符合预期，留给爱思助手签）')
    nested = [n for n in names if n.endswith('.framework/_CodeSignature/CodeResources')]
    if nested:
        warn('%d 个嵌套 framework 带 ad-hoc 签名，签名工具需一并重签' % len(nested))

    print()
    if errors:
        print('检查 %d 项，错误 %d，警告 %d' % (checks, len(errors), len(warns)))
        for e in errors:
            print('  ERROR: ' + e)
        return 1
    print('检查 %d 项，错误 0，警告 %d —— IPA OK' % (checks, len(warns)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
