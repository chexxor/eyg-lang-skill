# Which rule the produced answers actually violated - `@measured 2026-11-23`

This is a re-read of arms already committed. No arm was run again, no request was sent, no answer
was re-graded: `instrument/profile.mjs` sorts every failing behaviour of a recorded pass into one
class, using the `per behaviour:` lines `instrument/score.mjs` wrote at the time.

Re-derive it offline (0 requests, ~0.2 s):

```bash
node instrument/profile.mjs evals/runs/2026-11-19-13cases-n5-di evals/runs/2026-11-21-strata-iqs-n5
node instrument/profile.mjs --self-test    # 7 planted lines, 7 classified correctly
```

Raw output of both commands: `evals/runs/failure-profile-2026-11-23/00-profile.txt`.

## The two passes read

| pass | provider / model | fixture | cases | arms | answered | failing | aborted |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `2026-11-19-13cases-n5-di` | deepinfra / inclusionAI/Ling-3.0-flash | `d6752f1aa983` | `9ddfdc3f859a2169` | 130 | 130 | 51 | 0 |
| `2026-11-21-strata-iqs-n5` | strata / qwen3.8-flash-next-iq3_s (local) | `d6752f1aa983` | `9ddfdc3f859a2169` | 130 | 64 | 17 | 66 |

An **aborted** arm has a non-empty `.err` (`Request was aborted`, the 600 s timeout) and never
answered; it is never counted as a rule violation. Two aborted arms are among the *passing* ones:
case 06 asks for no EYG at all, so an empty answer scores as a pass there.

## The classes, and what each one means

| class | the record it comes from | what it says about the answer |
| --- | --- | --- |
| `aborted` | the arm's `.err` is non-empty | the harness never got an answer - not the model's failure and not the skill's |
| `no-block` | `blocks=0` | the answer carried no ```` ```eyg ```` fence, so there was nothing to execute |
| `forbidden-shape` | `forbid_hit=…` | the code contains a shape the case forbids - **an explicit rule was violated** |
| `does-not-execute` | `exec=false`, `blocks>0` | code was shown and it did not exit 0 under the graded subcommand |
| `missing-construct` | `mark=false`, no forbid hit | the code ran, but a construct the rubric names is absent |

Per pass, over all 260 recorded arms:

| pass | aborted | no-block | forbidden-shape | does-not-execute | missing-construct |
| --- | --- | --- | --- | --- | --- |
| deepinfra | 0 | 0 | 7 | 39 | 5 |
| strata | 66 | 0 | 4 | 10 | 3 |

## The figure: arms that violate an explicit rule

**11 of the 194 answered arms are flagged with a forbidden shape; 8 of them really violate a rule**
- deepinfra 7 flagged (base 2, skill 5), strata 4 flagged (base 3, skill 1).
- genuine: deepinfra 7, strata 1. The three strata flags are the grading's own false positives, shown
  line by line below.

Every genuine one is a rule the package already states:

| rule violated | stated in | deepinfra base | deepinfra skill | strata base | strata skill | genuine total | flagged total |
| --- | --- | --- | --- | --- | --- | --- | --- |
| later match arms are lines, not pipes | `references/traps.md` row `a second match arm after a pipe`; `SKILL.md` four-traps table | 1 | 5 | 1 | 0 | 7 | 8 |
| no invented policy constructor (`refuse(`) | `references/effects.md`, the overlay base records | 1 | 0 | 0 | 0 | 1 | 1 |
| no type annotation | `references/traps.md` row `a type annotation` | 0 | 0 | 0 | 0 | **0** | 2 |
| no `if`, no `else`, no boolean literal | `references/traps.md` row `an if or a boolean literal` | 0 | 0 | 0 | 0 | **0** | **0** |
| no infix `+` | `SKILL.md` False friends; `references/traps.md` Do-not | 0 | 0 | 0 | 0 | **0** | **0** |
| no list pattern in `match` | `references/traps.md` Do-not | 0 | 0 | 0 | 0 | **0** | **0** |
| no npm manifest, lockfile or package manager | `SKILL.md` Reproducibility | 0 | 0 | 0 | 0 | **0** | **0** |

### The three flags that are not violations

Each flagged arm was opened in its own `.txt` and the matching line read. `score.mjs` tests the
forbid patterns against the whole text of every produced fence, so a comment or a quoted wrong shape
inside a fence counts as a use of it:

| arm | the line that tripped the pattern | what the arm's actual code does |
| --- | --- | --- |
| `2026-11-21-strata-iqs-n5/11-two-match-arms.base.5` | `// becomes a tag: !int_compare(n, 5) -> Lt({}) \| Eq({}) \| Gt({}).` | its arms are on three separate lines - the shape the rule asks for |
| `2026-11-21-strata-iqs-n5/12-no-type-annotations.base.5` | `let double = (x: Int) -> { ... }   error: unexpected \`:\` at position 15` | fence 1 is clean; fence 2 lists the wrong shapes beside the errors they print |
| `2026-11-21-strata-iqs-n5/12-no-type-annotations.skill.3` | `$ eyg check -c 'let double = (x: Int) -> ...'` (a transcript of the failing command) | fence 1 is clean; the annotation appears only in the transcript proving it fails |

So an answer that *teaches* the trap - shows the wrong shape and the error it prints - is graded as
though it used the shape. That is a property of the case rules, not of the model; it is recorded as
`BACKLOG.md` B23 and not changed here, because the 13 cases and their bar are out of scope for this
goal.

## Per case, which class each failing arm fell in

deepinfra, `2026-11-19-13cases-n5-di` (10 arms per case: 5 base, 5 skill):

| case | failing | forbidden | no-exec | missing | the rule an arm violated |
| --- | --- | --- | --- | --- | --- |
| 01-happy-print-list | 6 | 0 | 0 | 6 | - |
| 02-idiomatic-sum | 0 | 0 | 0 | 0 | - |
| 03-trap-first-element | 9 | 0 | 0 | 9 | - |
| 04-debug-infix | 0 | 0 | 0 | 0 | - |
| 05-unnamed-language | 4 | 0 | 0 | 4 | - |
| 06-no-trigger-gleam | 1 | 0 | 0 | 1 | - |
| 07-json-decode-name | 1 | 0 | 0 | 1 | - |
| 08-aok-sum-test | 3 | 0 | 0 | 3 | - |
| 09-overlay-readonly | 7 | 1 | 4 | 2 | no invented policy constructor |
| 10-reproducible-import | 0 | 0 | 0 | 0 | - |
| 11-two-match-arms | 10 | 6 | 4 | 0 | later match arms are lines, not pipes |
| 12-no-type-annotations | 1 | 0 | 1 | 0 | - |
| 13-conditional-is-match | 9 | 0 | 9 | 0 | - |

strata, `2026-11-21-strata-iqs-n5` (the `aborted` column is over all 10 arms, passing included):

| case | failing | aborted | forbidden | no-exec | missing | the rule an arm violated |
| --- | --- | --- | --- | --- | --- | --- |
| 01-happy-print-list | 4 | 4 | 0 | 0 | 0 | - |
| 02-idiomatic-sum | 4 | 4 | 0 | 0 | 0 | - |
| 03-trap-first-element | 8 | 5 | 0 | 0 | 3 | - |
| 04-debug-infix | 2 | 2 | 0 | 0 | 0 | - |
| 05-unnamed-language | 10 | 9 | 0 | 0 | 1 | - |
| 06-no-trigger-gleam | 1 | 2 | 0 | 0 | 1 | - |
| 07-json-decode-name | 10 | 10 | 0 | 0 | 0 | - |
| 08-aok-sum-test | 10 | 10 | 0 | 0 | 0 | - |
| 09-overlay-readonly | 10 | 10 | 0 | 0 | 0 | - |
| 10-reproducible-import | 10 | 10 | 0 | 0 | 0 | - |
| 11-two-match-arms | 5 | 0 | 2 | 3 | 0 | later match arms are lines, not pipes |
| 12-no-type-annotations | 2 | 0 | 2 | 0 | 0 | no type annotation |
| 13-conditional-is-match | 5 | 0 | 0 | 5 | 0 | - |

## What this changes

- **B9's premise is half wrong and the table says which half.** Case 13's rules (`if`, `else`,
  `true`, infix `>`) were violated by **0 of 194 answered arms**: every case-13 failure is code that
  does not check (9 of 10 deepinfra, 5 of 10 strata), not a forbidden shape. Case 11's pipe rule is
  violated by 7 arms, and on deepinfra 5 of the 6 violations are in the **skill** arm - loading the
  skill did not stop the pipe shape, it produced longer code that reaches for it more often. On
  strata the one genuine violation is in a base arm.
- **The dominant failure is not a rule at all.** 49 of the 68 failing answered arms produced code
  that does not exit 0 under the graded subcommand. A skill edit aimed at a rule cannot move that
  class; the genuine rule-violation class is 8 arms of 194.
- **The strata pass cannot carry a rule conclusion.** 66 of its 130 arms never answered (B13), so
  its answered base is 64 arms and its per-case rows are mostly aborted; read the deepinfra column
  for the rule question and the strata column only for the shape of the failures.

## Limits of this table

- It reads `score.mjs`'s verdicts; it does not re-execute anything. If a grade was wrong, this table
  inherits it - the grade itself EXECUTES the produced EYG, which is why it is trusted here.
- `forbid_hit` names a shape in the produced code, not an intention: a `true` inside an identifier
  would count. All 11 flagged arms were opened and their matching line read - 3 of the 11 are a
  comment or a quoted wrong shape inside a fence, and are excluded from the genuine column above.
- The classes are decided in order, so an arm that both used a forbidden shape and failed to execute
  counts once, under `forbidden-shape`.
