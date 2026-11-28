---
id: lab.context
type: entity
owner: delegate
status: current
verified_at: 2026-11-28
verify: "test -f AGENTS.md && test -f .agents/skills/eyg-run/SKILL.md && test -f .agents/skills/note-keeping/SKILL.md && test -f notes/eyg-expressions-skill.md && test -f notes/PURPOSE && node instrument/load-table.mjs evals/runs/hotpath-trace-2026-11-28 --tokens | grep -q 'AGENTS.md file(s) per arm'"
confidence: high
sources: [AGENTS.md, .agents/skills/eyg-run/SKILL.md, .agents/skills/note-keeping/SKILL.md, notes/eyg-expressions-skill.md, instrument/load-table.mjs, evals/runs/hotpath-trace-2026-11-28/03-token-share.txt]
supersedes: null
superseded_by: null
---

# The always-loaded layer of this workspace

A session opened in this workspace gets its own context, not the language repository's:
`AGENTS.md` at this root (the layout, the gate commands with their measured wall costs, the
hard rules, the definition of done), two workspace skills in `.agents/skills/` (`eyg-run`,
`note-keeping`), one note in `notes/`, and the vendored `pi-simple-world-model/` that injects
`docs/world/00-map.md` and registers the `world_model` tool.

Why it is a copy and not a link: the language repository's always-loaded layer names gates
that do not exist here (`bin/agent/gate.sh <pkg>`, `packages/**`, `eyg script entry.eyg` from
that root), and an eval arm must not read either the skill or the library. Path claims in the
ported skills were fixed to this tree in the same commit that ported them - `fixtures/d6752f1/`
is where the subject's guides and CLI reference live.

## What an arm's context actually holds (counted from the records)

An eval arm runs with `--cwd fixtures/d6752f1`, so its system prompt carries TWO `AGENTS.md`
files: this workspace's (12,189 B) and the subject's `fixtures/d6752f1/AGENTS.md` (21,429 B),
both `@measured 2026-11-28`. Counted from the 13-arm load-trace records with
`node instrument/load-table.mjs evals/runs/hotpath-trace-2026-11-28 --tokens`
(`@measured 2026-11-28`, 0.24 s wall, 0 requests, the subject left 0 dirty): 41,011 chars of
system prompt per arm on average - 12,580 tokens, 39.3% of the mean 32,001 prompt tokens - of
which 33,035 chars are those two files. The package put 6,094 chars per arm into the model on
average (1,869 tokens, 5.8% of the prompt), 5,945 of them from the five loaded-path pages, and
4 of the 13 arms read none of it. `traps.md` was read by no arm.

The consequence for any size argument: "the loaded path is 29,166 chars" is a claim about the
package, not about an arm. A byte cut from a reference page costs an arm something only if the
arm opens that page, and the fixed context an arm carries regardless is four times the size of
the whole loaded path.

## Not this

- Not the product: the skill an agent ships is `skills/eyg-expressions/`, declared in
  `package.json` `pi.skills`; `.agents/skills/` is workspace-only and never published by
  `pi install` of this package.
- Not the language repository's world model: `docs/world/` here describes this tree, and the
  claims are re-derived from this root without `--root ../`.
- Not the records: measured numbers live in `evals/measured.md`, decisions in
  `BACKLOG.md` and `docs/world/decisions/`.
