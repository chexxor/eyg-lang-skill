---
id: lab.reference-opening
type: entity
owner: delegate
status: current
verified_at: 2026-11-28
verify: "grep -q '^## Read first' skills/eyg-expressions/SKILL.md && grep -q 'references/syntax.md' skills/eyg-expressions/SKILL.md && grep -q 'references/builtins.md' skills/eyg-expressions/SKILL.md && test -f notes/client-report-skill-loading.md"
confidence: medium
sources: [skills/eyg-expressions/SKILL.md, notes/client-report-skill-loading.md, docs/world/decisions/ADR-004-skill-content-budget.md, evals/runs/skill-loading-2026-11-20/50-read-first-body.txt]
supersedes: null
superseded_by: null
---

# A reference one hop away is opened only if the loaded text says to open it

`SKILL.md`'s first body section is `## Read first`, and it names `references/syntax.md` and
`references/builtins.md` by path before any rule. It sits there because of one number that this
workspace did not measure.

The number is external. A client report received 2026-11-20 (`notes/client-report-skill-loading.md`)
states that in 6 sessions with the skill loaded, 5 opened no reference at all and paid 5 to 57
`builtin undefined` errors each, while the one session told to open the syntax and builtins pages
first cost 11 calls with 0 invented builtins in 89 s. `confidence: medium` is that number's
honesty: it is one external observation, not a local distribution, and the label matters more than
the value.

What this workspace measured is different and smaller: the four error strings the report names are
real and reproducible against the pinned subject: `references/traps.md` carries each as an executed
wrong/right fence pair, and `evals/runs/skill-loading-2026-11-20/10-errors-diagnosis.txt` prints
the strings the checker, the runner and the subject's own test suite each answer. The
report's behavioural half - whether a session follows a pointer - has never been measured here,
because the 13 eval cases score whether an answer runs, not which files an arm opened.

The decision that rests on the number is in `ADR-004-skill-content-budget`: keep the cheap pointer
and the four-trap idiom sheet inside the 80 loaded lines, and push detail to `references/`. The
ablation that could overturn it is generated offline by `instrument/ablate.sh` and priced in
`BACKLOG.md`; it has not been run, so this stays an evidence-backed bet rather than a measurement.

## Not this

- Not a measurement of model behaviour on this host. It records what was decided, and which number
  the decision leans on.
- Not the trap list. `references/traps.md` owns the shapes, and `docs/world/traps.md` owns the
  workspace's own traps.
- Not the ablation. `runbook.skill-compression` owns that step, its cost and its blocker.
