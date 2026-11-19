---
name: note-keeping
description: How to use notes/ instead of agent memories - when to write a note, what frontmatter it needs, and when to delete it. Use at the start and end of any non-trivial task.
verified: 2026-11-18
---

# Notes, not memories

Persistent agent memories are forbidden here. The record of decisions is `notes/`, and the
record of what is true about this workspace is `docs/world/`. Keep them apart:

- a **note** is a trade-off the code cannot show: why one option was chosen over another,
  a constraint found by experiment, something that surprised you.
- a **world claim** is a fact with a command that proves it still holds. It lives in
  `docs/world/` and carries `verify:`. If you can write the check as a command, it is a
  claim or a test, not a note.

## Frontmatter, required
```markdown
---
name: short slug
description: one sentence
date: YYYY-MM-DD
---
```

## Write a note only when
- a design trade-off was made and the reasoning is not visible in the code;
- a non-obvious constraint was discovered by experiment (a rejected eval-case premise
  belongs in a note, not in the case set);
- something would surprise the next reader.

## Never
- duplicate `README.md`, `BACKLOG.md`, `evals/measured.md` or a `docs/world/` claim;
- record a fact a test or a `verify:` command already states;
- leave a note you have not re-verified.

## Style reference
`notes/eyg-expressions-skill.md`.

## At the end of a session
For each note you touched: still true - keep it and update `date:`; fixed by a test or a
code change - delete it; not read or edited in 90 days and no longer load-bearing - delete
it. A note that goes stale silently is worse than no note: the product's snippets are kept
fresh by `scripts/verify-snippets.sh`, a note is not.
