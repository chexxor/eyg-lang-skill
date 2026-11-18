# Project world model - tier 0

Read this first. It tells you where to look; the pages it points at carry the claims and
the command that re-checks each one. Task state and session narrative do not belong here.

<!-- BEGIN GENERATED: do not edit -->
## Layout - what is in this repository

| directory | purpose |
| --- | --- |
| docs/ | The world model for this workspace: 00-map.md plus the claim pages, checked by the language repository's world CLIs run with --root <this lab>. |
| evals/ | The measurement records: one JSON per eval case, evals/contexts/<case>/ prepared-grading contexts, evals/runs/<name>/ recorded arms and grades, and the measured tables in evals/measured.md. |
| instrument/ | Dev-only measurement harness: sweep.sh (one arm = one pi -p over one case query), grade.sh (execute every produced EYG block), score.mjs (grades -> per-case table). Never loaded by an agent. |
| skills/ | The pi package's product: skills/<name>/SKILL.md (loaded), one-level-deep references/ and the scripts/ an agent runs to check its own snippets. |

## Commands you can run

| command | what it does |
| --- | --- |

## Claim index

| id | one line | owner | verified_at |
| --- | --- | --- | --- |
| lab.instrument | `instrument/sweep.sh` runs one `pi -p` call per case per arm and writes `<case>.<arm>[.<n>].{txt,err,stat}` under an ... | delegate | 2026-11-18 |
| lab.workspace | The directory is `~/Git/pi-eyg-expressions` and `package.json` carries the same `name`, which is how the other pi ... | delegate | 2026-11-18 |
| invariant.example | Replace this record with the real invariant, and give it a command that can fail. | human | 2026-11-18 |
| layout-provenance | A measured table without the fixture it was measured on cannot be re-run. | delegate | 2026-11-18 |
| ADR-000-world-model | ## Context Agents rediscover the layout, act on stale assumptions, and re-litigate settled decisions. | human | 2026-11-18 |
| ADR-001-instrument-outside-language-repo | The instrument, its fixture (a detached worktree of the language repo) and its subject (the same tree) shared one ... | delegate | 2026-11-18 |

## Where to look for a claim

- entities: 2 · invariants: 2 · decisions: 2 · runbooks: 0 · traps: 14
- suspect right now: none
- re-check everything: `npm run world` · gate: `npm run world:lint` · regenerate this index: `npm run world:map`
<!-- END GENERATED -->
