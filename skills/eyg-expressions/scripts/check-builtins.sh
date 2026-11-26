#!/usr/bin/env bash
# check-builtins.sh - this package's builtin table against the subject's own source of names.
#
# references/builtins.md is copied knowledge. A copy drifts: a builtin added, renamed or dropped in
# the language leaves this page quietly wrong, and a wrong builtin name is the failure the skill is
# measured on. This script re-derives the name set from the subject, read-only, in both directions:
#   a name here that the subject does not have   -> the page invented something
#   a name the subject has that is missing here  -> the page went stale
#
# usage: scripts/check-builtins.sh [--subject DIR]     (default: ../../fixtures/d6752f1)
#        scripts/check-builtins.sh --self-test        (offline, 0 model requests, no subject needed)
# exit:  0 the two sets match, 1 they drift, 2 no subject table to compare against.
#
# --self-test exists because a green run of a comparator proves nothing on its own: the two greps
# could both be matching nothing and still answer green. The self-test plants one name in each
# direction in a temp copy and requires the gate to answer red, before it checks the real pair.
set -uo pipefail

skill_dir=$(cd "$(dirname "$0")/.." && pwd)
subject='../../fixtures/d6752f1'
self_test=0
while [ $# -gt 0 ]; do
  case "$1" in
    --subject) subject=${2:-}; shift 2 ;;
    --self-test) self_test=1; shift ;;
    *) echo "usage: $0 [--subject DIR] [--self-test]"; exit 2 ;;
  esac
done

run_gate() { # run_gate <package dir> <subject dir> - print the drift, return 1 when the sets differ
  local p=$1 s=$2
  local table here there bad=0 extra missing
  table="$s/guides/builtins_reference.md"
  if [ ! -f "$table" ]; then echo "no builtin table in subject: $table"; return 2; fi
  if [ ! -f "$p/references/builtins.md" ]; then echo "no builtin table in package: $p/references/builtins.md"; return 2; fi
  here=$(grep -oE '^\| `(!!?[a-z_][a-z_0-9]*)`' "$p/references/builtins.md" | sed 's/^| `//; s/`$//' | tr -d '!' | sort -u)
  there=$(grep -oE '^\| `(!!?[a-z_][a-z_0-9]*)`' "$table" | sed 's/^| `//; s/`$//' | tr -d '!' | sort -u)
  printf 'package table: %s names\nsubject table:  %s names (%s)\n' \
    "$(printf '%s\n' "$here" | grep -c .)" "$(printf '%s\n' "$there" | grep -c .)" "$table"
  extra=$(comm -23 <(printf '%s\n' "$here") <(printf '%s\n' "$there"))
  missing=$(comm -13 <(printf '%s\n' "$here") <(printf '%s\n' "$there"))
  if [ -n "$extra" ]; then echo "in this package, not in the language:"; printf '  %s\n' $extra; bad=1; fi
  if [ -n "$missing" ]; then echo "in the language, missing from this package:"; printf '  %s\n' $missing; bad=1; fi
  if [ "$bad" = 0 ]; then
    echo "builtins: green, $(printf '%s\n' "$here" | grep -c .) names match the subject in both directions"
    echo "sourced count: $(printf '%s\n' "$there" | grep -c .)"
  fi
  return "$bad"
}

if [ "$self_test" -eq 1 ]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  mkdir -p "$tmp/pkg/references" "$tmp/fake/guides"
  cp "$skill_dir/references/builtins.md" "$tmp/pkg/references/builtins.md"
  cp "$skill_dir/../../fixtures/d6752f1/guides/builtins_reference.md" "$tmp/fake/guides/builtins_reference.md" 2>/dev/null \
    || cp "$subject/guides/builtins_reference.md" "$tmp/fake/guides/builtins_reference.md"
  echo "self-test on a temp copy - the planted copy must be red before the real pair is green"
  echo "--- pass 1: planted drift, one name in each direction"
  echo "    the fake language table loses one name the package still lists (a rename upstream),"
  echo "    and gains one the package never heard of (a builtin added upstream)"
  # pick a name the real pair agrees on, and drop it from the fake subject table
  drop=$(grep -oE '^\| `(!!?[a-z_][a-z_0-9]*)`' "$tmp/fake/guides/builtins_reference.md" \
    | sed 's/^| `//; s/`$//' | tr -d '!' | sort -u | head -1)
  sed -i "s/^| \`!\{1,2\}$drop\`/| \`REMOVED $drop\`/" "$tmp/fake/guides/builtins_reference.md"
  printf '| `!zzz_planted_builtin` | planted so the comparator has something to find | %s |\n' "$drop" \
    >> "$tmp/fake/guides/builtins_reference.md"
  run_gate "$tmp/pkg" "$tmp/fake"; planted=$?
  echo "planted gate rc=$planted (a name removed from the language, a name added to it)"
  echo
  echo "--- pass 2: the real package against the real subject"
  run_gate "$skill_dir" "$subject"; clean=$?
  echo "clean gate rc=$clean"
  if [ "$planted" -eq 1 ] && [ "$clean" -eq 0 ]; then
    echo "self-test passed: red on a planted drift both ways, green on the real pair - the gate can fail"
    exit 0
  fi
  echo "self-test FAILED: planted=$planted clean=$clean - a gate that cannot go red measures nothing"
  exit 1
fi

run_gate "$skill_dir" "$subject"; exit $?
