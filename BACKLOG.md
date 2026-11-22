# BACKLOG - work deferred from 2026-11-18, each item names its trigger and its cost

Not a plan of tasks; a parking list. An item without a trigger and a cost is lost, not parked.
Nothing below is started. Resume one by saying which one and running its command - or open a
session in this workspace and follow `docs/world/runbooks/runbook.finish-the-goal-here.md`,
which orders B2 -> B3 -> B1 and names the gate commands and the done criteria.

## B1. The G6 delta gate that the operator accepted as a measured FAIL

- **status**: open by decision. G6 asks the with-skill average to clear the no-skill average by
  +20 points; measured FAIL on every clean pass (+10.0, +3.3, +2.0, -2.0, +2.0), **delta 0.0 at
  N=10 per arm** over 200 behaviours (`evals/runs/aggregate-skillv4-n10-movement.txt`), and
  **delta +6.2 at N=10 per arm over the 13-case set** (`evals/runs/aggregate-skillv5-n10-13cases.txt`,
  `@measured 2026-11-19`; +4.6 when folded with both 10-case predecessors, N=15, in
  `evals/runs/aggregate-skillv5-n15-13cases.txt`). The pass is done; the bar is not cleared.
- **why it cannot be closed now**: on `inclusionAI/Ling-3.0-flash` six of ten cases are RULE-INERT
  at N=10, so no rule moves the aggregate through them. The aggregate only moves on cases written
  for a rule (03 +20.0, 09 +10.0). Reaching +20 needs a trap-dominated case set - an instrument
  change, and the goal contract forbids re-tuning the case set to manufacture a delta.
- **trigger to resolve**: DONE 2026-11-19 - the 13-case set was swept at N=5 on deepinfra
  (`evals/runs/2026-11-19-13cases-n5-di`, 130 arms, sweep 1161 s wall, grade 282 s) and folded to
  N=10 with `instrument/aggregate.mjs`; G6 re-read against 13 cases in `evals/measured.md`. The
  next reading needs a further pass only if the product changes again.
- **cost**: one N=5 pass over 13 cases = 130 arms, sweep 1190-1321 s wall plus grade 216-259 s
  (~25 min wall, ~130 requests); folding costs 0.03 s and 0 requests.
- **do not** re-run the current 10-case set hoping for a different sign: the base arm alone swings
  58.0 to 64.0 between identical passes (measured 2026-11-18).

## B2. CLOSED 2026-11-19: both rows shipped as executed fence pairs

`references/traps.md` gained the type-annotation row and the `if`/boolean-literal row, each with an
executed wrong/right fence pair (36 fences, 18 rows). The premises were re-run in the fixture on
2026-11-19 before the rows were written. The snippet gate moved 59 -> 63 -> 67 blocks at 0 failed
(`evals/runs/verify-snippets-2026-11-19/output-63-blocks.txt`, then the two 67-block records).
Kept as one line each:


| row | wrong | right |
| --- | --- | --- |
| a type annotation | `let total: Int = 1` -> `expected '=' at position 9`; `let f = (x: Int) -> { x }` -> `unexpected ':' at position 10` | `let total = 1`, `let f = (x) -> { x }` -> 0 |
| an `if` or a boolean literal | `if true { 1 }` -> `unexpected 'true' at position 3`; `let flag = true` -> `missing variable 'true'` | `match !int_compare(a, b) { Gt(_) -> { a } \| (_) -> { b } }` -> 0 |

- **trigger**: any commit to `skills/eyg-expressions/` (the rows are the same shapes cases 12 and 13
  now grade, so the product should name them before the next sweep is read).
- **cost**: `cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1`
  - 6.43 s wall today at 59 blocks / 0 failed, offline; adding a row must move the count by 2 and stay
  at 0 failed (record `evals/runs/verify-snippets-2026-11-18/output-59-blocks.txt`).

## B3. CLOSED 2026-11-19: the Float wording shipped after the operator answered the escalation

- **measured 2026-11-18/19**: `let half = 1.5` answers `unexpected '.' at position 12`; `guides/syntax.md:32`
  lists Integers as the only number form; `guides/json.md:24` says EYG does not support parsing floats;
  `guides/builtins_reference.md:37` gives `!int_parse` -> `Ok(Int) | Error({})` and no Float builtin exists;
  `spec/evaluation/builtins_suite.json:647` states `!int_parse("2.0")` -> `Error({})` and `:494` states
  `!int_divide(8, 3)` -> `Ok(2)`.
- **decision**: the operator ACCEPTED the drafted wording minus one edit - the inline `spec/evaluation/builtins_suite.json`
  citation was cut out of the skill text (a skill says what to write; the proof lives in `evals/measured.md`
  and `notes/float-not-in-eyg.md`). The `guides/` pointers were kept because the CLI resolves them.
- **shipped**: `references/syntax.md` `## Numbers` (integers only, scale to cents, `!int_divide` rounds
  down, `!int_parse("2.0")` -> `Error({})`, `decode.integer` is the JSON number decoder) and one
  `references/traps.md` row `a decimal literal` plus its do-not bullet.

## B4. RESOLVED 2026-11-18: the workspace no longer depends on `../eyg-lang` for its world-model CLIs

- **was**: every lab gate was `node ../eyg-lang/pi-simple-world-model/bin/world_{lint,map,verify}.mjs --root .`
  - renaming or moving either repo broke all three at once.
- **fix taken**: `pi-simple-world-model/` is vendored into this workspace and declared by
  `.pi/settings.json` (`pi install ./pi-simple-world-model -l`, which writes
  `"packages": ["../pi-simple-world-model"]` - the path is relative to `.pi/`, so it names this
  tree's copy). `docs/world/decisions/ADR-002-world-model-tool-vendored.md` records why a copy
  rather than a cross-workspace declaration, and the same reasoning as the language repo's own
  `ADR-001-world-model-import`.
- **gate now**: `pi --world-model-check` from this root exits 0 (0.92 s wall `@measured 2026-11-18`);
  `node pi-simple-world-model/bin/world_lint.mjs` needs no `--root`.
- **still open**: two copies of one tool drift invisibly - revisit when the tool gets a real fix
  or a third workspace wants it, by publishing it instead of copying it.

## B5. Publishing this package (operator grant, not started)

`package.json` is `pi-eyg-expressions` at version `0.1.0`; no git remote is configured on this
workspace and nothing has been pushed. Publishing needs a signatory and an administrator grant
(`guides/managing_signatories.md` in the language repo), which the operator holds.

- **trigger**: the operator opens the remote and grants the publish.
- **cost**: one push plus a hub upload; an upload is an event, not a loop, and its cost has never been
  measured here.

## B6. The gleam half of the gate is unverified on this host, and has been every day

`gleam build`/`gleam test` need `escript`/`erl`, absent here (`which escript erl` exits 2), so any
claim about a Gleam package in the language repo stays UNVERIFIED. This workspace ships no Gleam,
so the only honest action is to keep saying UNVERIFIED rather than PASS.

- **trigger**: an OTP runtime on this host, or running the gate in CI (`.github/workflows` of the language repo).

## B7. Cross-pass fixture confound is reported, not removed

A pass records its own fixture dirt and reverts it, but an earlier pass's artefacts can still be
visible to a later pass when the revert was not taken before launch (named for the tenth pass in
`evals/measured.md`).

- **trigger**: any sweep launch.
- **fix**: before launching, `git -C fixtures/d6752f1 status --porcelain` must print 0 lines, and the
  pass writes its own dirt list into `<run-dir>/fixture-dirt.txt` before grading.

## B8. A session here gets builtin JavaScript codemode, not the EYG-gated one

`.pi/settings.json` declares only packages, so a session opened in this workspace keeps pi's builtin
`codemode` tool; the language repository declares `../pi-eyg-codemode` plus
`"extensions": ["-builtin:codemode"]`, which replaces it with EYG whose every effect a host policy
module gates. Nothing here has that channel, so nothing here is measured through it.

- **trigger**: wanting the same channel in this workspace - the copy-not-declare decision of
  `ADR-002-world-model-tool-vendored` applies again (vendor `pi-eyg-codemode/` here), and then
  `.pi/settings.json` changes which tools a session gets, so the operator approves that edit.
- **cost**: one `cp -r` plus one `pi install` (about 1 s, offline); the effect it unlocks has never
  been measured in this workspace.

## B9. The rules cases 11 and 13 target are stated twice and still ignored by the model

- **measured 2026-11-19**: in the 13-case pass, `11-two-match-arms` graded 0.0% on BOTH arms (all 10
  behaviours fail EXEC: `eyg check -c` answers `unexpected end of input` - the answer defines the
  function and never ends the program with a use of it) and `13-conditional-is-match` 0.0% base / 20.0%
  skill. The rules are in the product twice (`SKILL.md:40` "ending in a bare use", `references/traps.md:20`
  `a second match arm after a pipe` plus the do-not bullet at 41-42) - they are stated, not missing, and
  9 of 10 base samples ignore them anyway.
- **the right shapes are writable and exit 0** (run in the fixture 2026-11-19):
  `let classify = (n) -> { match !int_compare(n, 5) { Lt(_) -> { 1 }` + newline `Eq(_) -> { 2 }` + newline
  `| (_) -> { 3 } } }` then `classify(4)` -> `1`, `classify(5)` -> `2`, `classify(9)` -> `3`;
  `let bigger = (a, b) -> { match !int_compare(a, b) { Gt(_) -> { a }` newline `| (_) -> { b } } }` then
  `bigger(3, 7)` -> `7`. So the cases are solvable and their rules are not a rule bug.
- **trigger**: only if a product pass moves those rules from `references/` into the `SKILL.md` top lines
  (the line budget is 80 and `SKILL.md` is at 79, so a move needs a matching cut).
- **cost**: measuring it is another event - one N=5 pass over 13 cases, 130 arms, ~1161 s sweep plus
  282 s grade; folding costs 0.03 s.

## B10. The language repository still owns a copy of this workspace's note

`~/Git/eyg-lang/notes/eyg-expressions-skill.md` and `notes/eyg-expressions-skill.md` here record the
same subject: one skill instead of two, the 80-line budget and `references/`, the CLI-resolution
fallback of `scripts/check-snippet.sh`. A fact in two places drifts, and nothing re-checks the pair
(`bin/agent/audit.sh` lists stale notes only in the language repository).

- **trigger**: the next time the note is touched on either side - merge by keeping the language-side
  facts (the `guides/syntax.md` `{..record}` fix, the `eyg check todo` behaviour) in that repository
  and the product-side decisions here, then delete the other half.
- **cost**: two reads plus one commit in the language repository (a local commit there is allowed);
  no command re-checks the pair until one is written.

## B11. The doc kinds shipped 2026-11-19; the four gap claims stay open by decision

`docs/guides/` now holds the four kinds, `README.md` opens as a 25-line overview, and `docs/check.sh`
gates them (22 checks, 14.6-16.5 s wall `@measured 2026-11-19`, offline). The functionality gaps the docs revealed became claims so
they are recorded rather than lost: `docs.gap.install`, `docs.gap.configuration`, `docs.gap.features`,
`docs.gap.edges`. `docs/world/runbooks/runbook.close-doc-gaps.md` indexes them with cost and trigger.

- **trigger**: any step in that runbook - step 1 (name the session-configuration gap) is two reads and
  offline, and step 2 (index `evals/measured.md`) is one page and offline.
- **cost**: each remaining step is offline and under a minute; none of them is an event. The one thing
  that is an event is publishing, and B5 owns it.

## B12. What a session here gets for context is partly inherited, not owned

The trigger fired on 2026-11-20: a session here compacted mid-goal, and the operator asked for a
context budget for sessions opened here. Split what the tree owns now from what it still does not.

- **owned here**: `.pi/settings.json` declares `npm:@woksin/pi-context-budget`, so a session opened here
  registers the `context_handoff` tool (`pi --world-model-check` prints 22 active tools, not 21). The
  same file sets a compaction `reserveTokens` of 20480 for this host's model, which moves pi's own
  compaction later than the handoff point the budget config names.
- **not owned here**: the handoff thresholds live in `~/.pi/agent/context-budget.json` and the model's
  context window in `~/.pi/agent/models.json`. No command in this repository re-checks either file.
- **still open**: nothing has measured a handoff in this workspace, and the installed copy sits under
  `.pi/npm/`, which `.gitignore` keeps out of git, so a fresh clone must run the install again.
- **cost to close**: one session here that reaches its handoff point and records the numbers, plus one
  row naming them. No new grant is needed; the config file itself stays outside the tree.
- **the old wording** (a session here owned no configuration at all) is kept in the 2026-11-20 record
  under `evals/runs/skill-loading-2026-11-20/` so the change is attributable.

## B13. RESOLVED 2026-11-22: the pass ran (130 arms on this host's local strata model, 0 provider spend) - G6 FAIL, and the pass is starved

The pass ran: `evals/runs/2026-11-21-strata-iqs-n5/` with `fixture.txt` naming provider
`strata`, model `qwen3.8-flash-next-iq3_s`, fixture commit `d6752f1aa983`, cases sha
`9ddfdc3f859a2169`, repeat 5. The launch gate is `04-launch-gate.txt`; the report is
`06-strata-pass.txt`.

- **outcome**: `instrument/score.mjs --verbose` answers `AVERAGE base 29.2% skill 46.2% delta
  16.9 movement 17 of 65` and `G6 VERDICT: FAIL (average delta 16.9; cases below baseline: 1;
  movement 26% of behaviours)`. The fold over three passes answers `AGGREGATE (13 cases) base
  44.6% skill 58.0% delta 13.4 movement 39` (`aggregate-strata-di18-di19.txt`). So G6's +20 bar
  is not met on this model, the same way the 2026-11-17 strata passes did not meet it (+5.9 and
  +0.0 in `evals/measured.md`).
- **cost, measured**: sweep 130m27.162s of wall for 130 arms, grade 35.230s, score and aggregate
  0.08s `@measured 2026-11-21 by logs/sweep.log, logs/grade.log`. 0 provider requests - every
  request went to `127.0.0.1:8080`. The local 3-bit quantization answers far slower than the
  provider pass this item was priced on, so the wall is 59-65x the priced 1190-1321 s.
- **the confound, and it is why the verdict is not a clean measurement**: 66 of 130 arms exited
  124 at the `--timeout 600` wall with an empty `.txt` and `Request was aborted` in `.err`
  (`cat *.stat | awk '{print $1}' | sort | uniq -c` prints 64 zeros and 66 124s; all 130 `.stat`
  lines read `retries=0`, because sweep.sh retries only 429-shaped text). Cases 07, 08, 09, 10
  answered NOTHING on either arm, so their rows measure nothing; case 05 answered 1 arm in 10.
  The two cases the skill is built for moved 5 of 5 on 10 answered arms each (11 and 13, base
  0.0% -> skill 100.0%), and the per-block check rate moved 64.5% -> 97.1% over 65 emitted
  blocks (`grammar-f7-validity-measured.txt`).
- **what is still open**: a clean measurement of the G6 bar needs a longer `--timeout` - a
  second event of ~130 arms and ~130 min of local wall - and the operator's go-ahead. B14
  (14-variant leave-one-out, 182 arms) stays parked; this pass showed no case that the skill
  makes worse on answered arms except 06-no-trigger-gleam (a skill arm emitted a fence where the
  case asks for none) and 12's one forbid-hit arm.

## B14. The leave-one-out ablation of the skill's own sections (generated, never run)

`instrument/ablate.sh` renders 14 variant skill trees offline - one named section removed each -
and verifies each variant still loads. It never calls `pi`, so it has spent nothing.

- **trigger**: anyone proposes deleting a section, or B13 shows a case that got worse.
- **cost**: 14 variants x 13 cases = 182 arms: about 1666-1849 s of sweep plus 302-362 s of grading,
  scaled from the 2026-11-18 pass `@measured 2026-11-21 by 13-ablation-harness.txt`. The offline half
  is already paid: `--emit` costs 2.4 s and 1.4 MB under `/tmp`.
- **blocker**: the operator's go-ahead; it is 14 times the cost of one arm pass, or a chosen subset.
- **closes when**: a per-section delta table under `evals/runs/`, and `ADR-004` amended with what
  the deltas say about the idiom sheet and the example cells.

## B15. RESOLVED 2026-11-21: the loaded-token probe ran (3 local arms, 86 s wall, 0 provider spend)

`evals/runs/skill-loading-2026-11-21/02-token-probe.txt` - three `pi -p --mode json` arms against
this host's local strata server (`qwen3.8-flash-next-iq3_s`, `127.0.0.1:8080`), each with
`--no-tools --no-context-files --no-skills` so only the pasted text varies, reading prompt tokens as
`usage.input + usage.cacheRead`. `SKILL.md` = 1,433 tokens (4,677 B, 3.26 B/token); the whole ten-file
package = 11,027 tokens (33,600 B, 3.05 B/token); the session floor with none of it = 2,243 tokens.
So the 40,000-byte ceiling is about 13,000 tokens of that model's 204,800-token window, 6.4%.
Token figures for any other provider's tokenizer stay UNVERIFIED; the byte table stays the gate.

- **re-priced**: was 1 request, 30 s. A token figure needs a baseline arm to diff against, so the
  minimum is a pair; three ran, 37 + 14 + 25 = 76 s of arm wall, 86 s of record wall, all local,
  0 provider spend.
- **closes when**: done - `invariant.package-fits-budget` and `ADR-004` both name the figures.
