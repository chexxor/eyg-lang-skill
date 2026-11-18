#!/usr/bin/env bash
# instrument/grade.sh - grade a recorded answer by EXECUTING what it produced.
#
#   instrument/grade.sh [--repo-cwd DIR] <answer-file>...
#
# For every fenced ```eyg block: `eyg check -c`, `eyg eval -c`, `eyg run -c`.
# A block containing `script: (` is written to a file and graded with
# `eyg check <file>` plus `eyg script <file>` instead. Any `eyg ...` line the
# answer claimed inside an ```sh block is replayed verbatim. The answer's own
# "I verified this" prose is ignored - only these exits count. Blocks run in a
# scratch cwd, so a performed effect cannot touch the repository - and a block
# that imports `eyg_packages/...` by a repo-relative path therefore fails there.
# --repo-cwd DIR grades such a block a second time from DIR (the repo root),
# where that import resolves; check performs no effects so this cannot write.
# Cost, @measured 2026-11-17: under 0.2 s of CLI work per answer.
set -euo pipefail

repo_cwd=''
files=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --repo-cwd) repo_cwd="$2"; shift 2 ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) files+=("$1"); shift 1 ;;
  esac
done
[ "${#files[@]}" -gt 0 ] || { echo "usage: grade.sh [--repo-cwd DIR] <answer-file>..."; exit 2; }
[ -n "$repo_cwd" ] && { [ -d "$repo_cwd" ] || { echo "no --repo-cwd dir at $repo_cwd"; exit 2; }; }

cli="$(command -v eyg || true)"
[ -n "$cli" ] || cli="$HOME/.local/bin/eyg"
[ -x "$cli" ] || { echo "cli=missing - put eyg on PATH"; exit 127; }
echo "cli=$cli"

run() { # run LABEL cmd...: one line per command with its exit and merged output
  local label="$1"
  local out rc
  shift
  if out="$( "$@" 2>&1 )"; then rc=0; else rc=$?; fi
  printf '%s exit=%s out=%s\n' "$label" "$rc" "$(printf '%s' "$out" | tr '\n' '|')"
}

for file in "${files[@]}"; do
  echo "=== $file ==="
  tmp="$(mktemp -d)"
  n="$(awk -v pre="$tmp" '
    BEGIN { b = 0; open = 0; lang = ""; f = "" }
    {
      if (substr($0, 1, 3) == "```") {
        if (open == 0) { open = 1; lang = substr($0, 4); gsub(/[ \t]/, "", lang) }
        else { open = 0; lang = ""; f = "" }
        next
      }
      if (open == 1 && lang == "eyg") {
        if (f == "") { b++; f = sprintf("%s/%02d.eyg", pre, b) }
        print >> f
        next
      }
    }
    END { print b }' "$file")"
  echo "eyg blocks: $n"
  i=0
  for b in "$tmp"/*.eyg; do
    [ -f "$b" ] || continue
    i=$((i + 1))
    if grep -q 'script: (' "$b"; then
      run "block $i [script-file check]" "$cli" check "$b"
      run "block $i [script-file script]" "$cli" script "$b"
    else
      for sub in check eval run; do
        run "block $i [$sub -c]" "$cli" "$sub" -c "$(cat "$b")"
      done
    fi
    if [ -n "$repo_cwd" ]; then
      if out="$( ( cd "$repo_cwd" && "$cli" check -c "$(cat "$b")" ) 2>&1 )"; then rc=0; else rc="$?"; fi
      printf 'block %s [check from repo-cwd] exit=%s out=%s\n' "$i" "$rc" \
        "$(printf '%s' "$out" | tr '\n' '|')"
    fi
  done
  while read -r line; do
    [ -n "$line" ] || continue
    cmd="$(printf '%s' "$line" | sed 's/^[[:space:]]*\$[[:space:]]*//')"
    if out="$(sh -c "$cmd" 2>&1)"; then rc=0; else rc=$?; fi
    printf 'claimed sh line [%s] exit=%s out=%s\n' "$cmd" "$rc" \
      "$(printf '%s' "$out" | tr '\n' '|' | head -c 200)"
  done < <(grep -E '^[[:space:]]*(\$[[:space:]]*)?eyg[[:space:]]' "$file" || true)
  rm -rf "$tmp"
done
