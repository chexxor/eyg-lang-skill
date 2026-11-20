# Project world model - tier 0

Read this first. It tells you where to look; the pages it points at carry the claims and
the command that re-checks each one. Task state and session narrative do not belong here.

<!-- BEGIN GENERATED: do not edit -->
## Layout - what is in this repository

| directory | purpose |
| --- | --- |
| docs/ | Two trees in one directory. docs/world/ is the world model: 00-map.md plus the claim pages, checked by the vendored world CLIs in ./pi-simple-world-model/ run from this root (no --root needed). docs/guides/ is the human documentation, the four kinds of ADR-003, and docs/check.sh is the gate that checks those pages. |
| evals/ | The measurement records: one JSON per eval case, evals/contexts/<case>/ prepared-grading contexts, evals/runs/<name>/ recorded arms and grades, and the measured tables in evals/measured.md. |
| instrument/ | Dev-only measurement harness: sweep.sh (one arm = one pi -p over one case query), grade.sh (execute every produced EYG block), score.mjs (grades -> per-case table). Never loaded by an agent. |
| notes/ | Design notes with name/description/date front-matter; the trade-offs this workspace's code cannot show. |
| pi-simple-world-model/ | Vendored copy of the pi package that implements the world model: bin CLIs, lib parser, one extension, one skill, one prompt, templates. Declared by .pi/settings.json; run from this root. |
| skills/ | The pi package's product: skills/<name>/SKILL.md (loaded), one-level-deep references/ and the scripts/ an agent runs to check its own snippets. |

## Commands you can run

| command | what it does |
| --- | --- |

## Claim index

| id | one line | owner | verified_at |
| --- | --- | --- | --- |
| docs.gap.configuration | No page states the configuration a session in this tree gets. | delegate | 2026-11-20 |
| docs.gap.edges | Three behaviours of this tree surprise every new reader, and no page states them. | delegate | 2026-11-20 |
| docs.gap.features | Nothing states, in one place, what this package can do. | delegate | 2026-11-20 |
| docs.gap.install | No page today tells a reader what an installed session gets, or how the package gets there. | delegate | 2026-11-20 |
| lab.context | A session opened in this workspace gets its own context, not the language repository's: `AGENTS.md` at this root (the ... | delegate | 2026-11-20 |
| lab.instrument | `instrument/sweep.sh` runs one `pi -p` call per case per arm and writes `<case>.<arm>[.<n>].{txt,err,stat}` under an ... | delegate | 2026-11-20 |
| lab.workspace | The directory is `~/Git/pi-eyg-expressions` and `package.json` carries the same `name`, which is how the other pi ... | delegate | 2026-11-20 |
| layout-provenance | A measured table without the fixture it was measured on cannot be re-run. | delegate | 2026-11-20 |
| invariant.skill-line-budget | Overflow goes to `references/`, one hop away, not into the body: a skill body that reads as two pages is a skill whose ... | delegate | 2026-11-20 |
| invariant.subject-left-clean | An arm that edits `fixtures/d6752f1` edits the library it is measuring, and the next measurement is of a different ... | delegate | 2026-11-20 |
| invariant.harness-parses | A sweep that starts with a syntax error silently measures nothing, and a scorecard of nothing looks like a scorecard of ... | delegate | 2026-11-20 |
| ADR-000-world-model | ## Context Agents rediscover the layout, act on stale assumptions, and re-litigate settled decisions. | human | 2026-11-20 |
| ADR-001-instrument-outside-language-repo | The instrument, its fixture (a detached worktree of the language repo) and its subject (the same tree) shared one ... | delegate | 2026-11-20 |
| ADR-002-world-model-tool-vendored | ## Context Every gate of this workspace was `node ../eyg-lang/pi-simple-world-model/bin/world_*.mjs --root .` until ... | delegate | 2026-11-20 |
| ADR-003-doc-audiences-and-kinds | ## Decision Name four audiences, give each one entry point, and let one page own one fact. | delegate | 2026-11-20 |
| runbook.close-doc-gaps | This indexes the four gap claims and the doc work still open, each with its cost and the thing that makes it resolvable. | delegate | 2026-11-20 |
| runbook.finish-the-goal-here | The goal paused in `~/Git/eyg-lang` on 2026-11-18 with every non-gated requirement done and committed; what remains ... | delegate | 2026-11-20 |

## Where to look for a claim

- entities: 7 · invariants: 4 · decisions: 4 · runbooks: 2 · traps: 18
- suspect right now: none
- re-check everything: `npm run world` · gate: `npm run world:lint` · regenerate this index: `npm run world:map`
<!-- END GENERATED -->
