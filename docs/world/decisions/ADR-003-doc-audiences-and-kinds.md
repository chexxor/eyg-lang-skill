---
id: ADR-003-doc-audiences-and-kinds
type: adr
owner: delegate
status: accepted
verified_at: 2026-11-28
verify: "grep -q 'docs/guides/start-here.md' README.md && grep -q 'Google developer documentation style guide' docs/world/decisions/ADR-003-doc-audiences-and-kinds.md && grep -q 'diataxis.fr' docs/world/decisions/ADR-003-doc-audiences-and-kinds.md"
confidence: high
sources: [README.md, docs/PURPOSE, docs/guides/start-here.md, docs/guides/explanation.md, docs/world/roster.yaml]
---

# ADR-003: who reads these docs, and which kind each page is

## Decision

Name four audiences, give each one entry point, and let one page own one fact.

| Audience | What it wants | Entry point |
| --- | --- | --- |
| Newcomer | Install the package, run one gate, reuse the harness | `docs/guides/start-here.md` |
| Maintainer | Resume work here without re-deriving the layout | `docs/world/00-map.md` and `BACKLOG.md` |
| Evaluator | Judge whether the skill helps: cases, runs, scores | `docs/guides/reference.md` and `evals/measured.md` |
| Coding agent | The always-loaded rules for work in this tree | `AGENTS.md` and `skills/eyg-expressions/` |

Newcomer is the primary. The other three are linked forward from it, not assumed.

The page kinds follow Diátaxis, and the directory shape follows them:

| Kind | Page | It answers |
| --- | --- | --- |
| Tutorial | `docs/guides/start-here.md` | "let me get this working" |
| How-to | `docs/guides/how-to.md` | "how do I do this specific thing" |
| Reference | `docs/guides/reference.md` | "every command, and what it proves" |
| Explanation | `docs/guides/explanation.md` | "why the tree is split this way" |

Voice comes from the Google developer documentation style guide
(`developers.google.com/style/voice`, read 2026-11-19): active voice, the doer as the
subject. Its accessibility page (`developers.google.com/style/accessibility`, same date)
supplies the rest used here: sentences under 26 words, descriptive headings in a
hierarchy that skips no level, link text that makes sense out of context, no
directional language such as "above", and no new information carried by an image alone.
Diátaxis (`diataxis.fr`, read 2026-11-19) supplies the four kinds and the rule that
documentation is organised around the reader's need, not around the code.

## Critique of the docs as they stood on 2026-11-18

| Page | Kind it was | What a reader needed, and did not get |
| --- | --- | --- |
| `README.md` (38 lines) | Overview crammed into reference | The cost table, the fixture rule and the rename history sat above the entry point, so a newcomer read measurements before learning what to run |
| `docs/PURPOSE` | One sentence for the map | No page said what a newcomer installs, or what an installed session gets |
| `AGENTS.md` | Reference for agents | Correct for its audience, but it is not reachable from the README as an entry point, and no page explains it to a human |
| `docs/world/**` | Reference (claims) and runbook | Good claims with `verify:` commands; nothing tells a newcomer that claims exist or how to run the lint |
| `BACKLOG.md` | How-to, unlabelled | Parked work with triggers and costs, but no page says "to resume work, read this" |
| `evals/measured.md` | Reference | Twenty-four dated sections and no index; an evaluator has to read all of it to find one verdict |

The gaps became claims, one per area, in `docs/world/entities/`:
`docs.gap.install`, `docs.gap.configuration`, `docs.gap.features`, `docs.gap.edges`.

## Consequences

- Every guide names the claim that owns the fact it states, so a guide can go stale without
  lying about the tree.
- The README is short on purpose. A longer first screen is a wall of measurements for the
  reader who has not run anything yet.
- `docs/check.sh` gates the doc rules; the world lint already gates links inside `docs/world/**`,
  so the gate covers the human pages and the reachability rules.
- The product (`skills/eyg-expressions/**`) keeps its own budget and fences. Its audience is
  the coding agent, and it is measured, not styled.

## Rejected, with reasons

- **One index page per audience.** Four entry points that each restate the layout. Rejected:
  four copies of the same facts drift, and the audience split is a link table away.
- **A docs site or a published docs tree.** Nothing here is published as a package (the `chexxor`
  remote was opened on 2026-11-28 and `main` pushed to it; B5 names the grant for a publish). Rejected
  as an event that needs an operator decision.
- **Restyling the skill for a human reader.** `SKILL.md` is at 80 of 80 lines, and every fence
  in `references/` is executed by the product gate; restyling it changes what the next sweep
  measures. A missing product fact becomes a claim plus a `BACKLOG.md` row instead.
- **A new top-level `scripts/` for the doc gate.** The world lint makes a tracked top-level
  directory demand a `PURPOSE` file. Rejected in favour of `docs/check.sh`, which sits in a
  directory that already owns its purpose.
- **Putting the doc kinds in `README.md`.** One page cannot carry four kinds; the reader's need
  picks the kind.

## Still open

`docs/world/runbooks/runbook.close-doc-gaps.md` indexes the four gap claims and the further
doc work, ordered cheapest first, with each cost.
