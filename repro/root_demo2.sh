#!/usr/bin/env bash
# root 进阶演示：分区备份 / bind-mount 改系统文件 / 冻结系统 App / resetprop / 偏移自校验
set -u
export MSYS_NO_PATHCONV=1
export PATH="/d/mate/tools/platform-tools:$PATH"
S(){ adb shell "su -c \"$1\"" 2>&1 | tr -d '\r'; }
p(){ printf '%-34s %s\n' "$1" "$2"; }

echo "========== root 进阶演示 =========="

echo
echo "--- A. 只读备份系统分区到 /data/local/tmp/ebg_backup ---"
S 'mkdir -p /data/local/tmp/ebg_backup' >/dev/null 2>&1
for part in boot vbmeta dtbo; do
  S "dd if=/dev/block/by-name/$part of=/data/local/tmp/ebg_backup/$part.img bs=1M 2>/dev/null" >/dev/null 2>&1
  SZ=$(S "stat -c %s /data/local/tmp/ebg_backup/$part.img")
  SHA=$(S "sha256sum /data/local/tmp/ebg_backup/$part.img | cut -c1-16")
  p "  $part.img" "$SZ bytes  sha256=$SHA…"
done
p "备份总计" "$(S 'du -sh /data/local/tmp/ebg_backup')"
p "校验(与设备块设备逐字节比对 boot 前 1MB)" "$(S 'cmp -n 1048576 /data/local/tmp/ebg_backup/boot.img /dev/block/by-name/boot && echo IDENTICAL')"

echo
echo "--- B. bind-mount 替换系统文件（hosts 去广告） ---"
p "替换前" "$(S 'cat /system/etc/hosts' | tr '\n' '|')"
S 'echo 127.0.0.1 ads.example.com > /data/local/tmp/hosts.new; echo 127.0.0.1 tracker.example.com >> /data/local/tmp/hosts.new' >/dev/null 2>&1
BR=$(S 'mount --bind /data/local/tmp/hosts.new /system/etc/hosts; echo $?')
p "bind rc" "$BR"
p "bind 后 /system/etc/hosts" "$(S 'cat /system/etc/hosts' | tr '\n' '|')"
p "mount 表里" "$(S 'grep /system/etc/hosts /proc/mounts' | tr -s ' ' | cut -c1-70)"
UR=$(S 'umount /system/etc/hosts; echo $?')
p "umount rc" "$UR"
p "还原后" "$(S 'cat /system/etc/hosts' | tr '\n' '|')"

echo
echo "--- C. 冻结/解冻系统 App（pm disable-user） ---"
PKG=com.huawei.hidisk
p "  冻结前 enabled=" "$(S "dumpsys package $PKG | grep -m1 enabled=" | grep -o 'enabled=[0-9]*')"
S "pm disable-user --user 0 $PKG" >/dev/null 2>&1
p "  冻结后 enabled=" "$(S "dumpsys package $PKG | grep -m1 enabled=" | grep -o 'enabled=[0-9]*')  在禁用列表=$(adb shell "pm list packages -d | grep -c $PKG" | tr -d '\r')"
S "pm enable --user 0 $PKG" >/dev/null 2>&1
p "  解冻后 enabled=" "$(S "dumpsys package $PKG | grep -m1 enabled=" | grep -o 'enabled=[0-9]*')"

echo
echo "--- D. resetprop 改系统属性 ---"
p "原值 ro.build.version.sdk" "$(adb shell getprop ro.build.version.sdk | tr -d '\r')"
S 'resetprop ro.build.version.sdk 99' >/dev/null 2>&1
p "改后" "$(adb shell getprop ro.build.version.sdk | tr -d '\r')"
S 'resetprop ro.build.version.sdk 31' >/dev/null 2>&1
p "还原后" "$(adb shell getprop ro.build.version.sdk | tr -d '\r')"

echo
echo "--- E. kallsyms 自校验 exploit 偏移 ---"
BASE=$(S 'echo 0 > /proc/sys/kernel/kptr_restrict; head -3 /proc/kallsyms; echo 2 > /proc/sys/kernel/kptr_restrict' | grep ' T _text$' | cut -d' ' -f1)
p "  运行期 _text" "$BASE"
for pair in security_hook_heads:26209f8 selinux_state:3e13ae8 ashmem_misc:3b030f8; do
  sym=$(echo "$pair" | cut -d: -f1)
  off=$(echo "$pair" | cut -d: -f2)
  addr=$(S "echo 0 > /proc/sys/kernel/kptr_restrict; grep -m1 ' $sym\$' /proc/kallsyms | cut -d' ' -f1; echo 2 > /proc/sys/kernel/kptr_restrict" | head -1)
  calc=$(python -c "print('%x' % (int('$BASE',16) + int('$off',16)))" 2>/dev/null)
  if [ "$addr" = "$calc" ]; then res=MATCH; else res=MISMATCH; fi
  p "  $sym" "real=$addr  base+0x$off=$calc  $res"
done

echo
echo "--- F. 读任意应用私有目录（shell 时 Permission denied） ---"
ONEDIR=$(S 'ls /data/data | head -1')
p "  随便挑一个应用目录" "$ONEDIR"
p "  其内容" "$(S "ls /data/data/$ONEDIR" | head -6 | tr '\n' ' ')"
p "  packages.xml 里的签名摘要行数" "$(S 'grep -c "<package " /data/system/packages.xml')"
echo "==================================="
