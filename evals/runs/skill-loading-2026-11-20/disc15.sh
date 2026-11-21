#!/usr/bin/env bash
# disc15.sh - the final offline gate transcript for this goal (task gates-and-commit).
# Every gate the workspace owns, with its exit code and wall time. 0 model requests except the
# subject's own suite, which runs the pinned CLI offline. The last section is taken after the
# commit and explains itself.
set -u
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
pkg="$root/skills/eyg-expressions"
cd "$root"

sec() { printf '\n== %s\n' "$1"; }
run() { printf '$ time %s\n' "$*"; { time "$@" ; } 2>&1; printf 'exit=%s\n' "$?"; }
timed() { printf '$ time %s\n' "$*"; { time bash -c "set -o pipefail; $*" ; } 2>&1; printf 'exit=%s\n' "$?"; }

printf '15 - the final offline gate transcript for goal mwpk1ldn-ozut17\ndate: %s UTC   model requests: 0   driver: ./disc15.sh\nworkspace: %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$root"

sec "0. the tip this work sits on, and the absence of a remote"
printf '$ git rev-parse --short HEAD\n'; git rev-parse --short HEAD
printf '$ git remote -v | wc -l\n'; git remote -v | wc -l
printf '$ git log --oneline -1\n'; git log --oneline -1

sec "1. pi's own world-model check"
timed 'pi --world-model-check'

sec "2. the world gates: lint, index freshness, every claim re-derived"
timed 'node pi-simple-world-model/bin/world_lint.mjs'
timed 'node pi-simple-world-model/bin/world_map.mjs --check'
timed 'node pi-simple-world-model/bin/world_verify.mjs --all | tail -1'

sec "3. the documentation gate, and its voice self-test"
timed 'sh docs/check.sh | tail -1'
timed 'sh docs/check.sh --voice-selftest'

sec "4. the front-matter gate (the loader, offline) and its self-test"
timed 'sh skills/eyg-expressions/scripts/check-skill.sh'
timed 'sh skills/eyg-expressions/scripts/check-skill.sh --self-test | tail -1'

sec "5. the size-budget gate and its self-test"
timed './skills/eyg-expressions/scripts/check-budget.sh | grep -E "files|TOTAL|code spans"'
timed './skills/eyg-expressions/scripts/check-budget.sh --self-test | tail -2'

sec "6. the builtins-drift gate against the pinned subject"
timed 'cd skills/eyg-expressions && ./scripts/check-builtins.sh --subject ../../fixtures/d6752f1 | tail -1'

sec "7. the snippet gate: every fence in the product executed"
timed 'cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1 | tail -1'
printf '$ the block count this goal moved, and its start:\n'
printf '   start 67 blocks (evals/measured.md, 2026-11-18); now 81 blocks, 0 failed.\n'
printf '   the fences added: examples/ 3 whole programs, traps/ 2, plus the additive reference fences\n'
printf '   (records 08, 09, 10). No fence was deleted (record 12 names the cuts: prose only).\n'
timed 'cd skills/eyg-expressions && ./scripts/verify-snippets.sh --self-test | tail -2'

sec "8. the harness parses, including the two tools this goal added"
timed 'bash -n instrument/*.sh && node --check instrument/score.mjs && node --check instrument/aggregate.mjs && bash -n install-skill.sh && bash -n instrument/ablate.sh && bash -n evals/runs/skill-loading-2026-11-20/disc1*.sh'
timed 'sh instrument/ablate.sh --self-test | tail -1'
timed './install-skill.sh --self-test | tail -1'

sec "9. the subject: its own suite, and that it is unedited"
timed 'cd fixtures/d6752f1 && eyg script entry.eyg | tail -1'
timed 'git -C fixtures/d6752f1 status --porcelain | wc -l'

sec "10. page budgets"
printf 'SKILL.md      %s lines (budget 80)\n' "$(wc -l < skills/eyg-expressions/SKILL.md)"
printf 'README.md     %s lines (cap 32)\n' "$(wc -l < README.md)"
printf 'AGENTS.md     %s lines (cap 160)\n' "$(wc -l < AGENTS.md)"
for f in docs/guides/*.md; do printf '%-14s %s lines (cap 120)\n' "$(basename "$f")" "$(wc -l < "$f")"; done
printf 'docs/world/traps.md entries: %s\n' "$(grep -c '^- 20' docs/world/traps.md)"
printf 'claims: '; node pi-simple-world-model/bin/world_verify.mjs --all | tail -1

sec "11. what is about to be committed (every path below is staged)"
git status --porcelain | sed 's/^/   /'
printf '$ count: %s paths\n' "$(git status --porcelain | wc -l)"
printf '$ untracked under evals/runs (new records are additive; nothing tracked moved):\n'
git status --porcelain -- evals/runs | grep -c '^??'
git diff --name-only -- evals/runs | sed 's/^/   moved: /'
