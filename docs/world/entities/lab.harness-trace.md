---
id: lab.harness-trace
type: entity
owner: delegate
status: suspect
verified_at: 2026-11-28
verify: "node --check instrument/trace.mjs && node --check instrument/load-table.mjs && node instrument/trace.mjs --self-test && node instrument/load-table.mjs --self-test && grep -q -- '--trace' instrument/sweep.sh && grep -q 'loaded=' instrument/sweep.sh && grep -q '9 of 13' evals/runs/hotpath-trace-2026-11-28/01-load-table.txt && test \"$(ls evals/runs/hotpath-trace-2026-11-28/*.stat | wc -l)\" -eq 13"
confidence: high
sources: [instrument/trace.mjs, instrument/sweep.sh, instrument/load-table.mjs, evals/runs/hotpath-trace-2026-11-28/]
supersedes: null
superseded_by: null
---

# The harness records what a session actually opened

`instrument/sweep.sh --trace` runs each arm with `--mode json`, keeps `<case>.<arm>.json`, derives
`<case>.<arm>.trace.json` with `instrument/trace.mjs`, and writes `loaded=<model> answered=yes|no`
into the `.stat`. `instrument/trace.mjs` prints the tool calls in order, every path under
`skills/eyg-expressions` or `.agents/skills` the arm touched, the prompt tokens
(`input + cacheRead + cacheWrite`) and the model that ANSWERED - which is not necessarily the one
requested; an arm whose stream contains `"stopReason":"error"` exits 1 from `trace.mjs` and is
retried by `sweep.sh`, because it exits 0 while answering nothing
(`@measured 2026-11-28`: `--self-test` 0.19 s, 0 requests, planted dead arm caught).
`instrument/load-table.mjs <run-dir>` folds the traces into the table the catalog needs - files
opened per case, tool calls, prompt tokens, wall, retries, and the pages no arm opened
(`@measured 2026-11-28`: `--self-test` 0.035 s, 0 requests).

The first pass using it is `evals/runs/hotpath-trace-2026-11-28/`: 13 arms, one per case, serial,
provider `strata` on `qwen3.8-flash-next-q2_0` (declared cost all zero in `~/.pi/agent/models.json`),
subject `fixtures/d6752f1` at commit `d6752f1aa983`, 15 requests (13 arms + 2 retried dead streams),
4,193 s of last-attempt arm wall, median 226 s, spend 0, 13 of 13 arms answered.
`@measured 2026-11-28` from `01-load-table.txt`: `SKILL.md` opened by 9 of 13 arms,
`references/builtins.md` by 6, `references/syntax.md` by 3, `references/effects.md` by 2,
`references/traps.md` / `examples/` / `traps/` by none; mean prompt tokens per arm 32,001.

## Not this

Not a token meter for a hosted provider: the prompt-token figure is this host's server's own
counter, and a token figure from another provider's tokenizer stays UNVERIFIED
(`BACKLOG.md` B15). Not the ablation: the trace records what was opened, never what a unit cost in
score.
