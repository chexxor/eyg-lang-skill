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

`package.json` is `eyg-lang-skill` at version `0.1.2` (renamed from `pi-eyg-expressions` on
2026-11-27, `CHANGELOG.md`). The directory rename happened on 2026-11-28: the tree is
`~/Git/eyg-lang-skill`. A remote now exists - `chexxor` -> `git@github.com:chexxor/eyg-lang-skill.git`
- and `main` is pushed to it (`@measured 2026-11-28`). What has not happened is the package publish:
no registry address, no hub upload. Publishing needs a signatory and an administrator grant
(`guides/managing_signatories.md` in the language repo), which the operator holds.

- **the rename's repair steps are done** (`@measured 2026-11-28`): `git -C ~/Git/eyg-lang worktree
  repair ~/Git/eyg-lang-skill/fixtures/d6752f1` printed `repair: gitdir incorrect:
  .../worktrees/d6752f1/gitdir` and exited 0, so `worktree list` resolves the fixture under the new
  path; `~/.pi/agent/context-budget.json`'s `enforceCwds` names `/home/chexxor/Git/eyg-lang-skill`
  where the dead old path sat, with the previous file kept as
  `~/.pi/agent/context-budget.json.bak-pi-eyg-expressions-rename-20261128`.
- **one dead key stays in the home settings**: `~/.pi/agent/settings.json` still carries
  `{"source":"../../pi-eyg-expressions/pi-simple-world-model","scope":"project"}` in
  `extensionChangelogVersions`. It names a source that no longer exists, so it does nothing; cleaning
  it is the operator's choice, not a gate.

- **trigger**: the remote is open; what is outstanding is the grant and the registry publish.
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

## B9. The rules cases 11 and 13 target are stated twice - measured 2026-11-23: one of them is violated, by 8 arms of 194

- **measured 2026-11-23, offline, no new arm** (`instrument/profile.mjs` over the two committed
  13-case passes; table and per-arm reading in `evals/failure-profile-2026-11-23.md`, raw output in
  `evals/runs/failure-profile-2026-11-23/`): of 194 answered arms, **11 are flagged with a forbidden
  shape and 8 genuinely violate an explicit rule** - deepinfra 7 of 130, strata 1 of 64. The rules
  are not widely ignored: 7 arms join a second match arm with a pipe (deepinfra base 1, skill 5;
  strata base 1) and 1 invents `refuse(` in a policy. `13-conditional-is-match` violates its own
  rules (`if`, `else`, `true`, infix `>`) in **0 arms** - all 9 of its deepinfra failures and 5 of its
  strata failures are code that does not exit 0 under `eyg check -c`, not a forbidden shape, so "9 of
  10 base samples ignore them" was wrong for that case. The largest class in both passes is
  does-not-execute: 49 of 68 failing answered arms.
- **what that does to this row**: the case for moving a rule into the `SKILL.md` top lines now rests
  on one rule (the pipe-joined arm, and only on deepinfra, where 5 of its 6 violations sit in the
  *skill* arm), not on two cases. A move aimed at case 13 would be aimed at a class the skill text
  does not control.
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
  (the line budget is 80 and `SKILL.md` is at 80, at the cap, so a move needs a matching cut).
- **cost**: measuring it is another event - one N=5 pass over 13 cases, 130 arms, ~1161 s sweep plus
  282 s grade; folding costs 0.03 s.

## B10. RESOLVED 2026-11-24: the note pair (the language repository still owns a copy of this workspace's note)

`~/Git/eyg-lang/notes/eyg-expressions-skill.md` and `notes/eyg-expressions-skill.md` here record the
same subject: one skill instead of two, the 80-line budget and `references/`, the CLI-resolution
fallback of `scripts/check-snippet.sh`. A fact in two places drifts, and nothing re-checks the pair
(`bin/agent/audit.sh` lists stale notes only in the language repository).

- **trigger fired 2026-11-24**: both halves read. The language copy is 87 lines, this one 80, and
  `diff -u` shows the shared sentences - the `eyg-write` retirement, the 80-line budget and
  `references/`, the `check-snippet.sh` CLI fallback - written twice in two wordings. The language
  copy also holds a section that is false of this tree today (`## The package lives outside the
  language repository (2026-11-18)`, which describes the old lab layout).
- **what is true of the pair today** (`@measured 2026-11-24`): the language copy is NOT in that
  repository's working tree - `git -C ../eyg-lang ls-files notes/` does not name it and the checked-out
  branch is `modula` (HEAD `566205c98443`, `git status --porcelain` 0 lines); the file lives on the
  local branch `chexxor` (`git -C ../eyg-lang branch -a --contains 8aff1d7` answers `chexxor` alone).
  So a merge there would first have to name a branch, and it is not this workspace's to choose.
- **the lane's answer**: `notes/patches/B10-eyg-lang-note-merge.patch` (84 lines, `diff -u` of the
  branch copy into a note that keeps only the language-side facts - the `guides/syntax.md` `{..record}`
  correction, its re-verification, the standing `todo` that `check` rejects and `parse` accepts - and
  replaces the product-side sections with one paragraph pointing here). `patch -p0 --dry-run` against a
  copy of the branch note in `/tmp/b10-check` exits 0, so the patch is well formed and applicable; the
  language repository itself was read only and was not touched by this session. Why: ADR-005-note-pair-merge-patch.
- **rejected**: editing `../eyg-lang` from here (a cross-workspace write makes the two trees drift, and
  the branch to land on is an operator's choice); deleting the language copy outright (it owns two real
  language facts that have no other record); pasting the merged note into this tree (that would put the
  language's facts in the product's record, which is the same pair read from the other side).
- **still open**: no command re-checks the pair, so the next drift in the language-side half is found
  by reading. Applying the patch is an operator decision in that repository.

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
  second event of ~130 arms and ~130 min of local wall - and the operator's go-ahead. **Updated
  2026-11-23 by B24**: the harness fix landed (`--serial` default, `--timeout 1800`, retries that
  cover `Request was aborted` and rc 124), and the launch gate now answers the wall question -
  one arm on the LAN local server took **1108 s** and answered, so the old 600 s cap was the
  whole confound. A serial 13-case pass on a local server is therefore ~40 h of wall, not ~130
  min; see B24 for what the event costs now. **Updated 2026-11-24**: the provider half of that
  blocker is closed - `curl -sS -m 8 http://127.0.0.1:8080/health` and
  `curl -sS -m 8 http://192.168.1.124:8080/health` both exit 0 with `"loaded": true` (loopback
  `qwen3.8-flash-next-iq3_xxs` at max_context 131072, LAN `qwen3.8-flash-next-coder-iq1_m`) - but
  the LOOPBACK per-arm wall with nothing in flight is still UNMEASURED and the LAN walls price the
  serial re-run at 40.0-264.3 h of wall, not ~130 min. What still stops the event is the operator's
  go-ahead alone. B14
  (14-variant leave-one-out, 182 arms) stays parked; this pass showed no case that the skill
  makes worse on answered arms except 06-no-trigger-gleam (a skill arm emitted a fence where the
  case asks for none) and 12's one forbid-hit arm.

## B14. The paired leave-one-out of the skill's own units (designed and priced, never run)

`instrument/ablate.sh` renders 35 variant skill trees offline - one named unit removed each - and
verifies each variant still loads. `--pair` prints, per unit, the two command lines that answer the
question about that unit; `--pair-score <control dir> <variant dir>` reads two graded run dirs and
prints RED on the first behaviour that passes with the unit and fails without it. None of it calls
`pi` (`@measured 2026-11-29`: `--self-test` renders 35 variants, 0 problems, 4.7 s, 0 requests, and
it plants a paired regression in a synthetic run pair, catches it, then reads a clean pair green).

- **the decision variable is pass/fail, not tokens.** A byte removed from a page an arm never opens
  saves that arm nothing: 4 of 13 arms opened no package file at all and 0 of 13 opened
  `references/traps.md` (`evals/runs/hotpath-trace-2026-11-28/01-load-table.txt`), and the whole
  package is 6,094 chars of a 41,011-char prompt (`03-token-share.txt`). So the paired design scores
  EXEC and MARK from `instrument/score.mjs`, not prompt length. A unit is proven lossless only when
  ZERO paired behaviours move from pass (control) to fail (variant).
- **trigger**: anyone proposes deleting a unit, or a refused cut in `evals/hotpath-ledger.md` needs
  the class `ABLATION` rather than a judgement.
- **the pilot: the 8 units an arm actually pays for.** Of the 12 offline-safe units (no fence, no
  gate), 4 price at 0 chars per arm because no arm ever opened their page - `examples-dir`,
  `traps-dir`, `traps-donot`, `traps-parse` - so a pair over them can only measure nothing. The 8
  with a non-zero price, bytes and expected chars per arm (`@measured 2026-11-29`, the same table in
  `evals/runs/hotpath-trace-2026-11-28/04-cut-prices.txt`):
  `skill-workflow` 871 B / 685 chars, `skill-read-when` 627 B / 492, `skill-false-friends` 420 B / 330,
  `skill-do-not` 289 B / 227, `skill-read-first` 287 B / 226, `effects-lifecycle` 1,062 B / 172,
  `effects-list` 387 B / 63, `effects-adding` 211 B / 34.
- **the arms**: one shared control run (13 cases x 2 arms = 26) plus 8 variants x 13 cases x 2 arms
  = 208. **234 serial arms, 234 requests.**
- **the walls, measured, not guessed**: the 3-arm launch gate on 2026-11-29 with nothing else in
  flight reported 49 s, 34 s, 30 s - median 34 s, slowest 49 s, 3 arms, 3 answered, 0 retries, 3
  requests, 0 billed, fixture 0 dirty (`evals/runs/launch-gate-2026-11-29-3arm/00-gate.txt`). The
  single-arm probe earlier the same day took 842 s
  (`evals/runs/launch-gate-2026-11-29/01-happy-print-list.skill.stat`); the two figures are not yet
  reconciled, so warm the server with one throwaway arm before timing the pass.
- **the price**: 234 x 34 s = 7,956 s (2.2 h) at the median wall, 11,466 s (3.2 h) at the slowest.
  Grading 234 answer files at the pass's measured 1.7-2.0 s per arm is 400-470 s. Total about 2.3-3.4
  h of wall, 234 requests, 0 billed on the loopback `strata` provider (declared cost all zero).
  The full 35-variant plan is 26 + 35 x 26 = 936 arms, 8.8-12.8 h at the same walls: nobody is
  proposing it.
- **the exact command line** (offline half first, then the arms one at a time):
  ```sh
  bash instrument/ablate.sh --pair          # the plan, offline, 0 requests
  bash instrument/sweep.sh --provider strata --model qwen3.8-flash-next-q2_0 --arm skill --serial --trace \
    --cwd fixtures/d6752f1 --skill skills/eyg-expressions --cases '[0-9]*.json' --repeat 2 \
    --out evals/runs/paired-2026-11-29-control
  for v in skill-workflow skill-read-when skill-false-friends skill-do-not skill-read-first \
           effects-lifecycle effects-list effects-adding; do
    bash instrument/sweep.sh --provider strata --model qwen3.8-flash-next-q2_0 --arm skill --serial --trace \
      --cwd fixtures/d6752f1 --skill /tmp/eyg-ablation/$v/eyg-expressions --cases '[0-9]*.json' --repeat 2 \
      --out evals/runs/paired-2026-11-29-$v
    bash instrument/grade.sh evals/runs/paired-2026-11-29-control evals/runs/paired-2026-11-29-$v \
      --repo-cwd fixtures/d6752f1 --contexts evals/contexts
    bash instrument/ablate.sh --pair-score evals/runs/paired-2026-11-29-control evals/runs/paired-2026-11-29-$v
  done
  git -C fixtures/d6752f1 checkout HEAD -- .; git -C fixtures/d6752f1 status --porcelain | wc -l   # 0
  ```
- **blocker**: the operator's go-ahead - 234 serial arms is an event, not a loop, and the launch gate
  exists precisely so an event is never launched on an unmeasured wall.
- **closes when**: every pilot unit has a GREEN or RED verdict recorded under `evals/runs/`, the
  ledger refusals gain their `ABLATION` class, and `ADR-004` is amended with what the pairs say about
  the idiom sheet and the example cells.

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

## B16. The examples-as-loadable-code lane is already taken

- **measured 2026-11-22**: every fence in the product is a kernel, 9-213 bytes (the biggest three:
  `SKILL.md` `eyg-run` 213 B, `references/syntax.md:85` 165 B, `references/effects.md:64` 158 B);
  the complete programs are already whole files - `examples/minimal.eyg`, `examples/typical.eyg`,
  `examples/tricky.eyg`, `traps/not-a-script.eyg`, `traps/bad-exit-code.eyg`, each declaring its
  check in a `// gate:` comment and run by `verify-snippets.sh`.
- **why not convert a kernel**: a whole file runs in its own scratch directory and cannot import
  `eyg_packages/...` (the script header says so), so an import fence must stay a fence; and moving
  a 9-90 B kernel into a file deletes the shape from the page the agent is already reading. Each
  new loaded file costs about 60 B of header against a 9-90 B program.
- **trigger**: only if a page grows a complete worked program that a reader must copy verbatim.
- **cost**: none - the decision is the measurement above; `verify-snippets.sh` reports 81 blocks,
  76 fences plus 5 whole files, 0 failed.

## B17. RESOLVED 2026-11-23: the dead-link lane (two cites on `references/effects.md` were reported dead)

- **the report**: `guides/cli_effects_reference.md` and `guides/advanced_effects.md`, cited on the
  package's `references/effects.md`, read to the operator as dead links.
- **what is and is not true** (`@measured 2026-11-23` at fixture `d6752f1`): both pages exist in the
  subject - 4,037 B / 145 lines and 12,536 B / 430 lines - so the report is not "the pages are gone".
  What is dead is the PACKAGE: neither path exists inside `skills/eyg-expressions/`, and this root has
  `docs/guides/`, not `guides/`, so a reader who resolves the cite from the package or from here opens
  nothing. A bare `guides/`, `docs/world/`, `eyg_packages/` or `spec/` cite is a page of the language
  repository, and no line in the package said so.
- **a second fault found while checking**: `guides/cli_effects_reference.md` names no CLI command
  (`grep -E 'eyg (run|script|eval|check)'` over its 430 lines answers nothing), so the lifecycle row
  that cited it for the hand-over stage was unfalsifiable. The subject page that owns that fact is
  `docs/world/entities/cli.run-effect-path.md`; its own `verify:` greps `execute.gleam:84-92` for
  `computer.extrinsic(effect, meta.origin)` with no `policy` in that file, and it answered rc 0 in
  the fixture this session.
- **path taken**: name the home, and gate the cite. `references/effects.md` states above the lifecycle
  table that those pages are in the language repository this package is checked against and not in
  this package, and the handed-over row now cites `docs/world/entities/cli.run-effect-path.md`. The
  same row's wording was tightened from "`eyg eval` performs nothing" to "`eyg eval` stays pure and
  answers `error: unhandled effect`", because the subject page groups eval with run/script while
  `eval.gleam:21` calls `execute.pure_loop` (see trap-23). Loaded cost of the lane: +185 B on
  `references/effects.md` (3,266 -> 3,451 bytes: the home line +153 B, the row wording +32 B) and
  +52 B on `SKILL.md` (4,699 -> 4,751 bytes, still exactly 80 lines); `check-budget.sh` TOTAL
  34,821 of 40,000 bytes.
- **the gate**: `scripts/check-links.sh` prints one row per path citation in `SKILL.md` and every
  `references/*.md` with its home - `package`, `subject` (`--subject DIR`, default
  `../../fixtures/d6752f1`) or neither - and answers `47 citations checked, 0 dead` at 0.03-0.05 s
  wall, offline, 0 model requests; it exits 1 when any cite resolves in neither home, and resolves
  `path#anchor` against the target page's headings in GitHub anchor form. `--self-test` copies the
  package to a temp dir, builds a subject stub holding every page the copy cites so a clean copy must
  be green, then plants a citation to `references/no-such-page.md` and rewrites `guides/syntax.md#package-reference`
  to a heading nobody writes; it passed with 48 citations, 2 dead, both plants red.
- **paths rejected**: shipping copies of the two guide pages into the package (~16.5 kB of loaded bytes,
  and it duplicates a page of the subject that moves without this package moving); moving the guide's
  facts into `references/effects.md` (more loaded prose, and that page already carries the CLI effect
  list); rewriting the cites as absolute paths (breaks the moment the language repository moves); leaving
  the row attributed to `cli_effects_reference.md` (nothing in that page contradicts it, so the row would
  stay unfalsifiable).
- **trigger for the rest of the lane**: the gate is a loop, so it runs after every product edit. A
  session opened in the language repository passes its own `--subject DIR`; the default names this
  workspace's fixture, and a fixture left stale or dirty is the reason a subject cite goes red.

## B18. RESOLVED 2026-11-23: the grammar lane (prose about a parser nobody in the package can see)

- **the option as recorded**: `notes/skill-compression-research.md` line 29 keeps the F7
  candidate - an EBNF grammar block moved into the product, measured there to move validity
  80.5% -> 99.4%. The same claim sits in `references/syntax.md` as prose: "a block is
  successive `let` lines", "a function is `(params) -> { body }`", "there is no `Float`".
  Those sentences describe a parser that is not in this package - it is Gleam, in the
  language repository - so the package asserts a grammar nobody in it can read.
- **what the tree actually holds** (`@measured 2026-11-23`): `references/syntax.md` has no
  table and no Grammar or CFG section (its sections are Blocks and let, Functions and currying,
  Numbers, Records, Lists, Tags and match, Imports and references), and the subject's
  `guides/syntax.md` (484 lines) has no CFG either, so "the CFG and the Grammar rows" is the
  F7 candidate, not a block that can be moved out of the page. The subject carries the parser
  that answered those sentences as source: `packages/gleam_parser/src/eyg/parser/` =
  `lexer.gleam`, `parser.gleam`, `token.gleam`, `location.gleam`, `debug.gleam`;
  `debug.gleam` owns the CLI's error text (`grep -rln 'leftover tokens' --include=*.gleam`
  answers only that file and its build copies), which is what makes it the parser the CLI ran.
- **path taken**: the CHECK moves out of the prose, the PROSE stays. `scripts/check-grammar.sh`
  parses 22 productions with `eyg parse -c SRC` at cwd = the subject - parse builds the tree
  and performs no effect, so it cannot write to the read-only subject and never type-checks or
  executes - expecting rc 0 for the shape the page teaches and rc 1 plus the page's own error
  text for the shape it prints as `eyg-fail`, then greps the construct's token in the subject's
  parser sources and prints the `file:line` it matched, so each row names the parser file it was
  checked against. Answer today: 22 productions, 43 parses, 0 drifted, 1.2-4.0 s wall offline,
  0 model requests, `subject edits caused by this script: 0`. `--self-test` plants one accept
  shape the parser rejects and one reject shape the parser accepts and passes only with both
  red (it did, 0.31 s).
- **loaded cost**: one pointer line in `references/syntax.md` (5,427 -> 5,675 B, 233 -> 237
  lines of a 9,000 B ceiling: +248 B, +4 lines) and nothing in `SKILL.md` (4,751 B, exactly
  80 of 80 lines) - naming the gate in the loaded page costs tokens on every trigger, and
  `references/syntax.md` is the page an agent already opens for grammar, so the pointer goes
  there. `check-budget.sh` TOTAL moved 34,821 -> 35,069 of 40,000 by that page alone; the
  script itself is not a loaded page and the budget table covers only `SKILL.md`,
  `references/*.md` and `examples|traps/*.eyg`. `check-links.sh` 47 -> 48 citations, 0 dead.
- **paths rejected**: shipping the F7 EBNF fence into the product (the content is the
  language's, it moves without this package moving, and it is loaded bytes on every trigger -
  F7 stays DECLINED, no new fence kind, the snippet gate stays at 81 blocks); restating the
  productions as more prose in `references/syntax.md` (loaded bytes that stay unchecked);
  checking with `eyg check` or `eyg run` (type-checks or executes against the read-only
  subject); a self-written EBNF compared to itself (it would check the script's grammar, not
  the language's); copying the parser's CFG out of the subject into the package (a page of
  the subject that drifts on arrival).
- **what the gate cannot check, found while writing it**: two sentences of `references/syntax.md`
  are not parse claims at all, so the gate leaves them out rather than faking a row. "Tag names
  start uppercase" is a naming convention - `ok(3)` parses (rc 0, 52 B tree) - and "`..record`
  cannot add a field" is a type error, so `{boss: True({}), ..person}` parses (rc 0) and only
  `eyg check` rejects it. Both stay prose; a future type-check gate is the one that would own
  them. The `todo` row is accept-only for the same reason (the page claims it parses; `eyg check`
  answers `code incomplete`, which a parse gate cannot show).
- **trigger**: the gate is offline and costs 1.2-4.0 s, so it runs after any edit to
  `references/syntax.md`; it drifts the other way too - a language change that renames a
  keyword makes the grepped token unmatched and the row prints "no parser source mentions this
  token". A session opened in the language repository passes its own `--subject DIR`.

## B19. RESOLVED 2026-11-23: the duplicate-vocabulary lane (the auditor's shared code spans)

- **the option as recorded**: `scripts/audit-package.py` - the measurement `check-budget.sh`
  prints - lists "duplicate-fact candidates (HEURISTIC: identical code spans / headings in
  >1 file)" and answered `code spans appearing in more than one file: 18`. ADR-003 says one
  page owns one fact, so a span defined in two pages is two places that can drift.
- **what the tree actually holds** (`@measured 2026-11-23`): the contract's "39 vocabulary
  names and the 6 operators" is not a figure written anywhere in this tree (`grep -rn '\b39\b'`
  answers eval numbers only). The measured reading, now printed by the auditor itself in a new
  section "vocabulary the package must keep": 29 builtin names defined as a table row in
  `references/builtins.md` plus 10 distinct `` `eyg ...` `` command spans = 39; the 6 operators
  are the 6 distinct `eyg <subcommand>` names the package teaches (check, eval, parse, run,
  script, share); 32 distinct `` `!name` `` spans exist, 29 real plus 3 metasyntactic
  (`!name`, `!builtin`, `!float_parse`). `scripts/check-builtins.sh` keeps the 29 pinned against
  the subject in both directions, so "keeps at least one full entry" is a command, not a promise.
- **the distinction the audit could not make, now added**: the auditor prints, under each shared
  span, whether some page *opens a table row* with it. A span that opens a row is a definition;
  a span that only sits inside a sentence is a use. Only a definition can be cut without costing
  the reader a hop, and the 18 were mostly uses.
- **path taken - 6 dedups, each by span and file** (`@measured 2026-11-23`):
  `eyg run -c` (SKILL.md, references/effects.md - cut from effects.md: the same "which command
  hands the effect to the runner" fact sat twice *inside* effects.md, as a sentence and as the
  lifecycle table's handed-over row; the row owns it and cites the page that owns it);
  `eyg eval -c` (same pair, same cut - the "keep evaluation pure" rule moved into the row);
  `eyg parse` (references/syntax.md, references/traps.md - cut from syntax.md: the traps row for
  a standing `todo` carries what each command answers, with its exit status, and syntax.md keeps
  only the parse claim its own `eyg-parse` fence proves);
  `!int_divide(150, 100)` (syntax.md, traps.md - cut from syntax.md: 150/100 is the traps page's
  example, its Prove-it fence runs `let half_cents = 150`; syntax.md keeps `!int_divide(8, 3)`,
  re-verified `Ok(2)` with `eyg eval -c`);
  `!list_pop` and `!int_compare` (references/builtins.md, references/traps.md - cut from the
  traps Do-not bullet: builtins.md's rows own both names, and the traps table row above the
  bullet already shows `match !int_compare(n, 2)` as the fix).
  `eyg check` also went from three files to two (SKILL.md, references/traps.md) without leaving
  the shared list, which the auditor reports as a file count per subcommand.
- **the 12 spans NOT cut, and why**: `!int_add(1, 2)`, `!list_map(xs, f)`, `!str_len(s)` sit in
  SKILL.md's four-traps table and in the traps row beside it - the loaded headline and the
  measured exit status are different facts, and cutting either page's copy is a regression;
  `!name` is a metasyntactic placeholder, not a vocabulary name; `!int_divide` carries the
  rounding rule in syntax.md that builtins.md's row does not state; `!int_parse`, `!list_fold`,
  `!fix` appear in fix cells and Do-not rules whose job is to name the call in front of the
  agent; `eyg check`, `eyg check -c`, `eyg run`, `eyg script` are each a different rule in the
  page that holds them. Rewriting a command span into prose ("the checker") would drop the count
  and cost the exact token to type - the count is a proxy, not the goal.
- **loaded cost** (`@measured 2026-11-23`, `wc -c` and `check-budget.sh`): `check-budget.sh`
  TOTAL 35,069 -> 34,923 of 40,000 (-146 B); `references/effects.md` 3,451 -> 3,326 B and
  91 -> 88 lines; `references/syntax.md` 5,675 -> 5,638 B, 237 lines; `references/traps.md`
  11,036 -> 11,052 B (+16 B, 364 lines - the rewritten bullet is one clause longer than the two
  names it dropped); `SKILL.md` and `references/builtins.md` untouched at 4,751 B / 80 lines and
  4,952 B. Shared spans 18 -> 12.
- **gates after the lane**: `check-budget.sh` PASS with 12 shared spans; `check-budget.sh
  --self-test` green and now prints the span list and the vocabulary section (the contract named
  `--self-test`, which had never printed them - `report_extras` only ran on the check path);
  `check-skill.sh` green 0 of 1; `check-links.sh` 48 -> 50 citations, 0 dead; `check-builtins.sh`
  29 names both ways; `verify-snippets.sh --subject ../../fixtures/d6752f1` 81 blocks, 0 failed
  (unchanged - no fence was touched, and the block count is the guard that the lane cut no
  example); `check-grammar.sh` 22 productions, 43 parses, 0 drifted; `sh docs/check.sh` green
  30 checks; `pi --world-model-check` rc 0, 47 claims 0 failing; fixture 0 dirty.
- **trigger**: any future size cut starts from the auditor's two lists - the shared spans with
  their definition marks, and the vocabulary section that shows every name still has an entry.
  The count only moves by removing a span from all but one file, so it cannot be gamed by
  rewording a command.

## B20. RESOLVED 2026-11-23: the traps-pairing lane (is the Wrong/Right table a copy of the fences?)

- **the option as recorded**: `references/traps.md` states every trap twice - once as a table
  row (`Trap | Wrong | Right | Exit`) and once as a `###` heading with a pair of executed
  fences under `Prove it`. The audit note of 2026-11-22 called the Wrong+Right cells "the
  largest duplicate, 23 rows with 21 repeated as 42 fences" and proposed cutting the pairing.
- **what the tree actually holds** (`@measured 2026-11-23`, `python3` over the page): the page
  is 11,052 B before this lane - table 3,367 B (Wrong cells 709 B, Right cells 1,059 B, Exit
  cells 924 B), `Do not` 1,282 B, `If the program will not parse` 294 B, `Prove it` 5,406 B
  (42 fences = 2,539 B, 22 headings, 1,756 B of prose). Containment was measured span by span:
  of the 23 rows, every Wrong span appears verbatim in the `Prove it` section in **13** rows and
  not in **10**; every Right span appears there in **14** and not in **9**. Only 117 B of the
  Exit column's error text is repeated in the `Prove it` prose, and that prose is explanation
  (why the message reads that way, how to pick the fix), not restatement.
- **decision - the column cut is DECLINED**: deleting the Wrong column loses the trigger shape
  for 10 of 23 traps and deleting the Right column loses the fix for 9 of 23; the fences are
  complete programs (`let x = 1` + `x + 1`) while the cells are the fragment an agent greps its
  own broken code for, so the pairing is a second *form*, not a copy. Making the cells redundant
  first would mean writing the missing shapes into new fences, which adds loaded bytes to save
  loaded bytes. The Exit column stays for the same reason plus one: it is the only place the
  error text appears as text, and the fix for an unchecked column is a gate, not a deletion -
  `verify-snippets.sh` already runs the fail fence, so comparing its stderr against the Exit
  cell is the check to add, and that is the `offline-scripts-enforce-rules` lane in this goal's
  task tree.
- **path taken - the duplication that measurement did find, inside one page**: the fact "every
  row is executed as a pair of fences" was stated four times (the Contents line, the intro
  paragraph naming `scripts/verify-snippets.sh`, the `Do not` intro, and the `Prove it` opener).
  The intro paragraph (it names the gate and the three fence kinds) and the `Prove it` opener
  (it tells the reader what they are about to read) stay; the Contents parenthetical and the
  `Do not` intro's enumeration of nine traps by name - a third mention of rows the table two
  lines above already names - were cut.
- **byte saving, from `git ls-tree -r --long HEAD` before and `wc -c` after** (`@measured
  2026-11-23`): `skills/eyg-expressions/references/traps.md` 11,036 -> 10,675 B (-361 B,
  364 -> 360 lines of a 13,000 B ceiling); `skills/eyg-expressions/traps/not-a-script.eyg`
  655 -> 655 B; `skills/eyg-expressions/traps/bad-exit-code.eyg` 641 -> 641 B - the sidecars
  are untouched, and they are loaded only when something opens them. Package TOTAL
  34,923 -> 34,546 of 40,000.
- **gates after**: `verify-snippets.sh --subject ../../fixtures/d6752f1` 81 blocks, 0 failed -
  equal to the pre-change count, so no fence left the page; 23 table rows and the four columns
  `Trap | Wrong | Right | Exit` intact; 22 `###` headings intact; `check-budget.sh` PASS;
  `check-links.sh` 50 citations 0 dead; `check-skill.sh` green 0 of 1; fixture 0 dirty.
- **the "20 traps" in the contract**: measured 23 rows, 22 headings, 2 sidecar programs
  (`@measured 2026-11-23`). No page in this tree states 20; the counts above are the ones to
  re-check after any edit.

## B21. RESOLVED 2026-11-23: the SKILL.md idiom sheet (are its rows repeated elsewhere?)

- **the option as recorded**: the 2026-11-22 audit note calls the SKILL.md idiom sheet "3 shared
  rows on a 4,677 B page pinned at 80 lines" and asks that shared rows be shared, not repeated.
- **what the tree actually holds** (`@measured 2026-11-23`, `python3` over the pages): SKILL.md is
  47 prose lines, 4,366 B of prose. No line of it is contained in any single line of any
  `references/` page (content-word containment test), and no two of its lines share six or more
  content words except front-matter noise. The shared *spans* are seven - `!int_add(1, 2)`,
  `!list_map(xs, f)`, `!str_len(s)` with `references/traps.md`, plus `!name` with builtins.md and
  `eyg check`, `eyg check -c`, `eyg script` - and each page's copy carries a different fact: the
  trigger and the replacement in SKILL.md, the exit status in traps.md, the signature in builtins.md.
- **path taken - the four places where one rule really did sit twice**:
  `SKILL.md` False friends dropped ", and a program ends with a bare expression" - the same page
  states that rule at line 9 ("a block's value is its last expression") and in Workflow step 1 ("a
  bare final expression, never a trailing `let`"): three homes in one loaded page (-43 B).
  `references/builtins.md` dropped three glosses that restate the no-infix rule the loaded page and
  the traps row own: `!int_add` "which is a parse error here", `!int_compare` "and no `<` operator
  to begin with", `!int_divide` "No truncating `/`" (-78 B). Each row keeps its own fact.
- **declined, with the reason**: cutting the three shared rows out of SKILL.md's four-traps table
  (B19's reason stands - the loaded page is where the trigger must be visible, and traps.md's copy
  is the exit status, not the trigger); cutting the six error-message shapes in Workflow step 3
  (174 B), which is the routing aid that tells an agent to open `references/traps.md` at all; and
  moving a rule INTO SKILL.md's top lines (B9's trigger), which needs a matching cut and a 130-arm
  event to show it moved a case - an event, not this lane.
- **bytes**: SKILL.md 4,751 -> 4,708 B at exactly 80 of 80 lines (ceiling 6,000 B / 80 lines);
  `references/builtins.md` 4,952 -> 4,874 B; package TOTAL 34,546 -> 34,425 of 40,000.
- **the fresh token probe** (`evals/runs/token-probe-2026-11-23/00-probe.txt`, 4 arms run one at a
  time, 26 s of arm wall, 0 provider spend): the 2026-11-21 `@file` recipe is dead on pi 1.6.0 - a
  4,708-byte file and a 10,675-byte file both cost 1,789 tokens over the floor, and the body does
  not appear in the recorded prompt, so `@ref` with `--no-context-files` is a reference, not an
  inlined body. Pasting the content instead: floor 492, `SKILL.md` 3,198 tokens (4,708 B, 1.47
  B/token), `references/traps.md` 5,440 (10,675 B, 1.96), the ten-file package 12,635 (34,425 B,
  2.72) - 6.2% of the 204,800-token window. The 2026-11-21 figures (floor 2,243, SKILL.md 1,433,
  package 11,027) are kept as what that pass measured; a token figure names its pi version, its
  model and its method, and the byte table stays the gate.
- **gates after**: `check-builtins.sh` 29 names both ways; `check-links.sh` 50 citations 0 dead;
  `verify-snippets.sh` 81 blocks 0 failed; `check-budget.sh` PASS; `references/traps.md`'s four
  columns untouched (B20); fixture 0 dirty.

## B22. RESOLVED 2026-11-23: the Exit-column lane (a quoted error message nobody had re-run)

- **the option as recorded**: B20 left this open - the trap table's fourth column, 889 B across 23
  rows (`@measured 2026-11-23`, `python3` over the page), names an exit status and quotes the
  message the CLI prints. `verify-snippets.sh` proved that the wrong shape fails and the fix passes;
  nothing proved the quoted message is the message the CLI emits. An agent routes on that column.
- **what the tree actually held** (`@measured 2026-11-23`, `python3 scripts/check-exits.py` on the
  page as it stood before the fix): 21 of 26 claims held, 5 failed across 4 rows.

  | row | the page claimed | the CLI prints |
  | --- | --- | --- |
  | adding a record field | `missing record field: new` | `missing row 'new'` |
  | a type annotation | `expected '=' at position 9` | `expected \`=\` after let binding name at position 9` |
  | an `if` or a boolean literal | `missing variable 'true'`; `unexpected 'true' ... leftover tokens` | `unexpected \`flag\` at position 3 - ... leftover tokens`; `missing variable 'true'` |
  | reading the reason out of an else arm | `type mismatch given: String expected: [..n]` | `type mismatch given: String expected: [..27]` - the number is a fresh type variable, so that quote can never match |

  The B2 record above and `evals/measured.md` keep their 2026-11-19 texts: they are what that date
  measured, and a record is not rewritten. The live page now carries the measured texts.
- **path taken - `scripts/check-exits.py`**: each row is linked, inside the script, to the program
  that shows it - the `eyg-fail` fence under a named heading, a source string, or a `traps/` file run
  with `eyg script`. The script runs it and requires the claimed exit status and every quoted
  fragment (a quote splits on `...`, and the page's `'` matches the CLI's backticks) to appear in the
  output, in order. A row with no link, a link whose shape stops failing, a wrong exit, or a quote the
  CLI stopped printing is a violation. The link table lives in the script, so the page gains 0 bytes.
  It reads stdout and stderr together because `eyg check -c` answers on stdout and `eyg script`
  failures land on stderr (`@measured 2026-11-23`).
- **the rule moved out of a loaded file**: `references/traps.md`'s five-line paragraph restating how
  the gate treats rows (406 B) became a three-line pointer naming both scripts (281 B), -125 B; the
  `eyg-fail` / `eyg` / `eyg-parse` declaration mechanics it carried are already in
  `verify-snippets.sh`'s own header, where an editor of the gate reads them. `SKILL.md`'s "Keep this
  package true" line now names all six gates instead of four (+32 B, still 80 of 80 lines) - the
  installed package's only pointer to its own gates was missing the two newest ones.
- **declined, with the reason**: driving the check off the Wrong column's spans verbatim - 8 of the
  23 spans are fragments (`\| (reason) -> { reason }`, `{new: 1, ..r}`, `Ok(Some(v)) -> { v }`) whose
  standalone error is not the error the row is about, so the script names the program instead; a
  `--self-test` that plants a violation in the real page (it copies the page to a temp dir, so the
  tree is never written); folding the check into `verify-snippets.sh` (that runner asks only "did it
  fail", this one needs the message text, and merging them would slow the fast loop).
- **cost**: 2.4 s wall, 26 `eyg` calls, 0 provider requests; `--self-test` plants 4 violations and
  catches 4 (`@measured 2026-11-23`).
- **gates after**: `check-exits.py` 23 rows, 26 of 26 claims, 0 failed; `verify-snippets.sh` 81 blocks
  0 failed (no fence moved); `check-links.sh` 52 citations 0 dead - the new pointers are live cites;
  `check-grammar.sh` 22 productions 43 parses 0 drifted; `check-budget.sh` TOTAL 34,425 -> 34,326 of
  40,000, `SKILL.md` 4,708 -> 4,740 B at 80 of 80 lines, `references/traps.md` 10,675 -> 10,544 B;
  fixture 0 dirty.

## B24. RESOLVED 2026-11-23: the sweep-queue lane (a provider with a queue and a timeout that starved a pass)

Trigger: the operator's lesson ("the strata provider had a long queue of other requests - when
testing, send only one at a time ... regarding the G6 FAIL result") and the 66 `Request was
aborted` arms of `evals/runs/2026-11-21-strata-iqs-n5/` (B13's confound).

- **implemented, offline**: `instrument/sweep.sh` changed in three ways. (1) `--serial` is the
  default and keeps exactly one `pi -p` in flight; `--chunk C` opts back in (C cases per repeat,
  `--chunk 0` = all at once, the old behaviour). (2) `--timeout S` defaults to **1800 s**, above
  the 598 s slowest answered arm of the starved pass, whose 64 answered arms ran 136-598 s (median
  343 s) and whose 66 killed arms all read 600/601 s - a cap under ~1000 s measures the queue,
  not the model. (3) the retry list gained the host's own abort text `Request was aborted` and the
  rc-124 case (`timeout` sending SIGTERM; @measured 2026-11-24 the text DOES land on this host - all
  66 rc=124 arms of the 2026-11-21 pass carry a 20-byte `Request was aborted` and 0 left an empty
  `.err`, and probe `09`'s `.err` is the same 20 bytes - so `rc=124` is the belt signal for a kill
  that never flushes, not the only handle), with a growing backoff
  `--retry-sleep x attempt` (20 s, 40 s, 60 s). `--retry-429` keeps working as the old name for
  `--retry`. Nothing reads `.stat` fields beyond `retries=k`, so `score.mjs`, `grade.mjs` and
  `aggregate.mjs` are untouched and old records keep their own numbers.
- **the gate**: `instrument/selftest-serial.sh` (new) proves both rules with 0 provider requests in
  26.7 s - a `pi` shim stamps its start and end in ms, the serial default overlaps 0 of 6 call pairs
  over 3 cases x `--arm both`, and the `--chunk 3 --arm both` plant MUST overlap (10 pairs) or the
  check is a lie; an aborted arm and a timeout-killed arm both record `retries=1`. Record:
  `evals/runs/serial-path-selftest-2026-11-23/00-selftest.txt`. `instrument/selftest-retry.sh` still
  passes unchanged (3.2 s).
- **the launch gate**: `instrument/launch-gate.sh` (new) reports, per arm, the wall with nothing
  else in flight, the provider spend read off `~/.pi/agent/models.json` (declared cost plus whether
  the baseUrl is loopback, LAN or remote), and whether every arm answered; it refuses `--arms` above
  5 so a gate cannot become a pass, and exits 1 ("DO NOT LAUNCH THE PASS") when an arm died. Its
  `--self-test` runs the whole report against the same shim: 3.1 s, 0 requests, and it fails if the
  arm count is wrong, if a planted abort is not retried, or if `--arms 6` is accepted. It needs
  `--provider` and `--model` even for the shim, and its records now go to the gitignored
  `.ai-work/launch-gate-shim/runs`, which it deletes - run without that rule it left
  `evals/runs/launch-gate-2026-11-24/` beside the real records (docs/world/traps.md 2026-11-24).
- **what the gate answered, 2026-11-23**: on the LOCAL strata model (`127.0.0.1:8080`) the gate ran
  3 arms and every one exited 1 in 15 s with `Connection error.: connect ECONNREFUSED 127.0.0.1:8080`,
  because the server was not listening (`curl -s -m 5 http://127.0.0.1:8080/health` exits 7, `ss -ltnp`
  shows no listener on 8080) - the gate refused to launch, which is exactly what it is for. Record:
  `evals/runs/launch-gate-2026-11-23-local-dead{.log,/}`. It then ran on the LAN local server
  (`strata-server`, `http://192.168.1.124:8080/v1`, health ok, model loaded `qwen3.8-flash-next-coder-iq1_m`)
  where one arm answered: `07-json-decode-name.base.stat` reads `0 1108s ... retries=0`. 0 requests
  billed (declared cost all zero). Record: `evals/runs/launch-gate-2026-11-23-strata-server{.log,/}`.
- **the wall, twice** (the finding that made the gate print it two ways): a `.stat` wall is the LAST
  attempt only, since `sweep.sh` resets `start` per attempt, so the LAN probe printed walls summing
  4,515 s while its own mtime span (`fixture.txt` 22:08:03 -> `09`'s `.stat` 01:56:18) was 13,696 s.
  Counting every retried attempt at the cap plus the backoff sleeps gives 1,108 + (1,607 + 2*1,800 +
  60) + (4*1,800 + 120) = 13,695 s, which matches the wall actually paid to the second. Serial arms
  add their walls, so a 13-case x 2-arm pass on that server is 26 arms x ~1,600-7,300 s, roughly 11.6
  h at the median attempt - not the ~130 min B13 priced. On the hosted deepinfra model the arms ran 30-120 s each, where parallel launch cost
  1190-1321 s and serial costs ~2.5-4 h. The event's blocker on 2026-11-23 was the operator's go-ahead
  plus a provider that answers; the provider half closed on 2026-11-24 (the bullet below) and the
  go-ahead is all that still stops it.
- **the blocker, re-checked 2026-11-24 (the provider half CLOSED, the go-ahead NOT given)**: the
  sentence above about a dead loopback server is STALE about today and is not rewritten - it records
  what that day measured. Today `curl -sS -m 8 http://127.0.0.1:8080/health` exits 0 and answers
  `{"status": "ok", "max_context": 131072, "model": "qwen3.8-flash-next-iq3_xxs", ..., "loaded": true,
  "service": "strata"}` and `ss -ltnp` names a `python3.12` listener on `127.0.0.1:8080`; the LAN
  server still answers too, `curl -sS -m 8 http://192.168.1.124:8080/health` exiting 0 with `loaded
  qwen3.8-flash-next-coder-iq1_m`. `~/.pi/agent/models.json` read through the gate's own spend line
  (`node`, 0 requests): `strata` at `http://127.0.0.1:8080/v1` declares `qwen3.8-flash-next-iq3_s`
  (204800/32768), `qwen3.8-flash-next-iq3_xxs` (131072/16384) and `inkling-2-mini-sq-20` (131072/16384),
  cost all zero; `strata-server` declares the xxS at 131072/24576, cost all zero; `deepinfra` declares
  only `modelOverrides` (anthropic/claude-sonnet-5, google/gemini-3.5-flash, google/gemini-3.1-flash-lite)
  and is the billed hosted provider. So today's loopback server has the **xxS loaded**, not B13 pass's
  `iq3_s` - asking it for `iq3_s` is a named substitution a launch record must state.
- **what the loopback wall is NOT**: the 1,108 / 1,607 / 1,800 s walls above were paid on the LAN
  server, a different model loaded; the only loopback walls on record are 3 arms of rc 1 in 15 s
  against a dead server (this section) and B13's starved `--chunk 5 --timeout 600` pass (130m27.162s
  for 130 arms, 66 killed at the cap). The LOOPBACK per-arm wall with nothing else in flight is
  UNMEASURED, so a loopback pass is possible and not yet priced. Node arithmetic over the committed
  probe walls, 0 requests, answers the serial wall table today: per-arm last-attempt 1,108 / 1,607 /
  1,800 s, retry-inclusive 1,108 / 5,267 / 7,320 s, so 26 arms = 8.0 / 11.6 / 38.0 / 52.9 h, 130 arms
  = 40.0 / 58.0 / 190.2 / 264.3 h, 182 arms = 56.0 / 81.2 / 266.3 / 370.1 h on that local quantized
  server; on the hosted deepinfra model, whose arms ran 30-120 s each, the same counts are 0.2-0.9 /
  1.1-4.3 / 1.5-6.1 h of serial arm wall and 26 / 130 / 182 BILLING requests.
- **decision**: implemented, and NO pass was launched. The launch gate is what makes the next
  provider event cheap to think about; `event-launch-gate` in the goal is the one-arm probe the
  operator approves, not this session's.
- **rejected**: keeping `--chunk 5` as the default (it starves a queued provider, which is what the
  operator's lesson says); retrying only on text patterns (a kill that never flushes leaves no text,
  so rc 124 is the belt signal); launching 130 arms here to re-measure the local pass (an event
  needing the operator's go-ahead); substituting the billed deepinfra provider for the dead local
  server without being told (the LAN local server was used instead, 0 declared spend, and the
  substitution is named); shipping a copy of the hosted provider's wall numbers into this cost (a
  local quantized server is not comparable, the B7-style confound, and the record says so).

## B23. The case rules count a quoted wrong shape as a use of it (found 2026-11-23 while reading the flagged arms)

- **what was measured** (`@measured 2026-11-23`, `evals/runs/failure-profile-2026-11-23/01-flagged-arms-read.txt`):
  3 of the 11 arms flagged `forbid_hit` do not use the shape in their code.
  `11-two-match-arms.base.5` trips on a comment - `// becomes a tag: !int_compare(n, 5) -> Lt({}) | Eq({}) | Gt({}).` -
  while its arms sit on three separate lines, the shape the rule asks for. `12-no-type-annotations.base.5` and
  `12-no-type-annotations.skill.3` trip on a block that shows the annotated shape beside the error it prints, and on a
  transcript `$ eyg check -c 'let double = (x: Int) -> ...'` proving it fails; their recommended program is clean.
  `instrument/score.mjs:78-79,83-84` tests every forbid pattern against the whole text of every produced fence, so a
  comment or a quoted example inside a fence counts as a use of it.
- **why it matters**: an answer that teaches the trap is graded as if it fell into it. On the strata pass that is 3 of
  its 4 forbidden-shape flags, and one of them is a `skill` arm - the arm that read the trap table.
- **fixed 2026-11-26 (the half this goal owns)**: `instrument/score.mjs` now reads a forbid only where the answer
  puts code - a comment line is stripped, and a fence is skipped when it shows the shape beside an `error:` line or
  quotes an `eyg` session. `instrument/score.mjs --self-test` proves both halves: a genuine use still goes red and
  the quoted demonstration of `12-no-type-annotations.base.5` no longer does. The `all` / `any` marks still read
  every fence, so `11-two-match-arms.base.5` stays flagged; the 13 cases, their rubrics and the G6 bar are untouched
  and no recorded pass was re-graded. `evals/measured.md` names which historical tables used the old rubric.
- **not changed here**: the 13 cases, their rubrics and the G6 bar stay out of scope. The profile table keeps a
  flagged column and a genuine column so nobody reads the flagged number as a violation count.
- **trigger**: the next time the case set is touched - a new case, or a decision to re-baseline G6. Then: strip comment
  lines and quoted transcripts before testing a forbid pattern, or scope each pattern to the block the answer recommends.
- **cost**: re-grading is offline, not an event - `instrument/grade.sh` then `instrument/score.mjs` over the two
  recorded 13-case dirs, 216-259 s each, 0 requests, no arm re-run. What it costs is comparability: any rubric change
  invalidates the G6 numbers recorded so far, and the bar is the operator's.

## B25. A stray file in the product directory was invisible to every gate (found 2026-11-25 while committing the audit restamps)

- **what was measured** (`@measured 2026-11-25`, local clock; `evals/runs/product-tree-hygiene-2026-11-25/`):
  `git status --porcelain` listed 5 untracked files inside `skills/eyg-expressions/` named `argparse`,
  `re`, `subprocess`, `sys`, `tempfile`. `find skills -size +1M -type f` found them; `du -h` said 263 MB
  for the whole product directory where it had said 136 K a moment before. Each file was 55,064,787 bytes
  of PostScript - `%!PS-Adobe-3.0`, `%%Creator: (ImageMagick)`, a 4096x2212 canvas - i.e. an image render
  from a harness that renders, not a package file. Nothing under version control or inside any script
  opened them; the names are the Python imports a `find -name '*import*'` sweep had printed instead.
- **what was done that day**: the 5 files were deleted and the deletion committed (`0be8ff6`), which left
  the class open - a `git add skills` on a host that renders again would commit 263 MB into the product
  again, and every gate stays green because none of them looks outside the four homes it counts.
- **trigger** (taken the same day): close the class with a gate, not with another deletion.
  `scripts/check-tree.sh` prints one row per entry under the product directory and fails any entry that
  is not `SKILL.md`, `references/*.md`, `scripts/*.{sh,py}`, `examples/*.eyg` or `traps/*.eyg`; its
  `--self-test` copies the package to a temp dir, requires the clean copy green, plants one small top-level
  stray named `argparse`, and passes only when the planted copy goes red. The check is in `docs/check.sh`
  as `package-tree` and in `docs/world/invariants.md` as `invariant.package-tree-declared`.
- **cost**: 0.10 s wall, 0 requests, offline. The gate adds 0 loaded bytes: `check-budget.sh` counts
  `SKILL.md`, `references/`, `examples/` and `traps/` only, so its TOTAL moved 34,326 -> 34,370 of
  40,000 because the one `SKILL.md` line that names the new script grew by 44 B (4,740 -> 4,784 B,
  still 80 of 80 lines). `check-links.sh` and `check-grammar.sh` keep their counts because the new
  file is a gate, not a page an agent loads.
- **not changed here**: the render itself - no package script renders images, so the writer is the harness
  around this workspace and stays UNVERIFIED as to which session wrote it; the 5 files were already gone
  by the time this item was written, so the record names the class and its byte sizes, not a live sample.

## B26. RESOLVED 2026-11-26: four artefacts that decide a score had no way to show they can go red

Trigger: `BACKLOG.md` B24's inventory named the scripts that carry a `--self-test`, and four that DECIDE a
score were not in it - a green run of them was indistinguishable in the record from a run that graded nothing.

- **what was silent**: `instrument/score.mjs` prints an AVERAGE line over 13 cases whatever its mark tests do;
  `instrument/aggregate.mjs` folds a scorecard whose lines its regex stopped matching as 0 behaviours and exits
  0 (the instrument bug `evals/measured.md` records for `2026-11-21-token-probe-n1`); `instrument/grade.sh`
  writes `eyg blocks: 0` for an answer whose fence it stopped extracting; `scripts/check-builtins.sh` says
  green over a builtin table it never read.
- **what was done that day**: each gained a `--self-test` in the house shape - the input is written by the
  self-test, the planted defect's verdict is known in advance, and the self-test itself exits non-zero when the
  planted input does NOT go red. `check-builtins` plants a subject table that lost one name and gained one;
  `grade.sh` plants an answer whose fence cannot parse; `score.mjs` plants four behaviours (a forbid hit, a
  missing required mark, a none-rule arm that produced a block, an answer that USES a forbidden shape) and
  shows them right in a clean pass; `aggregate.mjs` plants a pass where a `skill` behaviour regresses.
- **cost**: 0.035-0.406 s each, 0 model requests, offline (`grade.sh` calls `eyg`, a local compiler); the record
  is `evals/runs/offline-selftests-2026-11-26/`. `check-builtins.sh` is a gate, not a loaded page, so
  `check-budget.sh` TOTAL stays 34,370 of 40,000 bytes.
- **not done here**: the persona experiment's effectiveness grader is a NEW offline channel and is not in this
  set; the G6 rubric was not extended.

## B27. RESOLVED 2026-11-28: the load-trace pass ran (13 local arms, 0 provider spend)

The package's whole design is progressive disclosure and nobody had ever watched a session
disclose. `instrument/sweep.sh --trace` now keeps the arm's json stream, `instrument/trace.mjs`
reads it, and `instrument/load-table.mjs` folds the run into a table.

- **the event as run**: 13 arms, one per case, `--serial`, `--mode json`, provider `strata` on
  `qwen3.8-flash-next-q2_0` (declared cost all zero), subject `fixtures/d6752f1` at commit
  `d6752f1aa983`. 15 requests (13 arms + 2 retried streams that ended `"stopReason":"error"`),
  4,193 s of last-attempt arm wall, median 226 s, 0 provider spend, fixture 0 dirty afterwards.
  Record: `evals/runs/hotpath-trace-2026-11-28/` (`00-spend.txt`, `01-load-table.txt`).
- **what it showed**: `SKILL.md` opened by 9 of 13 arms, `references/builtins.md` by 6,
  `references/syntax.md` by 3, `references/effects.md` by 2; `references/traps.md`, `examples/` and
  `traps/` opened by none. Mean prompt tokens per arm 32,001 - the arm pays for the injected skill
  plus its own tool results, so "which references get opened" is the only load figure an arm can
  give, and it is now recorded instead of assumed.
- **what it does not show**: whether any unit is worth removing. That is B14, and B14's blocker is
  still the operator's go-ahead.
