---
id: ADR-005-note-pair-merge-patch
type: adr
owner: delegate
status: accepted
verified_at: 2026-11-24
verify: "test -f notes/patches/B10-eyg-lang-note-merge.patch && grep -q '^+++ notes/eyg-expressions-skill.md' notes/patches/B10-eyg-lang-note-merge.patch && git -C ../eyg-lang show chexxor:notes/eyg-expressions-skill.md | grep -q 'The package lives outside the language repository' && grep -q 'NOT applied' docs/world/decisions/ADR-005-note-pair-merge-patch.md"
confidence: high
sources: [notes/patches/B10-eyg-lang-note-merge.patch, notes/eyg-expressions-skill.md, docs/world/entities/lab.context.md, docs/world/decisions/ADR-001-instrument-outside-language-repo.md]
---

# ADR-005: the note pair is merged by a patch here, never by an edit there

## Context

`~/Git/eyg-lang/notes/eyg-expressions-skill.md` and `notes/eyg-expressions-skill.md` here recorded
the same subject from the two sides, so a fact in two places drifts and nothing re-checks the pair
(`BACKLOG.md` B10). The trigger fired on 2026-11-24 by reading both halves: the language copy is
87 lines, this one 80, and `diff -u` of the pair shows the shared sentences - the `eyg-write`
retirement, the 80-line budget and `references/`, the `check-snippet.sh` CLI fallback - written
twice in two wordings. Two of the pair's facts are NOT shared: `{..record}` and the standing `todo`
are facts about this language, and the fixture-relative commands are facts about how this package
measures them. The language copy also carries a section that is now a lie here (`The package lives
outside the language repository (2026-11-18)` describes the old lab layout). The copy is not in the
language repository's working tree: `git -C ../eyg-lang ls-files notes/` does not name it and the
checked-out branch is `modula`; the file exists only on the local branch `chexxor`
(`git -C ../eyg-lang branch -a --contains 8aff1d7` answers `chexxor`), so any edit there would first
have to say which branch it lands on.

## Decision

The pair is merged here, not there: `notes/patches/B10-eyg-lang-note-merge.patch` is a `diff -u` of
the language-side note (`git -C ../eyg-lang show chexxor:notes/eyg-expressions-skill.md`) into a
version that keeps only the language-side facts - the `guides/syntax.md` `{..record}` correction and
its re-verification, the `eyg check` standing `todo` that `parse` accepts - and replaces every
product-side section with one paragraph pointing at this workspace's note, which is where the skill's
own decisions belong. The patch is NOT applied and never will be from this workspace: `git -C
../eyg-lang` was read only (`git status --porcelain` printed 0 lines before and after the read,
branch `modula`, HEAD `566205c98443`), and its application is an operator decision made in that
repository, on the branch that carries the file. Cross-workspace writes are forbidden here
(AGENTS.md's hard rule "Do not edit the language repository from here"), which is why the lane ends
at a patch plus this decision instead of a commit in the other tree.

## Consequences

The rule the pair was missing exists without either tree being edited twice: one read of this page
says which half owns which facts, and the patch says how to cut the other half if the operator
agrees. The claim stays green after the operator applies it, because its verify reads the branch
copy (`git -C ../eyg-lang show chexxor:...`), not the working tree - a claim that grepped
`test -e ../eyg-lang/notes/...` would go red the day the merge happened and stop the gate for a
reason no longer true. What is NOT closed by this decision: no command re-checks the pair
periodically, so the next drift in the language-side half is found by reading, and B10's
"nothing re-checks the pair" sentence stays true.
