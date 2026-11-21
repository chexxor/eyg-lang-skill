#!/usr/bin/env bash
# verify-snippets.sh - execute every fenced block and every whole .eyg file in this
# skill package.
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
# Two more checks exist only for a whole file, because they need a path:
#   eyg-script / eyg-script-fail   `eyg script <file>` exits 0 / exits nonzero.
#
# Every `examples/*.eyg` and `traps/*.eyg` file is carried too, as a whole file rather
# than a fence. A whole file has no info string, so it declares its check in a comment in
# its first ten lines: `// gate: eyg-run`, `// gate: eyg-script`, `// gate: eyg-script-fail`,
# `// gate: eyg` or `// gate: eyg-fail`; the default is `eyg-run`. A whole file is copied
# into its own scratch directory and run by relative path there, because a relative
# filesystem path in EYG resolves against the directory of the source expression - so an
# example that performs `WriteFile` writes into the scratch directory, never into this
# package or into the subject. A whole file therefore cannot import `eyg_packages/...`:
# those paths resolve against the scratch directory, not the subject. Put such an example
# in a fence, which runs with cwd inside the subject.
#
# `examples/` holds programs that must work; `traps/` holds programs whose failure is the
# lesson - a file there declares a check that must fail, so a trap that stops failing is
# reported like any other stale claim.
#
# usage: skills/eyg-expressions/scripts/verify-snippets.sh [--subject DIR] [--self-test]
#   --self-test runs no file of this package. It plants two examples in a scratch
#   package - one that must pass and one with an invented builtin that must go red -
#   and passes only when the planted one actually fails. A gate that cannot be made
#   red is a gate that reports nothing.
#
# --subject DIR runs the analysis fences (`eyg`, `eyg-parse`, `eyg-fail`) in DIR - the
# subject tree, a detached fixture of the language repository - because a fence that
# imports `eyg_packages/...` resolves that path against the cwd. `eyg-run`, `eyg-script`
# and `sh` fences still run in the scratch cwd, so a performed effect cannot touch the
# subject.
# exit:  0 every block behaved as declared, 1 at least one did not (including an
#        unknown fence - a fence nobody checks is a claim nobody proved). Under
#        --self-test the answer is inverted: 0 only when a planted block went red.
set -uo pipefail

skill_dir=$(cd "$(dirname "$0")/.." && pwd)
subject=''
self_test=0
while [ $# -gt 0 ]; do
  case "$1" in
    --subject) subject=${2:-}; [ -d "$subject" ] || { echo "no --subject dir"; exit 2; }; shift 2 ;;
    --self-test) self_test=1; shift ;;
    *) echo "usage: $0 [--subject DIR] [--self-test]"; exit 2 ;;
  esac
done
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

manifest="$work/manifest"
: > "$manifest"

if [ "$self_test" -eq 1 ]; then
  skill_dir="$work/planted"
  mkdir -p "$skill_dir/examples"
  printf '// good.eyg - the gate must report this one PASS.\n// gate: eyg-run\nperform StandardOut("planted ok\\n")\n' \
    > "$skill_dir/examples/good.eyg"
  printf '// broken.eyg - no such builtin, so the gate must report this one FAIL.\n// gate: eyg-run\nperform StandardOut(!not_a_real_builtin("x"))\n' \
    > "$skill_dir/examples/broken.eyg"
  echo "self-test: two planted examples, one good and one with an invented builtin"
fi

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
        printf "%d|%s|%s|%d|block\n", idx, info, file, NR >> man
      } else {
        inside = 0
      }
      next
    }
    inside { print > (dir "/blk-" idx) }
  ' "$f"
done

for f in "$skill_dir"/examples/*.eyg "$skill_dir"/traps/*.eyg; do
  [ -f "$f" ] || continue
  idx=$(( $(wc -l < "$manifest") + 1 ))
  fence=$(awk 'NR <= 10 && $0 ~ /^\/\/ gate:/ { sub(/^\/\/ gate:[ \t]*/, ""); print; exit }' "$f")
  [ -n "$fence" ] || fence=eyg-run
  printf '%d|%s|%s|%d|file\n' "$idx" "$fence" "$f" 1 >> "$manifest"
done

printf '%-5s %-9s %-9s %-44s %s\n' block fence line source exit
failed=0
blocks=0
while IFS='|' read -r idx fence file line kind; do
  block="$work/blk-$idx"
  if [ "${kind:-block}" = block ] && [ ! -f "$block" ]; then continue; fi
  blocks=$((blocks + 1))
  code=''
  [ -f "$block" ] && code=$(cat "$block")
  if [ "${kind:-block}" = file ]; then
    rundir="$work/run-$idx"
    mkdir -p "$rundir"
    cp "$file" "$rundir/"
    target="./$(basename "$file")"
  fi
  case "$fence" in
    eyg)      want=0; if [ "${kind:-block}" = file ]; then cmd=(eyg check "$target"); else cmd=(eyg check -c "$code"); fi ;;
    eyg-parse) want=0; if [ "${kind:-block}" = file ]; then cmd=(eyg parse "$target"); else cmd=(eyg parse -c "$code"); fi ;;
    eyg-run)  want=0; if [ "${kind:-block}" = file ]; then cmd=(eyg run "$target"); else cmd=(eyg run -c "$code"); fi ;;
    eyg-script) want=0; if [ "${kind:-block}" = file ]; then cmd=(eyg script "$target"); else failed=$((failed + 1)); printf '%-5s %-9s %-9s %-44s %s\n' "$idx" "$fence" "$line" "eyg-script needs a whole file, not a fence" SKIP; continue; fi ;;
    eyg-script-fail) want=1; if [ "${kind:-block}" = file ]; then cmd=(eyg script "$target"); else failed=$((failed + 1)); printf '%-5s %-9s %-9s %-44s %s\n' "$idx" "$fence" "$line" "eyg-script-fail needs a whole file, not a fence" SKIP; continue; fi ;;
    eyg-fail) want=1; if [ "${kind:-block}" = file ]; then cmd=(eyg check "$target"); else cmd=(eyg check -c "$code"); fi ;;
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
  if [ "${kind:-block}" = file ]; then
    out=$( ( cd "$rundir" && "${cmd[@]}" ) 2>&1 ); status=$?
  elif [ -n "$subject" ] && { [ "$fence" = eyg ] || [ "$fence" = eyg-fail ] || [ "$fence" = eyg-parse ]; }; then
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

if [ "$self_test" -eq 1 ]; then
  if [ "$blocks" -ge 2 ] && [ "$failed" -ge 1 ]; then
    echo "self-test passed: $failed of $blocks planted blocks went red"
    exit 0
  fi
  echo "self-test FAILED: the planted broken example did not go red"
  exit 1
fi

[ "$failed" -eq 0 ] || exit 1
