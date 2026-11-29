#!/usr/bin/env bash
# 状态检查：设备/root/magisk/zygisk/lsposed/模块
set -u
export MSYS_NO_PATHCONV=1
ADB="${REPRO_ADB:-adb}"
command -v "$ADB" >/dev/null 2>&1 || ADB=/d/mate/tools/platform-tools/adb
H=/data/local/tmp/hu
echo "== device =="
"$ADB" devices | tr -d '\r'
"$ADB" shell 'getprop ro.product.device; getprop ro.build.display.id; getenforce; cat /proc/uptime' | tr -d '\r'
echo "== root =="
"$ADB" shell 'su -c id 2>&1 | head -1' | tr -d '\r'
"$ADB" shell "$H -c id 2>&1 | head -1" | tr -d '\r'
echo "== magisk =="
"$ADB" shell '/debug_ramdisk/magisk -v 2>&1 | head -1' | tr -d '\r'
echo "== zygisk / lsposed =="
"$ADB" shell "$H -c 'head -3 /data/adb/modules/zygisksu/module.prop 2>/dev/null | tail -1'" | tr -d '\r'
"$ADB" shell "$H -c 'ps -A -o PID,NAME | grep -w lspd'" | tr -d '\r'
echo "== modules =="
"$ADB" shell "$H -c 'ls /data/adb/modules'" | tr -d '\r'
