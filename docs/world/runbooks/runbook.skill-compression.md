---
id: runbook.skill-compression
type: runbook
owner: delegate
status: current
verified_at: 2026-11-22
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

## Open, ordered by cost

1. Keep the gates green as the product changes. Cost: the snippet gate at 6.4-10.6 s and the budget
   gate at 0.09 s, both offline. Blocker: none. Evidence: 81 blocks 0 failed, `TOTAL 33600` of
   40000 bytes.
2. Run `instrument/ablate.sh --emit` and read the 14 variant trees by hand. Cost: 2.4 s and 1.4 MB
   under `/tmp`, offline, 0 requests. Blocker: none. Evidence: every variant still passes
   `check-skill.sh --root` and touches exactly the intended files.
3. Decide the three refused cuts (the idiom sheet, the 1,802 bytes of example cells, the two-home
   perform bullet). Blocker: row 4, because the decision is about effect on an arm. Evidence when
   it closes: a per-section delta in a new `evals/runs/` record.
4. Run the leave-one-out sweep: 14 variants over the 13 cases. Cost: 182 arms, about 1666-1849 s of
   sweep plus 302-362 s of grading, scaled from the 2026-11-18 pass. Blocker: the operator's
   go-ahead, and a provider that answers; `BACKLOG.md` carries the row. Evidence: `instrument/grade.sh`
   plus `instrument/score.mjs` output under a new run dir.
5. Re-measure the loaded size in tokens rather than bytes. Cost: 1 request, about 30 s. Blocker: the
   operator's go-ahead; until then every token figure in this tree stays UNVERIFIED. Evidence: one
   printed count beside the byte table in `check-budget.sh` output.
6. Run a fresh baseline-versus-skill pass with the changed skill. Cost: about 25 minutes wall and
   about 130 requests. Blocker: the operator's go-ahead. Evidence: a folded table in
   `evals/measured.md` naming its fixture, model and repeat count.
7. Publish and write the install page from a real install. Cost: an event needing a signatory.
   Blocker: `BACKLOG.md` B5. Evidence: `docs.gap.install` may then change status.

## Gates to run after any step here

```sh
cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1
./skills/eyg-expressions/scripts/check-budget.sh
sh docs/check.sh && pi --world-model-check
git -C fixtures/d6752f1 status --porcelain    # must print 0 lines
```
