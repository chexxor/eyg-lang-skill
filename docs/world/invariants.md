# Invariants - what must never become false

Owner-edited only. One entry per thing that must never become false, each with a verify command
that can fail. 9 entries as of `@measured 2026-11-28`. This page is not on the loaded path, so the
seven-per-section ceiling `instrument/loaded-path-rules.sh` enforces applies to `skills/**`, not
here; what is enforced here is that every entry's command still exits 0.

---
id: layout-provenance
type: invariant
owner: delegate
status: current
verified_at: 2026-11-28
verify: "test -f evals/runs/2026-11-18-clean-baseline-di/fixture.txt"
confidence: high
sources: [evals/runs/2026-11-18-clean-baseline-di/fixture.txt, instrument/sweep.sh]
supersedes: null
superseded_by: null
---

# Every recorded run names its fixture

A measured table without the fixture it was measured on cannot be re-run. Each run dir
carries `fixture.txt`: `provider model fixture-repeat fixture-commit cases-sha cases-count`.

---
id: invariant.skill-line-budget
type: invariant
owner: delegate
status: current
verified_at: 2026-11-28
verify: "test \"$(wc -l < skills/eyg-expressions/SKILL.md)\" -le 80"
confidence: high
sources: [skills/eyg-expressions/SKILL.md, notes/eyg-expressions-skill.md]
supersedes: null
superseded_by: null
---

# The product's SKILL.md stays at 80 lines

Overflow goes to `references/`, one hop away, not into the body: a skill body that reads as
two pages is a skill whose second page is never loaded. 79 lines as measured 2026-11-18.

---
id: invariant.subject-left-clean
type: invariant
owner: delegate
status: suspect
verified_at: 2026-11-28
verify: "test \"$(git -C fixtures/d6752f1 status --porcelain | wc -l)\" -eq 0 && grep -q 'checkout HEAD' evals/measured.md"
confidence: high
sources: [evals/measured.md, instrument/sweep.sh, docs/world/traps.md]
supersedes: null
superseded_by: null
---

# The subject worktree stays unedited

An arm that edits `fixtures/d6752f1` edits the library it is measuring, and the next
measurement is of a different language. `sweep.sh` does no reverting of its own
(`grep -c revert instrument/sweep.sh` prints 0): the fix is the recorded command
`git -C fixtures/d6752f1 checkout HEAD -- .`, and `evals/runs/2026-11-21-strata-iqs-n5/fixture-dirt.txt`
shows it taking 20 dirty lines to 0. A gate ends with `git -C fixtures/d6752f1 status --porcelain`
printing 0 lines.

---
id: invariant.harness-parses
type: invariant
owner: delegate
status: suspect
verified_at: 2026-11-28
verify: "test -x instrument/sweep.sh && test -x instrument/grade.sh && bash -n instrument/sweep.sh && bash -n instrument/grade.sh && bash -n instrument/selftest-serial.sh && bash -n instrument/launch-gate.sh && node --check instrument/score.mjs && node --check instrument/aggregate.mjs && node --check instrument/profile.mjs && grep -q 'chunk=0 serial=1' instrument/sweep.sh && grep -q 'Request was aborted' instrument/sweep.sh"
confidence: high
sources: [instrument/sweep.sh, instrument/grade.sh, instrument/score.mjs, instrument/aggregate.mjs, instrument/profile.mjs, instrument/selftest-serial.sh, instrument/launch-gate.sh, evals/runs/serial-path-selftest-2026-11-23/00-selftest.txt]
supersedes: null
superseded_by: null
---

# The harness parses and is executable

A sweep that starts with a syntax error silently measures nothing, and a scorecard of
nothing looks like a scorecard of zeros. Every harness file is checked to parse and to be
executable, and `instrument/sweep.sh` is checked to keep its two queue rules: the serial
default (the one line `chunk=0 serial=1`) and the host's abort text in the retry list.

---
id: invariant.package-fits-budget
type: invariant
owner: delegate
status: current
verified_at: 2026-11-28
verify: "./skills/eyg-expressions/scripts/check-budget.sh --self-test > /dev/null && ./skills/eyg-expressions/scripts/check-budget.sh > /dev/null"
confidence: high
sources: [skills/eyg-expressions/scripts/check-budget.sh, skills/eyg-expressions/scripts/audit-package.py, docs/world/decisions/ADR-004-skill-content-budget.md]
supersedes: null
superseded_by: null
---

# The package stays inside the budget ADR-004 declares

`scripts/check-budget.sh` prints each file's bytes, lines and its declared ceiling and
fails past any of them - and fails a file that has no declared ceiling, because an
unmeasured file is an unsized one. Bytes, lines and fences are a proxy for what a harness
loads: loaded model tokens were measured once, on 2026-11-21, on this host's local strata model
(`qwen3.8-flash-next-iq3_s`) - `SKILL.md` is 1,433 tokens (4,677 bytes, 3.26 bytes/token), the whole
ten-file package is 11,027 tokens (33,600 bytes, 3.05 bytes/token) over a 2,243-token session floor,
so ADR-004's 40,000-byte ceiling is about 13,000 tokens of that model's 204,800-token window, 6.4%
(`evals/runs/skill-loading-2026-11-21/02-token-probe.txt`). Re-measured 2026-11-23 on pi 1.6.0 by
pasting the content into the prompt: `SKILL.md` 3,198 tokens (4,708 bytes), the ten-file package
12,635 tokens (34,425 bytes), floor 492 (`evals/runs/token-probe-2026-11-23/00-probe.txt`) - the
`@file` recipe no longer inlines, so token figures name their harness version and method and are
not comparable across passes. Another provider's tokenizer is a
different number and stays UNVERIFIED; the byte table is the portable one, and it stays the gate
because it needs no request to re-check. Measured 2026-11-21: 33,600 of 40,000 bytes over 10 files,
after the one-home-per-fact pass took 860 bytes out of three reference pages
(`evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt`); `references/traps.md` is still
nearest its ceiling at 11,036 of 13,000. The gate's own `--self-test`
plants an oversized file in a temp copy and requires red, so a green run means the tree is
inside budget, not that the gate is asleep.

---
id: invariant.package-tree-declared
type: invariant
owner: delegate
status: current
verified_at: 2026-11-28
verify: "cd skills/eyg-expressions && ./scripts/check-tree.sh > /dev/null"
confidence: high
sources: [skills/eyg-expressions/scripts/check-tree.sh, docs/world/decisions/ADR-004-skill-content-budget.md]
supersedes: null
superseded_by: null
---

# The package directory holds only entries the package declares

`scripts/check-tree.sh` prints one row per entry under `skills/eyg-expressions/` and fails
any entry that is not `SKILL.md`, `references/*.md`, `scripts/*.{sh,py}`, `examples/*.eyg` or
`traps/*.eyg`. The budget gate counts four of those homes and the snippet gate reads only
them, so a stray file is invisible to both and the next `git add skills` commits it. Measured
in the product on 2026-11-25: five untracked PostScript files named `argparse`, `re`,
`subprocess`, `sys`, `tempfile` - five files of 55,064,78x bytes, 263 MB in all, an
ImageMagick render that no gate reported and nothing in the tree opened - deleted that day.
This gate is what stops the class from being committed. Today: 24 entries, 20 files, 4 dirs,
0 undeclared; the gate's own `--self-test` plants one small stray and passes only when the
planted copy goes red, so a green run means the tree is declared, not that the gate is asleep.
---

id: invariant.scoring-artefacts-can-go-red
type: invariant
owner: delegate
status: current
verified_at: 2026-11-28
verify: "node instrument/score.mjs --self-test > /dev/null && node instrument/aggregate.mjs --self-test > /dev/null && bash instrument/grade.sh --self-test > /dev/null && (cd skills/eyg-expressions && ./scripts/check-builtins.sh --self-test) > /dev/null"
confidence: high
sources: [evals/runs/offline-selftests-2026-11-26, instrument/score.mjs, instrument/aggregate.mjs, instrument/grade.sh, skills/eyg-expressions/scripts/check-builtins.sh, docs/world/decisions/ADR-006-project-packages-not-declared-here.md]
supersedes: null
superseded_by: null
---

# The four artefacts that decide a score can each be shown red

A green run of `score.mjs`, `aggregate.mjs`, `grade.sh` or `check-builtins.sh` used to be
indistinguishable in the record from a run that graded nothing: the first prints an AVERAGE
line whatever its mark tests do, the second exits 0 over 0 behaviours (the instrument bug
`evals/measured.md` records), the third writes `eyg blocks: 0` for an answer whose fence it
stopped extracting, the fourth says green over a builtin table it never read. Each gained a
`--self-test` that writes its own input, plants a defect whose verdict is known in advance, and
exits non-zero when the planted input does NOT go red. All four run offline and send 0 model
requests; `grade.sh` calls `eyg`, a local compiler. Measured 2026-11-26: check-builtins 0.035 s,
grade 0.406 s, score 0.084 s, aggregate 0.075 s, all rc 0, each printing the planted red pass
before the clean green one. The record is `evals/runs/offline-selftests-2026-11-26/`.

---
id: invariant.hotpath-catalog-current
type: invariant
owner: delegate
status: current
verified_at: 2026-11-28
verify: "bash instrument/hotpath.sh --check && bash instrument/hotpath.sh --self-test && bash instrument/hotpath.sh --ledger-check && bash instrument/loaded-path-rules.sh && bash instrument/loaded-path-rules.sh --self-test"
confidence: high
sources: [instrument/hotpath.sh, instrument/loaded-path-rules.sh, evals/hotpath.json, evals/hotpath-ledger.md]
supersedes: null
superseded_by: null
---

# The catalog never disagrees with the tree

`evals/hotpath.json` is regenerated from the files, not maintained by hand: `instrument/hotpath.sh
--check` re-derives every unit's bytes, class, gate and arms-needed from `instrument/ablate.sh`'s
MANIFEST and the package, proves the units partition the loaded pages byte-for-byte, and exits 1
on any drift. `--self-test` plants a 137-byte change and a removed gate and requires red before
green, so a green run means the gate can see. `@measured 2026-11-28`: 35 units, 29,166 loaded
bytes, 0 partition problems, 0 ledger gaps, `--check` 0.04 s and 0 model requests.

---
id: invariant.selftests-aggregate
type: invariant
owner: delegate
status: current
verified_at: 2026-11-28
verify: "grep -q 'planted red accepted' instrument/all-red.sh && bash instrument/all-red.sh --list | grep -q 'entries: 23 self-tests' && grep -q 'instrument/all-red.sh' AGENTS.md && bash -n instrument/all-red.sh"
confidence: high
sources: [instrument/all-red.sh, AGENTS.md, docs/world/traps.md]
supersedes: null
superseded_by: null
---

# Every gate has a red, and one command runs them all

A gate nobody has ever seen fail is a gate nobody can trust, and a list of twenty-three
self-tests that each session has to re-type is a list that gets skipped by memory. `instrument/all-red.sh`
runs every offline self-test in the package in one command, prints one line per entry with its wall
and its last line, and exits 1 naming any entry that failed. Its own `--self-test` plants a failing
entry and requires it to be reported RED before the real list is read green, so the aggregator can
be the broken thing. `@measured 2026-11-28`: 23 self-tests in 53 s, 28 entries with `--with-checks`
in 96-99 s, 0 provider requests, fixture 0 dirty.
