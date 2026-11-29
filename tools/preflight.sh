#!/usr/bin/env bash
# 发布前自检：语法 / 大文件 / 死链 / 敏感串 / 二进制哈希
set -u
cd "$(dirname "$0")/.." || exit 2
fail=0
ok(){ printf '  [ok]   %s\n' "$*"; }
bad(){ printf '  [FAIL] %s\n' "$*"; fail=1; }

echo "== 1. git 状态 =="
if [ -z "$(git status --porcelain 2>/dev/null)" ]; then ok "工作区干净"; else bad "工作区有未提交改动"; fi
echo "  分支: $(git rev-parse --abbrev-ref HEAD 2>/dev/null)  提交数: $(git rev-list --count HEAD 2>/dev/null)"
echo "  跟踪文件: $(git ls-files | wc -l)"

echo "== 2. 脚本语法 (bash -n) =="
n=0
while IFS= read -r -d "" f; do
  if bash -n "$f" 2>/dev/null; then n=$((n+1)); else bad "$f 语法错误"; fi
done < <(git -c core.quotePath=false ls-files -z -- "*.sh")
ok "$n 个脚本语法通过"

echo "== 3. 大文件 (>20MB 会被 GitHub 警告) =="
big=$(git ls-files -z | xargs -0 -I{} sh -c 'test -f "{}" && s=$(wc -c <"{}") && [ "$s" -gt 20971520 ] && echo "{} $s"' 2>/dev/null)
if [ -z "$big" ]; then ok "无 >20MB 文件"; else bad "以下文件过大: $big"; fi
echo "  仓库内容总大小: $(du -sh --exclude=.git . 2>/dev/null | cut -f1)"

echo "== 4. README 里的相对路径是否存在 =="
miss=0
for p in $(grep -oE '\]\([^)#]+\)' README.md README.en.md 2>/dev/null | sed 's/.*](//; s/)$//' | grep -v '^http' | sort -u); do
  [ -e "$p" ] || { echo "  缺失: $p"; miss=$((miss+1)); }
done
[ "$miss" = 0 ] && ok "README 相对链接全部有效" || bad "$miss 个链接失效"

echo "== 5. 二进制哈希是否与 RELEASE.md 一致 =="
for f in cve-2026-43499 cve-exp64 hu slide-ebg.so; do
  h=$(sha256sum "repro/bin/$f" 2>/dev/null | cut -c1-16)
  if grep -q "$h" RELEASE.md 2>/dev/null; then ok "$f $h"; else bad "$f 哈希未在 RELEASE.md 中（或文件缺失）: $h"; fi
done

echo "== 6. 敏感串（序列号 / 本机绝对路径 / 口令） =="
hits=$(git grep -In -E '/d/download|D:\\\\download|2NSDU[0-9A-Z]+|password|passwd' -- . 2>/dev/null | grep -v 'REPO_META.md' | head -5)
if [ -z "$hits" ]; then ok "未发现敏感串"; else bad "发现可疑串:"; echo "$hits"; fi

echo "== 7. 隐私串（15 位数字 = 可能是 IMEI/序列号） =="
pii=$(git grep -In -E '(^|[^0-9a-zA-Z])(86[0-9]{13}|[0-9]{15})([^0-9a-zA-Z]|$)' -- . 2>/dev/null | grep -vE 'RELEASE\.md|boot_patch\.sh|0x[0-9a-fA-F]|ULL' | head -5)
if [ -z "$pii" ]; then ok "文本里没有 15/16 位数字串"; else bad "可疑数字串（检查是否 IMEI/序列号）:"; echo "$pii"; fi

echo
if [ "$fail" = 0 ]; then echo "== 发布自检通过 =="; else echo "== 发布自检失败，请先修上面的项 =="; fi
exit $fail
