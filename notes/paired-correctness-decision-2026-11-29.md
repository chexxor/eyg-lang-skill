---
name: paired-correctness-decision
description: Why the ablation that decides a cut is a paired pass/fail run rather than a token count, and what the numbers that led to that decision are.
date: 2026-11-29
---

# The decision: measure an arm's verdict, not its prompt

The budget gate counts bytes. A cut that removes bytes from a page no arm opens changes the count
and changes nothing else. The 13-arm load trace (`evals/runs/hotpath-trace-2026-11-28`) showed
4 of 13 arms opened no package file at all and 0 of 13 opened `references/traps.md`; the package is
6,094 chars of a 41,011-char arm prompt. So the question "is this unit load-bearing?" cannot be
answered by measuring the prompt - the prompt number moves for reasons the unit does not.

**Chosen:** a pair per unit - one control arm and one variant arm on the same case, same model, same
cwd, differing only in `--skill` - scored by `instrument/score.mjs`'s EXEC and MARK. A unit is
lossless only if zero behaviours move from pass (control) to fail (variant).
**Rejected:** the earlier "prioritise by bytes, sweep the 7 biggest" plan in `BACKLOG.md` B14. It
listed `examples-dir` (3,908 B) first, and no arm ever opened `examples/`: the plan priced the
largest units, not the units any arm sees.
**Rejected:** stripping `references/traps.md`'s Exit column into `scripts/check-exits.py` output.
Measured on 2026-11-29: the column is 925 B of the page (10,018 -> 9,093 on a copy); printing the
same column from the CLI puts 1,945 chars in one tool result, 1,020 more than the column removes,
and the status it states is a constant the gate already proves (26 claims, all exit 1).

## What the offline-safe units are actually worth

12 of 34 catalog units have no fence and no gate: 10,279 B. Worth 2,229 chars per arm on the 13
recorded arms - 684 tokens - because four of them (`examples-dir`, `traps-dir`, `traps-donot`,
`traps-parse`) price at 0 chars per arm: no arm opened their page. That is why only 8 units are in
the pilot, and why the pilot is 8 units rather than 12 or 35.

## The cost of the event, measured rather than estimated

`instrument/launch-gate.sh --arms 3` on 2026-11-29, nothing else in flight, loopback `strata`
provider (declared cost all zero): walls 49 s, 34 s, 30 s; median 34 s; 3 arms, 3 answered, 0
retries, 0 billed, fixture 0 dirty. The pilot is 26 shared control arms + 8 x 26 variant arms = 234
serial arms: 7,956 s (2.2 h) at the median wall, 11,466 s (3.2 h) at the slowest, plus 400-470 s of
grading.

**Unexplained and worth re-checking:** the single-arm probe earlier the same day recorded 842 s
(`evals/runs/launch-gate-2026-11-29/01-happy-print-list.skill.stat`). Cold start, queue state or
model reload - nothing in the record distinguishes them, so the pilot's price carries the warm
figure and names the outlier.

## What this changes for the next reader

Do not argue a removal by byte count. `bash instrument/ablate.sh --pair` prints the pair for each
unit, and `bash instrument/ablate.sh --pair-score <control dir> <variant dir>` prints RED on the
first behaviour that passes with the unit and fails without it. A removal that neither a gate nor a
pair can defend stays in `evals/hotpath-ledger.md` as a refusal with its measurement.
