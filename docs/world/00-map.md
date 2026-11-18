# Project world model - tier 0

Read this first. It tells you where to look; the pages it points at carry the claims and
the command that re-checks each one. Task state and session narrative do not belong here.

<!-- BEGIN GENERATED: do not edit -->
## Layout - what is in this repository

| directory | purpose |
| --- | --- |
| docs/ | no PURPOSE file - add one |
| evals/ | no PURPOSE file - add one |
| instrument/ | no PURPOSE file - add one |
| skills/ | no PURPOSE file - add one |

## Commands you can run

| command | what it does |
| --- | --- |

## Claim index

| id | one line | owner | verified_at |
| --- | --- | --- | --- |
| lab.instrument | `instrument/sweep.sh` runs one `pi -p` call per case per arm and writes `<case>.<arm>[.<n>].{txt,err,stat}` under an ... | delegate | 2026-11-18 |
| invariant.example | Replace this record with the real invariant, and give it a command that can fail. | human | 2026-11-18 |
| layout-provenance | A measured table without the fixture it was measured on cannot be re-run. | delegate | 2026-11-18 |
| ADR-000-world-model | ## Context Agents rediscover the layout, act on stale assumptions, and re-litigate settled decisions. | human | 2026-11-18 |
| ADR-001-instrument-outside-language-repo | The instrument, its fixture (a detached worktree of the language repo) and its subject (the same tree) shared one ... | delegate | 2026-11-18 |

## Where to look for a claim

- entities: 1 · invariants: 2 · decisions: 2 · runbooks: 0 · traps: 6
- suspect right now: none
- re-check everything: `npm run world` · gate: `npm run world:lint` · regenerate this index: `npm run world:map`
<!-- END GENERATED -->
