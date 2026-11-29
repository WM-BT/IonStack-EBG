#!/usr/bin/env bash
# 性能/功耗随手调（需要 root / Magisk su）
#   bash repro/tweak_perf.sh show|perf|power|revert
set -u
cd "$(dirname "$0")/.." || exit 2
export MSYS_NO_PATHCONV=1
ADB="${REPRO_ADB:-adb}"
command -v "$ADB" >/dev/null 2>&1 || ADB=/d/mate/tools/platform-tools/adb
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# 把脚本体 push 到设备再以 root 执行，绕开 adb/su 的多层引号
run(){
  printf '%s\n' "$1" > "$TMP/_tw.sh"
  ( cd "$TMP" && "$ADB" push _tw.sh /data/local/tmp/_tw.sh >/dev/null 2>&1 )
  "$ADB" shell "su -c 'sh /data/local/tmp/_tw.sh'" 2>&1 | tr -d '\r'
}

SNIP_SHOW='
echo "== GPU =="; echo "cur=$(cat /sys/class/devfreq/gpufreq/cur_freq) max=$(cat /sys/class/devfreq/gpufreq/max_freq) target=$(cat /sys/class/devfreq/gpufreq/target_freq)"
echo "== CPU =="
for p in policy0 policy1 policy2; do echo "$p max=$(cat /sys/devices/system/cpu/cpufreq/$p/scaling_max_freq) gov=$(cat /sys/devices/system/cpu/cpufreq/$p/scaling_governor)"; done
echo "== DDR =="; echo "cur=$(cat /sys/class/devfreq/ddrfreq/cur_freq) max=$(cat /sys/class/devfreq/ddrfreq/max_freq)"
echo "== TEMP =="
for d in /sys/class/thermal/thermal_zone*; do t=$(cat $d/type 2>/dev/null); case "$t" in soc_thermal|system_h|charger) echo "$t=$(cat $d/temp)";; esac; done
'

SNIP_PERF='
echo 600000000 > /sys/class/devfreq/gpufreq/max_freq
echo 600000000 > /sys/class/devfreq/gpufreq/min_freq
echo performance > /sys/class/devfreq/gpufreq/governor 2>/dev/null
for p in policy0 policy1 policy2; do
  M=$(cat /sys/devices/system/cpu/cpufreq/$p/scaling_available_frequencies | tr " " "\n" | tail -1)
  echo $M > /sys/class/devfreq/../devices/system/cpu/cpufreq/$p/scaling_max_freq 2>/dev/null || echo $M > /sys/devices/system/cpu/cpufreq/$p/scaling_max_freq
  echo performance > /sys/devices/system/cpu/cpufreq/$p/scaling_governor 2>/dev/null
done
echo 2133000000 > /sys/class/devfreq/ddrfreq/max_freq
for d in /sys/class/thermal/thermal_zone*; do echo 1 > $d/boost 2>/dev/null; done
echo "applied"
'

SNIP_POWER='
for p in policy0 policy1 policy2; do
  M=$(cat /sys/devices/system/cpu/cpufreq/$p/scaling_available_frequencies | tr " " "\n" | head -1)
  echo $M > /sys/devices/system/cpu/cpufreq/$p/scaling_max_freq
done
echo 166000000 > /sys/class/devfreq/gpufreq/max_freq
echo "power mode applied"
'

SNIP_REVERT='
for p in policy0 policy1 policy2; do
  M=$(cat /sys/devices/system/cpu/cpufreq/$p/scaling_available_frequencies | tr " " "\n" | tail -1)
  echo $M > /sys/devices/system/cpu/cpufreq/$p/scaling_max_freq
  echo schedutil > /sys/devices/system/cpu/cpufreq/$p/scaling_governor 2>/dev/null
done
echo 600000000 > /sys/class/devfreq/gpufreq/max_freq
echo 166000000 > /sys/class/devfreq/gpufreq/min_freq
for d in /sys/class/thermal/thermal_zone*; do echo 0 > $d/boost 2>/dev/null; done
echo "reverted"
'

case "${1:-show}" in
  show)        run "$SNIP_SHOW" ;;
  perf)        run "$SNIP_PERF"; run "$SNIP_SHOW" ;;
  power)       run "$SNIP_POWER"; run "$SNIP_SHOW" ;;
  revert)      run "$SNIP_REVERT" ;;
  *) echo "用法: $0 {show|perf|power|revert}"; exit 2 ;;
esac
