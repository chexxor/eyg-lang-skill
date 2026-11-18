# BACKLOG - work deferred from 2026-11-18, each item names its trigger and its cost

Not a plan of tasks; a parking list. An item without a trigger and a cost is lost, not parked.
Nothing below is started. Resume one by saying which one and running its command.

## B1. The G6 delta gate that the operator accepted as a measured FAIL

- **status**: open by decision. G6 asks the with-skill average to clear the no-skill average by
  +20 points; measured FAIL on every clean pass (+10.0, +3.3, +2.0, -2.0, +2.0) and **delta 0.0 at
  N=10 per arm** over 200 behaviours (`evals/runs/aggregate-skillv4-n10-movement.txt`).
- **why it cannot be closed now**: on `inclusionAI/Ling-3.0-flash` six of ten cases are RULE-INERT
  at N=10, so no rule moves the aggregate through them. The aggregate only moves on cases written
  for a rule (03 +20.0, 09 +10.0). Reaching +20 needs a trap-dominated case set - an instrument
  change, and the goal contract forbids re-tuning the case set to manufacture a delta.
- **trigger to resolve**: the 13-case set (11/12/13 added 2026-11-18) is swept at N=5 on deepinfra
  and folded to N=10 with `instrument/aggregate.mjs`. Then re-read G6 against 13 cases.
- **cost**: one N=5 pass over 13 cases = 130 arms, sweep 1190-1321 s wall plus grade 216-259 s
  (~25 min wall, ~130 requests); folding costs 0.03 s and 0 requests.
- **do not** re-run the current 10-case set hoping for a different sign: the base arm alone swings
  58.0 to 64.0 between identical passes (measured 2026-11-18).

## B2. Two verified traps the product does not state yet

`references/traps.md` now executes a fence pair for every row (30 fences, 15 rows), and the
match-arm-pipe row was added on 2026-11-18 because a model writes it constantly. Two rows are
still missing, both with premises run in the fixture on 2026-11-18:

| row | wrong | right |
| --- | --- | --- |
| a type annotation | `let total: Int = 1` -> `expected '=' at position 9`; `let f = (x: Int) -> { x }` -> `unexpected ':' at position 10` | `let total = 1`, `let f = (x) -> { x }` -> 0 |
| an `if` or a boolean literal | `if true { 1 }` -> `unexpected 'true' at position 3`; `let flag = true` -> `missing variable 'true'` | `match !int_compare(a, b) { Gt(_) -> { a } \| (_) -> { b } }` -> 0 |

- **trigger**: any commit to `skills/eyg-expressions/` (the rows are the same shapes cases 12 and 13
  now grade, so the product should name them before the next sweep is read).
- **cost**: `cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1`
  - 6.43 s wall today at 59 blocks / 0 failed, offline; adding a row must move the count by 2 and stay
  at 0 failed (record `evals/runs/verify-snippets-2026-11-18/output-59-blocks.txt`).

## B3. A Float in EYG does not exist, and nothing says so

- **measured 2026-11-18**: `let half = 1.5` answers `unexpected '.' at position 12`, and no line of
  `guides/builtins_reference.md` names a Float builtin; `!int_divide (Int, Int) -> Ok(Int) | Error({})`
  is the division builtin. So "give me a decimal" has no direct answer, and the skill does not say
  that - it stays silent, which lets a model invent `[1.0]`.
- **trigger**: the next pass of the product's `references/syntax.md` number forms; then decide the
  wording from `spec/` rather than from a guess (this is a language-surface question, so escalate
  before writing it).

## B4. The workspace depends on `../eyg-lang` for its world-model CLIs

Every lab gate is `node ../eyg-lang/pi-simple-world-model/bin/world_{lint,map,verify}.mjs --root .`.
Renaming or moving either repo breaks all three at once. `docs/world/decisions/ADR-001-world-model-import.md`
in the language repo records why a workspace carries a COPY of the tool rather than a path into another.

- **trigger**: the first time a gate cannot run because the sibling repo is absent or renamed.
- **fix**: vendor `pi-simple-world-model/` into this workspace (declared with `pi install ./pi-simple-world-model -l`)
  and re-point the three commands; cost 0.04-0.9 s wall, offline, no token.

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
