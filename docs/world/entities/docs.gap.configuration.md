---
id: docs.gap.configuration
type: entity
owner: delegate
status: current
verified_at: 2026-11-21
verify: "grep -q pi-simple-world-model .pi/settings.json && grep -q pi-context-budget .pi/settings.json && python3 -m json.tool .pi/settings.json | grep -q 20480 && test -e .pi/../pi-simple-world-model && ! test -e ../pi-simple-world-model"
confidence: high
sources: [.pi/settings.json, pi-simple-world-model/package.json, docs/guides/reference.md, BACKLOG.md]
---

# The gap: nothing says what the workspace configures for a session

No page states the configuration a session in this tree gets. This claim carries the facts a
reader needs before editing anything. The half that lives in this repository is now stated here;
the half that lives in your home directory stays outside every gate here.

## What is true today

- `.pi/settings.json` declares `"packages": ["../pi-simple-world-model", "npm:@woksin/pi-context-budget"]`.
  That first path resolves against the settings file's own directory, so it names this tree's
  `pi-simple-world-model/`. From the repository root the same path does not exist:
  `test -e .pi/../pi-simple-world-model` is true and `test -e ../pi-simple-world-model` is false.
  Resolve it from the file, never from the root.
- The declared world-model package is version `1.0.0` in `pi-simple-world-model/package.json`, and it is
  the copy this workspace vendors rather than a shared package. `ADR-002-world-model-tool-vendored`
  records why a copy was chosen.
- Two copies of one tool drift invisibly. `BACKLOG.md` B4 keeps that open, and names publishing as
  the resolution when a third workspace wants the tool.
- The second package is the context-handoff extension. `pi install npm:@woksin/pi-context-budget --local`
  put it in this tree on 2026-11-20; the installed copy lands under `.pi/npm/`, which `.gitignore`
  line 14 keeps out of git, so a fresh clone runs that install before it gets the tool.
- The same file carries a compaction override for this host's model, `reserveTokens` 20480 and
  `keepRecentTokens` 24000. pi starts its own compaction once context passes the model's context
  window minus that reserve, so the reserve is a workspace knob and the window is not.
- Session-level thresholds still live outside this tree. The context budget config sits in
  `~/.pi/agent/context-budget.json` and the model's context window in `~/.pi/agent/models.json`.
  No command in this repository re-checks either file, which is why `BACKLOG.md` B12 stays open.

## Not this

- It is not a settings reference. pi's own documentation owns the schema of `.pi/settings.json`.
- It does not authorize an edit of `.pi/settings.json`: that file decides which tools a session gets,
  and the workspace escalates that change to the operator. The 2026-11-20 edit was made on the
  operator's instruction, and the rule stands for the next one.
