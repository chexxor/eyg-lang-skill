---
id: lab.workspace
type: entity
owner: delegate
status: current
verified_at: 2026-11-20
verify: "grep -q '\"name\": \"pi-eyg-expressions\"' package.json && grep -q 'pi-eyg-expressions' README.md && test -f BACKLOG.md"
confidence: high
sources: [package.json, README.md, BACKLOG.md, CHANGELOG.md]
supersedes: null
superseded_by: null
---

# The workspace is named like a pi package

The directory is `~/Git/pi-eyg-expressions` and `package.json` carries the same `name`, which is
how the other pi packages in this home are named (`pi-eyg-codemode`, `pi-durable-harness`). A
workspace named for what it holds rather than for the experiment inside it is a workspace a
publisher can hand out without a rename step.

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
