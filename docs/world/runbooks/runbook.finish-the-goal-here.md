---
id: runbook.finish-the-goal-here
type: runbook
owner: delegate
status: current
verified_at: 2026-11-27
verify: "grep -q 'finish-the-goal-here' BACKLOG.md && grep -q 'B2\\*\\* first' docs/world/runbooks/runbook.finish-the-goal-here.md && grep -q 'B3\\*\\* is an escalation' docs/world/runbooks/runbook.finish-the-goal-here.md && grep -q 'B1\\*\\* last' docs/world/runbooks/runbook.finish-the-goal-here.md"
confidence: high
sources: [BACKLOG.md, AGENTS.md, evals/measured.md, ../eyg-lang/.pi/goals]
supersedes: null
superseded_by: null
---

# Finish the paused shipping goal in this workspace

The goal paused in `~/Git/eyg-lang` on 2026-11-18 with every non-gated requirement done and
committed; what remains waits on operator decisions. It is NOT resumed from here:
`.pi/goals/active_goal_*.md` is read from the workspace that runs the session, so a session
opened here owns its own goal.

## Closed 2026-11-19 from this workspace (one local commit, nothing pushed)

B2 and B3 shipped as executed fence rows (the product snippet gate moved 59 -> 63 -> 67 blocks,
0 failed, in `evals/runs/verify-snippets-2026-11-19/`), B1 ran over the 13-case set at N=5
(`evals/runs/2026-11-19-13cases-n5-di`, 130 arms, sweep 1161 s, grade 281.98 s) and folded to
N=10 per arm over 13 cases at **delta +6.2**, and G6 was re-read against 13 cases: **FAIL**
(`evals/measured.md` "Twenty-third", `evals/runs/aggregate-skillv5-n10-13cases.txt`). The +20
bar is the operator's and was not moved; no case was re-tuned or replaced. What remains is
`BACKLOG.md` B1 (the bar, open by decision), B5 (publishing needs the operator's grant) and
B6 (the Gleam half, `which escript erl` exits 2 on this host).

## Steps

1. Start `pi` with this workspace as cwd and grant project trust (`pi --approve`, or `-a`, trusts
   project-local files for a run; the project `.pi/settings.json` that declares the vendored
   `pi-simple-world-model` is read only once trusted). `pi list` must resolve the project package to
   this workspace's `pi-simple-world-model/`, and `pi --world-model-check` must exit 0.
2. Create a NEW goal here. Preserve the objective verbatim (harness inside the package, a
   harder eval set whose no-skill baseline is not saturated, the with-skill delta measured on
   a low-cost deepinfra model with `strata` secondary, enough samples per arm that a rule
   effect stops being noise, every UNVERIFIED closed or named, local commits only).
3. Work in this order, cheapest first, because each step changes what the next one measures:
   - **B2** first: the two verified-but-unstated traps (a type annotation; an `if` / boolean
     literal) become executed fence rows in `references/traps.md`. Cost 6.43 s, 0 requests,
     and the block count must move 59 -> 63 with 0 failed (two rows, each a pair of executed fences).
   - **B3** is an escalation, not a task: the Float question is a language-surface decision
     to ask the operator, with `spec/` in the other repository as the source, not a wording to
     invent here.
   - **B1** last: sweep the 13-case set at N=5 on deepinfra, fold to N=10 with
     `instrument/aggregate.mjs`, re-read G6 against 13 cases. An event: sweep 1190-1321 s plus
     grade 216-259 s, ~130 requests. Launch with `--chunk 5 --retry-429 3` and only after
     launch-gate first (`instrument/launch-gate.sh --arms 1`), then sweep with the serial default
     (`--timeout 1800`) and only after `git -C fixtures/d6752f1 status --porcelain` prints 0 lines (B7).
4. Close the UNVERIFIED rows: everything is re-verifiable here except the Gleam gate, which
   names its absence (`which escript erl` exits 2, B6).

## Gate commands (all offline, under 7 s each)

```sh
pi --world-model-check
node pi-simple-world-model/bin/world_lint.mjs
node pi-simple-world-model/bin/world_map.mjs --check
node pi-simple-world-model/bin/world_verify.mjs --all
```

```sh
cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1
cd ../.. && git -C fixtures/d6752f1 status --porcelain | wc -l
```

## Done criteria

- the 13 cases are swept and folded, and G6 is re-read against 13 cases rather than 10;
- `world_verify.mjs --all` exits 0 with the new claims, and `--check` answers current;
- the snippet gate counts the fences that were added and still fails none;
- one commit in this workspace, nothing pushed (B5 names the grant the operator holds);
- the commit message names what was tried and rejected.

## What this runbook does not decide

The +20 G6 bar stays the operator's (B1 records the measured FAIL: delta 0.0 at N=10 over
200 behaviours). Do not re-tune the case set to manufacture a delta.
