---
id: runbook.skill-compression
type: runbook
owner: delegate
status: current
verified_at: 2026-11-29
verify: "grep -q 'instrument/ablate.sh' docs/world/runbooks/runbook.skill-compression.md && grep -q 'operator' docs/world/runbooks/runbook.skill-compression.md && grep -q 'check-budget.sh' docs/world/runbooks/runbook.skill-compression.md"
confidence: high
sources: [docs/world/decisions/ADR-004-skill-content-budget.md, skills/eyg-expressions/scripts/check-budget.sh, instrument/ablate.sh, BACKLOG.md, notes/skill-compression-research.md]
supersedes: null
superseded_by: null
---

# Size the skill by evidence, cheapest step first

Every row names its cost, its blocker and the evidence that closes it. Offline rows first; the
model events last, because an event costs wall time and provider requests and can be skipped by
decision. Nothing here is started by reading this page: a step that has never been re-run is stale.

## Done, with the record that shows it

| step | cost paid | closing evidence |
| --- | --- | --- |
| Make the skill load at all | offline, minutes | `evals/runs/skill-loading-2026-11-20/00-record-load-failure.txt` (red) then `40-front-matter-fixed-green.txt`; gate `scripts/check-skill.sh` plus `--self-test` |
| Make opening a reference the first action | offline | `50-read-first-body.txt`; `lab.reference-opening` |
| Log the research, labelled | offline | `notes/skill-compression-research.md`, `05-research-log.txt` |
| Measure the package before judging it | offline, 0.1 s loop | `scripts/audit-package.py`, `06-package-audit.txt` |
| Add the builtins surface | offline | `07-builtins-surface.txt`; `scripts/check-builtins.sh` reads the subject both ways |
| Add the practices, each gated | offline | `08-additive-best-practices.txt`, `09-examples-executable.txt`; snippet gate moved 67 to 81 blocks, 0 failed |
| Fold the diagnosis into the traps page | offline | `10-errors-diagnosis.txt` |
| Add the budget gate | offline, 0.09 s loop | `11-budget-gate.txt`; `invariant.package-fits-budget` |
| Reduce only what is provable offline | offline, 860 bytes out | `12-shrink-provable.txt` names every cut and every refusal |
| Make the future measurement cheap | offline, 0.12 s dry run | `13-ablation-harness.txt`; `instrument/ablate.sh` never calls `pi` |
| One installer, one copy | offline, 0.63 s self-test | `14-install-multi-harness.txt`; `lab.install` |
| Name the evidence class of every removal | offline | `docs/world/decisions/ADR-007-removal-evidence-classes.md`; `.agents/skills/skill-editing/SKILL.md` |
| Put the whole loaded path in one machine-readable catalog | offline, 0.04 s loop | `evals/hotpath.json` (34 units), `evals/hotpath-ledger.md` (7 commit rows + 6 refusals); gate `instrument/hotpath.sh --check` and `--self-test` |
| Price every cuttable unit from arms that already ran | offline, 0.24 s loop | `evals/runs/hotpath-trace-2026-11-28/04-cut-prices.txt`; `node instrument/load-table.mjs --price <run-dir>` |
| Take 1,709 chars out of the loaded path, each with a surviving home | offline, snippet gate 81 blocks 0 failed | `evals/hotpath-ledger.md` row `51a19f3`; loaded path 29,166 -> 27,457 chars (`@measured 2026-11-29`) |
| Decide the traps.md Exit column by measuring it | offline, 0 requests | refused: stripping the column removes 925 B, printing it from the CLI puts 1,945 chars in one tool result; `evals/runs/hotpath-trace-2026-11-28/05-exit-column-price.txt` |
| Measure the real per-arm wall without launching a pass | 3 local arms, 0 billed | `evals/runs/launch-gate-2026-11-29-3arm/00-gate.txt`: walls 49 s, 34 s, 30 s; median 34 s; `instrument/launch-gate.sh --self-test` 3.2 s, 0 requests |
| Cap rules and gate-mentions on loaded pages | offline, 0.16 s loop | `instrument/loaded-path-rules.sh --self-test` prints planted red then green |
| Record what a session actually loads | offline self-test, then 13 local arms | `instrument/trace.mjs --self-test`; `evals/runs/hotpath-trace-2026-11-28/` |
| Count what an arm carries, without a request | offline, 0.24 s loop | `evals/runs/hotpath-trace-2026-11-28/03-token-share.txt`: 41,011 system chars per arm (12,580 tokens, 39.3% of the mean prompt) against 6,094 chars of package (1,869 tokens, 5.8%); gate `node instrument/load-table.mjs --self-test` |

## Open, ordered by cost

1. Keep the gates green as the product changes. Cost: the snippet gate at 6.4-10.6 s and the budget
   gate at 0.09 s, both offline. Blocker: none. Evidence: 81 blocks 0 failed, `TOTAL 34,370` of
   40,000 bytes (`@measured 2026-11-28`).
2. Read the 35 rendered variant trees. Cost: `instrument/ablate.sh --emit` is 4.9 s and about 3 MB
   under `/tmp`, offline, 0 requests (`@measured 2026-11-28`, 35 variants, 0 problems). Blocker:
   none. Evidence: `--self-test` renders all 35, verifies each still loads, plants a paired
   regression in a synthetic run pair and catches it, then reads a clean pair green
   (`@measured 2026-11-29`, 4.7 s, 0 requests).
3. Decide the three refused cuts (the idiom sheet, the 1,802 bytes of example cells, the two-home
   perform bullet). Blocker: row 4, because the decision is about effect on an arm. Evidence when
   it closes: a paired GREEN/RED verdict per unit from `instrument/ablate.sh --pair-score`.
4. Run the paired pilot: 8 units an arm actually pays for x 13 cases x 2 arms + 26 shared control
   arms = 234 serial arms. Cost: at the walls the launch gate measured on 2026-11-29 (median 34 s,
   slowest 49 s) that is 2.2-3.2 h of sweep plus 400-470 s of grading, 234 requests, 0 billed on the
   loopback provider. Blocker: the operator's go-ahead. Command and price: `BACKLOG.md` B14.
   Evidence: a per-unit paired verdict table under a new `evals/runs/` dir.
5. Re-measure the loaded size with a tokenizer rather than the 3.26 B/token estimate used so far.
   Cost: 1 request, about 30 s. Blocker: the operator's go-ahead. What is already settled offline:
   the arm-side numbers in `03-token-share.txt` are provider-reported prompt counts and character
   counts of records that exist, not estimates - only the bytes-to-tokens conversion of a page that
   nobody opened is an estimate, and for four of the thirteen arms the package contributed nothing at
   all. Evidence when it closes: one printed count beside the byte table in `check-budget.sh` output.
6. Run a fresh baseline-versus-skill pass with the changed skill. Cost: about 25 minutes wall and
   about 130 requests. Blocker: the operator's go-ahead. Evidence: a folded table in
   `evals/measured.md` naming its fixture, model and repeat count.
7. Publish and write the install page from a real install. Cost: an event needing a signatory.
   Blocker: `BACKLOG.md` B5. Evidence: `docs.gap.install` may then change status.

## Gates to run after any step here

```sh
cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1
./skills/eyg-expressions/scripts/check-budget.sh
bash instrument/hotpath.sh --check && bash instrument/loaded-path-rules.sh && node instrument/load-table.mjs evals/runs/hotpath-trace-2026-11-28 --tokens
sh docs/check.sh && pi --world-model-check
git -C fixtures/d6752f1 status --porcelain    # must print 0 lines
```
