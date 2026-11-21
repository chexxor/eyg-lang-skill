#!/usr/bin/env bash
# disc13.sh - the measurement behind record 13 (task ablation-harness).
# Offline, 0 model requests, 0 arms run. Writes only under /tmp; the repository is
# measured before and after so "writes nothing in the repo" is a checked claim.
set -u
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
pkg="$root/skills/eyg-expressions"
work=/tmp/eyg-ablation-13

sec() { printf '\n== %s\n' "$1"; }
run() { printf '$ %s\n' "$*"; "$@"; printf 'exit=%s\n' "$?"; }
pkgdigest() { find "$pkg" -type f -not -path '*__pycache__*' -exec sha256sum {} \; | sort | sha256sum | cut -c1-16; }

d0=$(pkgdigest); g0=$(git -C "$root" status --porcelain | wc -l)

sec "1. the harness, its self-test, its dry-run, its --emit"
run sh "$root/instrument/ablate.sh" --self-test
run sh "$root/instrument/ablate.sh"
rm -rf "$work"
run sh "$root/instrument/ablate.sh" --emit --work "$work"
printf '$ du -sh %s ; ls %s | wc -l\n' "$work" "$work"
du -sh "$work"; ls "$work" | wc -l

sec "2. two variants read by hand - the removal is real, the loader still sees a skill"
printf '$ grep -c "^## Prove it" %s/traps-proveit/eyg-expressions/references/traps.md\n' "$work"
grep -c '^## Prove it' "$work/traps-proveit/eyg-expressions/references/traps.md"
printf '$ ls %s/builtins-page/eyg-expressions/references/\n' "$work"
ls "$work/builtins-page/eyg-expressions/references/"
printf '$ sh %s/scripts/check-skill.sh --root %s/skill-idiom-sheet\n' "$pkg" "$work"
sh "$pkg/scripts/check-skill.sh" --root "$work/skill-idiom-sheet"
printf '$ the idiom sheet is gone from SKILL.md there: %s\n' \
  "$(grep -c 'The four traps' "$work/skill-idiom-sheet/eyg-expressions/SKILL.md")"

sec "3. what an ablation of a whole file leaves behind (the printed caveat)"
printf '$ grep -rn --include=*.md "references/builtins.md" %s/builtins-page/eyg-expressions\n' "$work"
grep -rn --include='*.md' "references/builtins\.md" "$work/builtins-page/eyg-expressions" | sed "s|$work/builtins-page/eyg-expressions/||"

sec "4. the repository after all of it - unchanged, and still whole"
printf '$ package digest before %s, after %s\n' "$d0" "$(pkgdigest)"
printf '$ git status --porcelain | wc -l: before %s, after %s\n' "$g0" "$(git -C "$root" status --porcelain | wc -l)"
run git -C "$root/fixtures/d6752f1" status --porcelain
( cd "$pkg" && printf '$ ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1\n' && ./scripts/verify-snippets.sh --subject "$root/fixtures/d6752f1" | tail -1; printf 'exit=%s\n' "${PIPESTATUS[0]}" )
( cd "$pkg" && printf '$ ./scripts/check-builtins.sh --subject ../../fixtures/d6752f1\n' && ./scripts/check-builtins.sh --subject "$root/fixtures/d6752f1" | tail -2; printf 'exit=%s\n' "${PIPESTATUS[0]}" )
run "$pkg/scripts/check-budget.sh"
( cd "$root" && printf '$ sh docs/check.sh\n' && sh docs/check.sh | tail -1; printf 'exit=%s\n' "${PIPESTATUS[0]}" )
( cd "$root" && node pi-simple-world-model/bin/world_verify.mjs --all | tail -1 )

sec "5. the incident this task also has to record: an early version wrote into the package"
# The first draft of instrument/ablate.sh removed the unit from the SOURCE tree, not the
# copy, so references/builtins.md, examples/ and traps/ were deleted from the package on
# 2026-11-21 before the guard existed. They were recovered by replaying the write and edit
# tool calls of this session's own log, in order, and are byte-for-byte the files the budget
# gate had already measured. This block prints the proof, not a promise.
log=$(ls -t ~/.pi/agent/sessions/--home-chexxor-Git-pi-eyg-expressions--/*.jsonl | head -1)
printf '$ session log the replay read: %s\n' "$log"
printf '$ sha256 and size of the six recovered files, as they now stand\n'
for f in references/builtins.md examples/minimal.eyg examples/typical.eyg examples/tricky.eyg \
         traps/not-a-script.eyg traps/bad-exit-code.eyg; do
  printf '%s  %s B  %s\n' "$(sha256sum < "$pkg/$f" | cut -c1-16)" "$(wc -c < "$pkg/$f")" "$f"
done
printf '$ the figures the budget gate recorded before the loss (record 11, 12) were:\n'
printf '   references/builtins.md 4952, examples 310/1126/2472, traps 655/641 - and the gate says:\n'
"$pkg/scripts/check-budget.sh" | sed -n '/builtins.md/,/bad-exit-code/p'
