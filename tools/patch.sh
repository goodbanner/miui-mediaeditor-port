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
cp -r "$STUBS"/. "$DEC/smali/"
echo "  已注入 $(find "$STUBS" -name '*.smali' | wc -l) 个桩文件"

echo "==> patch.sh 完成"
