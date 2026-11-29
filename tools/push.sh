#!/usr/bin/env bash
# 一键配 remote 并推送： bash tools/push.sh <github-user> [repo-name]
set -eu
U="${1:-}"; R="${2:-EBG-AN00-Root}"
[ -n "$U" ] || { echo "用法: bash tools/push.sh <github-user> [repo-name]"; exit 2; }
cd "$(dirname "$0")/.."
git remote remove origin 2>/dev/null || true
git remote add origin "git$github.com:$U/$R.git"
echo "remote -> $(git remote get-url origin)"
git push -u origin main
echo
echo "完成。下一步建议："
echo "  git tag -a v1.0 -m 'v1.0 EBG-AN00 首个公开版本' && git push origin v1.0"
echo "  然后到 GitHub 上按 RELEASE.md 建 Release，挂 repro/bin 下的 4 个文件"
