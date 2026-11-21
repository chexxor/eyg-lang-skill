#!/usr/bin/env bash
# disc12.sh - the measurement behind record 12 (task shrink-provable).
# Run it BEFORE the edits and AGAIN AFTER them; every figure in the record is printed here.
#   ./disc12.sh before   # snapshots the three pages the cut touches, then measures
#   ./disc12.sh after    # diffs the live pages against the snapshots, then measures
# Offline, 0 model requests. Reads only; the only writes are its own snapshots.
set -u
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
pkg="$root/skills/eyg-expressions"
snap="$here/12-before"
mode=${1:-after}

sec() { printf '\n== %s\n' "$1"; }
run() { printf '$ %s\n' "$*"; "$@"; printf 'exit=%s\n' "$?"; }
# run a gate whose output is long: keep its head/tail, still print the command
runq() { n=$1; shift; printf '$ %s\n' "$*"; out=$("$@" 2>&1); st=$?; printf '%s\n' "$out" | tail -"$n"; printf 'exit=%s\n' "$st"; }

if [ "$mode" = before ] && [ ! -d "$snap" ]; then
  mkdir -p "$snap"
  cp "$pkg/references/traps.md" "$pkg/references/effects.md" "$pkg/references/syntax.md" "$snap/"
  echo "snapshots written to ${snap#$root/}: $(ls "$snap" | tr '\n' ' ')"
fi

# baseline - rebuild the pre-cut package in a temp dir from the snapshots, so the
# before column of the budget table is a command output, not a remembered number.
if [ "$mode" = baseline ]; then
  t=$(mktemp -d); cp -r "$pkg"/. "$t/"
  cp "$snap/traps.md" "$snap/effects.md" "$snap/syntax.md" "$t/references/"
  printf '$ # reconstructed %s from 12-before/ in %s, then:\n' "${pkg#$root/}" "$t"
  run "$t/scripts/check-budget.sh"
  printf '$ diff of the reconstruction against the live package, names only\n'
  diff -rq "$t" "$pkg" | sed "s|$t|before|; s|$pkg|after|"
  rm -rf "$t"
  exit 0
fi

sec "1. every file the budget gate measures ($mode)"
run "$pkg/scripts/check-budget.sh"

sec "2. the page nearest its ceiling: traps.md 'Do not' section, counted not eyeballed"
awk '/^## Do not$/{f=1;next} f&&/^## /{exit} f{print}' "$pkg/references/traps.md" > /tmp/donot.cur
count() { printf 'bytes=%s  bullets=%s  lines=%s\n' "$(wc -c < "$1")" "$(grep -c '^- ' "$1")" "$(wc -l < "$1")"; }
printf 'now:   %s\n' "$(count /tmp/donot.cur)"
if [ -f "$snap/traps.md" ]; then
  awk '/^## Do not$/{f=1;next} f&&/^## /{exit} f{print}' "$snap/traps.md" > /tmp/donot.old
  printf 'before: %s\n' "$(count /tmp/donot.old)"
  printf 'delta:  %s bytes\n' "$(( $(wc -c < /tmp/donot.cur) - $(wc -c < /tmp/donot.old) ))"
  lead() { awk '/^## Prove it/{f=1;next} f&&/^### /{exit} f{print}' "$1" | wc -c; }
  printf 'Prove-it lead paragraph: %s -> %s bytes (delta %s)\n' "$(lead "$snap/traps.md")" "$(lead "$pkg/references/traps.md")" \
    "$(( $(lead "$pkg/references/traps.md") - $(lead "$snap/traps.md") ))"
fi

sec "3. where each fact survives a cut (the offline proof, printed as greps over the package)"
for fact in 'else branch' 'spread' 'annotat' 'True({})' '1.5' 'float_parse' 'exit code' 'keyword' "unexpected end of input"; do
  printf '%-24s -> %s\n' "$fact" "$(grep -rlnF --include='*.md' -- "$fact" "$pkg" | sed "s|$pkg/||" | tr '\n' ' ')"
done

sec "4. the gates, on the tree as it is right now"
( cd "$pkg" && printf '$ ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1\n' && out=$(./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1 2>&1); st=$?; printf '%s\n' "$out" | tail -1; printf 'exit=%s\n' "$st" )
( cd "$root" && runq 1 sh skills/eyg-expressions/scripts/check-skill.sh )
( cd "$pkg" && printf '$ ./scripts/check-builtins.sh --subject ../../fixtures/d6752f1\n' && ./scripts/check-builtins.sh --subject ../../fixtures/d6752f1 | tail -2; printf 'exit=%s\n' "${PIPESTATUS[0]}" )
run bash -n "$pkg"/scripts/*.sh
( cd "$root" && runq 1 sh docs/check.sh )
( cd "$root" && run node pi-simple-world-model/bin/world_lint.mjs
  printf '$ world_map.mjs --check\n'; node pi-simple-world-model/bin/world_map.mjs --check
  printf '$ world_verify.mjs --all | tail -1\n'; node pi-simple-world-model/bin/world_verify.mjs --all | tail -1 )
printf '$ git -C fixtures/d6752f1 status --porcelain | wc -l\n'
git -C "$root/fixtures/d6752f1" status --porcelain | wc -l

sec "5. figures for the classes this pass does NOT apply (proposals, priced)"
( cd "$pkg" && python3 scripts/audit-package.py ) | sed -n '/unreachable/,$p' | grep -v ' in references/\| in SKILL.md'
python3 - "$pkg/references/traps.md" <<'PY'
import re, sys, os
p = sys.argv[1]; lines = open(p).read().splitlines()
split = lambda l: re.split(r'(?<!\\)\|', l)
rows = [l for l in lines if l.startswith('| ') and len(split(l)) == 6
        and '---' not in l and not l.startswith('| Trap ')]
cells = sum(len(split(l)[2]) + len(split(l)[3]) + 4 for l in rows)
fence = sum(1 for l in lines if l.startswith('```'))
print(f"traps.md data rows: {len(rows)}; their Wrong+Right cells: {cells} bytes")
print(f"traps.md fence markers: {fence} (= {fence//2} executed fences)")
print(f"traps.md: {os.path.getsize(p)} bytes")
PY
printf 'AGENTS.md %s lines (cap 160); SKILL.md %s lines (pinned at 80)\n' \
  "$(wc -l < "$root/AGENTS.md")" "$(wc -l < "$pkg/SKILL.md")"

if [ "$mode" = after ] && [ -d "$snap" ]; then
  sec "6. the diff of every page this pass touched, printed from the snapshot"
  for f in traps.md effects.md syntax.md; do
    printf '### %s\n' "$f"
    diff -u "$snap/$f" "$pkg/references/$f" | sed "s|$snap/||; s|$pkg/references/||"; 
    before=$(wc -c < "$snap/$f"); after=$(wc -c < "$pkg/references/$f")
    printf 'bytes %s -> %s (delta %s)\n' "$before" "$after" "$((after - before))"
  done
fi
