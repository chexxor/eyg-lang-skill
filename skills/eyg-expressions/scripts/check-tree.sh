#!/usr/bin/env bash
# check-tree.sh - fail when the package directory holds an entry the package does not declare.
#
# Why this exists. The budget gate counts SKILL.md, references/, examples/ and traps/ only, so
# a file that is none of those is invisible to every gate here and the next `git add skills`
# commits it. On 2026-11-25 five untracked PostScript files named argparse, re, subprocess, sys
# and tempfile appeared inside skills/eyg-expressions/ - five files of 55,064,7xx bytes, 263 MB
# in all, an ImageMagick render that landed in the product directory and that no gate reported
# and nothing in the tree opened. They were deleted the same day; this gate is what stops the
# class from ever being committed again.
#
# The declared layout is the one ADR-004 and the loading rules describe: SKILL.md at the top,
# references/ for the one-hop pages, examples/ and traps/ for whole programs, scripts/ for the
# gates an agent runs. Anything else at any level - a stray file, a nested directory, a dot
# file, a page of the wrong kind - fails. Undeclared bytes are printed so a big file cannot
# hide behind a one-word verdict.
#
# usage: skills/eyg-expressions/scripts/check-tree.sh [--package DIR] [--self-test]
#   --package DIR  check a copy of a package instead of this one
#   --self-test    copy the package to a temp dir, require it green, plant a small stand-in
#                  for the class above at the copy's top level, and pass only when the clean
#                  copy is green AND the planted copy is red. No network, 0 model requests.
# exit: 0 every entry declared, 1 something is not, 2 bad usage.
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

TAB=$(printf '\t')
run_gate() { # run_gate <package dir> - one row per entry, return 1 when any entry is undeclared
  local p=$1 entries=0 files=0 dirs=0 bad=0 junk=0 y f size verdict
  printf '%-34s %-5s %10s %-11s %s\n' path kind bytes verdict why
  while read -r y f; do
    [ -n "$f" ] || continue
    entries=$((entries + 1))
    verdict=declared
    case "$y" in
      d) dirs=$((dirs + 1))
         case "$f" in
           references|scripts|examples|traps) ;;
           *) verdict=undeclared ;;
         esac
         ;;
      f) files=$((files + 1))
         case "$f" in
           SKILL.md) ;;
           references/*.md) ;;
           scripts/*.sh|scripts/*.py) ;;
           examples/*.eyg) ;;
           traps/*.eyg) ;;
           *) verdict=undeclared ;;
         esac
         ;;
      *) entries=$((entries - 1)); continue ;;
    esac
    if [ "$y" = d ]; then size='-'; else size=$(wc -c < "$p/$f"); fi
    if [ "$verdict" = undeclared ]; then
      bad=$((bad + 1)); [ "$y" = f ] && junk=$((junk + size))
      printf '%-34s %-5s %10s %-11s %s\n' "$f" "$y" "$size" UNDECLARED \
        "not SKILL.md, references/*.md, scripts/*.{sh,py}, examples/*.eyg or traps/*.eyg"
    else
      printf '%-34s %-5s %10s %-11s %s\n' "$f" "$y" "$size" ok -
    fi
  done < <(cd "$p" && find . -mindepth 1 -printf '%y\t%p\n' 2>/dev/null \
           | sed 's#\t\./#\t#' | sort -t"$TAB" -k2)
  printf '%-34s %-5s %10s %-11s %s\n' TOTAL entries junk TOTAL \
    "$([ "$bad" -eq 0 ] && echo PASS || echo FAIL)"
  echo "checked $entries entries ($files files, $dirs dirs); $bad undeclared, $junk undeclared bytes"
  return "$bad"
}

if [ "$self_test" -eq 1 ]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  cp -r "$pkg"/SKILL.md "$pkg"/references "$pkg"/scripts "$pkg"/examples "$pkg"/traps "$tmp/" 2>/dev/null
  echo "self-test on a copy at $tmp - the clean copy must be green, the planted copy red"
  echo "--- pass 1: the clean copy"
  if run_gate "$tmp"; then clean=0; else clean=1; fi
  echo
  echo "--- pass 2: a planted stand-in for the 2026-11-25 class (one small top-level file,"
  echo "    named after a Python module, that no gate above would have seen)"
  printf '%%!PS-Adobe-3.0\n%%%%Creator: (ImageMagick)\n%%%%Title: (argparse)\n' > "$tmp/argparse"
  head -c 2048 /dev/zero | tr '\0' ' ' >> "$tmp/argparse"
  run_gate "$tmp" | grep -E 'argparse|TOTAL|checked'
  planted=$?
  if [ "$clean" -eq 0 ] && [ "$planted" -ne 0 ]; then
    echo "self-test passed: green on the real tree, red with a planted stray - the gate can fail"
    exit 0
  fi
  echo "self-test FAILED: clean=$clean planted=$planted - a gate that cannot go red measures nothing"
  exit 1
fi

echo "== the layout of $pkg (what the package declares)"
run_gate "$pkg"; exit $?
