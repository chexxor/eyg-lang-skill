# The reduction ledger

Every commit that changed the bytes of the loaded path, with the class ADR-007 names.
Derived from `git ls-tree -r --long` by `instrument/hotpath.sh`: a row whose delta no
longer matches git is a red gate, not a stale note. A cut is only as good as the home
its fact survived in; a refusal is recorded here too, with the figure that priced it.

| commit | date | loaded-path delta | class | the record |
| --- | --- | --- | --- | --- |
| 796221b | 2026-11-18 | +606 | additive | run the gate, then name the class |
| 9987c34 | 2026-11-18 | +1363 | additive | run the gate, then name the class |
| c875271 | 2026-11-18 | +1440 | additive | run the gate, then name the class |
| 2bbd273 | 2026-11-18 | +512 | additive | run the gate, then name the class |
| d1f6490 | 2026-11-19 | +2576 | additive | run the gate, then name the class |
| e44ca53 | 2026-11-21 | +7643 | provable cuts | evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt |
| 8c788a8 | 2026-11-24 | +726 | additive | BACKLOG.md B9 |
| e13863b | 2026-11-26 | +44 | additive | BACKLOG.md B14 |

## The refusals

| unit | bytes priced | why it was not cut | the command that would settle it |
| --- | --- | --- | --- |
| `traps-table` Wrong/Right cells | 1,802 B | the cells are the fragment an agent greps its own code for, the fences are complete programs; Wrong verbatim in 13 of 23 rows, Right in 14 | `instrument/ablate.sh --variant traps-table` |
| `skill-idiom-sheet` rows shared with traps.md | 3 rows | the loaded page carries the trigger, the reference carries the exit status: two facts, not one | `instrument/ablate.sh --variant skill-idiom-sheet` |
| `traps-donot` vs effects.md perform bullet | ~130 B | diagnosis framing vs semantics framing; which one a reader needs depends on how they arrived | `instrument/ablate.sh --variant traps-donot` |
| the 12 shared code spans | 12 spans | 13 of the 18 in 2026-11-21 were vocabulary: a page that tells you to run a command must name it | `check-budget.sh` prints the list |
| prose about how a gate works | ~130 B | the script re-derives the rule, so the page only needs the sentence that says when to run it | `bash instrument/meta-prose.sh --check` |

## The applied cuts, by class

Taken together the four passes took 1,581 B out of the loaded path and moved no fact: each
removed sentence has a named surviving home, listed above with the record that measured it.
Not one fence moved - the snippet gate's block count is the guard (81 blocks, 0 failed,
`@measured 2026-11-28`).
