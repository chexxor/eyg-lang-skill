---
id: lab.workspace
type: entity
owner: delegate
status: current
verified_at: 2026-11-28
verify: "grep -q '\"name\": \"eyg-lang-skill\"' package.json && grep -q 'eyg-lang-skill' README.md && grep -q 'eyg-lang-skill' AGENTS.md && grep -q 'eyg-lang-skill' BACKLOG.md && test -d fixtures/d6752f1"
confidence: high
sources: [package.json, README.md, BACKLOG.md, CHANGELOG.md]
supersedes: null
superseded_by: null
---

# The package is named for the language, not the harness

`package.json` `name` is `eyg-lang-skill`, and `README.md`, `AGENTS.md` and `BACKLOG.md` all name
the package that way (`@measured 2026-11-27: `grep -c 'eyg-lang-skill' package.json README.md
AGENTS.md BACKLOG.md` prints 1 in each). The old name, `pi-eyg-expressions`, described the harness
instead of the thing the package teaches, which is the wrong identity for a skill meant to be used
by any model in any harness.

The directory is now `~/Git/eyg-lang-skill` (`@measured 2026-11-28`, where `pwd` matches the package
name), and the rename left one loose end: `fixtures/d6752f1` is a detached worktree of `~/Git/eyg-lang`, and
that repository still lists the worktree at the old path as *prunable* until
`git -C ~/Git/eyg-lang worktree repair ~/Git/eyg-lang-skill/fixtures/d6752f1` runs. The fixture gates
pass anyway (`git -C fixtures/d6752f1 status --porcelain` prints 0 lines, `@measured 2026-11-28`), so
the repair is a loose end, not a breakage. `BACKLOG.md` B5 carries it with its trigger.

Renamed 2026-11-18 from `~/Git/eyg-skill-lab`. One thing had to be re-pointed: the fixture
`fixtures/d6752f1` is a detached worktree of `~/Git/eyg-lang`, and a plain `mv` leaves its
gitdir pointer at the old path, so `git -C ../eyg-lang worktree repair <new path>` ran
afterwards and `worktree list` now resolves the fixture under the new name. Historical run
records still print the old absolute path inside their `fixture.txt` and `.log` files; a
record describes the run that was taken, not the directory that holds it.

`BACKLOG.md` is the parking list. Every item names a trigger and a cost, which is what makes a
deferred item findable: an item without both is lost, not parked.

## Not this

Not the subject: an eval arm measures a detached fixture worktree of the language repository
(`fixtures/d6752f1`), not this workspace. Not the language repository either - it holds no copy of
this skill, and only two things here reach it: the fixture's git metadata and the world-model CLIs
run with `--root .` (BACKLOG item B4 names that dependency and the vendoring that removes it).
