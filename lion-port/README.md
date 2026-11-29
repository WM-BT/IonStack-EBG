# lion-port —— EBG-AN00 移植工程

按 **target** 组织的 C 工程：通用逻辑在 `src/`，机型相关的东西（偏移、CFI 桩、payload 约定）
全部收在 `src/targets/<TARGET>/`。

## 构建

需要 **Android NDK**（本项目用 r27c；上游建议 r29 及以上）：

`~bash
NDK=/path/to/android-ndk bash build_ebg.sh
# 产物: build/EBG-AN00/bin/{cve-2026-43499, cve-exp64, hu}
`~

脚本会自动识别主机平台（Windows/Linux/macOS）与 NDK 位置（`NDK=` / `ANDROID_NDK_HOME` / `~/Android/Sdk/ndk/*`）。

## 目录约定

`~
src/
├── common.h                    公共定义
├── vmemmap.c                   vmemmap / struct page 计算
├── offset.h                    统一入口：#include 目标头文件
├── kernelsnitch/               侧信道（futex hash 时序）
└── targets/
    └── EBG-AN00/
        ├── target.h            ★ 52 个符号偏移 + 结构体偏移 + 常量
        ├── main.c              主流程（leak → exp64 → configfs → fk3 → hvc3 → relay）
        ├── exp64/              futex-PI 链（main/stack/payload）
        ├── exp64_blob.S        payload 页
        ├── fops.c              伪造 file_operations + kCFI 桩
        ├── hvc_rw.c            configfs 任意读写
        ├── selinux_spoof.c     hvc3 伪造 policydb
        ├── slide.c             KASLR slide 泄漏（tracefs）
        ├── relay.c             root 常驻服务（抽象 socket wlz_hu_v3）
        ├── hu.c                hu 客户端（-c / -f / -t）
        └── util.c              工具函数
`~

## 新增一个机型

1. `cp -a src/targets/EBG-AN00 src/targets/<NEW>`
2. 用该机 `/proc/kallsyms` 重算 `target.h` 里所有 `*_OFF`（`off = symbol - _text`）
3. 结构体偏移（task_struct / cred / rt_mutex_waiter / configfs_buffer / file_operations /
   struct page）只随内核源码与配置变，同版本可直接沿用
4. `build_ebg.sh` 里把 `T=EBG-AN00` 改成新目标后构建
5. 按 **六道闸门** 逐层验证：slide → 提权 → CFI 通道 → permissive → Magisk → Zygisk
   （判据见 [../docs/兼容性.md](../docs/兼容性.md) §3）

## 已知的坑（改代码前必读）

| 坑 | 现象 | 正确做法 |
| --- | --- | --- |
| fops 表填函数体 | kCFI 校验失败、间接调用崩 | 必须填 `.cfi_jt` 跳转桩（见 `target.h` 的 `*_JT_OFF`） |
| `SKB_DATA_DELTA` 不对 | `SET_NAME` 返回 `ENOTTY`（偏移 0xe80） | EBG 取 `-0xe80` |
| `P0_KERNEL_PHYS_LOAD` 多 0x200000 | p0 profile 全错 | EBG 取 `0x40000000` |
| 用上游 slide | `votes=0 -> no confident base` | 用本仓库的 `repro/bin/slide-ebg.so` |

完整过程见 [../docs/lion-port移植记录.md](../docs/lion-port移植记录.md)。
