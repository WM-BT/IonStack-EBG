#!/usr/bin/env bash
# root 能力展示（只读为主，不改系统）
set -u
export MSYS_NO_PATHCONV=1
export PATH="/d/mate/tools/platform-tools:$PATH"
H=/data/local/tmp/hu
r(){ adb shell "$H -c \"$1\"" 2>&1 | tr -d '\r'; }
p(){ printf '%-28s %s\n' "$1" "$2"; }

echo "==================== root 后能做什么 ===================="
p "id" "$(r 'id')"
echo
echo "--- 1. 内核日志（shell 时 dmesg 被拒） ---"
r 'dmesg | tail -4'
echo
echo "--- 2. 打开 kptr_restrict 读内核符号地址（默认 2，连 root 也看不到） ---"
r 'cat /proc/sys/kernel/kptr_restrict; echo 0 > /proc/sys/kernel/kptr_restrict; head -3 /proc/kallsyms; echo 2 > /proc/sys/kernel/kptr_restrict; echo restored=$(cat /proc/sys/kernel/kptr_restrict)'
echo
echo "--- 3. 读系统私有数据（shell 全部 Permission denied） ---"
p "  /data/system/packages.xml" "$(r 'head -c 24 /data/system/packages.xml | od -An -c | head -1')"
p "  /data/data 应用私有目录数" "$(r 'ls /data/data | wc -l')"
p "  /data/misc 条目数" "$(r 'ls /data/misc | wc -l')"
p "  /data/vendor 条目数" "$(r 'ls /data/vendor | wc -l')"
p "  某应用私有目录示例" "$(r 'ls /data/data | head -3' | tr '\n' ' ')"
echo
echo "--- 4. 直读块设备（boot / vbmeta / dtbo 头） ---"
p "  boot" "$(r 'dd if=/dev/block/by-name/boot bs=8 count=1 2>/dev/null | od -An -c' | tr -s ' ')"
p "  vbmeta" "$(r 'dd if=/dev/block/by-name/vbmeta bs=8 count=1 2>/dev/null | od -An -c' | tr -s ' ')"
p "  dtbo" "$(r 'dd if=/dev/block/by-name/dtbo bs=8 count=1 2>/dev/null | od -An -c' | tr -s ' ')"
p "  boot 分区大小" "$(r 'blockdev --getsize64 /dev/block/by-name/boot 2>/dev/null')"
echo
echo "--- 5. 改系统设置 / 属性 ---"
p "  读 wifi 状态" "$(r 'settings get global wifi_on')"
p "  写 hostname" "$(r 'setprop net.hostname ebg-root-test && getprop net.hostname')"
p "  读厂商属性" "$(r 'getprop ro.build.display.id')"
echo
echo "--- 6. 进程/应用控制 ---"
p "  第三方应用数" "$(r 'pm list packages -3 | wc -l')"
p "  停掉一个后台应用" "$(r 'am force-stop com.huawei.hwireader 2>/dev/null; echo done')"
p "  进程总数" "$(r 'ps -A | wc -l')"
echo
echo "--- 7. SELinux 真放行（Enforcing 下必被拒） ---"
p "  mount tmpfs" "$(r 'mkdir -p /data/local/tmp/demo_mnt; mount -t tmpfs none /data/local/tmp/demo_mnt && echo MOUNT_OK && umount /data/local/tmp/demo_mnt; rmdir /data/local/tmp/demo_mnt')"
p "  chmod 777 /data/misc" "$(r 'chmod 777 /data/misc && echo CHMOD_OK && chmod 771 /data/misc')"
echo
echo "--- 8. 框架层 ---"
p "  Magisk" "$(r '/debug_ramdisk/magisk -v')"
ZP=$(adb shell "$H -c 'pidof zygote64'" 2>/dev/null | tr -d '\r' | awk '{print $1}')
p "  Zygisk 注入" "$(adb shell "$H -c \"grep -ci zygisk /proc/$ZP/maps\"" 2>/dev/null | tr -d '\r') 段 libzygisk"
p "  LSPosed" "$(r 'ps -A -o PID,NAME | grep -w lspd' | tr '\n' ' ')"
p "  已装模块" "$(r 'ls /data/adb/modules' | tr '\n' ' ')"
echo "========================================================"
