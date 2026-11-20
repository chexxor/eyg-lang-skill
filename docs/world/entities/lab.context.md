---
id: lab.context
type: entity
owner: delegate
status: current
verified_at: 2026-11-20
verify: "test -f AGENTS.md && test -f .agents/skills/eyg-run/SKILL.md && test -f .agents/skills/note-keeping/SKILL.md && test -f notes/eyg-expressions-skill.md && test -f notes/PURPOSE"
confidence: high
sources: [AGENTS.md, .agents/skills/eyg-run/SKILL.md, .agents/skills/note-keeping/SKILL.md, notes/eyg-expressions-skill.md]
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

## Not this

- Not the product: the skill an agent ships is `skills/eyg-expressions/`, declared in
  `package.json` `pi.skills`; `.agents/skills/` is workspace-only and never published by
  `pi install` of this package.
- Not the language repository's world model: `docs/world/` here describes this tree, and the
  claims are re-derived from this root without `--root ../`.
- Not the records: measured numbers live in `evals/measured.md`, decisions in
  `BACKLOG.md` and `docs/world/decisions/`.
