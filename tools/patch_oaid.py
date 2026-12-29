#!/usr/bin/env python3
# 让云端 AI create 接口始终拿到非空 OAID；ColorOS 上取不到小米 OAID 时使用稳定兜底值。
# 用法：patch_oaid.py <apktool-decoded-dir>
import os
import re
import sys


if len(sys.argv) < 2:
    print('usage: patch_oaid.py <apktool-decoded-dir>')
    sys.exit(0)

root = sys.argv[1]
path = os.path.join(root, 'smali_classes3', 'kz0', 'b.smali')
pat = re.compile(
    r'(?P<head>^\.method public static a\(Landroid/content/Context;\)Ljava/lang/String;\n)'
    r'(?P<directive>^[ \t]*\.(?:locals|registers)[^\n]*\n)?'
    r'(?P<body>.*?)'
    r'(?P<end>^\.end method\s*$)',
    re.M | re.S,
)

patched = 0
skipped = 0

if not os.path.isfile(path):
    skipped = 1
    print('  target missing, skipped: %s' % path)
else:
    with open(path, encoding='utf-8') as f:
        source = f.read()

    match = pat.search(source)
    if not match:
        skipped = 1
        print('  OAID method missing, skipped: %s' % path)
    elif 'const-string v0, "coloros-port"' in match.group('body'):
        skipped = 1
        print('  OAID fallback already patched, skipped: %s' % path)
    else:
        directive = match.group('directive') or '    .locals 1\n'
        replacement = (
            match.group('head')
            + directive
            + '    const-string v0, "coloros-port"\n'
            + '    return-object v0\n'
            + match.group('end')
        )
        patched_source = source[:match.start()] + replacement + source[match.end():]
        with open(path, 'w', encoding='utf-8') as f:
            f.write(patched_source)
        patched = 1
        print('  patched OAID fallback in %s' % path)

print('total patched: %d' % patched)
print('total skipped: %d' % skipped)
