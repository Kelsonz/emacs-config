#!/bin/sh
# 把 master 生成脱敏快照，推送到公开仓。
#
# 用法：
#   PUBLIC_REMOTE=public make publish
#   scripts/publish.sh https://github.com/Kelsonz/emacs.d.git
#
# 公开仓不带 AGENTS.md、docs/、test/，也不带私有提交历史；
# 每次发布生成一个干净的初始提交并 force-push 到公开仓 main。

set -eu
cd "$(dirname "$0")/.."

TARGET="${1:-${PUBLIC_REMOTE:-public}}"
if git remote get-url "$TARGET" >/dev/null 2>&1; then
  URL=$(git remote get-url "$TARGET")
else
  URL="$TARGET"
fi

if [ -n "$(git status --porcelain)" ]; then
  echo "工作区不干净，先提交再发布" >&2
  exit 1
fi

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

git archive master | tar -x -C "$TMP"
rm -f "$TMP/AGENTS.md"
rm -rf "$TMP/docs" "$TMP/test"

git -C "$TMP" init -q -b main
git -C "$TMP" add -A
git -C "$TMP" -c user.name="${PUBLIC_NAME:-Kelsonz}" \
  -c user.email="${PUBLIC_EMAIL:-kelsonz@users.noreply.github.com}" \
  commit -q -m "release: $(date +%F)"
git -C "$TMP" push -q --force "$URL" main

echo "已发布到 $URL"
