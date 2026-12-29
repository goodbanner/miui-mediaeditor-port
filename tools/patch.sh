#!/usr/bin/env bash
set -e

DEC="$1"
ROOT="$2"

echo "==> 注入 MIUI 缺失类桩"
mkdir -p "$DEC/smali/com/miui/os" "$DEC/smali/com/miui/util" "$DEC/smali/com/xiaomi/mimotion"
cp -r "$ROOT/tools/stubs/com/miui/os/." "$DEC/smali/com/miui/os/"
cp -r "$ROOT/tools/stubs/com/miui/util/." "$DEC/smali/com/miui/util/"
cp -r "$ROOT/tools/stubs/com/xiaomi/mimotion/." "$DEC/smali/com/xiaomi/mimotion/"

echo "==> 移除非必需 uses-library"
python3 - "$DEC/AndroidManifest.xml" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
for lib in ('miui.os.Build', 'miui.util.HapticFeedbackUtil'):
    pass
s = s.replace('    <uses-library android:name="miui.os.Build" android:required="false" />\n', '')
s = s.replace('    <uses-library android:name="miui.util.HapticFeedbackUtil" android:required="false" />\n', '')
# 云端 AI 需要 micloud-sdk 共享库；required=false 不强制安装
if '<uses-library android:name="micloud-sdk"' not in s:
    s = s.replace('<application ', '<uses-library android:name="micloud-sdk" android:required="false" />\n    <application ', 1)
open(p, 'w', encoding='utf-8').write(s)
PY

echo "==> 补齐 GET_ACCOUNTS 权限"
python3 - "$DEC/AndroidManifest.xml" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding='utf-8').read()
if 'android.permission.GET_ACCOUNTS"' not in s:
    s = s.replace('<uses-permission ', '<uses-permission android:name="android.permission.GET_ACCOUNTS" />\n    <uses-permission ', 1)
open(p, 'w', encoding='utf-8').write(s)
PY

echo "==> 绕过 AI 修图「未登录小米账号」门禁（shouldCheckLoginState 恒返回 false）"
python3 "$ROOT/tools/patch_login.py" "$DEC"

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
