#!/usr/bin/env python3
# 让 AI 修图（PhotoAgent）的纯文本提交不依赖小爱 CTA / voiceassist：
# f0/b0 原本只有 Suggestion 或带参考图（uri!=null）才走 direct render（Log/c）；
# 纯文本 FreeForm 无参考图时会进 CTA 检查 -> ColorOS 无 xiaoai provider -> 拉小爱失败 -> 不提交，
# 即使跳过 CTA 也会落到依赖 com.miui.voiceassist 的 MiClaw 提交器。
# 这里让两处判定只看 K（direct render 接口，iw/d 已注册 Lay/s0，ColorOS 可用）是否非空。
# 用法：patch_photo_agent.py <apktool-decoded-dir>
import os
import sys

if len(sys.argv) < 2:
    print('usage: patch_photo_agent.py <apktool-decoded-dir>')
    sys.exit(0)

root = sys.argv[1]
path = os.path.join(root, 'smali_classes2', 'mx', 'j.smali')

if not os.path.isfile(path):
    print('  target missing: %s' % path)
    sys.exit(1)

s = open(path, encoding='utf-8').read()
orig = s
changed = 0

# f0: 原判定 = (H==Suggestion || p2!=null) && K!=null。
# 删掉 (H==Suggestion || p2!=null) 的过滤，只保留 K!=null。
F0_OLD = """    iget-object v0, p0, Lmx/j;->H:Lmx/j$b;

    invoke-virtual {v0}, Ljava/lang/Object;->getClass()Ljava/lang/Class;

    sget-object v1, Lmx/j$b;->b:Lmx/j$b;

    if-ne v0, v1, :cond_0

    goto :goto_0

    :cond_0
    if-eqz p2, :cond_1

    :goto_0
    iget-object v0, p0, Lmx/j;->K:Log/c;
"""
F0_NEW = """    iget-object v0, p0, Lmx/j;->K:Log/c;
"""
if F0_OLD in s:
    s = s.replace(F0_OLD, F0_NEW, 1)
    changed += 1
    print('  patched f0 direct-link condition')
else:
    print('  f0 pattern not found (already patched or changed)')

# b0: 原判定 = (H==Suggestion || v3!=null) && K!=null。
# 删掉 (H==Suggestion || v3!=null) 的过滤，只保留 K!=null。
B0_OLD = """    iget-object v1, v0, Lmx/j;->H:Lmx/j$b;

    invoke-virtual {v1}, Ljava/lang/Object;->getClass()Ljava/lang/Class;

    sget-object v2, Lmx/j$b;->b:Lmx/j$b;

    const/4 v7, 0x0

    if-ne v1, v2, :cond_9

    goto :goto_3

    :cond_9
    if-eqz v3, :cond_a

    :goto_3
    const/4 v1, 0x1

    goto :goto_4

    :cond_a
    move v1, v7

    :goto_4
    iget-object v2, v0, Lmx/j;->K:Log/c;

    if-eqz v1, :cond_c

    if-eqz v2, :cond_c
"""
B0_NEW = """    const/4 v7, 0x0

    iget-object v2, v0, Lmx/j;->K:Log/c;

    if-eqz v2, :cond_c
"""
if B0_OLD in s:
    s = s.replace(B0_OLD, B0_NEW, 1)
    changed += 1
    print('  patched b0 direct-link condition')
else:
    print('  b0 pattern not found (already patched or changed)')

if s != orig:
    open(path, 'w', encoding='utf-8').write(s)
    print('  wrote %s (%d edits)' % (path, changed))
else:
    print('  no change')
