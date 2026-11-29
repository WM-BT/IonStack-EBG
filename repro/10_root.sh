#!/usr/bin/env bash
# 以 root 执行一条命令：  bash repro/10_root.sh "id"   或   bash repro/10_root.sh id
set -u
export MSYS_NO_PATHCONV=1
ADB="${REPRO_ADB:-adb}"
command -v "$ADB" >/dev/null 2>&1 || ADB=/d/mate/tools/platform-tools/adb
CMD="$*"
[ -z "$CMD" ] && { echo "usage: $0 <command...>"; exit 2; }
"$ADB" shell "/data/local/tmp/hu -c \"$CMD\"" 2>&1 | tr -d '\r'
