---
id: ADR-004-skill-content-budget
type: adr
owner: delegate
status: accepted
verified_at: 2026-11-27
verify: "test -f skills/eyg-expressions/scripts/audit-package.py && (cd skills/eyg-expressions && python3 scripts/audit-package.py) | awk '$1==\"SKILL.md\" && $4 > 6000 {exit 1}' && grep -q 'Additive before reduction' docs/world/decisions/ADR-004-skill-content-budget.md && grep -q 'Adopt research row F7' docs/world/decisions/ADR-004-skill-content-budget.md"
confidence: high
sources: [notes/skill-compression-research.md, skills/eyg-expressions/scripts/audit-package.py, evals/runs/skill-loading-2026-11-20/06-package-audit.txt, notes/eyg-expressions-skill.md, docs/world/invariants.md]
---

# ADR-004: the order the skill is edited in, and what each file may cost

## Context

Two failures were reproduced, one measured here and one reported. The package declared a skill and
shipped none, because one unquoted `description:` scalar broke the YAML every loader parses
(`evals/runs/skill-loading-2026-11-20/00-record-load-failure.txt`). Once the front matter parsed, a
client pass reported 5 of 6 sessions that opened no reference and paid 5 to 57 undefined or
invented-builtin errors, against one session that opened the syntax and builtins pages first and cost
11 calls with 0 invented builtins (`notes/client-report-skill-loading.md`). The shape is: a skill that
loads but is not read behaves like a skill that does not load.

The operator supplied a research pass on 2026-11-20, logged with sources in
`notes/skill-compression-research.md`, and asked that best practices be applied before any content is
reduced. The package's own state was measured the same day by `scripts/audit-package.py`:
4 markdown files, 20,842 bytes, 3,649 words, 134 fences, and 3 dangling hops
(`evals/runs/skill-loading-2026-11-20/06-package-audit.txt`).

## Decision

Additive before reduction. Every edit to the product is taken in this order, and a step may not be
started before the one before it is gated green:

1. Loadable: front matter parses, and a gate fails when it stops parsing.
2. Reachable: every written path resolves from the package root, in this checkout.
3. Additive: add what the research and the local failure both point at - one complete program, an
   idiom sheet, false-friend notes, a builtin table, graded example programs.
4. Budgeted: a gate prints each file's cost and fails past its ceiling.
5. Reduced: only what is provable offline, each deletion naming its class.
6. Measured: leave-one-out ablation, which is an event, not a loop.

### What may be cut, and what may not

- A fence is never paraphrased, shortened or lexically compressed. A snippet with tokens deleted is
  code that does not compile, which teaches a false idiom; the research is explicit that lexical
  compressors are unsafe on code (S10, S11) and that rules without examples can score worse than no
  rules at all (S1, F2).
- Prose is cut before examples. If a section must go and it holds an example, the example moves to a
  reference file rather than dying with the prose.
- A deletion names its class from the research list (S12, F12): knowledge the model already has, a
  prohibition with no replacement, a redundant example, a prose duplicate of a grammar or operator
  list, an exhaustive option menu, or rarely-used material that belongs one hop away. A deletion in no
  class is not offline-provable, so it waits for the ablation in step 6.
- Rules are capped near 7 per page. Beyond that the per-constraint satisfaction rate falls off a cliff
  (S2, F4), so extra rules become examples or move into a script that enforces them.

### The budget, in bytes as a proxy

`audit-package.py` prints these numbers; `scripts/check-budget.sh` holds the gate - it
carries this table, prints the verdict per file, fails a file with no declared ceiling, and
`--self-test` plants an oversized file in a temp copy and requires red. Model tokens are not
measured on this host, so bytes are a floor, not the figure - the research warns that novel
syntax tokenizes worse than prose suggests (S1, F15). The loaded-token figure was UNVERIFIED
until this goal ran it: measured 2026-11-21 on this host's local strata model
(`evals/runs/skill-loading-2026-11-21/02-token-probe.txt`) - `SKILL.md` loads as 1,433 tokens
(4,677 bytes, 3.26 bytes/token) and the whole ten-file package as 11,027 tokens (33,600 bytes,
3.05 bytes/token) over a 2,243-token session floor. The 40,000-byte ceiling is therefore about
13,000 tokens of that model's 204,800-token window, 6.4%. Token figures for any other provider's
tokenizer are still UNVERIFIED; the byte table stays the portable one.

Re-measured 2026-11-23 on pi 1.6.0, with the content pasted into the prompt rather than `@`-referenced
(`evals/runs/token-probe-2026-11-23/00-probe.txt`): `SKILL.md` 3,198 tokens (4,708 bytes, 1.47
bytes/token), `references/traps.md` 5,440 tokens (10,675 bytes, 1.96), the ten-file package 12,635
tokens (34,425 bytes, 2.72) over a 492-token floor - 6.2% of the window. The 2026-11-21 `@file`
recipe no longer inlines on this harness (a 4,708-byte file and a 10,675-byte file both cost 1,789
tokens over the floor), so a token figure names its pi version and its method: floor and figure moved
between the two passes while the bytes moved by 1%. Bytes stay the gate.

| File | Loaded when | Ceiling | Measured 2026-11-21, after step 5 |
| --- | --- | --- | --- |
| `SKILL.md` | on every trigger | 6,000 bytes, 80 lines | 4,677 bytes, 80 lines |
| `references/syntax.md` | on open | 9,000 bytes | 5,427 |
| `references/builtins.md` | on open | 6,000 bytes | 4,952 |
| `references/traps.md` | on open | 13,000 bytes | 11,036 - 85% of its ceiling |
| `references/effects.md` | on open | 6,000 bytes | 2,304 |
| `examples/*.eyg` | on open | 1,500 bytes each, 2,500 for the top tier, at most 6 files | 310, 1,126, 2,472 |
| `scripts/*` | executed, never read | no context cost | 5 scripts |
| package total | all of the above | 40,000 bytes | 28,396 (`*.md` only; `examples/` adds 3,908 and `traps/` 1,296, so 33,600 measured by the gate) |

The ceilings leave room for step 3 on purpose: the additive work is expected to push the package from
20,842 to roughly 34,000 bytes, and the ceiling is what stops it going further without step 6.

`references/traps.md` is the page nearest its ceiling: it is the first candidate for the
one-home-per-fact pass, and the only deletions it may take are ones that name an evidence class.

Step 5 ran on 2026-11-21 and took 860 bytes out of three reference pages (`package` 34,460 ->
33,600), all of it prose, none of it a fence: nine of `references/traps.md`'s 13 `Do not` bullets
restated rows of that page's own trap table, each of which is again executed as a pair of fences
under its `Prove it`, plus two sentences in `effects.md` and `syntax.md` that restated an
executed fence or a fact another page owns (`evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt`).
The pass refused, with figures, the cuts whose effect is not offline-provable: `SKILL.md`'s
idiom sheet (4,677-byte page, three rows shared with `traps.md`, pinned at 80 lines), the 1,802
bytes of wrong-and-right cells in `traps.md`'s table that its 42 fences repeat, and one
perform-semantics bullet held by two pages. Those three are the ablation's decision, not this
pass's, and the pass wrote them down rather than making them.

One ceiling moved once, before this decision's first commit, and it moved on a measurement rather than
on taste. The three graded examples were written before the 1,500-byte figure had anything to meet, and
the top tier came out at 2,472 bytes: a program that shows `!fix` recursion, a fallible division and
three matched effects does not fit in 1,500 unless its comments go, and the comments are the part that
teaches. So the top tier gets 2,500 and the other two tiers keep 1,500 - the two smaller examples sit
at 310 and 1,126, which shows the figure is reachable and not a formality.

## Rejected, and why

- Compress the prose with a prompt compressor. Rejected: the same sources that report the ratios say
  the method deletes tokens, and a deleted token inside a fence breaks the example (S10, S11).
- Reduce first, measure afterwards. Rejected: this repository's rule is that a claim needs a command,
  and a deletion in a skill has no offline command unless it is a duplicate or an unreachable file.
- Move every reference into `SKILL.md` because the report says references go unopened. Rejected: that
  trades 20k bytes of code the gate executes for a top file three times its ceiling, and the split is
  what the guidance asks for (S12, F9). The local fact is answered by adding the one artifact most
  likely to be read in place - a complete program - not by unsplitting the package.
- Rewrite the skill from scratch. Rejected: 134 executed fences are the product's proof, and a rewrite
  throws them away before any measurement says which ones earn their cost.
- Add a second error-handling page. Rejected: `references/traps.md` already maps each trap to the exit
  status it produces, so a new page would duplicate a fact two pages would then own.
- Launch a sweep to justify the edits now. Not rejected, deferred: one pass over the 13 cases is about
  25 minutes and about 130 provider requests, and this goal's budget is 0 model requests
  (`BACKLOG.md`).
- Adopt research row F7 (one dense EBNF grammar block in `references/syntax.md`) on 2026-11-21. DECLINED,
  for two local reasons. (1) The package's gate `scripts/verify-snippets.sh` runs every fence and reports
  an info string it does not know as a failure - `unknown fence - add a case`, then exit 1 - so a grammar
  block in its own fence enters the package as a claim nothing executes, and the gate says so the day it
  is added; making it checkable means teaching the gate a new fence kind that compares each production
  with the library's own parser, which is an instrument change and not part of this goal. (2) F7 is class
  `EXTERNAL` in `notes/skill-compression-research.md`: its 80.5% -> 99.4% is one study of a different
  language's DSL, never reproducible on this host, and this tree does not state an outside number as a
  fact about this package. What would change the decision is a measured validity rate for this host's
  own arms, and the 2026-11-21 strata pass records one; see `grammar-f7-validity-measured.txt`.
  The declined block is also why no example or fence was deleted for grammar's sake.

## Consequences

The package grows before it shrinks, and that is stated rather than hidden. Each ceiling is a claim a
gate can fail, so drift is caught by `world_verify.mjs --all` rather than by memory. The ablation that
would justify the deletions is not free, so the harness that makes it cheap is built offline and the
run itself stays parked until the operator asks for it.
