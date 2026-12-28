#!/usr/bin/env python3
# 让 AccountUtil.a(Context) 恒返回非空假账号，绕过「未登录小米账号」对话框。
# 根因：r1.Y0 在 shouldCheckLoginState=true 后仍调 ka0/d.a() 取账号名，null 即弹登录窗。
# 用法：patch_account.py <apktool-decoded-dir>
import os
import re
import sys

root = sys.argv[1]

# 精确匹配 ka0/d.smali 里的 a(Context)String 方法体，整体替换成返回常量。
target_file = os.path.join(root, 'smali_classes2', 'ka0', 'd.smali')
pat = re.compile(
    r'(\.method public static final a\(Landroid/content/Context;\)Ljava/lang/String;\n)'
    r'(.*?)'
    r'(\n\.end method)',
    re.S,
)


def repl(mo):
    return mo.group(1) + '    .locals 1\n\n    const-string v0, "miui_user"\n    return-object v0\n' + mo.group(3)


if not os.path.exists(target_file):
    print('  patch_account: 目标文件不存在，跳过: %s' % target_file)
    sys.exit(0)

s = open(target_file, encoding='utf-8').read()
ns, m = pat.subn(repl, s)
if m:
    open(target_file, 'w', encoding='utf-8').write(ns)
    print('  patch_account: 已把 ka0/d.a() 改成恒返回 "miui_user"')
else:
    print('  patch_account: 未匹配到 ka0/d.a 方法体，需人工确认')
