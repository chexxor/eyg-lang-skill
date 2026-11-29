---
id: runbook.close-doc-gaps
type: runbook
owner: delegate
status: current
verified_at: 2026-11-29
verify: "grep -q docs.gap.install docs/world/runbooks/runbook.close-doc-gaps.md && grep -q docs.gap.configuration docs/world/runbooks/runbook.close-doc-gaps.md && grep -q docs.gap.features docs/world/runbooks/runbook.close-doc-gaps.md && grep -q docs.gap.edges docs/world/runbooks/runbook.close-doc-gaps.md"
confidence: high
sources: [docs/guides/reference.md, docs/guides/measured-index.md, docs/guides/start-here.md, docs/world/entities/docs.gap.install.md, docs/world/decisions/ADR-003-doc-audiences-and-kinds.md]
---

# Close the documentation gaps, cheapest first

This indexes the four gap claims and the doc work still open, each with its cost and the thing that
makes it resolvable. Nothing here is started by reading this page; a claim that has never been
re-derived is stale, not true.

## Done, with the gate that shows it

- ADR-003 named the audiences, mapped the four kinds, and applied the Google developer
  documentation style guide.
- `docs/guides/` holds the four kinds plus `measured-index.md`, which indexes 40 of the 44 headings
  of `evals/measured.md` with a verdict and a proof each. `README.md` links all five pages (26 lines,
  cap 32), and `docs/guides/reference.md` links the index too.
- `docs/check.sh` gates the doc rules: 30 checks, 16.4-20.9 s wall `@measured 2026-11-22` at a host
  load average of 8.45-11.43, offline, 0 model request. The cost moves with the host; it was
  12.8-14.4 s on 2026-11-20. Added on 2026-11-19: `agents-budget`, `workspace-skills-budget`. Added on
  2026-11-20: `index-page`, `index-reach`, and the five voice checks (`voice-sentence-length`,
  `voice-headings`, `voice-link-text`, `voice-no-emoji`, `voice-scanners-parse`).
- The voice scan itself costs 0.13 s over the five policed pages, and `sh docs/check.sh --voice-selftest`
  fires all four voice checks on planted violations in 0.02 s (`voice-selftest.txt`): a check that
  cannot fail is not a check. The scans went red at first (`red-voice-checks.txt`, 7 long sentences),
  and green after the pages were rewritten (`green-voice-fixes.txt`).
- The gate went red first at 8 failing of 16 (`red.txt`), green at 20 (`green.txt`), at 22
  (`green-22-checks.txt`), then red again at 1 of 27 for the voice rules (`red-voice-checks.txt`),
  and green at 30 checks (`green-voice-fixes.txt`). Red before green is the point: a gate that has
  never failed proves nothing. `PROVENANCE.txt` and `PROVENANCE-voice.txt` explain the states.

## The gap claims, cheapest to close first

The rows are ordered by cost to close, not by id. The last one cannot be closed offline at all,
because it waits on an operator grant.

| Claim | Status today | What remains | Cost to close | Trigger |
| --- | --- | --- | --- | --- |
| `docs.gap.features` | stated 2026-11-20 (closed) | the four runnable areas and both negative facts are on the claim page, and the reference page states them in one attributed sentence | done: one sentence, offline | a reader asks what the package can do |
| `docs.gap.edges` | stated 2026-11-20 (closed) | all three behaviours are stated on the claim page and explained in `docs/guides/explanation.md` | done: offline | a new reader trips on one of them |
| `docs.gap.configuration` | closed offline 2026-11-24 | both halves are stated on the claim page, and its `verify:` reads the three `~/.pi/agent/` files, so the gate re-checks them with 0 requests; the open act is editing the home file itself, which `ADR-006` and `BACKLOG.md` B12 keep with the operator | offline: one page, and the reading is a command | a session here compacts at the wrong budget |
| `docs.gap.install` | open, half closed | the harness paths and the one installer are on `docs/guides/how-to.md`, and a local-path `pi install` is recorded in `14-install-multi-harness.txt`; what is missing is a registry address, so `npm:` and `git:` installs stay UNVERIFIED | a remote opened 2026-11-28 (`chexxor`); the operator grant and the publish remain, an event of ~25 min; the offline half is done | a new reader needs an install address |

## Next, in order

1. `docs.gap.configuration` was closed offline on 2026-11-24: the claim states both halves and its
   `verify:` reads the home files instead of naming them. What remains there is an operator act outside
   this repository, decided against `ADR-006-project-packages-not-declared-here.md`; cost: one edit
   outside the tree, plus the sentence that records it.
2. Add a doc-kind page per audience only if the newcomer page stops being enough. Cost: one page plus
   the `readme-reach` gate; ADR-003 rejects it so far, so re-read that ADR before starting.
3. Read [runbook.skill-compression](runbook.skill-compression.md) for the skill-sizing milestone: the
   offline half is done and the open rows are model events with a price and a blocker.
4. Publish, and write the install page from a run that worked. Cost: `BACKLOG.md` B5, and it is an
   event needing a signatory.
5. Never close a gap claim by restating it in a guide. The claim owns the fact; the guide links it.

## Gates to run after any step here

```sh
sh docs/check.sh
node pi-simple-world-model/bin/world_map.mjs   # regenerate, then --check
pi --world-model-check
```
