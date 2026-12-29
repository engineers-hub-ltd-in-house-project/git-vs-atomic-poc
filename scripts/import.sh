#!/usr/bin/env bash
# Git の履歴を Atomic に取り込み、時間、大きさ、ファイルの中身を比べる
set -u
cd "$(mktemp -d)"; atomic identity new poc --email poc@example.com --set-default >/dev/null 2>&1
git clone -q "$1" r; cd r; git status --short | head -3
echo "commit: $(git rev-list --count HEAD)、ファイル: $(git ls-files | wc -l)、.git: $(du -sh .git | cut -f1)"
s=$(date +%s); timeout 60 atomic git import > ../import.txt 2>&1; echo "import: exit $?、$(( $(date +%s) - s )) 秒"; tail -12 ../import.txt
echo ".atomic: $(du -sh .atomic | cut -f1)"; atomic log -n 2; echo "--- git status"; git status --short | head; echo "--- atomic status"; atomic status | head
