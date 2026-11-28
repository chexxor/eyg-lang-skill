---
name: token-efficiency-options
description: Every loading/analysis option still open for the package, each with its measured loaded bytes and lines (or its measured wall cost) beside a decision to implement or decline.
date: 2026-11-28
---

The loaded cost of the package, restated from its own gate today:

```
$ bash skills/eyg-expressions/scripts/check-budget.sh
SKILL.md             4784 B /   80 lines  (ceiling 6000 B, 80 lines)
references/syntax.md 5638 B /  237 lines
references/builtins.md 4874 B / 91 lines
references/effects.md 3326 B /  88 lines
references/traps.md 10544 B /  358 lines (ceiling 13000 B)
examples/minimal.eyg  310 B /    8 lines
examples/typical.eyg 1126 B /   39 lines
examples/tricky.eyg  2472 B /   70 lines
TOTAL               34370 B of the 40000 B declared budget - 5,630 B of headroom
```

`scripts/` (70,354 B) and `PURPOSE.md` are not part of that total: the gate counts the loaded
product, and an arm never opens a script as guidance. The eager part of a session is SKILL.md
alone - 4,784 B, 80 lines - and everything else is one hop away, opened when needed.

Options, each with its measured cost and the decision:

| option | measured cost | decision |
| --- | --- | --- |
| Eager-load the two `Read first` references (syntax + builtins) instead of one hop | 10,512 B / 328 lines added to every session (5,638 + 4,874) | DECLINED. The persona lane's `pkg` arm named 0 unknown builtins and 0 unknown effects in 3 of 3 answers without opening them (`grep -c` over `evals/runs/persona-2026-11-27/*.pkg.txt`: `unknownPerform=` and `unknownBuiltin=` empty in every row) - the eager cost buys nothing measured. |
| Eager-load `references/traps.md` | 10,544 B / 358 lines added - 2.2x SKILL.md alone | DECLINED, same evidence: the flagged-answer count the lane measured was 0 of 3 in `pkg`, so no trap was missing at load time. Loading it eagerly would also make every session pay the largest page in the package. |
| Eager-load `examples/` | 3,908 B / 117 lines | DECLINED. Cheap but unproven: nothing in the lane measured a session that wanted an example file rather than the fence it wrote. |
| Shrink the package (cut rows, move prose) | offline half already done (`evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt`, ADR-004 step 5); the effect half costs an event: 13 cases x 2 arms at the walls this lane measured (median 1,772 s) is ~46,072 s serial, or 1,190-1,321 s sweep + 216-259 s grade on the walls `AGENTS.md` carries | DECLINED this session: an event, and the launch gate refuses the pass anyway (`--arms` above 5). `instrument/ablate.sh` already prints the manifest and the commands offline for the operator to start. |
| Ablate one rule at a time through the G6 rubric | same event cost as the row above; the manifest itself is offline and free (`instrument/ablate.sh`, 0 requests) | DECLINED for the same reason, and this lane is explicitly NOT the G6 channel. |
| Run the second persona (`fresh-reader.md`) as the control | 6 more sessions at these walls: 23,891 s of run wall already spent is one persona; the control doubles it | PARKED, not declined: `BACKLOG.md` B27 carries it with its trigger. One persona answers the question this goal asked; the control makes the answer falsifiable. |
| Double the arms (N=2 per goal per arm) | 12 sessions instead of 6, ~47,782 s of run wall at the measured median 1,772 s | DECLINED. The lane's finding is a route difference present in 3 of 3 goals, not a count; the count would only buy a 5th answer of 6. |
| A loaded-token probe (count tokens a real session loads) | 1 arm, 423 s on this provider (probe A's measured wall) | DECLINED for a printed byte/token figure: `pi -p --mode text` prints no token usage, so the number would come from a local quantized model, not the hosted endpoint (B7's confound). **Superseded on 2026-11-28**: `sweep.sh --trace` runs `--mode json`, and `instrument/trace.mjs` keeps the provider-reported `promptTokens` per arm; `node instrument/load-table.mjs <run-dir> --tokens` now counts the system prompt and every tool result from those records, offline - 41,011 system chars vs 6,094 chars of package per arm on the 13-arm pass (`evals/runs/hotpath-trace-2026-11-28/03-token-share.txt`). |
| The lane's own grader | 0.079-0.08 s, 0 requests, 0 loaded bytes (it lives in `instrument/`, which no session loads) | IMPLEMENTED - it is the whole analysis channel for this experiment. |
| Keep SKILL.md as the only eager page | 4,784 B / 80 lines - the package's current shape | IMPLEMENTED (unchanged): the lane measured no eager page worth adding, and 5,630 B of headroom is not a reason to spend any of it. |
