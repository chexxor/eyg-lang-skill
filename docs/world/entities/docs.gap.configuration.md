---
id: docs.gap.configuration
type: entity
owner: delegate
status: suspect
verified_at: 2026-11-28
verify: "grep -qF '\"..\"' .pi/settings.json && grep -q pi-context-budget .pi/settings.json && grep -q 20480 .pi/settings.json && grep -q npm:pi-goal-x $HOME/.pi/agent/settings.json && grep -q 'strata-server/qwen3.8-flash-next-iq3_xxs' $HOME/.pi/agent/settings.json && ! grep -q strata-server .pi/settings.json && grep -q enforce $HOME/.pi/agent/context-budget.json && grep -q 'Git/eyg-lang-skill' $HOME/.pi/agent/context-budget.json && test -e .pi/../pi-simple-world-model && ! test -e ../pi-simple-world-model"
confidence: high
sources: [.pi/settings.json, docs/world/decisions/ADR-006-project-packages-not-declared-here.md, docs/world/entities/lab.package-self-installed.md, docs/world/traps.md, docs/guides/reference.md, BACKLOG.md]
supersedes: null
superseded_by: null
---

# The gap: nothing says what the workspace configures for a session

No page states the configuration a session in this tree gets. This claim carries the facts a
reader needs before editing anything. Both halves are stated here: the half this repository owns,
and the half that lives in `~/.pi/agent/`, which this claim's `verify:` reads and nothing in this
tree writes.

## What this tree declares

- `.pi/settings.json` declares `"packages": ["../pi-simple-world-model", "npm:@woksin/pi-context-budget", ".."]` -
  three entries, not two. The third is the one line `pi install . -l` writes at this root: the path
  from that file to this repository root, the same form the first entry uses. `lab.package-self-installed`
  measures what it contributes - one skill, no extension, no prompt template.
- That first path resolves against the settings file's own directory, so it names this tree's
  `pi-simple-world-model/`. From the repository root the same path does not exist:
  `test -e .pi/../pi-simple-world-model` is true and `test -e ../pi-simple-world-model` is false.
  Resolve it from the file, never from the root.
- The declared world-model package is version `1.0.0` in `pi-simple-world-model/package.json`, and it is
  the copy this workspace vendors rather than a shared package. [`ADR-002-world-model-tool-vendored`](../decisions/ADR-002-world-model-tool-vendored.md)
  records why a copy was chosen.
- Two copies of one tool drift invisibly. `BACKLOG.md` B4 keeps that open, and names publishing as
  the resolution when a third workspace wants the tool.
- The second package is the context-handoff extension. `pi install npm:@woksin/pi-context-budget --local`
  put it in this tree on 2026-11-20; the installed copy lands under `.pi/npm/`, which `.gitignore`
  line 14 keeps out of git, so a fresh clone runs that install before it gets the tool.
- The same file carries a compaction override for one model, `reserveTokens` 20480 and
  `keepRecentTokens` 24000, keyed `strata/qwen3.8-flash-next-iq3_s` - the loopback provider. It is
  a workspace knob; the model's window is not. A session opened here today runs a different
  provider and model, so this file's 20480 is not the number in force; see trap-27 below.

## The session-level half, re-read 2026-11-27 at 22:27 UTC

The numbers in this half are recalibrated by the handoff extension on the operator's machine, so
they move between visits: the override for `strata-server/qwen3.8-flash-next-iq3_xxs` was 26214 on
2026-11-24, 40960 at 15:20 on 2026-11-27 and 20836 at 22:27 the same day. That is why this claim's
`verify:` greps the KEYS and the mode, never a number: a command that greps a number the host
rewrites goes red on its own and makes the whole gate red for a reason this repository cannot fix.

Three files live in `~/.pi/agent/`. This claim reads them; the reason their names were not pasted
into the tracked file is [`ADR-006-project-packages-not-declared-here`](../decisions/ADR-006-project-packages-not-declared-here.md).

- `~/.pi/agent/settings.json` declares five packages: `npm:pi-deepinfra`, `npm:awesome-pi-themes`,
  `npm:pi-goal-x`, `npm:@mjakl/pi-kagi-api`, `npm:@woksin/pi-context-budget`. The last is also
  declared here, so it is the only one a fresh clone gets back; the other four exist here only
  because of this operator's home file. The same file carries `defaultProvider strata-server` and
  `defaultModel qwen3.8-flash-next-iq3_xxs`, and the compaction override that is in force for that
  pair: `reserveTokens` 20836 and `keepRecentTokens` 24000. There are eleven model overrides there
  now, spread over `strata/`, `strata-server/`, `strata2/` and `llama.cpp/`; the global compaction is
  32000 and 16000 with `enabled` true (`@measured 2026-11-27`, read with `grep -n reserveTokens`).
- `~/.pi/agent/context-budget.json` is `mode enforce` and its `enforceCwds` names
  `/home/chexxor/Git/eyg-lang-skill`, so the handoff budget applies to sessions opened here. The
  rename left the dead `/home/chexxor/Git/pi-eyg-expressions` entry in that list until it was
  replaced on 2026-11-28 (`@measured 2026-11-28`, `grep -n Git/eyg-lang-skill` on that file). For
  `strata-server/qwen3.8-flash-next-iq3_xxs` the main budget is `soft` 81264, `handoff` 91750,
  `hard` 102236, `minProgress` 25000, and the subagent budget is 48758, 55050, 61341 and 15000.
  Globally there: main 90000, 120000, 150000, 40000 and subagent 60000, 80000, 110000, 20000, with
  `keepRecentTokens`, `maxHandoffsPerSession`, `idleMinutes` and `idleMinTokens` set in the same file.
- `~/.pi/agent/models.json` gives each provider's `maxTokens`: 24576 for the `strata-server` model
  and 32768 for the `strata` one. The window is not in that file; it comes from the server. `GET /health`
  printed `max_context` 131072 on the LAN server and 204800 on the loopback server, `@measured 2026-11-24`,
  0 model requests. The handoff at 91750 sits under both windows.

## The cost of restating this claim

- Bytes: `wc -c docs/world/entities/docs.gap.configuration.md` reads 6,202 today, against 2,877
  before this restatement, so the session-level half and the drift fix added 3,325 B `@measured 2026-11-24`.
- Tokens: at the 2026-11-23 paste-method ratios that is 2,280 tokens at the 2.72 B/token shape and
  4,219 at the 1.47 B/token shape, so the page costs a reader 2.3k-4.2k tokens and the added half
  costs 1.2k-2.3k. One tokenizer only: this host's 3-bit Qwen3.8-Flash-Next, floor 492, paste method.
  Any other provider's figure is a different number and stays UNVERIFIED from here.
- Nothing here loads this page by default: the always-loaded layer is `AGENTS.md`, and this page is
  opened on demand. That is why the restatement costs a reader, and not every session here.

## Not this

- It is not a settings reference. pi's own documentation owns the schema of `.pi/settings.json`.
- It does not authorize an edit of `.pi/settings.json` or of `~/.pi/agent/settings.json`: both decide
  which tools a session here gets, and the workspace escalates that change to the operator. `ADR-006`
  and `BACKLOG.md` B12 own that escalation; the 2026-11-20 edit was made on the operator's instruction.
- It is not the steps a human types: those live in [docs/guides/how-to.md](../../guides/how-to.md).
