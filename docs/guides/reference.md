# Reference: every command and what it proves

Costs are wall time, `@measured 2026-11-19` on this host unless the line says otherwise. A number
under a second is a loop you can run after every edit; anything slower is an event and says so.
Each fact names the claim id that owns it, linked into [`docs/world/`](../world/00-map.md).
To find one measurement's verdict without reading the records, open [the measured index](measured-index.md).

## The gates

| Command | Proves | Wall |
| --- | --- | --- |
| `node pi-simple-world-model/bin/world_lint.mjs` | every claim matches the record schema, and every link inside `docs/world/**` resolves | 0.05-0.07 s |
| `node pi-simple-world-model/bin/world_map.mjs --check` | the generated region of `docs/world/00-map.md` is current | 0.05-0.08 s |
| `node pi-simple-world-model/bin/world_map.mjs` | rewrites that region after a claim moved | 0.05-0.08 s |
| `node pi-simple-world-model/bin/world_verify.mjs --all` | every claim's own `verify:` command exits 0 | 17.8-18.1 s `@measured 2026-11-28` |
| `pi --world-model-check` | lint clean plus the tool registration for this session | 18.5-19.0 s `@measured 2026-11-28` |
| `sh docs/check.sh` | the doc rules below, the product fences, the subject suite, and an unedited subject | 30.6-31.8 s `@measured 2026-11-28` |
| `bash -n instrument/*.sh && node --check instrument/*.mjs` | the harness still parses | 0.1 s |
| `bash instrument/all-red.sh` | every offline self-test runs, one line each. `--list` prints the entries; `--self-test` plants a failing entry and requires it red. `--with-checks` adds the world and doc gates. | 53 s, 96-99 s with the checks, 0 requests `@measured 2026-11-28` |
| `node instrument/score.mjs --self-test` and `node instrument/aggregate.mjs --self-test` | score and fold show red on planted defects | 0.075-0.084 s each, 0 requests `@measured 2026-11-26` |
| `bash instrument/grade.sh --self-test` and `cd skills/eyg-expressions && ./scripts/check-builtins.sh --self-test` | exec grading and the builtin table show red on planted defects | 0.035-0.406 s each, 0 requests `@measured 2026-11-26` |

## The gates the docs own

`docs/check.sh` gates the doc rules, and prints PASS or FAIL per check. Each check exists
because a page no reader can reach is not documentation:

| Check | Rule |
| --- | --- |
| `kind-*` | the four pages of [start-here](start-here.md), [how-to](how-to.md), [reference](reference.md), [explanation](explanation.md) exist |
| `readme-brief` | `README.md` is at most 32 lines |
| `readme-reach` | the README links all four kinds |
| `links-resolve` | every relative markdown link in the README and `docs/guides/**` points at a file |
| `*-claims` | every guide names at least 3 distinct claim ids from `docs/world/`, so its facts have an owner |
| `gap-claims`, `gap-runbook` | the four gap claims exist, and `runbook.close-doc-gaps` indexes them |
| `agents-budget`, `workspace-skills-budget` | `AGENTS.md` is at or under 160 lines, and each workspace skill at or under 80 |
| `voice-sentence-length`, `voice-headings`, `voice-link-text`, `voice-no-emoji` | the Google style rules ADR-003 states, over `README.md` and `docs/guides/**` only; 0.13 s of the scan, offline |
| `voice-scanners-parse` | a scanner that dies on a syntax error is caught; a scanner printing nothing would leave the four checks green by accident |
| `--voice-selftest` | `sh docs/check.sh --voice-selftest` runs the four voice checks over planted violations and exits 0 only when all four fire; 0.02 s, 0 requests |
| `index-page`, `index-reach` | `docs/guides/measured-index.md` exists, and `README.md` and `reference.md` link it |
| `world-lint`, `map-current`, `claims-verify` | the world model gates above |
| `product-gate`, `subject-suite`, `subject-clean`, `records-quiet` | the product did not move, the subject suite passes, the subject is unedited, and no tracked record moved |

`docs.gap.features` owns the four runnable areas this package has. It also owns the negative facts:
this workspace ships no Gleam, and no EYG effect runs a shell command.

## The product gate and the subject

`invariant.subject-left-clean` owns the clean-subject rule and `ADR-001-instrument-outside-language-repo`
owns why the subject is a detached worktree; `invariant.skill-line-budget` owns the line budget the
product gate protects.

| Command | Proves | Wall |
| --- | --- | --- |
| `cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1` | every snippet in the shipped skill executes; 81 blocks, 0 failed today | 9.0-10.2 s `@measured 2026-11-22` |
| `cd skills/eyg-expressions && ./scripts/check-links.sh --subject ../../fixtures/d6752f1` | every path the shipped skill cites is a page that exists in the package or in the subject; 53 citations, 0 dead. `--self-test` plants two and passes only when both go red | 0.03-0.05 s `@measured 2026-11-25` |
| `cd skills/eyg-expressions && ./scripts/check-grammar.sh --subject ../../fixtures/d6752f1` | the shapes `references/syntax.md` states in prose are the shapes the subject's parser accepts; 22 productions, 43 parses, 0 drifted. Each row names the parser file it checked. `--self-test` plants both directions and passes only when both go red | 1.2-4.0 s `@measured 2026-11-23` |
| `cd skills/eyg-expressions && ./scripts/check-tree.sh` | every entry under the product directory is a declared one; 24 entries, 0 undeclared. `--self-test` plants one stray file and passes only when the planted copy goes red | 0.10 s `@measured 2026-11-25` |
| `cd fixtures/d6752f1 && eyg script entry.eyg` | the subject's own suite: 100 passed, 0 failed | 6.1-6.2 s |
| `git -C fixtures/d6752f1 status --porcelain \| wc -l` | the subject is unedited; must print 0 | 0.02 s |

## The instrument

`lab.instrument` owns the harness and its costs; `layout-provenance` owns the rule that a measured
table without its fixture cannot be re-run.

| Command | Proves | Cost |
| --- | --- | --- |
| `instrument/sweep.sh --provider <p> --model <m> --repeat 5 --cwd fixtures/d6752f1 --out <run>` | one `pi -p` call per case per arm, one at a time. It writes `<case>.<arm>[.<n>].{txt,err,stat}`. | an event: 1190-1321 s for a hosted model at `--chunk 5`. The serial default adds the arm walls. |
| `instrument/grade.sh --repo-cwd fixtures/d6752f1 --contexts evals/contexts <answers>` | executes every EYG block an answer produced and counts exits | 216-282 s |
| `node instrument/score.mjs <run-dir> --verbose` | per-case table plus one line per behaviour | 0.06 s |
| `instrument/launch-gate.sh --provider <p> --model <m> --arms 3 --cwd fixtures/d6752f1 --out <run>` | the wall one arm takes with nothing else in flight, printed twice: last attempt, and counting every retried attempt at the cap. It prints spend and whether every arm answered, and refuses `--arms` above 5. | an event of 1-3 arms. Its `--self-test` is 3.1 s, 0 requests, and keeps its records in the gitignored lab. |
| `instrument/selftest-serial.sh` | the serial default keeps one `pi -p` in flight, and an aborted or timeout-killed arm is retried | 26.7 s, offline, 0 requests |

## Configuration

| Fact | Command that shows it | Owner |
| --- | --- | --- |
| The package list in `.pi/settings.json` resolves paths against that file's directory | `test -e .pi/../pi-simple-world-model` is true while `test -e ../pi-simple-world-model` is false | [`docs.gap.configuration`](../world/entities/docs.gap.configuration.md) |
| This tree declares three packages, the third one naming this tree itself | `grep -qF '".."' .pi/settings.json` exits 0, and `lab.package-self-installed` says what it loads | [`docs.gap.configuration`](../world/entities/docs.gap.configuration.md) |
| The four packages a session here inherits live outside the tree. This tree names none of them | `grep -q npm:pi-goal-x $HOME/.pi/agent/settings.json` exits 0; the same grep of `.pi/settings.json` exits 1 | [`ADR-006-project-packages-not-declared-here`](../world/decisions/ADR-006-project-packages-not-declared-here.md) |
| A session opened here gets the `context_handoff` tool, so 21 tools becomes 22 | `pi --world-model-check` prints the active tool count | [`docs.gap.configuration`](../world/entities/docs.gap.configuration.md) |
| The 20480 reserve here is for the loopback provider, not today's model | `grep -q strata-server .pi/settings.json` exits 1; `grep -q strata-server/qwen3.8-flash-next-iq3_xxs $HOME/.pi/agent/settings.json` exits 0 | [`docs.gap.configuration`](../world/entities/docs.gap.configuration.md), trap-27 |
| The context window and the handoff thresholds live outside this tree. One claim reads them | `world_verify.mjs --all` greps those three files offline, 0 requests | [`docs.gap.configuration`](../world/entities/docs.gap.configuration.md) |
| The declared world-model copy is version 1.0.0, and this tree vendors it | `grep -m1 '"version"' pi-simple-world-model/package.json` | [`ADR-002-world-model-tool-vendored`](../world/decisions/ADR-002-world-model-tool-vendored.md) |
| The package has a remote but no registry address | `git remote get-url chexxor` prints `git@github.com:chexxor/eyg-lang-skill.git` | [`docs.gap.install`](../world/entities/docs.gap.install.md) |
| `fixtures/` is transient and gitignored | `grep -n '^fixtures/' .gitignore` answers line 1 | [`docs.gap.edges`](../world/entities/docs.gap.edges.md) |

## Where things live

`lab.workspace` owns what this directory is; `docs.gap.features` names the four runnable areas.

| Path | What it holds |
| --- | --- |
| `skills/eyg-expressions/` | the product: `SKILL.md` at 80 of 80 lines (`invariant.skill-line-budget`), `references/` one hop deep, `scripts/` |
| `instrument/` | the harness: `sweep.sh`, `grade.sh`, `score.mjs`, `aggregate.mjs`; never loaded by an agent (`lab.instrument`) |
| `evals/` | 13 case files, `contexts/`, `runs/`, and `measured.md` (`layout-provenance` owns the fixture rule) |
| `docs/world/` | 57 claims: 12 entity pages, 7 invariants, 7 ADRs, 3 runbooks, 28 traps (`ADR-000-world-model`) |
| `docs/guides/` | the four kinds of `ADR-003-doc-audiences-and-kinds`, plus `docs/check.sh`, the gate that gates them |
| `notes/` | decisions and trade-offs the code cannot show, with `name`/`description`/`date` (`lab.context`) |
