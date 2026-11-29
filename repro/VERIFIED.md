# 能力验证明细（EBG-AN00 / HarmonyOS 4.2.0.121 / 5.10.43）

本文件是把各轮实测输出汇总成可核对的清单。



---

# 第一百一十九轮（2026-11-29 21:35）—— root 进阶演示（分区备份 / 改系统文件 / 冻结 App / 属性 / 偏移自校验）

脚本：`bash root/root_demo2.sh`（全部操作即时可逆，重启即恢复原状）

## 1. A. 系统分区只读备份

```
boot.img     31457280 bytes  sha256=a6eb724bf6312332…
vbmeta.img    4194304 bytes  sha256=108b1fd33f2121b6…
dtbo.img     20971520 bytes  sha256=0e91af9a556d6280…
备份总计 54M  /data/local/tmp/ebg_backup
```

**完整性校验**（备份文件 vs 直接读块设备）：

```
$ sha256sum /data/local/tmp/ebg_backup/boot.img | cut -c1-24
a6eb724bf63123328531be14
$ dd if=/dev/block/by-name/boot bs=1M count=30 | sha256sum | cut -c1-24
a6eb724bf63123328531be14      <- 一致
```

## 2. B. bind-mount 替换系统文件（hosts 去广告）

```
替换前  127.0.0.1 localhost | ::1 ip6-localhost
bind rc 0
bind 后 127.0.0.1 ads.example.com | 127.0.0.1 tracker.example.com
mount 表 /dev/block/by-name/userdata /system/etc/hosts f2fs rw,seclabel,...
umount rc 0
还原后  127.0.0.1 localhost | ::1 ip6-localhost
```

要点：`/system` 本身是只读的，**不需要改分区**——bind mount 直接覆盖单个文件即可，umount 立刻还原。

## 3. C. 冻结/解冻系统 App

| 阶段 | `dumpsys package com.huawei.hidisk` | 禁用列表 |
| --- | --- | --- |
| 冻结前 | `enabled=1` | - |
| `pm disable-user --user 0` 后 | **`enabled=3`** | 命中 1 |
| `pm enable --user 0` 后 | `enabled=1` | - |

## 4. D. resetprop 改系统属性

```
resetprop ro.build.version.sdk 99   -> getprop 99
resetprop ro.build.version.sdk 31   -> getprop 31（还原）
```

## 5. E. kallsyms 自校验 exploit 偏移（最有价值的一条）

```
运行期 _text = ffffffeb0be80000        （与本次 oneclick 泄出的 slide base 一致）

security_hook_heads  real=ffffffeb0e4a09f8  base+0x26209f8=ffffffeb0e4a09f8  MATCH
selinux_state        real=ffffffeb0fc93ae8  base+0x3e13ae8=ffffffeb0fc93ae8  MATCH
ashmem_misc          real=ffffffeb0f9830f8  base+0x3b030f8=ffffffeb0f9830f8  MATCH
```

即：`src/targets/EBG-AN00/target.h` 里手算的偏移，**在运行期的 kallsyms 里 3/3 逐字节对上**。
（做法：`echo 0 > /proc/sys/kernel/kptr_restrict` 读地址，读完立刻写回 2。）

## 6. F. /data/data 在 HarmonyOS 上的一个坑

- `ls /data/data` 有 **242** 个条目，但目录名不是包名，而是 base64 风格的不透明串
  （如 `+1NmCBAAAAwYL2JqcNlMiI69zewNPoVdq1J+5pqBwlH`）—— HarmonyOS 做了名字混淆；
- `/data/system/packages.xml` 是 **ABX 二进制**（root 能读，但 `grep "<package"` 找不到文本）。

## 7. 结论

到这一轮，链路上每一层都有可复现证据：内核提权 → SELinux 真放行 → Magisk/Zygisk/LSPosed →
分区级读写、系统文件可替换、应用可冻结、属性可改、偏移可自校验。


---

# 第一百一十七轮（2026-11-29 18:45）—— Zygisk / LSPosed 修好 + 能力实测收尾

## 1. 结果：整条栈都通了

| 能力 | 状态 | 证据 |
| --- | --- | --- |
| root (su) | ✅ | `su -c id` = uid=0(root) gid=0(root) groups=0(root),1000(system),2000(shell) |
| SELinux 真 permissive | ✅ | `mount -t tmpfs` = MOUNT_OK；`chmod 777 /data/misc` = CHMOD_OK（getenforce 仍显示 Enforcing，设计如此） |
| Magisk live | ✅ | `magisk -v` = 31.1:MAGISK:R；magiskd 运行中 |
| **Zygisk** | ✅ | `zygisksu` module.prop: `✅arkinit, ✅zygote, ✅zygote_secondary`；zygote maps 里 `/data/adb/modules/zygisksu/lib64/libzygisk.so` |
| **LSPosed** | ✅ | `lspd` pid 21563 在跑；`/data/adb/lspd/{config,lock,log}`；`org.lsposed.manager` 已安装 |
| 模块 | 3 个 | `zygisksu`、`zn_magisk_compat`、`zygisk_lsposed` |

## 2. Zygisk 修复：四个坑

| # | 现象 | 处理 |
| --- | --- | --- |
| 1 | `strings magisk \| grep -ci zygisk` = 0 | Magisk 31.1 **无内置 Zygisk**（v27 移除）→ 装 Zygisk Next 1.5.3 模块 |
| 2 | `--install-module` 报 Done 但 `modules/zygisksu` 空 | live Magisk 只暂存到 `modules_update/` → `cp -rf` 到 `modules/` |
| 3 | `zygiskd daemon` 退出，`.abort_msg`="Last injection failed!"，生成 `disable` | 注入必须在 zygote 启动前；删 `disable`，交给 `magisk --post-fs-data` 起 daemon 再 `start zygote` |
| 4 | 注入成功但 ZN 报 `❌ Please disable built-in zygisk` | Magisk `settings.zygisk` 必须 =0；`magisk --sqlite` 只在 magiskd 起来后可用 → **两遍法** |

两遍法（可复现）：

```bash
su -c "magisk --install-module /data/local/tmp/zygisknext.zip"
su -c "cp -rf /data/adb/modules_update/zygisksu/. /data/adb/modules/zygisksu/"
su -c "rm -f /data/adb/modules/zygisksu/disable"
su -c "sh /data/local/tmp/magisk-adb/setup.sh up"        # 第一遍：拉起 magiskd
su -c "magisk --sqlite \"INSERT OR REPLACE INTO settings (key,value) VALUES('zygisk',0)\""
su -c "sh /data/local/tmp/magisk-adb/setup.sh up"        # 第二遍：起 zygiskd + 重启 zygote → 注入
```

## 3. LSPosed（1.9.2 zygisk 版）

- GitHub release 直连被重置，用镜像 `https://ghfast.top/` 拿到 zip（2.46 MB）
- `magisk --install-module` → 暂存 `modules_update/zygisk_lsposed` → `cp -rf` 到 `modules/`
- 跑一遍 setup → `lspd` 起来，`/data/adb/lspd/{config,lock,log}` 生成
- `manager.apk`（2.73 MB）从 zip 里取出 → `adb install -r -g` → `org.lsposed.manager`

## 4. root 能力实测（shell vs root）

| 测试 | shell | root |
| --- | --- | --- |
| 读 boot 分区 | Permission denied | `"ANDROID!"`（`41 4e 44 52 4f 49 44 21`） |
| 读 vbmeta | Permission denied | `"AVB0"` |
| /data/system/packages.xml | Permission denied | ABX 可读 |
| /data/misc · /data/vendor · /data/adb | 全 denied | 61 项 · 22 项 · 可读 |
| mount tmpfs / chmod 777 | 失败 | MOUNT_OK / CHMOD_OK |

`kptr_restrict=2`：连 root 都看不到 kallsyms 地址（设计如此）。

## 5. 现状与注意

- uptime≈1590 s，`boot_completed=1`，system_server 正常，本 boot **未 panic**
- 全部是 **live 安装**：重启后 root/Magisk/Zygisk/LSPosed 都失效，需重跑一轮
  （模块文件、管理器 APK、`/data/adb` 内容会保留）
- 固化的脚本：`_attic/lio/run_ebg.sh`（提权）、`run_perm_magisk.sh`（permissive+Magisk）、
  `zygisk_next.sh`、`lsp3.sh`（LSPosed）、`captest.sh`（能力实测）
