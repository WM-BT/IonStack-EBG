# ARCHITECTURE —— 链路结构与数据流

一句话：**先用侧信道拿到 KASLR 与一个可用的 order-3 页 → 用 futex-PI 的 UAF 换来一次 8 字节内核写
→ 把 ashmem 的 fops 换成伪造表 → 借 configfs 拿到任意读写 → 改 cred 拿 root → 伪造 policydb 拿
permissive → 起 relay 让普通进程也能以 root 跑 → 用这个 root 装 Magisk / Zygisk / LSPosed。**

## 分层

| 层 | 产出 | 关键文件 |
| --- | --- | --- |
| L0 泄漏 | KASLR slide；一个 order-3 页的物理/虚拟地址 | `slide.c`、`kernelsnitch/` |
| L1 写原语 | 一次 8 字节写（任意地址） | `exp64/`、`exp64_blob.S` |
| L2 任意读写 | `ashmem_misc.fops := fake_fops` → configfs 块读写（16 MB 窗口） | `fops.c`、`hvc_rw.c` |
| L3 提权 | uid=0 / 全 caps / user_ns=init | `main.c`（fk3） |
| L4 MAC | 全系统 permissive（getenforce 仍 Enforcing） | `selinux_spoof.c`（hvc3） |
| L5 通道 | relay 常驻 + hu 客户端 | `relay.c`、`hu.c` |
| L6 生态 | Magisk / Zygisk Next / LSPosed | `repro/` 脚本 |

## 数据流（一次成功的提权）

`~
[主进程]
  ├─ slide.c ───────────────► slide（0xffffffXX...0000）
  ├─ kernelsnitch ─────────► 目标页（order-3 mm_struct 释放到 buddy）
  ├─ fork exp64 ───────────► 子进程自戳内核栈（pselect6），挂在 do_select
  │     └─ 父进程轮询 /proc/self/task/<tid>/stat 直到 S/D
  │         └─ 一次 sched_setattr（SCHED_OTHER nice 0→1）触发 rt_mutex 摘链
  │             └─ rb_erase 单子节点 → rb_set_parent 写 8 字节
  │                 └─ *（ashmem_misc+0x??）= fake_fops
  ├─ 打开 ashmem ───────────► configfs 通道可用（写 attr 名换块地址）
  ├─ fk3 ───────────────────► fork+unshare(CLONE_NEWUSER) 造 cred → 父进程改成 uid=0
  ├─ hvc3 ──────────────────► selinux_state.policy := 伪造 policydb（全 permissive）
  └─ relay ─────────────────► 抽象 socket wlz_hu_v3 监听；之后 hu 可任意 root 执行
`~

## 为什么这么绕

| 设计 | 原因 |
| --- | --- |
| 只做一次 8 字节写 | UAF 窗口极窄，多次写必然崩；一次写换持久通道是唯一稳的路径 |
| 写 `ashmem_misc.fops` 而不是 `selinux_state` | ashmem 是 misc device，调用路径短、无锁竞争；写 policydb 会 panic |
| configfs 当读写通道 | 有现成的 `read_iter / write_iter` 可控块寻址，不用自己造对象 |
| hvc3 用 sidtab + 头副本 | 直接换整个 policydb 会 SIGSEGV init；只把 `permissive_map` 全置 1 最稳 |
| relay 不 fork | HKIP 对 fork 有额外检查；`SVC_FINAL_INIT=1` 让 worker 自己当 relay |

## 失败面（改代码前看一眼）

| 阶段 | 崩溃/失败表现 | 常见原因 |
| --- | --- | --- |
| exp64 窗口 | `kernel_panic,oops:_fatal_exception` | 时序没卡住（pselect 未挂起 / 轮询太慢） |
| CFI | `misc_fops mismatch` / ENOTTY | fops 表填了函数体而不是 `.cfi_jt` 桩 |
| configfs 写 | 写进去读出来不对 | `SKB_DATA_DELTA` / 块寻址算错 |
| hvc3 | init 收到 SIGSEGV | policydb 头拷贝不完整 |
| relay | hu 连不上 | relay 没起 / 本 boot 已用过一次链 |

> 时间线经验：下午 13:45–15:42 这一段 panic 概率明显更高（两天各三次），
> 想稳就避开这个时段。
