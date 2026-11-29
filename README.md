# EBG-AN00 One-Click Root Toolkit

> **HONOR 30 Pro (EBG-AN00) · HarmonyOS 4.2.0.121 · Linux 5.10.43 · aarch64**
> 基于 [CVE-2026-43499](https://github.com/Linuxoid-cn/CVE-2026-43499-Poc-Analysis) 的内核提权适配 + Magisk live 安装

<p align="center">
  <b>一键提权 · uid=0 · MAC permissive · Magisk · Zygisk · LSPosed</b>
</p>

<p align="center">
  <img src="docs/screenshots/01-magisk.png" width="215"> <img src="docs/screenshots/04-modules.png" width="215"> <img src="docs/screenshots/02-lsposed.png" width="215">
</p>

---

## 这是什么

给 **荣耀 30 Pro（EBG-AN00）** 做的一套完整 root 工具链：

- **一键提权到 uid=0**（内核漏洞利用，无需解锁 bootloader、不需要 root 权限起手）
- **SELinux 真 permissive**（hvc3 伪造 policydb：`getenforce` 仍显示 Enforcing，但权限检查全放行）
- **自动安装 Magisk 31.1**（live 安装到 tmpfs，不改 boot.img、不写系统分区）
- **Zygisk + LSPosed 可用**（Zygisk Next 1.5.3 + LSPosed 1.9.2，管理器均已实测）
- **重启后一条命令复原**（`repro/一键root.sh`，实测单次通过，约 3.5 分钟）
- **逐项验证记录**（`repro/VERIFIED.md`，每条结论都带现场输出）

全程只用普通 `adb shell`，**不需要 `adb root`**。

## 设备与系统（适配基线）

| 项 | 值 |
| --- | --- |
| 机型 | HONOR 30 Pro（**EBG-AN00**） |
| SoC | Kirin 990 5G（arm64） |
| 系统 | HarmonyOS 4.2.0.121（C00E121R6P4，Android API 31） |
| 内核 | **Linux 5.10.43** aarch64 |
| 构建主机 | Windows 10/11 + adb；NDK r27c（仅重新编译时需要） |
| 需要 | 已解锁屏幕、已开 USB 调试 |
| **不需要** | root、解锁 bootloader、TWRP、`adb root` |

> 其他 Kirin 990 / 5.10.43 机型（LIO-AL00 Mate30 Pro、WLZ-AN00 Nova6）符号偏移不同，**未适配**，请勿直接套用。
> 移植方法见 `docs/兼容性.md`。

## 使用（三步）

`~
1) repro/一键root.sh   → 重启 → 提权 → permissive → Magisk → Zygisk → 自检（约 3.5 分钟）
2) repro/00_check.sh   → 查看设备 / root / Magisk / Zygisk / 模块状态
3) repro/10_root.sh id → 以 root 执行一条命令
`~

Windows 用户双击 `repro/一键root.bat` 即可（内部调 bash）。

辅助脚本：

| 脚本 | 作用 |
| --- | --- |
| `repro/一键root.sh` | 主入口。默认**自己重启**设备，然后跑完整链路 |
| `repro/oneclick.sh` | 兼容入口（老文档里的名字），等价于上面那个 |
| `repro/00_check.sh` | 状态体检：设备 / root / Magisk / Zygisk / LSPosed / 模块 |
| `repro/10_root.sh <命令>` | 以 root 执行一条命令，例如 `10_root.sh id` |
| `repro/root_demo.sh` | root 能力演示（只读为主） |
| `repro/root_demo2.sh` | 进阶演示：分区备份 / bind-mount 改系统文件 / 冻结 App / 偏移自校验 |
| `repro/oc_setup.sh`、`repro/oc_zygisk.sh`、`repro/zy0.sh` | 被主脚本调用的分段脚本（detached 运行，框架重启不会掐断） |
| `tools/preflight.sh` | 发布前自检（语法 / 大文件 / 死链 / 哈希 / 隐私串） |

### 成功判据

`~
adb shell 'su -c id'
# uid=0(root) gid=0(root) groups=0(root),1000(system),2000(shell) context=u:r:shell:s0

adb shell '/debug_ramdisk/magisk -v'
# 31.1:MAGISK:R

adb shell 'su -c "mount -t tmpfs none /data/local/tmp/mt && echo MOUNT_OK"'
# MOUNT_OK            <- permissive 的真正判据（getenforce 仍显示 Enforcing）

adb shell 'su -c "ps -A -o PID,NAME | grep -w lspd"'
# 15915 lspd
`~

## 实机验证状态

| 功能 | 状态 | 证据 |
| --- | --- | --- |
| 内核提权 uid=0 | ✅ | `exploit completed attempt=1 elapsed_ms≈16300` + `su -c id` = uid=0 |
| SELinux permissive | ✅ | `hvc3: redirect live (nprim=3816 nodes=10 ALL permissive)` + `mount -t tmpfs` 成功 |
| Magisk 31.1 live 安装 | ✅ | `magiskd` 运行、`magisk -v` = `31.1:MAGISK:R` |
| Magisk su + 管理器授权 | ✅ | `su -c id` = uid=0，policies 表 `uid=2000/10012 policy=2` |
| Zygisk | ✅ | `zygisksu` 自检 arkinit/zygote/zygote_secondary 全通过；zygote maps 载入 `libzygisk.so` |
| LSPosed 1.9.2 | ✅ | `lspd` 常驻、`/data/adb/lspd` 生成、管理器显示「已激活」 |
| 分区直读 | ✅ | boot `ANDROID!`、vbmeta `AVB0`、dtbo `d00dfeed`、boot 30 MB |
| bind-mount 改系统文件 | ✅ | 自签 hosts 覆盖 `/system/etc/hosts`，`umount` 立即还原 |
| 冻结/解冻系统 App | ✅ | `pm disable-user` enabled=1→3，`pm enable` →1 |
| resetprop 改属性 | ✅ | `ro.build.version.sdk` 31→99→31 |
| 偏移自校验 | ✅ | `security_hook_heads / selinux_state / ashmem_misc` 运行期 3/3 MATCH |
| 重启后一键复原 | ✅ | `repro/一键root.sh` 单次通过（≈3.5 min） |

> 明细与原始输出见 [`repro/VERIFIED.md`](repro/VERIFIED.md)。

## 已知限制

1. **重启后失效**：Magisk 是 live 安装（tmpfs），每次开机需重跑 `repro/一键root.sh`。管理器 APK、`/data/adb` 下的模块与策略文件会保留。
2. **每个 boot 只有一条链**：提权成功后本 boot 不能再打；脚本默认重启，`--no-reboot` 只用于补装后面几层。
3. **permissive 是内存态**：框架重启或长时间运行后可能失效（观测到约 10 分钟级）。失效后 `mount` 被拒、Magisk 装不上 —— 所以脚本把 Magisk 安装排在提权后立刻做。
4. **Zygisk 需要两段式**：Magisk 31.1 已无内置 Zygisk（v27 移除），必须装 Zygisk Next，且必须在 **zygote 启动前** 注入，否则引擎永不初始化。
5. **不能改 boot.img**：bootloader 锁 + AVB，刷写这条路不通（已解包确认结构，仅可离线分析）。
6. **exploit 成功率非 100%**：单轮约 30~50%（受设备状态与时段影响），失败直接重跑即可。

## 工作原理（简述）

`~
1) KernelSnitch 侧信道 + tracefs 泄漏 KASLR slide 与一个 order-3 mm_struct 页
2) exp64 子进程用 futex/PI 链的 rb_erase 副作用完成一次 8 字节写
   -> ashmem_misc.fops := fake_fops（payload 页里的伪造函数表）
3) 打开 ashmem 得到 configfs 任意读写通道（16MB 块寻址）
4) fk3: fork+unshare(CLONE_NEWUSER) 造 cred，父进程改成 uid=0/全 caps/user_ns=init
5) hvc3: 伪造 selinux_policy（sidtab 用真的 + policydb 头副本 + permissive_map 全 1）
   -> 全系统 permissive（getenforce 仍显示 Enforcing，属设计如此）
6) relay 常驻 + 部署 hu 客户端 -> 任意进程以 root 执行（hu -c / hu -f）
7) 借这个 root 跑 Magisk 官方 avd_setup.sh 的 43499 移植版（live 安装）
8) Zygisk Next：在 magiskd 首次启动前占位，zygote 起来时注入 libzygisk.so
`~

## 目录结构

`~
.
├── repro/                      复现包（脚本 + 二进制 + 文档）
│   ├── 一键root.sh             提权 + permissive + Magisk + Zygisk（主入口）
│   ├── 一键root.bat            Windows 包装
│   ├── oneclick.sh             兼容入口
│   ├── 00_check.sh             状态检查
│   ├── 10_root.sh              root 命令
│   ├── root_demo.sh            能力演示
│   ├── root_demo2.sh           进阶演示
│   ├── oc_setup.sh / oc_zygisk.sh / zy0.sh   分段脚本（detached 运行）
│   ├── bin/                    cve-2026-43499 / cve-exp64 / hu / slide-ebg.so
│   ├── payload/                Magisk 31.1 payload（GPL-3.0）
│   ├── ENV.md                  环境变量总表
│   ├── VERIFIED.md             逐项验证记录
│   └── HU_PROTOCOL.md          root 通道协议（relay / hu）
├── lion-port/                  移植工程源码（C）
│   ├── src/targets/EBG-AN00/   目标偏移与实现
│   ├── ARCHITECTURE.md         链路结构与数据流
│   └── build_ebg.sh            构建脚本（NDK）
├── docs/                       索引 / 移植记录 / 踩坑记录 / 偏移校验 / 兼容性 / 发布流程
└── tools/                      发布自检、截图、推送脚本
`~

## 从源码构建

需要 **Android NDK**（本项目用 r27c；上游建议 r29 及以上）：

`~
cd lion-port
NDK=/path/to/android-ndk bash build_ebg.sh
# 产物: build/EBG-AN00/bin/{cve-2026-43499, cve-exp64, hu}
`~

移植到新机型：复制 `src/targets/EBG-AN00` → 按该机 `/proc/kallsyms` 重算 `target.h` 里的符号偏移
（`off = symbol - _text`）→ 重新构建。步骤见 `docs/兼容性.md`。

## 免责声明

> 本项目**仅用于安全研究、漏洞分析与自有设备的学习测试**。
> 未经授权对他人设备实施提权、入侵或破坏可能违反法律法规，后果自负。
> 作者不对任何滥用或由此产生的损失负责。使用前请确认你拥有该设备的合法处置权。

## 致谢

### 一、上游框架与漏洞分析

| 项目 / 作者 | 贡献 |
| --- | --- |
| **[IonStack-HW](https://github.com/qwe28256/IonStack-HW)**（qwe28256） | 整个 exploit 链路的上游：KernelSnitch 侧信道 → exp64 写原语 → configfs 任意读写 → fk3 cred 接管 → hvc3 SELinux 伪装 → relay/hu |
| **[LIO-AL00-Proot](https://github.com/djakh564/LIO-AL00-Proot)**（djakh564） | **本移植的直接参考**：按 target 组织的工程结构、一键复现包思路、Magisk live 安装脚本（magisk-43499-device.sh） |
| **[Hagisk](https://github.com/qwe28256/Hagisk)**（qwe28256） | 基于 Magisk 二次开发的 HUAWEI su daemon 项目，本项目 hu 客户端 / relay 协议来源 |
| **[Linuxoid-cn/CVE-2026-43499-Poc-Analysis](https://github.com/Linuxoid-cn/CVE-2026-43499-Poc-Analysis)** | 漏洞公开分析与 PoC |
| **[NebuSec/CyberMeowfia](https://github.com/NebuSec/CyberMeowfia)**、**[BuSung-dev/CVE-2026-43499-S25U](https://github.com/BuSung-dev/CVE-2026-43499-S25U)** | 同漏洞的其它适配实现，交叉参考 |

### 二、管理器与组件

| 项目 / 作者 | 贡献 |
| --- | --- |
| **[topjohnwu/Magisk](https://github.com/topjohnwu/Magisk)**（John Wu） | magisk-43499-device.sh 移植自官方 v31.1 的 scripts/avd_setup.sh；本项目分发其 arm64 二进制与管理器 APK |
| **[Winkmoon](https://github.com/Winkmoon)** | 提供 magisk-43499-device.sh（Magisk live 安装脚本的 43499 移植版） |
| **[Dr-TSNG/ZygiskNext](https://github.com/Dr-TSNG/ZygiskNext)** | Zygisk Next 1.5.3（Magisk 27+ 无内置 Zygisk 时的必需组件） |
| **[LSPosed](https://github.com/LSPosed/LSPosed)** | LSPosed 1.9.2 |

### 三、其它

- **Android NDK / LLVM clang** 工具链 —— 交叉编译 exploit 本体
- **HarmonyOS 4.2.0.121 固件**（研究目标，未做任何分发）
- 以及踩坑过程中提供思路与反馈的朋友

---

> 说明：本仓库**不包含**任何华为固件或闭源代码；分发的 Magisk 组件遵循 GPL-3.0；
> exploit 代码仅供安全研究，详见文末免责声明。

## License

**GPL-3.0**（因为分发了 Magisk 的二进制组件，必须沿用 GPL-3.0）。详见 [LICENSE](LICENSE)。
