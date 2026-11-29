# v1.0 — 首个公开版本（EBG-AN00 / HarmonyOS 4.2.0.121 / 5.10.43）

发布日期：2026-11-29
适配机型：荣耀 30 Pro（EBG-AN00），HarmonyOS 4.2.0.121(C00E121R6P4)，内核 5.10.43 aarch64

## 能力

- 内核提权到 **uid=0**（CVE-2026-43499，futex-PI + exp64 8 字节写原语）
- **SELinux 真 permissive**（hvc3 伪造 policydb；getenforce 仍显示 Enforcing）
- **Magisk 31.1 live 安装**（tmpfs，不改 boot.img / 系统分区）
- **Zygisk**（Zygisk Next 1.5.3，zygote 启动前注入）
- **LSPosed**（lspd 常驻 + 管理器）
- **一条命令重启复原**（repro/oneclick.sh，≈3.5 分钟）

## 资产（repro/bin）

| 文件 | 大小 | sha256（前 16 位） |
| --- | --- | --- |
| cve-2026-43499 | 2,428,528 | 2c1372140dcd3c35 |
| cve-exp64 | 2,237,848 | 8f5ec1d612378719 |
| hu | 15,856 | 7bed01f4612d020f |
| slide-ebg.so | 187,368 | 1f35dc310a6819db |

完整哈希：

`~
2c1372140dcd3c35b889f64cff05b7f3ea9d9065e3a0b0103d75362444b88282  cve-2026-43499
8f5ec1d6123787193bc446cc906fe21da4f1a182bebf19d94c31eabc5ce56d4b  cve-exp64
7bed01f4612d020f10d999a48c3bc4b165317cdcbcf0410151c9f17f624404be  hu
1f35dc310a6819dbc191e9eafaed747a04fca3ce1cd8cade5c3683b56627eb02  slide-ebg.so
`~

## 验证环境

| 项 | 值 |
| --- | --- |
| 设备 | 荣耀 30 Pro（EBG-AN00），实体机 |
| 系统 | HarmonyOS 4.2.0.121（C00E121R6P4，API 31） |
| 内核 | 5.10.43 aarch64，#1 SMP PREEMPT Thu Nov 27 14:40:58 CST 2025 |
| 实测日期 | 2026-11-29 |
| 结果 | 提权 attempt=1 成功（16.3 s）；permissive MOUNT_OK；Magisk 31.1；Zygisk ✅；LSPosed ✅；一键复原单次通过 |

## 已知问题

- 每 boot 一条链；重启后需重跑一键脚本
- permissive 是内存态，框架重启久了会失效（脚本已把 Magisk 安装排在提权后立刻做）
- Magisk ≥27 无内置 Zygisk，必须用 Zygisk Next（脚本已处理两段式注入）
- 不能改 boot.img（bootloader 锁 + AVB）

## 从上一版（内部第 100~120 轮）到 v1.0 的主要变更

- 新增 EBG-AN00 target（52 个符号偏移由本机 kallsyms 生成，结构体偏移沿用同内核上游值）
- 修掉上游模板的硬编码 include（`src/offset.h` 改为 `TARGET_HEADER_NAME` 宏选择）
- 修正载荷约定 `SKB_DATA_DELTA = -0xe80`（否则 fops 表落位偏移 0xe80，表现为 ENOTTY）
- 修正 `P0_KERNEL_PHYS_LOAD = 0x40000000`
- KASLR 改用自带 slide（上游 tracefs slide 在 EBG 上 votes=0）
- 一键脚本三处关键设计：特权操作走 relay、setup/zygisk 全部 detached、permissive 时效内装 Magisk
- Zygisk 修复：Magisk 内置开关置 0 + 清 `disable` 标记 + `stop → zygiskd → start`
- 文档：移植记录 / 踩坑总记录 / 偏移与校验 / 能力验证 / ENV
