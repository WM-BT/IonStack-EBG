# 仓库元信息（复制粘贴用）

## 仓库名

`EBG-AN00-Root`
（备选：`Kirin990-EBG-Root`、`EBG-Root`）

## Description（英文，GitHub 限制 350 字符）

```
Honor 30 Pro (EBG-AN00) one-click root toolkit — CVE-2026-43499 kernel exploit + SELinux permissive + Magisk 31.1 live install + Zygisk Next + LSPosed, on HarmonyOS 4.2 / Linux 5.10.43. One command to restore after every reboot.
```

## Description（中文，放 README 首行亦可）

```
荣耀 30 Pro（EBG-AN00）一键 root 工具链：CVE-2026-43499 内核提权 + SELinux 真 permissive + Magisk live 安装 + Zygisk/LSPosed，HarmonyOS 4.2 / Linux 5.10.43，重启后一条命令复原。
```

## Topics

```
harmonyos kirin990 cve-2026-43499 android-root magisk zygisk lsposed kernel-exploit arm64 huawei honor
```

## 首次推送

```bash
cd EBG-AN00-Root
git remote add origin git@github.com:<账号>/EBG-AN00-Root.git
git push -u origin main
```

## Release

- Tag：`v1.0`
- 标题：`v1.0 — EBG-AN00 首个公开版本（HarmonyOS 4.2.0.121 / 5.10.43）`
- 正文：直接粘贴 `RELEASE.md`
- 资产：`repro/bin/{cve-2026-43499, cve-exp64, hu, slide-ebg.so}`

## 仓库设置建议

| 项 | 值 |
| --- | --- |
| Default branch | `main` |
| Features | 关闭 Projects/Wiki（可选），开启 Issues |
| License | 选择 GPL-3.0（与 LICENSE 一致） |
| Security | 开启 Dependabot alerts（无依赖，仅占位） |
| 置顶 | README 顶部放 1~2 张管理器截图 |

## 关于账号凭据（重要）

**不要把 GitHub 密码或 2FA 验证码发给任何人（包括 AI 助手）。**

推荐三种"我这边不接触你的密码"的做法：

1. **你自己 push**（最简单）：本仓库已经提交好，你只需 `git remote add` + `git push`。
2. **SSH key**：本机生成一对 key，把**公钥**贴到 GitHub → Settings → SSH keys，
   私钥留在本机；之后我可以直接 `git push`，全程看不到你的任何密码。
   ```bash
   ssh-keygen -t ed25519 -C "ebg-root" -f ~/.ssh/id_ed25519_ebg
   cat ~/.ssh/id_ed25519_ebg.pub        # 贴到 GitHub
   git remote set-url origin git@github.com:<账号>/EBG-AN00-Root.git
   ```
3. **临时 PAT**：GitHub → Settings → Developer settings → Fine-grained token，
   只勾选**这一个仓库**的 `Contents: Read and write`，有效期设 1 天；用完立刻撤销。
   用法：`git remote set-url origin https://<TOKEN>@github.com/<账号>/EBG-AN00-Root.git`

> 无论哪种，都不要用"密码"方式推送（GitHub 早已不支持密码，只有 PAT / SSH / gh 登录）。
