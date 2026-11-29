# 环境变量总表

## 一、脚本层（repro/*.sh）

| 变量 | 作用 | 默认 |
| --- | --- | --- |
| `REPRO_ADB` | adb 可执行文件路径 | `adb`（走 PATH） |
| `--no-reboot` | 参数：不重启，只在当前 boot 补装 | 默认重启 |

## 二、exploit 本体（oneclick.sh 里固定的稳定配置）

```
LD_PRELOAD=/data/local/tmp/cve_ebg.so
EXP_LOG=1 ROOTSVC=1 SVC_SID=73 SVC_FINAL_INIT=1 SVC_CTX_NAME=off
EXPLOIT_ATTEMPTS=2 SVC_PERM=1 SKIP_CGROUP=1 SKIP_HU=1 NO_KEEPER=1
SLIDE_BASE=0x<由 slide-ebg.so 泄出> /system/bin/true
```

| 变量 | 值 | 为什么 |
| --- | --- | --- |
| `SVC_PERM` | 1 | 启用 hvc3 fake-policydb → 真 permissive；**没有它 Magisk 装不上（mount 被拒）** |
| `SVC_FINAL_INIT` | 1 | 保持最终 sid + worker 自任 relay（不 fork，绕开 HKIP fork BUG） |
| `SVC_SID` | 73 | 用 init 静态 sid（全权限） |
| `EXPLOIT_ATTEMPTS` | 2 | 同 boot 内的 exp64/CFI 重试次数 |
| `SKIP_CGROUP` | 1 | 本机写 cgroup.procs 会 panic，跳过 |
| `SKIP_HU` | 1 | 我们自己推 hu，不让 exploit 自己部署 |
| `NO_KEEPER` | 1 | 省一次 fork（HKIP 下 fork 有风险） |
| `SLIDE_BASE` | 0x… | 强制注入 KASLR base（上游 slide 不适配 EBG） |

## 三、诊断/调参（默认不要开）

| 变量 | 作用 | 风险 |
| --- | --- | --- |
| `EXP_TREE_TARGET_IMG` / `EXP_TREE_VALUE_IMG` | **把 8 字节写指到任意内核地址**（研究用） | 写错即 panic |
| `PSTORE_DUMP=1` | permissive 后 dump /sys/fs/pstore | 安全 |
| `SVC_PERM=0` | 只提权不做 permissive | 安全，可验证 fk3 单独是否成功 |
| `SVC_HVC3=0` | 关 hvc3 | 等价 SVC_PERM=0 |
| `KERNELSNITCH_VERBOSE=1` | KernelSnitch 详细日志 | 只影响日志 |
| `RECLAIM_ABSORB_TARGET` / `RECLAIM_ABSORB_MAX_PAGES` | order-3 吸收强度 | 越大越激进 |
