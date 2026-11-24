# Explanation: why this tree is split

Three nouns carry three roles, and the split is the whole point of the tree.

## The subject

The subject is a detached worktree of the language repository at a named commit, under
`fixtures/`. A pass runs there, with `--cwd`, for two reasons that measurement proved rather than
style chose:

- an arm that runs inside the language repository can read that repository's own copy of the
  skill. The thing being measured then appears in the answer. On 2026-11-18 a base arm quoted the
  in-repo `SKILL.md` in 2 of 10 outputs.
- an arm that runs inside the library it is measuring edits that library. The same pass wrote 10
  tracked library files and 13 artefacts that had to be reverted by hand.

The worktree is detached, so it has no branch and cannot drift the language repository along with a
commit. It is gitignored at `.gitignore:1`, so a fresh checkout has none and
`git worktree add --detach fixtures/<sha> <sha>` makes one. The invariant that keeps it clean is
[invariant.subject-left-clean](../world/invariants.md).

## The instrument

The instrument is this workspace above `fixtures/`. It measures: `sweep.sh` asks a model the same
question twice, once with `--skill` and once without, and `grade.sh` executes what each answer
produced. Grading never trusts an answer that says it verified itself, and it never substring-matches
a marker. A model that writes plausible EYG scores 100% on a marker test and tells you nothing.

The instrument is dev tooling that the package does not ship as advice. Its rules are in
[invariant.harness-parses](../world/invariants.md). A sweep that starts with a syntax error
silently measures nothing, and a scorecard of nothing looks like a scorecard of something.

## The skill

The skill is the product: `skills/eyg-expressions/`. It is a pi package surface an agent loads, and
its audience is a coding agent, not a human reader. That is why it keeps its own budget and its own
gate. `SKILL.md` is at 80 of 80 lines, and its detail sits one hop away in `references/`. The
product gate executes all 76 fences and 5 whole-file blocks. Restyling it changes what the next sweep measures, so
[ADR-003](../world/decisions/ADR-003-doc-audiences-and-kinds.md) rejected that and kept this
tree's human pages separate.

## Why measurement, and what it cannot show

A rule only counts as moving the needle when the same case set, measured with and without the rule,
moves. Six of ten cases at N=10 are RULE-INERT: no rule changes them, so the aggregate can move
through the cases written for a rule only. That is why the verdict is stated as a measured FAIL
rather than tuned. See [BACKLOG.md](../../BACKLOG.md) B1 for the deltas and the +20 bar the operator
owns. A model's own words are never evidence about the language; only its exit codes after execution
are.

## The four doc kinds, and what they are not

The page set splits by the reader's need. A tutorial gets you to a working first run, and a how-to
names one task. A reference lists every command without prose, and an explanation states why the
tree is split the way it is. A page that mixes two of them forces the reader to become the one
who splits them. The rule and the critique that produced this split are in
[ADR-003](../world/decisions/ADR-003-doc-audiences-and-kinds.md).
