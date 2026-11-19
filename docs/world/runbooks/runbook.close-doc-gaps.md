---
id: runbook.close-doc-gaps
type: runbook
owner: delegate
status: current
verified_at: 2026-11-19
verify: "grep -q docs.gap.install docs/world/runbooks/runbook.close-doc-gaps.md && grep -q docs.gap.configuration docs/world/runbooks/runbook.close-doc-gaps.md && grep -q docs.gap.features docs/world/runbooks/runbook.close-doc-gaps.md && grep -q docs.gap.edges docs/world/runbooks/runbook.close-doc-gaps.md"
confidence: high
sources: [docs/guides/reference.md, docs/guides/start-here.md, docs/world/entities/docs.gap.install.md, docs/world/decisions/ADR-003-doc-audiences-and-kinds.md]
---

# Close the documentation gaps, cheapest first

This indexes the four gap claims and the doc work still open, each with its cost and the thing that
makes it resolvable. Nothing here is started by reading this page; a claim that has never been
re-derived is stale, not true.

## Done on 2026-11-19, with the gate that shows it

- ADR-003 named the audiences, mapped the four kinds, and applied the Google developer
  documentation style guide.
- `docs/guides/` holds the four kinds; `README.md` opens as a 25-line overview (the cap is 32) with a
  links table.
- `docs/check.sh` gates the doc rules: 22 checks, 14.6-16.5 s wall `@measured 2026-11-19`, offline, no
  model request. Two of the 22 were added the same day: `agents-budget` and `workspace-skills-budget`.
- The gate went red first, at 8 failing checks of 16 (`evals/runs/docs-gates-2026-11-19/red.txt`),
  green at 20 checks (`green.txt`), and green at 22 checks after two budget checks were added
  (`green-22-checks.txt`, the current state). `PROVENANCE.txt` in that run dir explains the three
  states and the link-oracle fix between them. Red before green is the point: a gate that has never
  failed proves nothing.

## The gap claims, cheapest to close first

The rows are ordered by cost to close, not by id. The last one cannot be closed offline at all,
because it waits on an operator grant.

| Claim | Status today | What remains | Cost to close | Trigger |
| --- | --- | --- | --- | --- |
| `docs.gap.features` | open, mostly closed | the negative facts (no Gleam shipped, no EYG effect runs a shell command) are in the reference page but not yet in one claims sentence | 0 s, one sentence, offline | a reader asks what the package can do |
| `docs.gap.configuration` | open | what a session in this tree gets is stated by `docs.gap.configuration`; the session-level half lives outside this repository | one page section plus `BACKLOG.md` B12, offline, under a minute | anyone reads `.pi/settings.json` and asks what it declares |
| `docs.gap.edges` | open, stated | the compaction budget a session inherits is not a claim here; `BACKLOG.md` B12 owns it, and no offline command in this tree re-checks a home file | one operator-approved edit outside this repository, or 0 s to leave it recorded | a session here compacts at the wrong budget |
| `docs.gap.install` | open, blocked | no install command for this package has ever been run, because nothing is published | an operator grant (`BACKLOG.md` B5) plus a publish, which is an event; the page section after it is offline | the operator opens a remote and grants the publish |

## Next, in order

1. State the negative-fact sentence for `docs.gap.features` in the reference page. Cost: one
   sentence, offline, 0 s.
2. Name the session-level configuration gap in a workspace page, without editing the file that
   decides it (`BACKLOG.md` B12 names the escalation). Cost: two reads, offline.
3. Index `evals/measured.md`. Its dated sections have no table of contents, so an evaluator reads
   all of them for one verdict. Cost: one page, offline, no token.
4. Add a doc-kind page per audience only if a newcomer page stops being enough. Cost: one page plus
   the `readme-reach` gate; rejected so far by ADR-003, so re-read that ADR before starting.
5. Never close a gap claim by restating it in a guide. The claim owns the fact; the guide links it.

## Gates to run after any step here

```sh
sh docs/check.sh
node pi-simple-world-model/bin/world_map.mjs   # regenerate, then --check
pi --world-model-check
```
