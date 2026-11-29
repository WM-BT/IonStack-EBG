---
name: 新机型移植请求 / Port request
about: 想把本项目移植到另一台麒麟 990（或其它 5.10.43）机型
title: "[port] <机型代号>"
labels: port
---

## 目标机型

| 项 | 值 |
| --- | --- |
| 机型 / 代号 | |
| SoC | |
| 系统版本 | |
| 内核版本 | （`uname -a`） |
| SELinux | Enforcing / Permissive |

## 已做的检查

1. `/proc/kallsyms` 是否可读（root 或 `kptr_restrict=0`）？
2. 下列符号是否都存在？把 `off = addr - _text` 的结果填进去：

| 符号 | 偏移 |
| --- | --- |
| _text | |
| security_hook_heads | |
| selinux_state | |
| ashmem_misc | |
| ashmem_fops | |
| configfs_read_file | |
| configfs_write_bin_file | |
| init_task | |
| init_cred | |
| cred_jar | |
| memblock | |
| __bss_stop | |

> 完整 52 项见 `docs/偏移与校验.md`。

## 与 EBG-AN00 的差异

- [ ] 偏移完全不同（不同 build）
- [ ] 偏移大部分相同，只有少数不同
- [ ] 内核版本不同（不是 5.10.43）

## 能否提供

- [ ] 该机 `/proc/kallsyms`（可脱敏，只要 `符号名 地址` 两列）
- [ ] 该机 `boot.img` 解包后的 kernel 段（仅用于离线校验，勿上传整包固件）
- [ ] 实机测试配合
