# Invariants - what must never become false

Owner-edited only. Three to seven entries, each with a verify command that can fail.

---
id: layout-provenance
type: invariant
owner: delegate
status: current
verified_at: 2026-11-20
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
verified_at: 2026-11-20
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
status: current
verified_at: 2026-11-20
verify: "test \"$(git -C fixtures/d6752f1 status --porcelain | wc -l)\" -eq 0 && grep -q 'checkout HEAD' evals/measured.md"
confidence: high
sources: [evals/measured.md, instrument/sweep.sh, docs/world/traps.md]
supersedes: null
superseded_by: null
---

# The subject worktree stays unedited

An arm that edits `fixtures/d6752f1` edits the library it is measuring, and the next
measurement is of a different language. `sweep.sh` reverts its own dirt list; a gate ends
with `git -C fixtures/d6752f1 status --porcelain` printing 0 lines.

---
id: invariant.harness-parses
type: invariant
owner: delegate
status: current
verified_at: 2026-11-20
verify: "test -x instrument/sweep.sh && test -x instrument/grade.sh && bash -n instrument/sweep.sh && bash -n instrument/grade.sh && node --check instrument/score.mjs && node --check instrument/aggregate.mjs"
confidence: high
sources: [instrument/sweep.sh, instrument/grade.sh, instrument/score.mjs, instrument/aggregate.mjs]
supersedes: null
superseded_by: null
---

# The harness parses and is executable

A sweep that starts with a syntax error silently measures nothing, and a scorecard of
nothing looks like a scorecard of zeros.
