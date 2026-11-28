---
id: docs.gap.features
type: entity
owner: delegate
status: suspect
verified_at: 2026-11-28
verify: "test -f instrument/sweep.sh && test -f instrument/grade.sh && test -f skills/eyg-expressions/SKILL.md && test -f pi-simple-world-model/bin/world_lint.mjs && [ \"$(ls evals/[0-9]*.json | wc -l)\" -eq 13 ]"
confidence: high
sources: [instrument, skills, evals, docs/guides/reference.md]
---

# The gap: the four runnable areas are never named together

Nothing states, in one place, what this package can do. This claim names the runnable areas;
`docs/guides/reference.md` carries each command and its wall time.

## What is true today

- The product: `skills/eyg-expressions/` (one `SKILL.md` inside an 80-line budget, one-level-deep
  `references/`, and `scripts/` that execute every snippet before it is quoted).
- The instrument: `instrument/sweep.sh` runs one `pi -p` call per case per arm, `grade.sh` executes
  what each answer produced, `score.mjs` turns grades into a per-case table, `aggregate.mjs` folds
  passes.
- The measurement: 13 case files in `evals/`, run records in `evals/runs/`, and every score ever
  taken in `evals/measured.md`.
- The world model: `pi-simple-world-model/` (lint, map, verify, the tool that returns claim records).

## The negative facts

Two absences are part of this claim, not an omission in it:

- No Gleam ships from this workspace. `AGENTS.md` says the language repository's `gleam-gate` skill
  was not ported here, and `BACKLOG.md` B6 keeps any claim about a Gleam package UNVERIFIED because
  `which escript erl` exits 2 on this host.
- No EYG effect runs a shell command. The language has no effect that calls a shell; bash is the
  tool the gates above run, and EYG stays the language under test.

`docs/guides/reference.md` states both absences in one sentence and attributes them here.

## Not this

- It is not the command list. `docs/guides/reference.md` owns the commands and their costs.
- It is not the verdict on the skill's value. `evals/measured.md` and `BACKLOG.md` B1 own the measured
  deltas and the G6 verdict.
- It does not promise a feature the tree lacks: no Gleam is shipped here, and no effect runs a shell
  command inside EYG.
