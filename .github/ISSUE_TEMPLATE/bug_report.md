---
name: Bug report / 失败报告
about: 一键脚本失败、提权失败、Zygisk 不注入等
title: "[bug] "
labels: bug
---

## 环境

| 项 | 值 |
| --- | --- |
| 机型 | （如 EBG-AN00） |
| 系统版本 | （如 HarmonyOS 4.2.0.121(C00E121R6P4)） |
| 内核 | （`adb shell uname -a` 输出） |
| 主机 | Windows / Linux / macOS + adb 版本 |

## 现象

- 卡在脚本的哪一步？（0~6）
- 脚本最后几行输出：

```
（粘贴 oneclick.sh 的输出，或 logs/oneclick_*.log 末尾）
```

## 设备日志

```bash
adb shell 'tail -50 /data/local/tmp/exp.log'
adb shell 'tail -20 /data/local/tmp/oc_setup.log'
adb shell 'tail -20 /data/local/tmp/oc_zygisk.log'
```

```
（粘贴）
```

## 自检结果

```bash
bash repro/00_check.sh
```

```
（粘贴）
```

## 是否重启过 / 是否已打过一次链

- [ ] 本 boot 已经成功提权过一次（那第二次必然失败，需要重启）
- [ ] 设备刚重启，第一次尝试
