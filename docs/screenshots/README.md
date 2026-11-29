# 截图清单

| 文件 | 内容 | 状态 |
| --- | --- | --- |
| 00-evidence-root.png | 真机终端输出：root / magisk / zygisk / lspd（渲染图） | ✅ |
| 00-evidence-kernel.png | 真机终端输出：permissive / boot / vbmeta / kallsyms（渲染图） | ✅ |
| 01-magisk.png | Magisk 管理器首页（31.1 / Zygisk 启用） | ✅ |
| 02-lsposed.png | LSPosed 管理器（已激活 1.9.2 - Zygisk） | ✅ |
| 04-modules.png | Magisk 模块页（Zygisk Next / LSPosed / ZN compat） | ✅ |
| 03-about.png | 关于本机 | ⚠️ **故意不上传**：该页面会暴露 IMEI / 序列号 |

## 重新拍摄

```bash
# 手机解锁后：
bash tools/shots.sh
```

> 截「关于本机」前请确认已裁掉 序列号 / IMEI / MEID 区域，或干脆不拍。
