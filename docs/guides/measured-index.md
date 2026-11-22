# The measured index

`evals/measured.md` carries every score ever taken, and it is over 1100 lines of
dated sections. This page indexes those sections so an evaluator can find one verdict
without reading all of them. That file owns every verdict; this page owns only the address of
each one, plus the record or command that shows it.

## How to find a section

Open [evals/measured.md](../../evals/measured.md) at the line the section name gives you, or
grep for the heading text in the first column. Sections are numbered as measurements, so a
later number is a later pass. There is no twenty-second section; the numbering skips it. The trap
entries these records earned live in [docs/world/traps.md](../world/traps.md).

## The measurement sections, oldest first

| Section in `evals/measured.md` | What it measured | The verdict stated there | The record or command that shows it |
| --- | --- | --- | --- |
| `## Scores` (the first measurement, 2026-11-17) | 6 cases x 2 arms, strata | +5.9, G6 does not pass | `evals/runs/2026-11-17-deepinfra-ling-scorecard.txt` |
| `## Per-arm execution evidence (out7)` | what each arm's EYG blocks returned | block-level evidence for the rows above | same record as above |
| `## Second measurement: ... (out8 / out9)` | the other strata model id | +0.0; case 04 fell below baseline | `evals/runs/2026-11-17-di-ling-s1` |
| `## Third measurement: the updated skill (out10)` | 5 skill arms, updated skill | +0.0 per-model mean at 88.2% | `evals/runs/2026-11-17-di-ling-s2` |
| `## Note on the checker script (not re-measured)` | a shipped script fix | UNVERIFIED: out10 ran the pre-fix script | the section's own text |
| `# Fourth measurement: hardened 10-case set, pass 1` | 10 cases at N=3, deepinfra | -2.1 (70.8% base, 68.8% skill) | `evals/runs/smoke-s1` |
| `# Fifth measurement: strata N=3 on the targeted cases` | the two cases one rule targeted | no one-rule delta visible | `evals/runs/2026-11-17-strata-iqs-n3/grades-n3.txt` |
| `# Sixth measurement: hardened set, pass 2, 3 rules` | 10 cases at N=3, 3 rules promoted | +0.0 at 73.9% both arms | `evals/runs/pass2-and-probes.log` |
| `# Seventh measurement: clean-baseline sweep` | baseline taken with `--cwd` isolated | 60 arms recorded on an isolated tree | `evals/runs/2026-11-18-clean-baseline-di` |
| `# Eighth measurement: the clean-baseline pass re-graded` | prepared grading contexts | +10.0 average, 7 of 30 moved | same run dir plus `evals/contexts/` |
| `# Ninth measurement: skill v3, tightened prompts, N=3` | 10 cases at N=3 | +3.3 average, 9 of 30 moved | `evals/runs/2026-11-18-skillv3-di` |
| `# Tenth measurement: tightened set at N=5, skill v3` | 10 cases at N=5 | +2.0 average, 11 of 50 moved | `evals/runs/2026-11-18-skillv3-n5-di` |
| `# Eleventh measurement: skill v4 at N=5` | one launch attempt of skill v4 | INVALID: rate limited, excluded | `evals/runs/sweep-skillv4-n5.log` |
| `# Twelfth measurement: skill v4 at N=5, chunked` | 10 cases at N=5, chunked launch | -2.0 average; case 07 at -40.0 | `evals/runs/2026-11-18-skillv4-n5-di` |
| `# Thirteenth measurement: skill v4, second clean sample` | 10 cases at N=5 again | G6 FAIL: +2.0, cases 01 and 10 below | `evals/runs/2026-11-18-skillv4-n5b-di` |
| `# Aggregate at N=10: the verdict that is not noise` | two clean N=5 passes folded | per-case deltas at N=10 per arm | `evals/runs/aggregate-skillv4-n10.txt` |
| `# Probes that closed the UNVERIFIED rows` | two probes of the model context | memorization REFUTED on both providers | `evals/runs/probe-noctx.log` |
| `# Fourteenth measurement: memorization probes` | 3 samples per provider | no model knew the fixture or the skill | `evals/runs/probe-noctx-2026-11-18` |
| `# Per-case movement at N=10: which cases move` | 100 paired samples | 26 of 100 moved; RULE-INERT rows named | `evals/runs/aggregate-skillv4-n10-movement.txt` |
| `# Fifteenth: the retry path proven by a shim` | the retry path, no model request | selftest-retry PASS, retries=2 | `evals/runs/retry-path-selftest-2026-11-18` |
| `# Sixteenth: the product's trap rows as fences` | the shipped skill's snippets | 57 blocks, 0 failed | `evals/runs/verify-snippets-2026-11-18` |
| `# Seventeenth: the rename, and three bought cases` | three cases the operator approved | 59 blocks, 0 failed | `evals/runs/new-case-rules-selftest-2026-11-18` |
| `# Eighteenth: two missing trap rows as fences` | the two trap rows B2 shipped | 59 to 63 blocks, 0 failed | `evals/runs/verify-snippets-2026-11-19` |
| `# Nineteenth: the Float question and the wording` | what the language says about Float | 67 blocks, 0 failed | `notes/float-not-in-eyg.md` plus the snippet gate |
| `# Twentieth: the operator confirmed that wording` | the wording shipped, one line cut | 67 blocks, 0 failed | same gate command |
| `# Twenty-first: auth check versus the call path` | whether auth check can gate a launch | a 1-request probe is the launch gate | `evals/runs/probe-noctx-2026-11-18` |
| `# Twenty-third: the 13-case N=5 pass, the folds` | 13 cases x 2 arms x 5, deepinfra | fold +6.2 against a +20 bar: FAIL | `evals/runs/2026-11-19-13cases-n5-di` |
| `## The pass, per case (N=5 per arm)` | that pass, one row per case | average +7.7, movement 15 of 65 | `node instrument/score.mjs <dir> --verbose` |
| `## The fold (new pass plus the prior 10-case pass)` | the new pass folded to N=10 | per-case deltas and moves at N=10 | `evals/runs/aggregate-skillv5-n10-13cases.txt` |
| `## G6 re-read against 13 cases` | the operator's G6 bar, re-read | +6.2 versus +20: FAIL, 05 and 10 below | `evals/runs/aggregate-skillv5-n15-13cases.txt` |
| `## What the two shipped rule edits did not buy` | rules B2 and B3 shipped | two cases moved; the rest did not | the fold tables above |
| `## The instrument bug this pass found` | aggregate reading an empty scorecard | a fold of nothing exited 0 | `docs/world/traps.md` trap-12 |
| `# Twenty-fourth: the UNVERIFIED rows, re-checked` | every UNVERIFIED row, re-derived | Gleam row BLOCKED: `escript`/`erl` absent | `which escript erl` exits 2 here |
| `# Twenty-fifth: the 13-case N=5 strata pass on this host's local model` | 13 cases x 2 arms x 5, local strata model. No provider spend. | average +16.9, movement 17 of 65. G6 FAIL. Starved: 66 of 130 arms timed out. | `evals/runs/2026-11-21-strata-iqs-n5` plus `evals/runs/skill-loading-2026-11-21/06-strata-pass.txt` |

## The sections that are not a measurement

| Section | What it holds |
| --- | --- |
| `# The reproducible half: the shipped harness` | how to re-run a measurement instead of reading one |
| `# Confounds and artefacts named by these measurements` | what a verdict must not be read as |
| `## Layout move: the instrument and the product live here` | the tree change these records were taken in |
| `## UNVERIFIED (2026-11-19, re-checked)` | rows this host cannot prove, and why |
| `## Date convention for records after 22:00 local` | which date a record carries |
| `## Provenance (written by the runner before arms start)` | the fixture and cases one table was measured on |
| `## Cost of this pass, @measured 2026-11-19` | the wall and request cost of one pass |

## The rules a verdict depends on

The rules a verdict depends on are claims, not prose on this page. `lab.instrument` owns the
instrument and the cost of a pass. `invariant.harness-parses` owns the rule that an empty measurement
is not a scorecard. `layout-provenance` owns the rule that a table names the fixture and cases it
was measured on. `invariant.subject-left-clean` owns the clean subject, and `docs.gap.edges` states
which cases report a partial `(k/5)`.

The owners named on this page are claims in `docs/world/`: `lab.instrument`, `layout-provenance`,
`invariant.harness-parses`, `invariant.subject-left-clean`, and `docs.gap.edges`. Read them in
[the map](../world/00-map.md), [the invariants](../world/invariants.md), and
[the traps](../world/traps.md).

