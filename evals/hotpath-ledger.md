# The reduction ledger

Every commit that changed the bytes of the loaded path, with the class ADR-007 names.
Derived from `git ls-tree -r --long` by `instrument/hotpath.sh`: a row whose delta no
longer matches git is a red gate, not a stale note. A cut is only as good as the home
its fact survived in; a refusal is recorded here too, with the figure that priced it.

ADR-007's six classes - CONTAINMENT, OWNERSHIP, RULE-COUNT, QUOTE-DRIFT, TOKEN-MEASURED,
ABLATION - are classes of removal. A delta that is not a removal is `ADDED`: the text is
new, so the row names where it lives and the gate that keeps it true. A row whose home or
gate is the placeholder is a red gate, not an unfinished note.

| commit | date | loaded-path delta | class | the surviving home | the gate |
| --- | --- | --- | --- | --- | --- |
| 796221b | 2026-11-18 | +606 | ADDED | SKILL.md workflow rules and references/effects.md's overlay-policy section | verify-snippets.sh (the fence in the new section), check-links.sh (the paths it names) |
| 9987c34 | 2026-11-18 | +1363 | ADDED | references/traps.md: six prose rows became eyg-fail/eyg fence pairs | verify-snippets.sh: 41 blocks then, 81 today |
| c875271 | 2026-11-18 | +1440 | ADDED | references/traps.md: every row of the trap table is an executed fence pair | verify-snippets.sh: 57 blocks then, 81 today |
| 2bbd273 | 2026-11-18 | +512 | ADDED | references/traps.md match-arm-pipe row; evals cases 11-13 | verify-snippets.sh: 59 blocks then, 81 today; the case rules are proven offline in evals/runs/new-case-rules-selftest-2026-11-18/ |
| d1f6490 | 2026-11-19 | +2576 | ADDED | references/syntax.md ## Numbers and the traps rows for annotations, if/booleans and decimal literals | verify-snippets.sh: 67 blocks then, 81 today; check-exits.py re-derives the Exit column |
| e44ca53 | 2026-11-21 | +7643 | ADDED (the cuts here are CONTAINMENT) | references/builtins.md's table, traps rows, the two traps/ programs | verify-snippets.sh, check-builtins.sh, check-budget.sh; every cut named in evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt |
| 8c788a8 | 2026-11-24 | +726 | ADDED (the cuts here are OWNERSHIP and QUOTE-DRIFT) | references/effects.md's effect lifecycle table replaces the restated bullets; the Exit column's text moved into a script | check-exits.py, check-grammar.sh, verify-snippets.sh |
| e13863b | 2026-11-26 | +44 | ADDED | the one SKILL.md line that names scripts/check-tree.sh | scripts/check-tree.sh --self-test |
| 51a19f3 | 2026-11-28 | -1709 | OWNERSHIP and CONTAINMENT | the four traps to the idiom table that already lists them; the gate list to the scripts' own headers and the workspace AGENTS.md, which every arm carries; pinning to references/syntax.md's imports section; the section names to the headings themselves; the Do-not bullets to the trap rows that prove them with fences | verify-snippets.sh (81 blocks, 0 failed, unchanged), check-links.sh, check-grammar.sh, check-exits.py, check-tree.sh, loaded-path-rules.sh; the price of every unit is in evals/runs/hotpath-trace-2026-11-28/04-cut-prices.txt |

## The refusals

| unit | bytes priced | why it was not cut | the command that would settle it |
| --- | --- | --- | --- |
| `traps-table` Wrong/Right cells | 1,802 B | the cells are the fragment an agent greps its own code for, the fences are complete programs; Wrong verbatim in 13 of 23 rows, Right in 14 | `instrument/ablate.sh --variant traps-table` |
| `skill-idiom-sheet` rows shared with traps.md | 3 rows | the loaded page carries the trigger, the reference carries the exit status: two facts, not one | `instrument/ablate.sh --variant skill-idiom-sheet` |
| `traps-donot` vs effects.md perform bullet | ~130 B | diagnosis framing vs semantics framing; which one a reader needs depends on how they arrived | `instrument/ablate.sh --variant traps-donot` |
| `traps-table`'s Exit column | 925 B | stripping the column from a copy of the page removes 925 B (10,018 -> 9,093, `@measured 2026-11-29`); printing the same column from the CLI puts 1,945 chars in one tool result, 1,020 more than the column removes; the status is a constant the gate already proves (26 claims, all 1) and the message fragment lives nowhere else on the path; 0 of 13 arms opened traps.md, so the cut prices at 0 tokens (`evals/runs/hotpath-trace-2026-11-28/05-exit-column-price.txt`) | `python3 scripts/check-exits.py --price`; `instrument/ablate.sh --variant traps-exit-column` |
| the 12 shared code spans | 12 spans | 13 of the 18 in 2026-11-21 were vocabulary: a page that tells you to run a command must name it | `check-budget.sh` prints the list |
| prose about how a gate works | ~130 B | the script re-derives the rule, so the page only needs the sentence that says when to run it | `bash instrument/loaded-path-rules.sh` |

## The applied cuts, by class

Taken together the four passes took 1,581 B out of the loaded path and moved no fact: each
removed sentence has a named surviving home, listed above with the record that measured it.
Not one fence moved - the snippet gate's block count is the guard (81 blocks, 0 failed,
`@measured 2026-11-28`).
