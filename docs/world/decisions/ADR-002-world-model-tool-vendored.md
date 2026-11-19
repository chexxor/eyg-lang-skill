---
id: ADR-002-world-model-tool-vendored
type: adr
owner: delegate
status: accepted
verified_at: 2026-11-19
verify: "test -f pi-simple-world-model/package.json && test -f pi-simple-world-model/bin/world_lint.mjs && grep -q 'pi-simple-world-model' .pi/settings.json"
confidence: high
sources: [.pi/settings.json, pi-simple-world-model/package.json, pi-simple-world-model/README.md, ../eyg-lang/docs/world/decisions/ADR-001-world-model-import.md, BACKLOG.md]
supersedes: null
superseded_by: null
---

# The world-model tool is vendored into this workspace

## Context

Every gate of this workspace was `node ../eyg-lang/pi-simple-world-model/bin/world_*.mjs --root .`
until 2026-11-18: three commands, one sibling repository. Renaming or moving either
repository breaks all three at once, and the fixture worktree in this workspace already
proved the cost of a rename - it needed `git -C ../eyg-lang worktree repair <new path>`
(`docs/world/traps.md` trap-14). The language repository records the same trade-off in
its own `ADR-001-world-model-import`: a workspace carries a copy of the tool rather than a
declaration of a path into another workspace.

## Decision

`pi-simple-world-model/` is a copy inside this workspace, declared with
`pi install ./pi-simple-world-model -l`, which writes `.pi/settings.json` as
`"packages": ["../pi-simple-world-model"]`. That path is relative to the `.pi` directory, so
it names this workspace's own copy; a clone of this repository has the gate without the
language repository beside it.

## Consequences

- **For**: the three gate commands run from this root with no `--root` and no `../`; the
  `world_model` tool, the `project-world-model` skill and the tier-0 injection are
  registered here (`pi --world-model-check` exits 0, 0.92 s wall `@measured 2026-11-18`).
- **Against**: two copies of one tool drift invisibly, exactly as the two copies the language
  repository already carries. Nothing here proves they agree.
- **Revisit trigger**: a third workspace wanting the same tool, or the first real fix to the
  tool - then it is published as an npm or git package and both workspaces declare it.
