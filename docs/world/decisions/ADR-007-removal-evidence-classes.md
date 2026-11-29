---
id: ADR-007-removal-evidence-classes
type: adr
owner: delegate
status: accepted
verified_at: 2026-11-29
verify: "grep -q 'class: `CONTAINMENT`' docs/world/decisions/ADR-007-removal-evidence-classes.md && grep -q 'class: `ABLATION`' docs/world/decisions/ADR-007-removal-evidence-classes.md && grep -q 'four patterns' docs/world/decisions/ADR-007-removal-evidence-classes.md && test -f evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt && test -f instrument/ablate.sh"
confidence: high
sources: [evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt, BACKLOG.md, notes/skill-compression-research.md, docs/world/decisions/ADR-004-skill-content-budget.md, instrument/ablate.sh, skills/eyg-expressions/SKILL.md]
---

# ADR-007: every removal from the loaded path names an evidence class

## Context

Four passes between 2026-11-21 and 2026-11-23 took bytes out of the loaded path, and each one
left a record: `12-shrink-provable.txt` (860 B), B19 (146 B), B20 (361 B), B21 (121 B), B22 (93 B
net - the traps page lost 125 B and `SKILL.md` gained 32 B). Total applied: 1,581 B of a package
that measures 34,370 B today, 29,166 B of it markdown the reader opens (`@measured 2026-11-28`,
`git ls-tree -r --long HEAD -- skills/eyg-expressions`).

What is reproducible is not the byte count but the *shape* of what survived. Every applied cut was
prose; not one fence moved, and the snippet gate's block count stayed at 81 through all four passes.
Every applied cut removed a fact that a command still states: an executed `eyg-fail` fence, a table
row whose exit status a script re-derives, or a page that owns the fact and was named in the cut.
Every refused cut was refused because no offline command could show the removal was safe - the
Wrong/Right cells (1,802 B), `SKILL.md`'s idiom sheet, the perform-semantics bullet (~130 B), the
13 vocabulary names.

The 2026-11-28 load probe added the second half of the picture: a skill that is advertised is not a
skill that is read. Adding `--skill skills/eyg-expressions` to a session costs 270 tokens of listing
(body phrases occur 0 times in that prompt), and only the arm that opened the references paid for
them (`docs.gap.features`, `lab.skill-loads`, `lab.reference-opening`). A removal from a page nobody
opens is a different decision from a removal from the page every trigger loads.

## Decision

A change to a loaded unit states its class. Six classes describe a removal; a seventh, `ADDED`,
describes an addition, because most of the ledger's deltas are bytes going *in*. The class decides
whether the change needs a model run.

| class: `CONTAINMENT` | the removed text is contained verbatim in a fence or table row that survives | `verify-snippets.sh` runs the surviving fence; `check-exits.py` re-runs the surviving row | `-91` B `Prove it` lead, `-48` B syntax Numbers, `-92` B effects parenthetical |
| --- | --- | --- | --- |
| class: `OWNERSHIP` | one page owns the fact; the other copy is a restatement of it | the auditor prints which page "opens a table row" for each shared span | 6 dedups, -146 B; `!float_parse` 2 homes -> 1 |
| class: `RULE-COUNT` | the page carries more rules than a model can satisfy at once | `hotpath.sh --check` counts rules per page against the cap | 13 `Do not` bullets -> 6 + one coverage sentence, -629 B |
| class: `QUOTE-DRIFT` | quoted CLI output is a claim, and prose is the wrong place for a claim | `check-exits.py` runs the program and compares its output to the quote | 5 of 26 quotes were wrong; the paragraph moved into the script, 0 B |
| class: `TOKEN-MEASURED` | the cost is a token figure, not a byte figure, and names its pi version, model and method | the probe records under `evals/runs/` | 4,708 B of `SKILL.md` loads as 3,198 tokens; 270 tokens of listing |
| class: `ABLATION` | the effect of the removal on an arm | `instrument/ablate.sh --emit`, then a sweep of the variants | the 91-arm pass, priced in `BACKLOG.md`, never run |
| class: `ADDED` | the delta is new text on a loaded page, not a removal | whatever gate re-derives the new claim: an executed fence, a re-run exit status, a live citation | `+1,363` B when the trap rows became fence pairs (`9987c34`), `+2,576` B for the Numbers section and its trap rows (`d1f6490`) |

### The four patterns that were safe, and can be reused

1. **Cut a prose sentence whose fact an executed fence already proves.** The fence is the
   evidence, so the sentence is a second copy of it. `12-shrink-provable.txt` §3 C and D.
2. **Cut the extra mention on the same page, never the first one.** B20 found the fact "every row
   is executed as a pair of fences" stated four times in one page; two mentions stayed (the one
   that names the gate, the one that tells the reader what they are about to read), two went. B21
   found the bare-final-expression rule in three places in `SKILL.md` and cut two.
3. **Move a rule into a script instead of deleting it.** B22: five trap rows quoted error text no
   one had re-run. The fix was not a shorter page, it was `check-exits.py`, which runs the program
   and requires the quoted fragment. The page keeps the column; the gate keeps it true. Loaded
   bytes: 0.
4. **Turn an overflow rule into an example, or name the coverage in one sentence.** The `Do not`
   list went from 13 bullets to 6 plus a sentence naming the nine rows the table already carries.
   The reader still learns the rule; the page stops restating it.

### The four patterns that are forbidden

1. **Never cut a fence, an example or a program.** A cut inside a fence teaches a false idiom
   (F8), and the block count is the guard: 81 blocks before and after the 2026-11-21 pass is the
   proof no example moved.
2. **Never cut a name a page needs to be runnable.** Of the shared spans, 13 of 18 are vocabulary
   (B19): a page that tells the reader to run `eyg check -c` has to print `eyg check -c`.
3. **Never treat a second form of a fact as a duplicate.** The trap table's Wrong/Right cells are
   fragments an agent greps its own broken code for; the `Prove it` fences are complete programs.
   Measured containment: Wrong verbatim in 13 of 23 rows, Right in 14 of 23. Cutting a column
   removes the trigger shape for 10 traps and the fix for 9 (B20).
4. **Never make a cut with no recorded home.** If the surviving copy is not named, the class is
   `ABLATION`, and the cut waits for the ablation. That is the rule `evals/hotpath-ledger.md`
   enforces: every byte delta on the loaded path names its class, its surviving home and its gate.

## Rejected, and why

- **A single class: "bytes saved".** Rejected: B20 and B21 both started from "this text appears
  twice" and found the copies were not the same fact. A byte total hides the difference between a
  restatement and a second form.
- **Let the budget gate decide what to cut.** Rejected: the budget is green at 34,370 of 40,000,
  so it cannot be the reason to remove anything. It is the ceiling that stops a cut being replaced
  by an addition of the same size without a class.
- **Delete the traps table's Exit column.** Rejected and superseded: the column's error text was
  wrong in 4 rows before `check-exits.py` existed. The correct response to an unchecked column is
  a gate, not a deletion (B22).
- **Count meta-prose as free.** Rejected: a sentence about how a gate works is a claim about a
  script, and scripts are re-run by the gate itself. Prose that describes the gate is kept where it
  tells the reader *when* to run it; it is cut where it restates what the script prints.

## Consequences

The catalog `evals/hotpath.json` is the place a class is recorded, unit by unit, and
`instrument/hotpath.sh` regenerates it from the tree so it cannot drift from the tree. Classes are
not prose in this ADR only: `hotpath.sh --check` fails when the catalog disagrees with the files.
The three places a reader finds these rules are this page, the workspace skill
`.agents/skills/skill-editing/SKILL.md` (the action rule an agent reads before editing the
product), and `docs/world/traps.md` for the mechanical ones. A refusal is as recordable as a cut:
the ledger rows for the Wrong/Right cells and the idiom sheet carry their figures and the
command that would settle them. `hotpath.sh --ledger-check` reads each row's delta against git and
fails a row whose class is not one of the seven, or whose surviving home or gate is still the
placeholder `run the gate, then name the class`; `--self-test` plants a false delta and a
placeholder row and requires both to read red before the real ledger may read green.
