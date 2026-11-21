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
# exit:  0 the two sets match, 1 they drift, 2 no subject table to compare against.
set -uo pipefail

skill_dir=$(cd "$(dirname "$0")/.." && pwd)
subject=${2:-}
[ "${1:-}" = "--subject" ] || subject='../../fixtures/d6752f1'
[ -d "$subject" ] || { echo "no subject dir: $subject"; exit 2; }
table="$subject/guides/builtins_reference.md"
[ -f "$table" ] || { echo "no builtin table in subject: $table"; exit 2; }

here=$(grep -oE '^\| `(!!?[a-z_][a-z_0-9]*)`' "$skill_dir/references/builtins.md" \
  | sed 's/^| `//; s/`$//' | tr -d '!' | sort -u)
there=$(grep -oE '^\| `(!!?[a-z_][a-z_0-9]*)`' "$table" \
  | sed 's/^| `//; s/`$//' | tr -d '!' | sort -u)

n_here=$(printf '%s\n' "$here" | grep -c .)
n_there=$(printf '%s\n' "$there" | grep -c .)
printf 'package table: %s names\nsubject table:  %s names (%s)\n' "$n_here" "$n_there" "$table"

bad=0
extra=$(comm -23 <(printf '%s\n' "$here") <(printf '%s\n' "$there"))
missing=$(comm -13 <(printf '%s\n' "$here") <(printf '%s\n' "$there"))
if [ -n "$extra" ]; then
  echo "in this package, not in the language:"; printf '  %s\n' $extra; bad=1
fi
if [ -n "$missing" ]; then
  echo "in the language, missing from this package:"; printf '  %s\n' $missing; bad=1
fi
if [ "$bad" = 0 ]; then
  echo "builtins: green, $n_here names match the subject in both directions"
  echo "sourced count: $n_there"
fi
exit $bad
