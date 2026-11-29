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
| docs.gap.configuration | No page states the configuration a session in this tree gets. | delegate | 2026-11-29 |
| docs.gap.edges | Three behaviours of this tree surprise every new reader, and no page states them. | delegate | 2026-11-29 |
| docs.gap.features | Nothing states, in one place, what this package can do. | delegate | 2026-11-29 |
| docs.gap.install | No page today tells a reader what an installed session gets, or how the package gets there. | delegate | 2026-11-29 |
| hotpath.catalog | `evals/hotpath.json` is one row per addressable unit of the loaded path: **34 units** - 29 `##` sections, the traps ... | delegate | 2026-11-29 |
| lab.context | A session opened in this workspace gets its own context, not the language repository's: `AGENTS.md` at this root (the ... | delegate | 2026-11-29 |
| lab.harness-trace | `instrument/sweep.sh --trace` runs each arm with `--mode json`, keeps `<case>.<arm>.json`, derives ... | delegate | 2026-11-29 |
| lab.install | `skills/eyg-expressions/` is the only copy of the skill in this repository, and `install-skill.sh` at the root is the ... | delegate | 2026-11-29 |
| lab.instrument | `instrument/sweep.sh` runs one `pi -p` call per case per arm and writes `<case>.<arm>[.<n>].{txt,err,stat}` under an ... | delegate | 2026-11-29 |
| lab.package-self-installed | `pi install . | delegate | 2026-11-29 |
| lab.persona-lane | The persona lane measures what the rubric cannot ask: what the package changes for a reader who already has modest, ... | delegate | 2026-11-29 |
| lab.reference-opening | `SKILL.md`'s first body section is `## Read first`, and it names `references/syntax.md` and `references/builtins.md` by ... | delegate | 2026-11-29 |
| lab.skill-loads | Every `SKILL.md` in this repository has front matter that parses, and the gate that says so can fail. | delegate | 2026-11-29 |
| lab.workspace | `package.json` `name` is `eyg-lang-skill`, and `README.md`, `AGENTS.md` and `BACKLOG.md` all name the package that way ... | delegate | 2026-11-29 |
| layout-provenance | A measured table without the fixture it was measured on cannot be re-run. | delegate | 2026-11-29 |
| invariant.skill-line-budget | Overflow goes to `references/`, one hop away, not into the body: a skill body that reads as two pages is a skill whose ... | delegate | 2026-11-29 |
| invariant.subject-left-clean | An arm that edits `fixtures/d6752f1` edits the library it is measuring, and the next measurement is of a different ... | delegate | 2026-11-29 |
| invariant.harness-parses | A sweep that starts with a syntax error silently measures nothing, and a scorecard of nothing looks like a scorecard of ... | delegate | 2026-11-29 |
| invariant.package-fits-budget | `scripts/check-budget.sh` prints each file's bytes, lines and its declared ceiling and fails past any of them - and ... | delegate | 2026-11-29 |
| invariant.package-tree-declared | `scripts/check-tree.sh` prints one row per entry under `skills/eyg-expressions/` and fails any entry that is not ... | delegate | 2026-11-29 |
| invariant.scoring-artefacts-can-go-red | A green run of `score.mjs`, `aggregate.mjs`, `grade.sh` or `check-builtins.sh` used to be indistinguishable in the ... | delegate | 2026-11-29 |
| invariant.hotpath-catalog-current | `evals/hotpath.json` is regenerated from the files, not maintained by hand: `instrument/hotpath.sh --check` re-derives ... | delegate | 2026-11-29 |
| invariant.selftests-aggregate | A gate nobody has ever seen fail is a gate nobody can trust, and a list of twenty-three self-tests that each session ... | delegate | 2026-11-29 |
| ADR-000-world-model | ## Context Agents rediscover the layout, act on stale assumptions, and re-litigate settled decisions. | human | 2026-11-29 |
| ADR-001-instrument-outside-language-repo | The instrument, its fixture (a detached worktree of the language repo) and its subject (the same tree) shared one ... | delegate | 2026-11-29 |
| ADR-002-world-model-tool-vendored | ## Context Every gate of this workspace was `node ../eyg-lang/pi-simple-world-model/bin/world_*.mjs --root .` until ... | delegate | 2026-11-29 |
| ADR-003-doc-audiences-and-kinds | ## Decision Name four audiences, give each one entry point, and let one page own one fact. | delegate | 2026-11-29 |
| ADR-004-skill-content-budget | ## Context Two failures were reproduced, one measured here and one reported. | delegate | 2026-11-29 |
| ADR-005-note-pair-merge-patch | ## Context `~/Git/eyg-lang/notes/eyg-expressions-skill.md` and `notes/eyg-expressions-skill.md` here recorded the same ... | delegate | 2026-11-29 |
| ADR-006-project-packages-not-declared-here | ## Context A session opened here reads two settings files, and only one of them is in this tree. | delegate | 2026-11-29 |
| ADR-007-removal-evidence-classes | ## Context Four passes between 2026-11-21 and 2026-11-23 took bytes out of the loaded path, and each one left a record: ... | delegate | 2026-11-29 |
| runbook.close-doc-gaps | This indexes the four gap claims and the doc work still open, each with its cost and the thing that makes it resolvable. | delegate | 2026-11-29 |
| runbook.finish-the-goal-here | The goal paused in `~/Git/eyg-lang` on 2026-11-18 with every non-gated requirement done and committed; what remains ... | delegate | 2026-11-29 |
| runbook.skill-compression | Every row names its cost, its blocker and the evidence that closes it. | delegate | 2026-11-29 |

## Where to look for a claim

- entities: 14 · invariants: 9 · decisions: 8 · runbooks: 3 · traps: 36
- suspect right now: docs.gap.configuration, docs.gap.features, hotpath.catalog, lab.harness-trace, lab.instrument, lab.persona-lane, invariant.subject-left-clean, invariant.harness-parses, invariant.package-tree-declared
- re-check everything: `npm run world` · gate: `npm run world:lint` · regenerate this index: `npm run world:map`
<!-- END GENERATED -->
