#!/usr/bin/env python3
# 绕过 AI 修图「未登录小米账号」门禁：把所有 shouldCheckLoginState(...)Z 改成恒返回 true。
# 用法：patch_login.py <apktool-decoded-dir>
import os
import re
import sys

root = sys.argv[1]
# 匹配 .method ... shouldCheckLoginState(...)Z ... 到 .end method 之间的方法体
# 签名实际是 (Z)Z（带一个 boolean 入参），正则放宽为任意参数列表。
# 必须保留原方法体的 .locals/.registers 指令，否则 smali 编译报
# 「A .registers or .locals directive must be present for a non-abstract/non-final method」。
pat = re.compile(
    r'(\.method[^\n]*\bshouldCheckLoginState\s*\([^)]*\)\s*Z[^\n]*\n)'
    r'([ \t]*\.(?:locals|registers)[^\n]*\n)?'
    r'(.*?)(\n\.end method)',
    re.S,
)
# 记录任何非 Z 返回的 shouldCheckLoginState（避免漏改变体）
any_pat = re.compile(r'\.method[^\n]*\bshouldCheckLoginState\s*\([^)]*\)[^\n]*\n', re.M)


def repl(mo):
    head = mo.group(1)
    directive = mo.group(2) or '    .locals 1\n'
    return head + directive + '    const/4 v0, 0x1\n    return v0\n' + mo.group(4)


count = 0
skipped = []
for dirpath, _dirs, files in os.walk(root):
    for f in files:
        if not f.endswith('.smali'):
            continue
        p = os.path.join(dirpath, f)
        try:
            s = open(p, encoding='utf-8').read()
        except Exception:
            continue
        if 'shouldCheckLoginState' not in s:
            continue
        ns, m = pat.subn(repl, s)
        if m:
            open(p, 'w', encoding='utf-8').write(ns)
            count += m
            print('  patched %d in %s' % (m, p))
            continue
        # 没有匹配到 Z 返回：记录待查
        for mm in any_pat.finditer(s):
            skipped.append((p, mm.group(0).strip()))

print('total patched: %d' % count)
if skipped:
    print('!! 未处理的 shouldCheckLoginState（非 Z 返回或带参），需人工确认：')
    for p, sig in skipped:
        print('   %s: %s' % (p, sig))
