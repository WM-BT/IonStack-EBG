# 截图占位

发布前建议补这几张（放到本目录，文件名如下）：

| 文件 | 内容 | 怎么拍 |
| --- | --- | --- |
| 01-su-id.png | `su -c id` 输出 uid=0 | 任意终端 App（如 Termux）里执行后截图 |
| 02-magisk.png | Magisk 管理器首页（显示 31.1:MAGISK:R） | 打开 Magisk App 截图 |
| 03-zygisk.png | Zygisk Next / 模块页（✅zygote） | Magisk → 模块 → Zygisk Next |
| 04-lsposed.png | LSPosed 管理器（已激活） | 打开 LSPosed 截图 |
| 05-mount.png | `mount -t tmpfs` = MOUNT_OK | 终端截图 |

拍完把 README.md 顶部加一行：

```md
<p align="center"><img src="docs/screenshots/02-magisk.png" width="260"> <img src="docs/screenshots/04-lsposed.png" width="260"></p>
```
