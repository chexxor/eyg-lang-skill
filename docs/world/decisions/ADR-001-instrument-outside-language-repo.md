---
id: ADR-001-instrument-outside-language-repo
type: adr
owner: delegate
status: current
verified_at: 2026-11-19
verify: "test -f README.md && test -f instrument/sweep.sh && test -f skills/eyg-expressions/SKILL.md && ! test -e ../eyg-lang/.agents/skills/eyg-expressions"
confidence: high
sources: [README.md, evals/measured.md, ../eyg-lang/docs/world/traps.md]
supersedes: null
superseded_by: null
---

# Put the instrument outside the language repository

The instrument, its fixture (a detached worktree of the language repo) and its subject (the
same tree) shared one directory, and measurements then paid two confounds: base arms read the
skill they were measuring (2 of 10 pass-2 outputs cite `SKILL.md`), and arms edited 10 tracked
library files plus 13 artefacts that had to be reverted by hand.

Chose: the language repository holds only the published skill (`SKILL.md`, `references/`,
`scripts/check-snippet.sh`); this workspace holds harness, cases and records; the measured tree
is a pinned detached worktree named in every run dir. Cost: one `--cwd` per sweep, and the
skill copy in the repo can drift from the one under development.
