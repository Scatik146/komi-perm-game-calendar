#!/usr/bin/env bash
# Кладёт копию сайта для SourceCraft (_site-sc/, ссылки → SourceCraft; собирает ii-komanda tools/sajt-sc.mjs) в ветку sajt НОВЫМ КОММИТОМ поверх прежнего — без перезаписи истории.
# Зачем: зеркало на SourceCraft отправляет ветки без силы; ветка, перезаписанная заново, там не обновится.
# SourceCraft Sites показывает сайт из этой ветки (.sourcecraft/sites.yaml). Запуск — в GitHub Actions после сборки.
set -euo pipefail
cd "$(dirname "$0")/.."
VETKA=sajt
SHA=$(git rev-parse --short HEAD)
URL=$(git remote get-url origin)
AUTH=$(git config --get-regexp '^http\..*\.extraheader$' | head -1 || true)   # ключ actions/checkout
TMP=$(mktemp -d)
if git ls-remote --exit-code --heads origin "$VETKA" >/dev/null; then
  git clone -q --depth 1 --branch "$VETKA" "$URL" "$TMP"
else
  git init -q -b "$VETKA" "$TMP"; git -C "$TMP" remote add origin "$URL"
fi
[ -n "$AUTH" ] && git -C "$TMP" config "${AUTH%% *}" "${AUTH#* }"
find "$TMP" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
[ -d _site-sc ] || { echo "нет _site-sc — сначала: node <ii-komanda>/tools/sajt-sc.mjs _site _site-sc" >&2; exit 1; }
cp -r _site-sc/. "$TMP"/
cd "$TMP"
git add -A
if git diff --cached --quiet; then echo "сайт не изменился — ветка $VETKA без коммита"; exit 0; fi
git -c user.name="github-actions" -c user.email="github-actions@users.noreply.github.com" commit -q -m "Сайт из main@$SHA"
git push -q origin "$VETKA"
echo "ветка $VETKA: сайт из main@$SHA"
