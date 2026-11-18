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
# --contexts DIR adds a third grade for the cases whose answer is a fragment that
# lives in a named repo file: evals/contexts/<case>/preamble.eyg supplies that
# file's imports, epilogue.eyg ends the program, and each line of dirs is a
# repo-relative directory the block is dropped into so a relative import resolves.
# Such a block is labelled `check prepared` or `check prepared tail` (and `eval
# prepared ...`, which prints the value the fragment computes), each also run
# in the listed directories. Prepared grading copies the block into the repo dir
# under a name that is removed straight after; it never edits an existing file.
# Without a context the fragment's free names and relative imports make `-c` fail
# even when the shape is right, which graded four cases 0 on both arms.
# Cost, @measured 2026-11-18: 60 answers in 120 s wall on the fixture subject with
# both prepared variants and the prepared eval (2 s/answer); the plain 3-sub pass is
# 94 s. Prepared grading copies the block into the repo dir under `000_probe.eyg`,
# which is removed straight after, so the fixture stays clean.
set -euo pipefail

repo_cwd=''
ctx_dir=''
files=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --repo-cwd) repo_cwd="$2"; shift 2 ;;
    --contexts) ctx_dir="$2"; shift 2 ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) files+=("$1"); shift 1 ;;
  esac
done
[ "${#files[@]}" -gt 0 ] || { echo "usage: grade.sh [--repo-cwd DIR] <answer-file>..."; exit 2; }
[ -n "$repo_cwd" ] && { [ -d "$repo_cwd" ] || { echo "no --repo-cwd dir at $repo_cwd"; exit 2; }; }
[ -n "$ctx_dir" ] && { [ -d "$ctx_dir" ] || { echo "no --contexts dir at $ctx_dir"; exit 2; }; }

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
  bare="$(basename "$file")"; bare="${bare%.txt}"
  if [[ "$bare" =~ ^(.+)\.(base|skill)(\.[0-9]+)?$ ]]; then bare="${BASH_REMATCH[1]}"; fi
  ctx="${ctx_dir:+$ctx_dir/$bare}"
  [ -n "$ctx" ] && [ -e "$ctx" ] || ctx=''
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
        ( cd "$tmp" && run "block $i [$sub -c]" "$cli" "$sub" -c "$(cat "$b")" )
      done
    fi
    if [ -n "$ctx" ]; then
      # two variants: `bare` is the block as the file's last expression, `tail`
      # appends epilogue.eyg for the block that ends in a `let` binding. A file
      # that is import + one expression needs no epilogue, and a bare `0` after
      # a complete expression is a parse error, so both are tried.
      for variant in bare tail; do
        cp "$b" "$tmp/v.eyg"
        [ -f "$ctx/preamble.eyg" ] && { cat "$ctx/preamble.eyg" "$tmp/v.eyg" > "$tmp/w.eyg"; mv "$tmp/w.eyg" "$tmp/v.eyg"; }
        suf=''
        if [ "$variant" = tail ]; then
          [ -f "$ctx/epilogue.eyg" ] || continue
          cat "$tmp/v.eyg" "$ctx/epilogue.eyg" > "$tmp/w.eyg"; mv "$tmp/w.eyg" "$tmp/v.eyg"; suf=' tail'
        fi
        ( cd "$tmp" && run "block $i [check prepared${suf}]" "$cli" check "$tmp/v.eyg" )
        ( cd "$tmp" && run "block $i [eval prepared${suf}]" "$cli" eval "$tmp/v.eyg" )
        if [ -f "$ctx/dirs" ]; then
          [ -n "$repo_cwd" ] || { echo "block $i [prepared dirs skipped] exit=2"; continue; }
          while read -r spec; do
            [ -n "$spec" ] || continue
            d="${spec%%$'\t'*}"; ppf="${ctx}/preamble.eyg"
            if [[ "$spec" == *$'\t'* ]]; then d="${spec%%$'\t'*}"; ppf="$ctx/${spec#*$'\t'}"; fi
            mkdir -p "$repo_cwd/$d"
            probe="$repo_cwd/$d/000_probe.eyg"
            cp "$tmp/v.eyg" "$probe"
            [ -f "$ppf" ] && { cat "$ppf" "$probe" > "$probe.x"; mv "$probe.x" "$probe"; }
            run "block $i [check prepared${suf} in $d]" "$cli" check "$probe"
            rm -f "$probe"
          done < "$ctx/dirs"
        fi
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
    if out="$( ( cd "$tmp" && sh -c "$cmd" ) 2>&1 )"; then rc=0; else rc=$?; fi
    printf 'claimed sh line [%s] exit=%s out=%s\n' "$cmd" "$rc" \
      "$(printf '%s' "$out" | tr '\n' '|' | head -c 200)"
  done < <(grep -E '^[[:space:]]*(\$[[:space:]]*)?eyg[[:space:]]' "$file" || true)
  rm -rf "$tmp"
done
