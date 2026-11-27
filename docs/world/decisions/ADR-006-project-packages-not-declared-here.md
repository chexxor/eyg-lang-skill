---
id: ADR-006-project-packages-not-declared-here
type: adr
owner: delegate
status: accepted
verified_at: 2026-11-27
verify: "test -f notes/patches/B12-project-packages.patch && grep -q npm:pi-goal-x notes/patches/B12-project-packages.patch && grep -q 'NOT applied' docs/world/decisions/ADR-006-project-packages-not-declared-here.md && grep -qF '\"..\"' .pi/settings.json && ! grep -q npm:pi-goal-x .pi/settings.json"
confidence: high
sources: [.pi/settings.json, notes/patches/B12-project-packages.patch, docs/world/entities/docs.gap.configuration.md, docs/world/entities/lab.package-self-installed.md, BACKLOG.md]
supersedes: null
superseded_by: null
---

# ADR-006: the project-package line is already in, and the inherited names stay out

## Context

A session opened here reads two settings files, and only one of them is in this tree. The tracked
`.pi/settings.json` declares three project packages: `../pi-simple-world-model` (the vendored copy,
resolved from the file's own directory), `npm:@woksin/pi-context-budget`, and `..`. The third is
exactly the one line `pi install . -l` writes at this root, and it is already committed - `git log`
of the file ends at `d25c5f4` (2026-11-22), which is this session's start commit, and its whole
effect is measured in `lab.package-self-installed` (one skill, no extension, no prompt template).
`docs.gap.configuration` said the file declares two packages; it declares three. That was the
third drift this session found and fixed in place.

The names a session here gets from OUTSIDE this tree are in `~/.pi/agent/settings.json`: the five
`npm:` packages, the `defaultProvider` and `defaultModel`, and the compaction override for the
model this session actually runs. `BACKLOG.md` B12 named that half as not owned, open, and outside
every gate here.

## Decision

No edit of `.pi/settings.json` in this session, on either side of the contract:

- the one tracked line the contract names (`".."`, the `pi install . -l` line that names this tree
  and so the project packages a session inherits from it) is **already in**, at `HEAD` and before
  this session started. `git log --format=%h -1 -- .pi/settings.json` answers `d25c5f4`, and
  `git status --porcelain .pi/settings.json` prints nothing, so the tree was not touched to satisfy
  that branch - it was already satisfied.
- the four names that live only in the home file (`npm:pi-deepinfra`, `npm:awesome-pi-themes`,
  `npm:pi-goal-x`, `npm:@mjakl/pi-kagi-api`) are **NOT applied** here. `notes/patches/B12-project-packages.patch`
  is that change as one line (311 B, sha256 `bb30b084...`, `patch -p0 --dry-run` rc 0 against a copy,
  and applying it to the copy leaves valid JSON with seven packages), and it stays unapplied for four
  reasons.

The reasons:

1. `AGENTS.md` escalates any change to `.pi/settings.json` except the one line `pi install . -l`
   writes, and that one is already in. Applying the patch would be a second settings change, so it
   is the operator's to make.
2. It would change what the instrument measures, not only what it costs. `instrument/sweep.sh` runs
   `pi -p` with the default tools, so an arm would gain the kagi search tools and the goal tools
   before the `base` arm of every case had ever lacked them. Every number in `evals/measured.md`
   and in `docs/world/invariants.md` was taken without them; the rule "a measured table without its
   fixture cannot be re-run" (`layout-provenance`) is the same rule for a tool set.
3. Three of the four are this operator's personal setup - a theme pack, a provider adapter whose
   key lives in `~/.pi/agent/auth.json`, and the goal tools. This workspace's product is the
   `eyg-expressions` skill; it loads none of them.
4. Naming the five in a tracked file puts the same names in two places and nothing re-checks the
   pair, which is the failure `ADR-005-note-pair-merge-patch` exists to avoid.

## Consequences

The fact is owned here without the file being changed: `docs.gap.configuration` now states both
halves with today's numbers, and its `verify:` reads the home files instead of naming them, so the
world gate re-checks them offline every session - `world_verify.mjs --all` runs greps of
`$HOME/.pi/agent/settings.json` and `$HOME/.pi/agent/context-budget.json`, 0 requests, no write
outside the tree. B12's sentence "no command in this repository re-checks either file" is therefore
obsolete and B12 carries the correction. What stays open after this decision: the home file itself
(editing it is an operator act outside this repository), the one measured handoff B12 still wants,
and `docs.gap.install` waiting on B5. The claim states the NOT-applied state, and its verify keeps that state honest: the last term
`! grep -q npm:pi-goal-x .pi/settings.json` is true today and goes red the day the operator applies
the patch, which is the point of the decision - this tree does not declare those names. When it
turns red, the tree is right and this page is the bug: retarget the term and say which operator act
applied it, the same way `ADR-005` handles a patch applied elsewhere.
