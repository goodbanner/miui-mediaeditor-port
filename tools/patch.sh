#!/usr/bin/env bash
# 移植补丁脚本：在 apktool 解码产物上打补丁。
# 用法：patch.sh <decoded-dir> <repo-root>
set -euo pipefail

DEC="$1"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STUBS="$ROOT/tools/stubs"
MANIFEST="$DEC/AndroidManifest.xml"

echo "==> 加回 micloud-sdk uses-library（云端 AI 去拖影/AI消除等需要 RtMiCloudSDK 共享库）"
python3 - "$MANIFEST" <<'PY'
import sys, re
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
needle = '<uses-library android:name="micloud-sdk" android:required="false"/>'
if 'android:name="micloud-sdk"' in s:
    print('  micloud-sdk 已存在，跳过')
else:
    s = re.sub(r'(<application[^>]*>)', r'\1\n        ' + needle, s, count=1)
    open(p, 'w', encoding='utf-8').write(s)
    print('  已加回 micloud-sdk (required=false)')
PY

echo "==> 注入缺失类桩（miui.os.Build / miui.util.HapticFeedbackUtil / com.xiaomi.mimotion.MimotionUtils）"
# 桩默认落到 smali（classes.dex）；apktool 会把三个 smali* 目录分别编译成 classes/classes2/classes3.dex。
# 为保证与引用方同 dex，桩放到 smali（classes.dex）即可——跨 dex 引用在 multidex 下合法。
cp -r "$STUBS"/. "$DEC/smali/"
echo "  已注入 $(find "$STUBS" -name '*.smali' | wc -l) 个桩文件"

echo "==> 补 GET_ACCOUNTS 权限（云端 AI 读小米账号必需，否则 getAccountsByType 返回空）"
python3 - "$MANIFEST" <<'PY'
import sys, re
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
if 'android.permission.GET_ACCOUNTS' in s:
    print('  GET_ACCOUNTS 已存在，跳过')
else:
    s = s.replace('<manifest ', '<manifest ', 1)
    s = re.sub(r'(<manifest[^>]*>)', r'\1\n    <uses-permission android:name="android.permission.GET_ACCOUNTS"/>', s, count=1)
    open(p, 'w', encoding='utf-8').write(s)
    print('  已注入 GET_ACCOUNTS')
PY

echo "==> 绕过 AI 修图「未登录小米账号」门禁（shouldCheckLoginState 恒返回 false）"
python3 "$ROOT/tools/patch_login.py" "$DEC"
echo "  登录门禁已 patch"
echo "==> 为 OAID 注入稳定非空兜底值（云端 AI create 设备 ID 校验）"
python3 "$ROOT/tools/patch_oaid.py" "$DEC"

echo "==> 让 AI 修图纯文本提交走 direct render（不依赖小爱 CTA / voiceassist）"
python3 "$ROOT/tools/patch_photo_agent.py" "$DEC"
echo "  PhotoAgent 提交链路已 patch"

# 注意：不要 fake AccountUtil 账号名（patch_account.py）——云端 AI 要用真实小米账号鉴权，
# fake "miui_user" 会让服务端拒绝。用户需先在「小米账号」App 登录，AccountUtil 才返回真账号。
# echo "==> 绕过 AccountUtil 账号名为空导致的登录窗"
# python3 "$ROOT/tools/patch_account.py" "$DEC"

echo "==> patch.sh 完成"
