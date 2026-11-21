---
name: client-report-skill-loading
description: The client report that started this work, quoted with its numbers and marked as an external report rather than a local measurement, beside the half of it this workspace reproduced offline.
date: 2026-11-21
---

# The report, and what it is worth

Received 2026-11-20 from the operator, who attributes it to a client of this package. The numbers
are the client's, taken on the client's machine and the client's model. Nothing in the block below
was measured here, and nothing here re-ran the client's study.

> Declaring the pi-eyg-expressions language-skill package loads no skill at all: its SKILL.md front
> matter is one unquoted scalar with a colon inside, YAML answers mapping values are not allowed
> here, and pi only advertises skills that parse - the model's skill list was byte-identical with
> and without the declaration. Quoting it in a scratch copy made the skill appear. Even then 5 of 6
> sessions never opened any reference and paid 5-57 builtin undefined errors each (invented
> builtins, infix +, match without braces, invented handle/attempt/.value); told to open
> guides/syntax.md + guides/builtins_reference.md first, the same task cost 11 calls, 0 invented
> builtins, 89 s.

## The two halves, and their evidence class

The first half is a defect claim, and a defect claim can be reproduced offline. It was, the same
day: the front matter fails to parse, and pi's loader (`dist/core/skills.js`) advertises only the
skills that parse, so this package shipped a declared skill and no loaded one
(`evals/runs/skill-loading-2026-11-20/00-record-load-failure.txt`, `pi-loader-truth.txt`). One
detail differs from the report and is worth knowing: the two YAML readers describe the same defect
differently. PyYAML answers "mapping values are not allowed here" at line 2 column 51; pi's reader
answers "Nested mappings are not allowed in compact mappings" at line 2 column 14. A gate that
matched the message text would have missed one of them, so `scripts/check-skill.sh` checks the
parse, not the wording.

The second half is a behaviour claim about sessions, and this workspace has never measured it. The
13 eval cases score whether an answer runs, not whether the arm opened a reference, and no arm was
run in this goal at all. So "5 of 6", "5-57 errors", "11 calls, 0 invented builtins, 89 s" are
quoted, not reproduced. `notes/skill-compression-research.md` keeps the same split, and
`BACKLOG.md` prices the pass that could reproduce it.

## The trade-off this note owns

The report is the reason `SKILL.md`'s first section is "Read first" and the reason the four-trap
idiom sheet still sits in the loaded body instead of one hop away in `references/traps.md`. That is
a bet on an external number: a session that is told which file to open costs 11 calls and invents
nothing, so the pointer has to be the cheapest thing in the loaded text. It is a bet, not a
measurement. The leave-one-out ablation that would settle it is offline-generated and priced in
`instrument/ablate.sh` and `BACKLOG.md`, and it needs the operator's go-ahead to run. Until it
runs, the idiom sheet's 1,802 bytes of example cells stay in the package, and
`evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt` records that they were refused as a
reduction for exactly this reason.

The report also asked that the package be usable by any common harness. That became
`install-skill.sh` and `lab.install`, and the copy-free paths it names are still UNVERIFIED here.
