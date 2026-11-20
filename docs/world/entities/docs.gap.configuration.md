---
id: docs.gap.configuration
type: entity
owner: delegate
status: current
verified_at: 2026-11-20
verify: "grep -q 'pi-simple-world-model' .pi/settings.json && test -e .pi/../pi-simple-world-model && ! test -e ../pi-simple-world-model"
confidence: high
sources: [.pi/settings.json, pi-simple-world-model/package.json, docs/guides/reference.md]
---

# The gap: nothing says what the workspace configures for a session

No page states the configuration a session in this tree gets. This claim carries the two facts a
reader needs before editing anything.

## What is true today

- `.pi/settings.json` declares `"packages": ["../pi-simple-world-model"]`. That path resolves
  against the settings file's own directory, so it names this tree's `pi-simple-world-model/`.
  From the repository root the same path does not exist: `test -e .pi/../pi-simple-world-model` is
  true and `test -e ../pi-simple-world-model` is false. Resolve it from the file, never from the root.
- The declared package is version `1.0.0` in `pi-simple-world-model/package.json`, and it is the copy
  this workspace vendors rather than a shared package. `ADR-002-world-model-tool-vendored` records
  why a copy was chosen.
- Two copies of one tool drift invisibly. `BACKLOG.md` B4 keeps that open, and names publishing as
  the resolution when a third workspace wants the tool.
- The workspace owns no session-level configuration here. The user's own `~/.pi/agent/settings.json`
  (outside this repository) decides compaction and providers; changing it is not a workspace edit.

## Not this

- It is not a settings reference. pi's own documentation owns the schema of `.pi/settings.json`.
- It does not authorize an edit of `.pi/settings.json`: that file decides which tools a session gets,
  and the workspace escalates that change to the operator.
- It does not describe the user's home configuration. Only this repository's files are its sources.
