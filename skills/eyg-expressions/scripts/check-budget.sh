#!/usr/bin/env bash
# check-budget.sh - fail when a file of this skill package is bigger than its declared
# ceiling, and name the two things a size cut has to be based on: duplicate facts and
# unreachable files.
#
# The ceilings are the table in docs/world/decisions/ADR-004-skill-content-budget.md,
# copied here so the gate runs with no network and no model. Bytes and fences are a proxy
# for what a harness loads: this host has no tokenizer, so the loaded model-token figure is
# UNVERIFIED until one probe request is approved (BACKLOG.md). A novel syntax costs more
# per character than prose does, so the byte figure is a floor, not the number.
#
# A file with no ceiling line fails the gate. A ceiling line for a file that is gone fails
# too. Either way the answer is that the map and the tree disagree, and an unmeasured file
# is a file nobody sized.
#
# usage: skills/eyg-expressions/scripts/check-budget.sh [--package DIR] [--self-test]
#   --package DIR  measure a copy of a package instead of this one
#   --self-test    build a copy in a temp dir, run the gate twice on it - clean first, then
#                  with one file padded past its ceiling and one undeclared file added -
#                  and pass only when the clean copy is green and the padded copy is red.
# exit: 0 within every ceiling, 1 past any of them, 2 bad usage.
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
pkg=$(cd "$here/.." && pwd)
self_test=0
while [ $# -gt 0 ]; do
  case "$1" in
    --package) pkg=$(cd "${2:-}" 2>/dev/null && pwd) || { echo "no --package dir"; exit 2; }; shift 2 ;;
    --self-test) self_test=1; shift ;;
    *) echo "usage: $0 [--package DIR] [--self-test]"; exit 2 ;;
  esac
done

# file                     bytes    lines ('-' = no line ceiling)
ceils=$(cat <<'CEIL'
SKILL.md                  6000     80
references/syntax.md      9000      -
references/builtins.md    6000      -
references/effects.md     6000      -
references/traps.md      13000      -
examples/minimal.eyg      1500      -
examples/typical.eyg      1500      -
examples/tricky.eyg       2500      -
traps/not-a-script.eyg    1500      -
traps/bad-exit-code.eyg   1500      -
CEIL
)
total_ceil=40000
max_examples=6
max_traps=4

run_gate() { # run_gate <package dir> - print the table, return 1 past any ceiling
  local p=$1 failed=0 total=0 n f b l got_b got_l want_b want_l
  printf '%-30s %8s %8s %6s %6s %s\n' file bytes ceiling lines max verdict
  while read -r f b l; do
    [ -n "$f" ] || continue
    if [ ! -f "$p/$f" ]; then
      printf '%-30s %8s %8s %6s %6s %s\n' "$f" missing "$b" - - FAIL
      printf '      budgeted file is gone\n'
      failed=$((failed + 1)); continue
    fi
    got_b=$(wc -c < "$p/$f"); got_l=$(wc -l < "$p/$f")
    total=$((total + got_b))
    want_b=$b; want_l=$l
    verdict=PASS; why=''
    if [ "$got_b" -gt "$want_b" ]; then verdict=FAIL; why="$got_b > $want_b bytes"; fi
    if [ "$want_l" != "-" ] && [ "$got_l" -gt "$want_l" ]; then
      verdict=FAIL; why="$why; $got_l > $want_l lines"
    fi
    [ "$verdict" = FAIL ] && failed=$((failed + 1))
    printf '%-30s %8s %8s %6s %6s %s\n' "$f" "$got_b" "$want_b" "$got_l" "$want_l" "$verdict"
    [ "$verdict" = FAIL ] && printf '      %s\n' "${why#'; '}"
  done <<< "$ceils"

  # every content file on disk has to have a ceiling line somewhere above
  for f in $(cd "$p" && find SKILL.md references examples traps -type f 2>/dev/null | sort); do
    case "$f" in *.md|*.eyg) ;; *) continue ;; esac
    if ! grep -q "^$f " <<< "$ceils"; then
      printf '%-30s %8s %8s %6s %6s %s\n' "$f" "$(wc -c < "$p/$f")" none "$(wc -l < "$p/$f")" - FAIL
      printf '      no declared ceiling - size it in ADR-004 and add it here\n'
      failed=$((failed + 1))
    fi
  done

  n=$(cd "$p" && ls examples/*.eyg 2>/dev/null | wc -l)
  [ "$n" -le "$max_examples" ] || { echo "examples/: $n files > $max_examples"; failed=$((failed + 1)); }
  n=$(cd "$p" && ls traps/*.eyg 2>/dev/null | wc -l)
  [ "$n" -le "$max_traps" ] || { echo "traps/: $n files > $max_traps"; failed=$((failed + 1)); }

  printf '%-30s %8s %8s %6s %6s %s\n' TOTAL "$total" "$total_ceil" - - \
    "$([ "$total" -le "$total_ceil" ] && echo PASS || echo FAIL)"
  [ "$total" -le "$total_ceil" ] || failed=$((failed + 1))
  echo "note: bytes, lines and fences proxy the loaded text. Loaded model tokens are"
  echo "      UNVERIFIED here - no tokenizer on this host, and one probe request is a"
  echo "      BACKLOG event. The byte figure is a floor, not the number."
  return "$failed"
}

report_extras() { # the two lists a reduction has to name, from the auditor
  local p=$1 out
  out=$(python3 "$here/audit-package.py" --package "$p" 2>&1)
  echo "== files no written path reaches from SKILL.md (the auditor's heuristic)"
  printf '%s\n' "$out" | awk '/files no written path reaches/{f=1;next} f&&/^$/{exit} f'
  echo "== duplicate-fact candidates (same code span in more than one file)"
  printf '%s\n' "$out" | awk '/duplicate-fact candidates/{f=1;next} f&&/code spans appearing/{print;exit} f'
}

if [ "$self_test" -eq 1 ]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  cp -r "$pkg"/SKILL.md "$pkg"/references "$pkg"/examples "$pkg"/traps "$pkg"/scripts "$tmp/" 2>/dev/null
  echo "self-test on a copy at $tmp - clean copy must pass, padded copy must fail"
  echo "--- pass 1: the clean copy"
  if run_gate "$tmp"; then clean=0; else clean=1; fi
  echo
  report_extras "$tmp"
  echo "--- pass 2: references/traps.md padded past 13000, references/extra.md undeclared"
  python3 - "$tmp" <<'PY'
import sys, os
p = sys.argv[1]
path = os.path.join(p, "references", "traps.md")
pad = "\n".join(f"// filler line {i} to push the file over its declared ceiling" for i in range(300))
open(path, "a", encoding="utf-8").write("\n" + pad + "\n")
open(os.path.join(p, "references", "extra.md"), "w", encoding="utf-8").write(
  "# an undeclared file\n\nNothing in the package budgeted this page, so the gate must say so.\n")
PY
  run_gate "$tmp"; padded=$?
  if [ "$clean" -eq 0 ] && [ "$padded" -ne 0 ]; then
    echo "self-test passed: the gate is green on the real tree and red on an oversized one"
    exit 0
  fi
  echo "self-test FAILED: clean=$clean padded=$padded - a gate that cannot go red measures nothing"
  exit 1
fi

echo "== size budget for $pkg (ceilings from ADR-004-skill-content-budget.md)"
run_gate "$pkg"; budget=$?
echo
report_extras "$pkg"
[ "$budget" -eq 0 ] || exit 1
