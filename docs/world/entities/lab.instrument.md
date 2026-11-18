---
id: lab.instrument
type: entity
owner: delegate
status: current
verified_at: 2026-11-18
verify: "test -x instrument/sweep.sh && test -x instrument/grade.sh && bash -n instrument/sweep.sh && bash -n instrument/grade.sh"
confidence: high
sources: [instrument/sweep.sh, instrument/grade.sh, skills/eyg-expressions/scripts/verify-snippets.sh, evals/measured.md]
supersedes: null
superseded_by: null
---

# The instrument: sweep, grade, records

`instrument/sweep.sh` runs one `pi -p` call per case per arm and writes
`<case>.<arm>[.<n>].{txt,err,stat}` under an ABSOLUTE `--out`; arms differ only in `--skill`,
and `run_path` hides `eyg` so every arm resolves the CLI through the shipped checker.
`instrument/grade.sh` executes each produced behaviour (`check -c`, `eval -c`) and counts exit
codes - it never reads the answer text. `skills/eyg-expressions/scripts/verify-snippets.sh` executes the fenced
blocks of the skill. `evals/` holds the cases, the run dirs and `measured.md`.

The subject is never this workspace: arms run in a detached fixture worktree of the language
repository (`--cwd`), which is what makes a no-skill baseline honest.

## Not this

Not the skill: the product lives in the language repository at
`../eyg-lang/.agents/skills/eyg-expressions/`. Not the subject: arms measure a detached fixture
worktree, not this workspace and not the live working copy.
