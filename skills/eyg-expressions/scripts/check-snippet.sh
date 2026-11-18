#!/usr/bin/env bash
# Check the EYG you are about to show, before you show it.
#
#   scripts/check-snippet.sh '<code>'          # a one-shot snippet
#   scripts/check-snippet.sh -f <file.eyg>     # a whole module
#
# Answers "snippet check=<exit> eval=<exit> run=<exit>" and exits 0 only when `eyg check -c`
# accepts the snippet. A snippet with a free variable, a blank line of bare expressions,
# or a trailing `let` answers check=1: it is a fragment, not a program, and must not be
# pasted as runnable code. The `-f` form runs a whole module and exits 0 when `eyg script`
# exits 0, because `eyg check` on a script module also demands an Integer return type.
# The CLI is resolved as `command -v eyg`, else $HOME/.local/bin/eyg (the path in
# guides/install_prebuilt.md), and the path used is printed - a check=127 means no CLI.
set -uo pipefail

if [ "$#" -lt 1 ]; then
  echo "usage: check-snippet.sh '<code>' | -f <file.eyg>" >&2
  exit 2
fi

if eyg=$(command -v eyg); then :
elif [ -x "$HOME/.local/bin/eyg" ]; then eyg="$HOME/.local/bin/eyg"
else
  printf 'no eyg CLI: PATH has none and $HOME/.local/bin/eyg is not executable\n' >&2
  exit 127
fi
printf 'cli=%s\n' "$eyg"

if [ "$1" = "-f" ]; then
  [ "$#" -eq 2 ] || { echo "usage: check-snippet.sh -f <file.eyg>" >&2; exit 2; }
  file="$2"
  [ -f "$file" ] || { echo "no such file: $file" >&2; exit 2; }
  check_out=$("$eyg" check "$file" 2>&1); check=$?
  script_out=$($eyg script "$file" 2>&1); script=$?
  printf 'file check=%s script=%s\ncheck: %s\nscript: %s\n' "$check" "$script" "$check_out" "$script_out"
  [ "$check" -eq 0 ] || exit 1
  exit 0
fi

code="$1"
check_out=$("$eyg" check -c "$code" 2>&1); check=$?
eval_out=$($eyg eval -c "$code" 2>&1); eval=$?
run_out=$($eyg run -c "$code" 2>&1); run=$?
printf 'snippet check=%s eval=%s run=%s\ncheck: %s\neval: %s\nrun: %s\n' "$check" "$eval" "$run" "$check_out" "$eval_out" "$run_out"
[ "$check" -eq 0 ] || exit 1
exit 0
