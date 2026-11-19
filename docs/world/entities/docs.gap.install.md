---
id: docs.gap.install
type: entity
owner: delegate
status: current
verified_at: 2026-11-19
verify: "grep -q '\"skills\":' package.json && grep -q './CHANGELOG.md' package.json && [ -z \"$(git remote -v)\" ]"
confidence: high
sources: [package.json, .pi/settings.json, docs/guides/start-here.md]
---

# The gap: no page says how this package reaches a session

No page today tells a reader what an installed session gets, or how the package gets there.
This claim carries the facts that a future page must not contradict.

## What is true today

- `package.json` declares `"skills": ["./skills"]` and `"changelogPath": "./CHANGELOG.md"`, so an
  installed copy contributes `skills/eyg-expressions/` to a session and reads `CHANGELOG.md` for
  the version note.
- The package is not published. `git remote -v` prints nothing here, and `BACKLOG.md` B5 names the
  signatory and the administrator grant the operator holds.
- The mechanism used in this tree is a project declaration: `.pi/settings.json` lists packages whose
  paths resolve relative to that file. `docs/gap.configuration` carries that rule.
- The pi harness documents `pi install npm:...` and `pi install git:...` forms; neither has been run
  for this package, so no install command for it is claimed as working.

## Not this

- It is not an install guide. `docs/guides/start-here.md` gives the steps that are true today, and
  says which steps are unverified.
- It does not own the publishing decision. `BACKLOG.md` B5 and its operator grant own that.
- It does not claim `pi install npm:pi-eyg-expressions` works; no such publish has happened, and an
  unpublished package has no npm address to install from.
