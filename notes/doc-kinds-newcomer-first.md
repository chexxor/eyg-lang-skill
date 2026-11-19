---
name: doc-kinds-newcomer-first
description: Why the human doc set is newcomer-first with three audiences linked forward, what the gate's link oracle taught, and which doc shapes were rejected.
date: 2026-11-19
---

# Newcomer first, and what the gate taught while it was being written

The audience question had two honest answers: name four audiences as equals, or name one
primary. Four equals means four pages that each restate the layout, and the restatement is
what drifts. One primary means the other three are a link table away, and the risk is that
a maintainer reads a tutorial. The tutorial's cost is one screen, so the risk is cheap and
the drift is not. Newcomer won on that trade, not on popularity: the README was 38 lines of
measurements and history above the one thing a newcomer needs, which is the first gate to run.

Four things this pass learned that the code will not show by itself:

- A link check that tests every link from the repository root is the wrong oracle. It reported
  28 of 28 guide links broken, and every one of them renders correctly on GitHub. The check
  had to resolve each link against the file that holds it. A gate that disagrees with the
  renderer is a gate that lies about the docs.
- `docs/check.sh` costs 16.5 s because it re-runs the product gate and the subject suite. That
  is above the workspace's loop budget, so the guide names it as a gate run after writing a
  page, not as a loop run after every edit. Splitting the gate would let a page change skip the
  product fences, which the line budget and ADR-003 already forbid.
- The tutorial has a step 2 that creates the subject, and it exists because a fresh checkout has
  none. The gates then fail with a missing directory, which reads as a broken tree.
- `docs/guides/` sits inside `docs/` rather than at the root, because the world model's lint
  makes a new tracked top-level directory demand a `PURPOSE` file, and a second top-level
  directory buys nothing. `docs/PURPOSE` gained the one sentence that says what `docs/guides/`
  holds.
- The product was not touched. `SKILL.md` is at 79 of 80 lines and every fence in `references/`
  is executed by the product gate, so a style change there moves what the next sweep measures.
  A missing product fact became a claim in `docs/world/entities/` plus a `BACKLOG.md` row, so the
  measurement keeps its meaning and the gap stays recorded instead of quietly closed.

Rejected and not recorded anywhere else: putting the four kinds in `README.md` (the reader's need
picks the kind, and one page cannot carry four), and a per-audience index page (ADR-003 names it).
