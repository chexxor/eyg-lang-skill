---
id: docs.gap.install
type: entity
owner: delegate
status: current
verified_at: 2026-11-27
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
- A local-path install works and is recorded: from a scratch workspace, `pi install ./pkg --local`
  exits 0 in 0.31 s and `pi list --approve` names the package
  (`evals/runs/skill-loading-2026-11-20/14-install-multi-harness.txt`).
- The pi harness documents `pi install npm:...` and `pi install git:...` forms; neither has been run
  for this package, because nothing is published. They stay UNVERIFIED, so this gap is not closed.

## Not this

- It is not an install guide. The steps a human types are in `docs/guides/how-to.md` under
  "Install the skill into a harness", and `lab.install` owns the path table they lean on.
- It does not own the publishing decision. `BACKLOG.md` B5 and its operator grant own that.
- It does not claim `pi install npm:eyg-lang-skill` works; no such publish has happened, and an
  unpublished package has no npm address to install from. The name an npm publish would use is
  `eyg-lang-skill` (`package.json` `name`, `@measured 2026-11-27`); the npm registry has no package
  at that name today (`curl -s registry.npmjs.org/eyg-lang-skill` answers `{"error":"Not found"}`).
