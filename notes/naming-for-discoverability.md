---
name: naming-for-discoverability
description: Why the package is called eyg-lang-skill rather than pi-eyg-expressions, and what actually makes a skill discoverable in a harness.
date: 2026-11-27
---

# What a name can and cannot do

The package is one pi package whose product is one skill, `skills/eyg-expressions/`. Its name has to
work for three different readers at once, and each of them reads a different string:

| reader | what it actually sees | measured today |
| --- | --- | --- |
| a human on GitHub or npm | the repository / package name | `package.json` `name` is `eyg-lang-skill`; the npm registry answers `Not found` for `eyg-lang-skill`, `eyg-skill` and `eyg-agent-skills` (`curl -s registry.npmjs.org/<name>`, 2026-11-27), so none of the candidates is taken |
| the pi gallery | name, description, author, filtered by type; eligibility needs the `pi-package` keyword | `pi.dev/packages` lists packages with and without a `pi-` prefix (`modern-web-guidance`, `context-mode`, `billion-context`), so the prefix is a convention, not a requirement |
| the agent, in every harness | the skill's `name` and `description` front matter only - about 100 tokens, loaded before any task | `skills/eyg-expressions/SKILL.md` is `name: eyg-expressions`, and agentskills.io requires `name` to equal the directory name |

The one thing the repo name cannot do is make an agent use the skill. Routing happens on the
front matter. So the name's only job is to be found by a human, and `pi-eyg-expressions` failed at
that job in a specific way: it told a reader the package was for one harness, when the whole point
of the `install-skill.sh` harness table (Claude, Codex, OpenCode, `.agents/skills/`) is that the same
directory works everywhere.

## The options considered

- `pi-eyg-expressions` (the old name): correct for pi, wrong for everyone else. Rejected.
- `eyg-lang-skill` (chosen): says "the skill for the EYG language". Long enough to be unique, and it
  matches the language repository `~/Git/eyg-lang` it measures against, so a reader who finds one
  finds the other.
- `eyg-skill`: shorter and more memorable, and it is the name a person types. Declined for this cut
  because it says nothing about what EYG is, and a bare three-letter language name is easy to
  confuse with unrelated packages.
- `eyg-agent-skills`: matches the agentskills.io phrasing, but the package ships exactly one product
  skill; the plural would promise more than the tree holds.
- `eyg-expressions-skill`: the most consistent with the skill directory, and the right name if the
  package ever splits into several language skills. Declined because "expressions" names one part of
  the language, while the skill covers effects, records, imports and traps.

Decision and how to undo it in one line: `grep -rl eyg-lang-skill --exclude-dir=.git . | xargs sed -i
's/eyg-lang-skill/<new name>/g'`, then re-run `sh docs/check.sh` and `pi --world-model-check`. The
records under `evals/runs/` are deliberately not in that sweep - they are records, and rewriting a
record's path rewrites the measurement.
