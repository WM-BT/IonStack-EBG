# EBG-AN00 提权复现包（CVE-2026-43499 / IonStack-HW 移植）

本目录是「拿到 root → 装 Magisk → Zygisk/LSPosed → 日常使用」的完整可执行部分。
主入口只有一个脚本，其余都是辅助与分段脚本。

## 0. 一条命令就是全部

`~bash
bash repro/一键root.sh
`~

它会按顺序做 6 步（默认**自己重启**设备，因为每个 boot 只能打一条链）：

| 步骤 | 动作 | 失败时的现象 |
| --- | --- | --- |
| 0/6 | 检查 adb、看是否已有 root | `adb 看不到设备` |
| 1/6 | 主动 `adb reboot`，等 `sys.boot_completed=1` | 卡在等待启动 |
| 2/6 | 推 payload + 用 `slide-ebg.so` 泄漏 KASLR | `slide base=<空>` |
| 3/6 | 跑 exploit（`SVC_PERM=1`，含 permissive） | `提权失败` |
| 4/6 | detached 跑 Magisk live 安装 | `magisk=<空>` |
| 5/6 | detached 做 `stop → zygiskd → start` | `Zygisk maps = 0` |
| 6/6 | 自检打印（su / magisk / permissive / boot magic / modules） | — |

### 典型输出

`~
==== 1/6 重启 ====         boot_completed=1 uptime=26
==== 2/6 泄露 KASLR ====   slide base=ffffffd175680000
==== 3/6 内核提权 ====     root OK
==== 4/6 Magisk ====       magisk=31.1:MAGISK:R
==== 5/6 Zygisk + LSPosed ==   Zygisk 尝试 1/3 -> zygote maps = 6
==== 6/6 自检 ====
su        : uid=0(root) gid=0(root) groups=0(root),1000(system),2000(shell)
magisk    : 31.1:MAGISK:R
permissive: MOUNT_OK
boot magic:  A N D R O I D !
modules   : zn_magisk_compat zygisk_lsposed zygisksu
`~

### 关键实现要点（踩过的坑，已固化进脚本）

1. **特权操作走 relay，不走 su**：Magisk 装好之前没有 `su`，只能用 `/data/local/tmp/hu -c`。
2. **setup 与 zygisk 必须 detached**：Magisk 的 `setup.sh` 会 `stop` 框架，而 adbd 随之被杀，
   前台执行等于把自己掐断（现象：脚本无输出、后续全失败）。所以用 `setsid ... > log 2>&1 < /dev/null &`。
3. **permissive 有时效**：内存态，框架重启后可能失效；所以顺序是「提权 → 立刻装 Magisk」，
   中间不要插别的重活。
4. **Zygisk 必须在 zygote 启动前注入**：`oc_zygisk.sh` 做 `stop → zygiskd daemon → start`，
   并先清掉 `/data/adb/modules/zygisksu/disable` 标记。

## 1. 前置条件

- 手机：荣耀 30 Pro（EBG-AN00）/ HarmonyOS 4.2.0.121 / 内核 5.10.43
- **屏幕已解锁**、USB 调试已授权（`adb devices` 能看到 device）
- 主机：Windows（Git Bash）+ adb；或 Linux/macOS + bash
- 不需要：root、解锁 bootloader、TWRP、`adb root`

## 2. 五分钟跑完

`~bash
# 0) 体检（可选）
bash repro/00_check.sh

# 1) 全流程（脚本会自己重启）
bash repro/一键root.sh

# 2) 再体检
bash repro/00_check.sh
`~

只想补装后面几层（当前 boot 已经有 root）：

`~bash
bash repro/一键root.sh --no-reboot
`~

## 3. 成功判据（务必逐条确认）

`~bash
# ① root
adb shell 'su -c id'
# uid=0(root) gid=0(root) groups=0(root),1000(system),2000(shell) context=u:r:shell:s0

# ② Magisk
adb shell '/debug_ramdisk/magisk -v'
# 31.1:MAGISK:R

# ③ permissive（getenforce 仍是 Enforcing，别被骗）
adb shell 'su -c "mkdir -p /data/local/tmp/mt; mount -t tmpfs none /data/local/tmp/mt && echo MOUNT_OK"'
# MOUNT_OK

# ④ Zygisk（zygote 里必须有 libzygisk 段）
adb shell 'su -c "grep -c zygisk /proc/\$(pidof zygote64)/maps"'
# 6

# ⑤ LSPosed
adb shell 'su -c "ps -A -o PID,NAME | grep -w lspd"'
# 15915 lspd

# ⑥ 模块
adb shell 'su -c ls /data/adb/modules'
# zn_magisk_compat  zygisk_lsposed  zygisksu
`~

## 4. 脚本清单

| 脚本 | 作用 |
| --- | --- |
| `一键root.sh` | 主入口（0~6 步全流程） |
| `一键root.bat` | Windows 双击包装 |
| `oneclick.sh` | 兼容入口，等价 `一键root.sh` |
| `00_check.sh` | 设备 / root / Magisk / Zygisk / LSPosed / 模块 体检 |
| `10_root.sh <命令>` | 以 root 执行一条命令（走 hu，不依赖 su） |
| `root_demo.sh` | root 能力演示（分区、私有数据、属性、应用控制） |
| `root_demo2.sh` | 进阶演示（分区备份、bind-mount 改系统文件、冻结 App、偏移自校验） |
| `oc_setup.sh` | detached 跑 Magisk `setup.sh` |
| `oc_zygisk.sh` | detached 做 `stop → zygiskd → start` |
| `zy0.sh` | 把 Magisk 内置 zygisk 开关写 0（Zygisk Next 要求） |
| `bin/` | exploit / hu / slide-ebg.so |
| `payload/` | Magisk 31.1 payload（GPL-3.0） |

## 5. 日常使用（拿到 root 之后）

`~bash
# 单条命令
bash repro/10_root.sh id

# 复杂命令/多行：写成脚本再跑（避免引号被 adb 吃掉）
cat > /tmp/t.sh <<'EOF'
id
ls /data/system | head
EOF
adb push /tmp/t.sh /data/local/tmp/t.sh >/dev/null
adb shell '/data/local/tmp/hu -f /data/local/tmp/t.sh'

# 想看 root 到底能干什么
bash repro/root_demo2.sh
`~

## 5B. 关于 SELinux（permissive 的实现与寿命）

- 实现：hvc3 把 `selinux_state.policy` 指向伪造的 policydb（sidtab 用真的 + 头部副本 +
  permissive_map 全 1），所以**所有域都放行**，但 `getenforce` 读的是 `enforcing` 字段 → 仍显示 Enforcing。
- 判据：能 `mount -t tmpfs` 就是生效了；`getenforce` 不可信。
- 寿命：内存态，框架重启/长时间运行后会失效（观测约 10 分钟级）。
- 失效后：`mount` 被拒 → Magisk 装不上 → 需要重启重跑整条链。

## 5C. Magisk live 安装

由 `一键root.sh` 的 4/6 步自动完成，手动等价：

`~bash
adb shell '/data/local/tmp/hu -c "setsid sh /data/local/tmp/oc_setup.sh > /data/local/tmp/oc_setup.log 2>&1 < /dev/null &"'
# 等 30~60 秒
adb shell '/debug_ramdisk/magisk -v'
`~

要点：
- `payload/` 里的 Magisk 二进制会被推到 `/data/local/tmp/magisk-adb`；
- `setup.sh` 是官方 `avd_setup.sh` 的 43499 移植版；
- 安装是 **live**（tmpfs `/debug_ramdisk`），不写 boot 分区。

## 6. 排错（四个高频坑）

| 现象 | 大概率原因 | 处理 |
| --- | --- | --- |
| 3/6 提权失败 | 本 boot 已经打过一次链 / 设备状态不对 | 重启后重跑；一台设备一天别连续打太多次 |
| 4/6 `magisk=<空>` | permissive 已失效（mount 被拒） | 重启重跑；确认 3/6 之后立刻装 |
| 5/6 `Zygisk maps = 0` | `disable` 标记还在 / zygisk 时序不对 | `repro/zy0.sh` 会清标记；脚本自带 3 次重试 |
| 脚本中途无输出 | 前台跑了 `setup.sh`，框架 stop 掐断了 adbd | 必须 detached（脚本已处理） |

更多历史坑见 [`../docs/踩坑记录.md`](../docs/踩坑记录.md)。

## 7. 参数与环境变量

- `REPRO_ADB`：指定 adb 路径（默认自动找 `/d/mate/tools/platform-tools/adb` → `PATH`）
- `--no-reboot`：不重启，只补装
- exploit 本体的环境变量（`SVC_PERM` / `SVC_SID` / `SLIDE_BASE` 等）见 [`ENV.md`](ENV.md)

## 8. 验证记录

逐项实测输出：[`VERIFIED.md`](VERIFIED.md)。

## 9. 卸载 / 复原

- 直接重启：root、Magisk、Zygisk、LSPosed 全部消失（live 安装的本意）。
- `/data/adb` 下的模块与策略文件会保留；想彻底清掉就删 `/data/adb/modules/zygisksu`、`/data/adb/lspd`。
- 管理器 APK 想卸载：`pm uninstall --user 0 com.topjohnwu.magisk`（要先有 root）。
