#!/usr/bin/env bash
# verify-snippets.sh - execute every fenced block in this skill package.
#
# A fence's info string declares the check the block must survive:
#   eyg-parse `eyg parse -c` exits 0          valid source that cannot type-check
#                                             (a `todo` still standing)
#   eyg       `eyg check -c` exits 0        valid source, type-checks
#   eyg-run   `eyg run -c` exits 0          valid and runnable
#   eyg-fail  `eyg check -c` exits nonzero  a trap the skill calls a trap
#   sh        `bash -e` exits 0             a command the skill tells you to run
#   A block naming this script is reported SKIP and never run - running it here
#   would recurse.
#
# usage: skills/eyg-expressions/scripts/verify-snippets.sh [--subject DIR]
#
# --subject DIR runs the analysis fences (`eyg`, `eyg-parse`, `eyg-fail`) in DIR - the
# subject tree, a detached fixture of the language repository - because a fence that
# imports `eyg_packages/...` resolves that path against the cwd. `eyg-run` and `sh` fences
# still run in the scratch cwd, so a performed effect cannot touch the subject.
# exit:  0 every block behaved as declared, 1 at least one did not (including an
#        unknown fence - a fence nobody checks is a claim nobody proved).
set -uo pipefail

skill_dir=$(cd "$(dirname "$0")/.." && pwd)
subject=''
if [ "${1:-}" = "--subject" ]; then subject="$2"; [ -d "$subject" ] || { echo "no --subject dir"; exit 2; }; fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

manifest="$work/manifest"
: > "$manifest"

for f in "$skill_dir/SKILL.md" "$skill_dir"/references/*.md; do
  [ -f "$f" ] || continue
  base=$(wc -l < "$manifest")
  awk -v file="$f" -v dir="$work" -v man="$manifest" -v base="$base" '
    /^```/ {
      if (!inside) {
        inside = 1
        info = $0
        sub(/^```/, "", info)
        sub(/[ \t]+$/, "", info)
        k++
        idx = base + k
        printf "%d|%s|%s|%d\n", idx, info, file, NR >> man
      } else {
        inside = 0
      }
      next
    }
    inside { print > (dir "/blk-" idx) }
  ' "$f"
done

printf '%-5s %-9s %-9s %-44s %s\n' block fence line source exit
failed=0
blocks=0
while IFS='|' read -r idx fence file line; do
  block="$work/blk-$idx"
  [ -f "$block" ] || continue
  blocks=$((blocks + 1))
  code=$(cat "$block")
  case "$fence" in
    eyg)      want=0; cmd=(eyg check -c "$code") ;;
    eyg-parse) want=0; cmd=(eyg parse -c "$code") ;;
    eyg-run)  want=0; cmd=(eyg run -c "$code") ;;
    eyg-fail) want=1; cmd=(eyg check -c "$code") ;;
    sh)       want=0; cmd=(bash -e "$block") ;;
    *)
      if grep -q 'verify-snippets\.sh' "$block"; then
        printf '%-5s %-9s %-9s %-44s %s\n' "$idx" "$fence" "$line" "self-reference - cannot run from here" SKIP
        continue
      fi
      printf '%-5s %-9s %-9s %-44s %s\n' "$idx" "${fence:-<none>}" "$line" "unknown fence - add a case" SKIP
      failed=$((failed + 1))
      continue
      ;;
  esac
  if [ -n "$subject" ] && { [ "$fence" = eyg ] || [ "$fence" = eyg-fail ] || [ "$fence" = eyg-parse ]; }; then
    out=$( ( cd "$subject" && "${cmd[@]}" ) 2>&1 ); status=$?
  else
    out=$("${cmd[@]}" 2>&1); status=$?
  fi
  verdict=PASS
  if [ "$want" -eq 0 ] && [ "$status" -ne 0 ]; then verdict=FAIL; fi
  if [ "$want" -eq 1 ] && [ "$status" -eq 0 ]; then verdict=FAIL; fi
  [ "$verdict" = FAIL ] && failed=$((failed + 1))
  printf '%-5s %-9s %-9s %-44s %s %s\n' \
    "$idx" "$fence" "$line" "$(basename "$file")" "$status" "$verdict"
  if [ "$verdict" = FAIL ]; then
    printf '      %s\n' "$(printf '%s' "$out" | head -2 | tr '\n' ' ')"
  fi
done < "$manifest"

echo "$blocks blocks checked, $failed failed"
[ "$failed" -eq 0 ] || exit 1
