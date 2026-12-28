#!/usr/bin/env bash
# 移植补丁脚本：在 apktool 解码产物上打补丁。
# 用法：patch.sh <decoded-dir> <repo-root>
set -euo pipefail

DEC="$1"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STUBS="$ROOT/tools/stubs"
MANIFEST="$DEC/AndroidManifest.xml"

echo "==> 移除 micloud-sdk uses-library（ColorOS 无该库，且代码零引用）"
python3 - "$MANIFEST" <<'PY'
import sys, re
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
s2 = re.sub(r'\s*<uses-library android:name="micloud-sdk"\s*/>', '', s)
if s == s2:
    print('  micloud-sdk 已不存在，跳过')
else:
    open(p, 'w', encoding='utf-8').write(s2)
    print('  已移除 micloud-sdk')
PY

echo "==> 注入缺失类桩（miui.os.Build / miui.util.HapticFeedbackUtil / com.xiaomi.mimotion.MimotionUtils）"
# 桩默认落到 smali（classes.dex）；apktool 会把三个 smali* 目录分别编译成 classes/classes2/classes3.dex。
# 为保证与引用方同 dex，桩放到 smali（classes.dex）即可——跨 dex 引用在 multidex 下合法。
cp -r "$STUBS"/. "$DEC/smali/"
echo "  已注入 $(find "$STUBS" -name '*.smali' | wc -l) 个桩文件"

echo "==> 绕过 AI 修图「未登录小米账号」门禁（shouldCheckLoginState 恒返回 true）"
python3 "$ROOT/tools/patch_login.py" "$DEC"
echo "  登录门禁已 patch"

echo "==> 绕过 AccountUtil 账号名为空导致的登录窗（ka0/d.a 恒返回假账号）"
python3 "$ROOT/tools/patch_account.py" "$DEC"
echo "  账号名已 patch"

echo "==> patch.sh 完成"
