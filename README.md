# IonStack-EBG — EBG-AN00 一键 root 工具链（CVE-2026-43499）

> **荣耀 30 Pro（EBG-AN00）· 麒麟 990 · HarmonyOS 4.2.0.121 · Linux 5.10.43 · aarch64**
> 基于 CVE-2026-43499 的内核提权适配 + Magisk live 安装 + Zygisk / LSPosed
>
> 名字：沿用上游 **IonStack** 家族命名（IonStack-HW / IonStack-S22U / IonStackQuest3），`-EBG` 指本项目的目标机型（荣耀 30 Pro / EBG-AN00）。

<p align="center">
  <b>一键提权 · uid=0 · MAC permissive · Magisk · Zygisk · LSPosed</b>
</p>

<p align="center">
  <img src="docs/screenshots/01-magisk.png" width="230"> <img src="docs/screenshots/04-modules.png" width="230"> <img src="docs/screenshots/02-lsposed.png" width="230"><br>
  <sub>Magisk 31.1（Zygisk 启用）· 模块页（Zygisk Next + LSPosed）· LSPosed 已激活</sub>
</p>

<p align="center">
  <img src="docs/screenshots/00-evidence-root.png" width="720"><br>
  <img src="docs/screenshots/00-evidence-kernel.png" width="720"><br>
  <sub>真实终端输出（在 EBG-AN00 上现场采集后渲染成图，见 <code>docs/screenshots/</code>）</sub>
</p>

---

## 这是什么

给 **荣耀 30 Pro（EBG-AN00）** 做的一套完整 root 工具链：

- **一键提权到 uid=0**（内核漏洞利用，不需要解锁 bootloader、不需要现成 root）
- **SELinux 真 permissive**（hvc3 伪造 policydb：`getenforce` 仍显示 Enforcing，但检查全放行）
- **Magisk 31.1 live 安装**（tmpfs，不写 boot 分区、不改系统分区）
- **Zygisk 可用**（Zygisk Next 1.5.3）**+ LSPosed 可用**（lspd 常驻）
- **重启后一条命令复原**（`repro/oneclick.sh`，实测一次通过，约 3.5 分钟）

全程只用普通 `adb`（`adb shell`，不需要 `adb root`）。

## 设备与系统（适配基线）

| 项 | 值 |
| --- | --- |
| 机型 | 荣耀 30 Pro（**EBG-AN00**） |
| SoC | 麒麟 990 5G（arm64） |
| 系统 | HarmonyOS **4.2.0.121**（C00E121R6P4，Android API 31） |
| 内核 | **Linux 5.10.43** aarch64，`#1 SMP PREEMPT Thu Nov 27 14:40:58 CST 2025` |
| 构建主机 | Windows（Git Bash）+ adb；NDK r27c（仅重新编译源码时需要） |
| 不需要 | root / 解锁 bootloader / TWRP / adb root |

> 同内核的其它麒麟 990 机型（WLZ-AN00、LIO-AL00 等）**偏移不同，未适配**，请勿直接套用。

## 使用（三步）

`~bash
# 0) 手机开 USB 调试并授权（首次）
adb devices

# 1) 一键复原：重启 -> root -> permissive -> Magisk -> Zygisk -> LSPosed
bash repro/oneclick.sh

# 2) 验证
adb shell 'su -c id'                       # uid=0(root)
adb shell '/debug_ramdisk/magisk -v'       # 31.1:MAGISK:R
adb shell '/data/local/tmp/hu -c id'       # 另一种 root 通道（relay）

# 3) 演示脚本（只读为主，可随时回滚）
bash repro/root_demo.sh      # root 能做什么（分区/私有数据/属性/...）
bash repro/root_demo2.sh     # 进阶：分区备份 / bind-mount 改系统文件 / 冻结 App / 偏移自校验
`~

Windows 用户：`repro` 下的脚本是 bash，用 Git Bash 跑即可。

### 成功判据

`~
adb shell 'su -c id'
uid=0(root) gid=0(root) groups=0(root),1000(system),2000(shell) context=u:r:shell:s0

adb shell 'su -c "mkdir -p /data/local/tmp/mt; mount -t tmpfs none /data/local/tmp/mt && echo MOUNT_OK"'
MOUNT_OK                       # permissive 的真正判据（getenforce 仍显示 Enforcing）

adb shell 'su -c "tail -2 /data/adb/modules/zygisksu/module.prop"'
description=[... ✅zygote, ✅zygote_secondary ...]

adb shell 'su -c "ps -A -o PID,NAME | grep -w lspd"'
`~

## 实机验证状态（EBG-AN00 / 4.2.0.121）

| 功能 | 状态 | 证据 |
| --- | --- | --- |
| 内核提权 uid=0 | ✅ | `exploit completed attempt=1 elapsed_ms≈16300`、`su -c id` = uid=0 |
| SELinux 真 permissive | ✅ | `hvc3: redirect live (nprim=3816 nodes=10 ALL permissive)` + `mount -t tmpfs` 成功 |
| **Magisk 31.1 live 安装** | ✅ | `31.1:MAGISK:R`、magiskd 运行中、管理器 APK 授权 `uid=2000/10012 policy=2` |
| **Zygisk** | ✅ | `zygisksu` 自检 `✅arkinit/✅zygote/✅zygote_secondary`；zygote maps 载入 `libzygisk.so` |
| **LSPosed 1.9.2** | ✅ | `lspd` 常驻、`/data/adb/lspd` 生成、`org.lsposed.manager` 已安装 |
| 分区直读 | ✅ | boot `ANDROID!`、vbmeta `AVB0`、dtbo `d00dfeed`、boot 30 MB |
| 系统私有数据 | ✅ | `/data/system/packages.xml`、`/data/data` 242 项、`/data/misc` 63 项 |
| bind-mount 改系统文件 | ✅ | 自签 hosts 覆盖 `/system/etc/hosts`，umount 即还原 |
| 冻结/解冻系统 App | ✅ | `pm disable-user` enabled=1→3，`pm enable` →1 |
| 偏移自校验 | ✅ | `security_hook_heads / selinux_state / ashmem_misc` 运行期 3/3 MATCH |
| 重启后一键复原 | ✅ | `repro/oneclick.sh` 单次通过（≈3.5 min） |

## 已知限制

1. **重启即失效**：所有改动都是 live（tmpfs / 内存态），每次开机重跑 `repro/oneclick.sh`。
   `/data/adb` 下的模块、管理器 APK、策略文件会保留。
2. **每个 boot 只有一条链**：提权成功后本 boot 不能再打；脚本默认重启，`--no-reboot` 只用于补装。
3. **permissive 是内存态**：框架重启/长时间运行后可能失效（观测到 ~10 分钟级），
   失效后 `mount` 会被拒、Magisk 装不上 → 脚本顺序是"提权后立刻装 Magisk"。
4. **Zygisk 需要两段式**：Magisk 31.1 已无内置 Zygisk（v27 移除），必须装 Zygisk Next；
   且激活必须在 zygote 启动前（脚本用 `oc_zygisk.sh` 做 `stop → zygiskd → start`）。
5. **不能改 boot.img**：bootloader 锁 + AVB，刷写这条路不通（已解包确认结构，仅可离线分析）。
6. 成功率非 100%：单次链约 30%~50%（受设备状态/时段影响），失败重跑即可。

## 工作原理（简述）

`~
1) KernelSnitch 侧信道 + tracefs 泄露 KASLR slide / 一个 order-3 mm_struct 页
2) exp64 子进程：futex-PI 链的 rb_erase 副作用做一次 8 字节写
   -> ashmem_misc.fops := 伪造 fops 表（payload 页内）
3) 打开 ashmem 得到 configfs 任意读写通道（16MB 块寻址）
4) fk3：fork + unshare(CLONE_NEWUSER) 造 cred，父进程改成 uid=0/全 caps
5) hvc3：伪造 selinux policydb（sidtab 用真的 + policydb 头副本 + permissive_map 全 1）
   -> 全系统 permissive（getenforce 仍显示 Enforcing，属设计如此）
6) relay 常驻 + hu 客户端 -> 任意进程 hu -c/-f 即以 root 执行
7) 借 root 跑 Magisk 官方 avd_setup 移植版（live 安装）
8) Zygisk Next：zygote 启动前 zygiskd daemon 占位注入
`~

## 目录结构

`~
.
├── README.md
├── LICENSE / NOTICE
├── repro/                     复现包
│   ├── oneclick.sh            一键复原（主入口）
│   ├── oc_setup.sh            detached 跑 Magisk setup（框架重启会掐断 adbd）
│   ├── oc_zygisk.sh           detached 做 stop -> zygiskd -> start
│   ├── zy0.sh                 把 magisk 内置 zygisk 开关写 0（ZN 要求）
│   ├── root_demo.sh           root 能力演示
│   ├── root_demo2.sh          进阶演示（备份/bind-mount/冻结/属性/偏移校验）
│   ├── bin/                   cve-2026-43499 / cve-exp64 / hu / slide-ebg.so
│   └── payload/               Magisk 31.1 二进制与 device setup 脚本（GPL-3.0）
├── lion-port/                 源码（C，按 target 组织）
│   ├── src/targets/EBG-AN00/  EBG 目标：target.h 与全部实现
│   ├── src/common.h src/vmemmap.c
│   └── build_ebg.sh           构建脚本（NDK）
└── docs/
    ├── 移植记录.md
    ├── 踩坑总记录.md
    ├── 偏移与校验.md
    ├── 能力验证.md
    └── ENV.md
`~

## 发布自检（改完文档/脚本后跑一遍）

```bash
bash tools/preflight.sh      # 语法 / 大文件 / README 死链 / 二进制哈希 / 敏感串
```

## 从源码构建

`~bash
# 需要 Android NDK（本项目用 r27c；上游建议 r29）
cd lion-port
NDK=/path/to/android-ndk bash build_ebg.sh
# 产物: build/EBG-AN00/bin/{cve-2026-43499, cve-exp64, hu}
`~

移植到新机型：复制 `src/targets/EBG-AN00` → 改 `target.h` 里 52 个符号偏移
（用该机 `/proc/kallsyms` 按 `off = symbol - _text` 重算），然后 `bash build_ebg.sh`。

## 致谢

| 项目 | 贡献 |
| --- | --- |
| **[IonStack-HW](https://github.com/qwe28256/IonStack-HW)** | 整条链的上游（exp64 写原语 / fk3 / hvc3 / relay） |
| **[LIO-AL00-Proot](https://github.com/djakh564/LIO-AL00-Proot)** | 本项目的直接参考：按 target 组织的工程 + 一键复现包 + Magisk live 安装思路 |
| [Hagisk](https://github.com/qwe28256/Hagisk) | hu 客户端 / relay 协议 |
| [topjohnwu/Magisk](https://github.com/topjohnwu/Magisk) | Magisk 31.1 二进制与 avd_setup.sh（GPL-3.0） |
| [Dr-TSNG/ZygiskNext](https://github.com/Dr-TSNG/ZygiskNext) | Zygisk Next 1.5.3 |
| [LSPosed](https://github.com/LSPosed/LSPosed) | LSPosed 1.9.2 |

## 免责声明

本项目仅用于**自有设备的安全研究 / 漏洞分析 / 学习测试**。
使用前请确认你拥有该设备的合法处置权；因误用、刷写或数据丢失造成的后果由使用者承担。
本项目不分发任何华为固件或闭源代码；随包分发的 Magisk 组件遵循 GPL-3.0。