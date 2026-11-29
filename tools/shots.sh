#!/usr/bin/env bash
# 截取 README 用的界面截图（需要手机已解锁）
#   bash tools/shots.sh
set -u
cd "$(dirname "$0")/.." || exit 2
ADB="${REPRO_ADB:-adb}"
command -v "$ADB" >/dev/null 2>&1 || ADB=/d/mate/tools/platform-tools/adb
DIR=docs/screenshots
mkdir -p "$DIR"

shot(){
  "$ADB" shell 'input keyevent 224' >/dev/null 2>&1; sleep 1        # 防止抓图前熄屏
  "$ADB" shell "screencap -p /data/local/tmp/_shot.png" >/dev/null 2>&1
  "$ADB" pull /data/local/tmp/_shot.png "$DIR/$1" >/dev/null 2>&1
  SZ=$(wc -c <"$DIR/$1" 2>/dev/null || echo 0)
  echo "  $1  ${SZ} bytes"
}

unlocked(){
  local f
  f=$("$ADB" shell 'dumpsys window 2>/dev/null | grep -m1 mCurrentFocus' | tr -d '\r')
  case "$f" in
    *NotificationShade*|*Keyguard*|*StatusBar*) return 1 ;;
    *) return 0 ;;
  esac
}

"$ADB" shell 'svc power stayon true' >/dev/null 2>&1                # 插电时常亮
"$ADB" shell 'input keyevent 224' >/dev/null 2>&1; sleep 1
if ! unlocked; then
  echo "!! 手机还锁着（当前是锁屏/通知栏）。请先解锁屏幕，再运行本脚本。"
  exit 3
fi

echo "== 1. Magisk 管理器 =="
"$ADB" shell 'am start -n com.topjohnwu.magisk/.ui.MainActivity' >/dev/null 2>&1; sleep 5; shot 01-magisk.png

echo "== 2. LSPosed 管理器 =="
"$ADB" shell 'am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n org.lsposed.manager/.ui.activity.MainActivity' >/dev/null 2>&1; sleep 5; shot 02-lsposed.png

echo "== 3. 关于本机 =="
"$ADB" shell 'am start -a android.settings.DEVICE_INFO_SETTINGS' >/dev/null 2>&1; sleep 3; shot 03-about.png

echo "== 4. Magisk 模块页 =="
"$ADB" shell 'am start -n com.topjohnwu.magisk/.ui.MainActivity' >/dev/null 2>&1; sleep 2
"$ADB" shell 'input tap 540 2100' >/dev/null 2>&1; sleep 2; shot 04-modules.png

echo
echo "完成。下一步："
echo '  README 顶部加图：'
echo '  <p align="center"><img src="docs/screenshots/01-magisk.png" width="240"> <img src="docs/screenshots/02-lsposed.png" width="240"> <img src="docs/screenshots/03-about.png" width="240"></p>'
echo '  bash tools/preflight.sh && git add -A && git commit -m "docs: 截图" && git push'