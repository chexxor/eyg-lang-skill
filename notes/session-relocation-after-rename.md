---
name: session-relocation-after-rename
description: Why the pre-rename pi sessions were moved into the new directory key and had their recorded cwd rewritten.
date: 2026-11-28
---

# The sessions followed the directory, not the other way round

pi keys a session by the working directory it was created in:
`~/.pi/agent/sessions/--<cwd-with-slashes-as-dashes>--`. Renaming `~/Git/pi-eyg-expressions` to
`~/Git/eyg-lang-skill` therefore split the history: 13 sessions stayed under the old key and this
workspace started a fresh one.

Two ways to fix it, and the trade:

- **Leave them where they are.** `pi --resume` can reach them (Tab includes other directories), and
  `pi --session <id>` offers to fork. But `--continue` never finds them, the picker's default list is
  empty of them, and each open asks "this session's working directory no longer exists".
- **Move them and rewrite the header `cwd`** - what was done. Same tree, only the directory name
  changed, so the recorded cwd is not being falsified; it is being followed. The 13 moved headers
  each read `"cwd":"/home/chexxor/Git/pi-eyg-expressions"` before the rewrite.

Chosen for the second because the sessions belong to this tree, not to a path that no longer exists.

## What was deliberately left alone

`.ai-work/handoffs/` still prints `/home/chexxor/Git/pi-eyg-expressions` in the handoffs written by
the old sessions, and `evals/runs/**` still prints `~/Git/eyg-skill-lab` in its `fixture.txt` and
`.log` files. Both are records of runs taken in directories that existed then; rewriting a historical
path rewrites the record (AGENTS.md, "Records keep their own paths"). A resumed session has to read
those paths as "the tree that is now here".

## Undoing it

The 13 files are `2026-11-19T01-03-47-496Z_01a1f154...jsonl` (3910 messages) through
`2026-11-24T17-16-50-813Z_01a20e8f...jsonl` (1367 messages), plus ten 3-5 message probe arms, all now
in `~/.pi/agent/sessions/--home-chexxor-Git-eyg-lang-skill--`. To undo: move them back into a
directory named `--home-chexxor-Git-pi-eyg-expressions--` and set each first line's `cwd` back to
`/home/chexxor/Git/pi-eyg-expressions`. Session ids are unchanged, so nothing else has to move.
