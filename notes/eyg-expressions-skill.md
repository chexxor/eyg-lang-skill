---
name: eyg-expressions-skill
description: Why the skill carries traps as executed fences, why overflow goes to references/, which eval-case premises were rejected, and why the always-loaded layer is copied into this workspace.
date: 2026-11-18
---

# The eyg-expressions skill, as measured from its own package

`eyg-write` said "everything is an expression" and pointed at the guides; it did not carry
the traps, and a model that reads a pointer follows it only when nothing cheaper is in the
way. `eyg-expressions` carries the traps as **executed** fences (a wrong shape next to the
right one, each checked by the package's `scripts/verify-snippets.sh --subject <fixture>`),
at the cost of being longer than one page. Three decisions came out of that.

## One skill, not two

Two skills whose descriptions both fire on "write a `.eyg` file" make routing a coin toss.
`eyg-write` was deleted in the same change; its unique facts (the `file_resolution.md`
pointer, structural typing) moved into `skills/eyg-expressions/references/syntax.md`.

## Overflow goes to references/, not over the budget

The body of `SKILL.md` stays at 80 lines (`skills/eyg-expressions/SKILL.md` is 79 as
measured 2026-11-18); the detail lives one hop away in `references/syntax.md`,
`references/effects.md`, `references/traps.md`. Every fence in all four files is executed
against a fixture of the language at a named commit, which is the only thing keeping a
reference from drifting into fiction - a prose reference that is not executed is a guess
wearing frontmatter.

## Rejected case premises are recorded, not retried

Three eval-case premises were run in the fixture on 2026-11-18 and turned out not to be
traps, so the cases that replaced them are cases 11/12/13:

- a shadowing case (`let x = 1` then `let x = 2`) checks 0: shadowing is allowed, so it is
  not a trap;
- a `List(Float)` case is inexpressible: `1.5` answers `unexpected '.'` and no builtin in
  the subject's `guides/builtins_reference.md` names a Float, so "give me a decimal" has no
  direct answer at all (`BACKLOG.md` B3 keeps that open as a language-surface question to
  escalate, not a wording to invent);
- a nested-tag else clause written with a comma still answers `unexpected ','`, so the
  wording of that row was already right.

## The always-loaded layer is copied into this workspace, not shared

`AGENTS.md`, `notes/`, `.agents/skills/{eyg-run,note-keeping}` and `pi-simple-world-model/`
are copies of the language repository's, edited to this tree in the same commit; the world
model gate is run from inside this workspace. Reason: a session opened here to finish the
shipping work must not read the language repository's facts (its gate list names `eyg
script entry.eyg`, `bin/agent/gate.sh` and `packages/**`, none of which exist here) and an
eval arm must not be able to read either the skill or the library. A declaration that points
into another workspace makes the two trees drift invisibly and breaks the moment either is
renamed - the fixture worktree needed `git -C ../eyg-lang worktree repair <new path>` after
the 2026-11-18 rename for exactly that reason (`docs/world/traps.md` trap-14). The
skills that do not apply here are not ported: `gleam-gate`, `snapshot-review`,
`effect-change`, `eyg-test`, `fork-sync`.

## The one place the subject's guide disagrees with the CLI

`guides/syntax.md` in the subject said `{..record}` is invalid; the CLI accepts it:

```sh
cd fixtures/d6752f1 && eyg eval -c 'let r = {a: 1}
{..r}'      # exit 0, prints {a: 1}
```

The guide line was the bug and is fixed there (`guides/syntax.md:244`, 2026-11-17). `eyg
check` on a standing `todo` answers `code incomplete` (exit 1) while `eyg parse` accepts it,
which is why the verifier has an `eyg-parse` fence.

## scripts/check-snippet.sh finds the CLI itself

A script that calls a bare `eyg` answers `check=127` under a PATH that hides the CLI - a
refusal indistinguishable from a real syntax failure, so the rule the script exists to
enforce looks enforced when it was not. The script resolves the CLI itself and prints which
one it used (`command -v eyg` first, else `$HOME/.local/bin/eyg`, else exit 127 with a
message). Verified today with `PATH=/usr/bin:/bin`: still `check=0 eval=0 run=0`, exit 0.

Scores in `evals/measured.md` are NOT re-measured against this version: the `out10` arms
ran the pre-fix script, whose `command not found` refusal is visible in those answers.
