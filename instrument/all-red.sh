#!/usr/bin/env bash
# instrument/all-red.sh - every offline self-test in this package, in one command.
#
#   instrument/all-red.sh              run every self-test; exit 1 if any entry fails
#   instrument/all-red.sh --list       print the entries and exit 0, run nothing
#   instrument/all-red.sh --with-checks  also run the world-model and doc gates (the green half)
#   instrument/all-red.sh --self-test  prove THIS aggregator reports red: a planted failing entry
#                                      is printed red before the real list is run and read green
#
# Why this exists. `AGENTS.md`'s definition of done asks for every gate touched by a change to be
# re-run, and a workspace rule says a new gate is not done until an offline `--self-test` shows it
# can go red. Those self-tests exist - twenty-three of them - but no command runs them together, so
# each session re-types the list and a gate gets skipped by memory rather than by decision.
# `docs/check.sh` checks the docs, not the gates, so this is the missing half.
#
# Two sections: SELF-TESTS, where each entry plants its own violation and must then read green - a
# PASS here means the gate is capable of saying no, which a green run alone cannot prove; and CHECKS
# (--with-checks), the world-model and doc gates run as they are, which proves the tree agrees with
# itself today. Nothing here sends a model request: the launch gate and the three sweep self-tests
# use the `pi` shim, not a provider.
set -euo pipefail
start_cwd="$PWD"
lab="$(git rev-parse --show-toplevel 2>/dev/null || echo "$start_cwd")"

# name | command. Commands run from the repository root except the product gates, which are run
# from skills/eyg-expressions because their default --subject is relative to that directory.
self_names=(
  product-check-budget product-check-builtins product-check-links product-check-grammar
  product-check-exits product-check-tree product-check-skill product-verify-snippets
  instrument-score instrument-aggregate instrument-profile instrument-grade
  instrument-trace instrument-load-table instrument-p-lane instrument-hotpath
  instrument-loaded-path-rules instrument-ablate instrument-launch-gate instrument-persona-run
  instrument-selftest-retry instrument-selftest-serial instrument-selftest-case-glob
)
self_cmds=(
  "cd $lab/skills/eyg-expressions && ./scripts/check-budget.sh --self-test"
  "cd $lab/skills/eyg-expressions && ./scripts/check-builtins.sh --self-test --subject ../../fixtures/d6752f1"
  "cd $lab/skills/eyg-expressions && ./scripts/check-links.sh --self-test --subject ../../fixtures/d6752f1"
  "cd $lab/skills/eyg-expressions && ./scripts/check-grammar.sh --self-test --subject ../../fixtures/d6752f1"
  "cd $lab/skills/eyg-expressions && python3 scripts/check-exits.py --self-test"
  "cd $lab/skills/eyg-expressions && ./scripts/check-tree.sh --self-test"
  "cd $lab/skills/eyg-expressions && ./scripts/check-skill.sh --self-test"
  "cd $lab/skills/eyg-expressions && ./scripts/verify-snippets.sh --self-test --subject ../../fixtures/d6752f1"
  "node $lab/instrument/score.mjs --self-test"
  "node $lab/instrument/aggregate.mjs --self-test"
  "node $lab/instrument/profile.mjs --self-test"
  "bash $lab/instrument/grade.sh --self-test"
  "node $lab/instrument/trace.mjs --self-test"
  "node $lab/instrument/load-table.mjs --self-test"
  "node $lab/instrument/p-lane-score.mjs --self-test"
  "bash $lab/instrument/hotpath.sh --self-test"
  "bash $lab/instrument/loaded-path-rules.sh --self-test"
  "sh $lab/instrument/ablate.sh --self-test"
  "bash $lab/instrument/launch-gate.sh --provider selftest --model shim/self-test --cwd $lab/fixtures/d6752f1 --self-test"
  "bash $lab/instrument/persona-run.sh --self-test"
  "bash $lab/instrument/selftest-retry.sh $lab/.ai-work/all-red-shims/retry"
  "bash $lab/instrument/selftest-serial.sh $lab/.ai-work/all-red-shims/serial"
  "bash $lab/instrument/selftest-case-glob.sh $lab/.ai-work/all-red-shims/case-glob"
)

check_names=(world-lint world-map world-verify docs-gate harness-parse)
check_cmds=(
  "node $lab/pi-simple-world-model/bin/world_lint.mjs"
  "node $lab/pi-simple-world-model/bin/world_map.mjs --check"
  "node $lab/pi-simple-world-model/bin/world_verify.mjs --all"
  "sh $lab/docs/check.sh"
  "bash -n $lab/instrument/*.sh && node --check $lab/instrument/score.mjs && node --check $lab/instrument/aggregate.mjs && node --check $lab/instrument/profile.mjs && node --check $lab/instrument/trace.mjs && node --check $lab/instrument/load-table.mjs && node --check $lab/instrument/p-lane-score.mjs"
)

if [ "${1:-}" = "--list" ]; then
  for i in "${!self_names[@]}"; do printf 'self-test  %-28s %s\n' "${self_names[$i]}" "${self_cmds[$i]}"; done
  for i in "${!check_names[@]}"; do printf 'check      %-28s %s\n' "${check_names[$i]}" "${check_cmds[$i]}"; done
  echo "entries: ${#self_names[@]} self-tests, ${#check_names[@]} checks (--with-checks); 0 provider requests in any of them"
  exit 0
fi

failures=''
# The three sweep self-tests write their shim arms into a scratch dir here, not into evals/runs:
# a gate that runs every session should not add a record directory every session. They clear it
# themselves, and so does this line.
rm -rf "$lab/.ai-work/all-red-shims"

run_one() { # <kind> <name> <cmd> -> prints one line, records the failure, returns the exit code
  local kind="$1" name="$2" cmd="$3" t0 t1 rc out
  t0="$(date +%s%3N)"; rc=0; out="$(bash -c "$cmd" 2>&1)" || rc=$?; t1="$(date +%s%3N)"
  printf '%-10s %-28s %4s ms  %s\n' "$kind" "$name" "$((t1 - t0))" "$(tail -1 <<< "$out")"
  if [ "$rc" != 0 ]; then
    printf '           RED %s: %s (exit %s)\n' "$name" "$(tail -1 <<< "$out")" "$rc"
    failures="$failures $name"
  fi
  return 0
}

run_all() { # <kind> <names-array> <cmds-array>
  local kind="$1"; declare -n N="$2"; declare -n C="$3"
  for i in "${!N[@]}"; do run_one "$kind" "${N[$i]}" "${C[$i]}"; done
}

if [ "${1:-}" = "--self-test" ]; then
  # The plant: one entry that must fail, one that must pass. If the aggregator reports the plant
  # green, the aggregator is the broken gate, not the tree.
  plant_names=(planted-red real-self-test)
  plant_cmds=('echo "planted: a gate that should have failed"; exit 1' "node $lab/instrument/trace.mjs --self-test")
  failures=''
  run_all "plant" plant_names plant_cmds
  [ -n "$failures" ] || { echo "all-red self-test: FAIL - the planted red entry was not reported red"; exit 1; }
  echo "all-red self-test: planted red accepted (planted-red reported RED, exit 1 path taken)"
  failures=''
  run_all "self-test" self_names self_cmds
  [ -z "$failures" ] || { echo "all-red self-test: FAIL - the real self-tests did not all pass:$failures"; exit 1; }
  dirty="$(git -C "$lab/fixtures/d6752f1" status --porcelain | wc -l)"
  [ "$dirty" = 0 ] || { echo "all-red self-test: FAIL - the fixture is dirty ($dirty lines)"; exit 1; }
  echo "all-red self-test: green - the planted red was caught and ${#self_names[@]} real self-tests passed (0 provider requests)"
  exit 0
fi

t0="$(date +%s%3N)"
with_checks=0
[ "${1:-}" = "--with-checks" ] && with_checks=1
echo "all-red: ${#self_names[@]} self-tests$( [ "$with_checks" = 1 ] && echo " + ${#check_names[@]} checks"), run from $lab, 0 provider requests"
run_all "self-test" self_names self_cmds
if [ "$with_checks" = 1 ]; then run_all "check" check_names check_cmds; fi
t1="$(date +%s%3N)"
dirty="$(git -C "$lab/fixtures/d6752f1" status --porcelain | wc -l)"
echo "all-red: fixture dirt lines $dirty (want 0)"
if [ -n "$failures" ]; then
  echo "all-red: RED - failed entries:$failures"
  exit 1
fi
echo "all-red: green - $(( ${#self_names[@]} + (with_checks ? ${#check_names[@]} : 0) )) entries passed in $(( (t1 - t0) / 1000 )) s, 0 requests"
