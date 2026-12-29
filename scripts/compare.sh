#!/usr/bin/env bash
# 2 つの AI が同じファイルを別々に直した、という場面を Git と Atomic で同じ編集から作り、合わせた結果を比べる
set -u
OUT=${1:-/tmp/compare}; mkdir -p "$OUT"; cd "$OUT"
git config --global user.name poc; git config --global user.email poc@example.com; git config --global init.defaultBranch dev
atomic identity new poc --email poc@example.com --set-default >/dev/null 2>&1

put() { python3 - "$1" <<'P'
import sys
base = ['def price(qty=1, unit=100):', '    total = qty * unit', '    return total', '', 'def label(name):', '    text = name.strip()', '    return text', '']
e = {"base": {}, 
 "same-line-a": {0: 'def price(qty=2, unit=100):'}, "same-line-b": {0: 'def price(qty=1, unit=120):'},
 "far-a": {1: '    total = qty * unit * 2'}, "far-b": {5: '    text = name.strip().lower()'},
 "next-line-a": {1: '    total = qty * unit * 2'}, "next-line-b": {2: '    return round(total)'},
 "two-lines-a": {1: '    total = qty * unit * 2', 2: '    return int(total)'}, "two-lines-b": {5: '    text = name.lower()', 6: '    return text + "!"'},
 "rename-a": {4: 'def title(name):'}, "rename-b": {2: '    return label(str(total))'},
 "same-word-a": {2: '    return int(total)'}, "same-word-b": {2: '    return round(total)'}}[sys.argv[1]]
for i, s in e.items(): base[i] = s
open("shop.py", "w").write("\n".join(base))
P
}

run() { python3 -B -c 'import shop; print("[動く] price() =", shop.price())' 2>&1 | tail -1; }

atomic --version; git --version
for c in far next-line same-line two-lines rename same-word; do
  echo; echo "######## $c"
  mkdir "git-$c" && ( cd "git-$c"; git init -q; put base; git add .; git commit -qm base
    git switch -qc a; put $c-a; echo "a だけ: $(run)"; git commit -qam a; git switch -q dev; git switch -qc b; put $c-b; echo "b だけ: $(run)"; git commit -qam b
    git switch -q dev; git merge -q a; git merge -q b -m merge >/dev/null 2>&1; echo "--- Git: exit $?"; cat shop.py; run )
  mkdir "atomic-$c" && ( cd "atomic-$c"; atomic init >/dev/null 2>&1; put base; atomic add shop.py >/dev/null; atomic record -m base >/dev/null 2>&1 || echo "record base NG"
    for v in a b; do atomic view create $v >/dev/null 2>&1 || echo "view $v NG"; done
    for v in a b; do atomic view switch $v >/dev/null 2>&1 || echo "switch $v NG"; put $c-$v; atomic record -m $v >/dev/null 2>&1 || echo "record $v NG"; done
    atomic view switch dev >/dev/null 2>&1 || echo "switch dev NG"
    for v in a b; do atomic insert view $v --to dev > ../ins-$v.txt 2>&1; echo "--- Atomic insert $v: exit $?"; tail -3 ../ins-$v.txt; done
    cat shop.py; run; echo "conflicts:"; atomic conflicts 2>&1 | head -5 )
done
