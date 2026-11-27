# CHANGELOG

## 0.1.1 - 2026-11-27, the name names the language, not the harness

- `package.json` `name` is now `eyg-lang-skill` (was `pi-eyg-expressions`), and `README.md` and
  `AGENTS.md` open with the same string. A name that starts with the harness reads as a harness
  extension; a name that starts with the language is findable by anyone searching for EYG, in any
  harness. `keywords` gained `agent-skills`, `agentskills` and `language`; the `pi-package` keyword
  that makes a package eligible for the pi gallery is unchanged.
- Version moved `0.1.0` -> `0.1.1` because the package's identity changed, not its behaviour.
- The directory is still `~/Git/pi-eyg-expressions`. Renaming it moves the fixture worktree's gitdir
  pointer and needs `git -C ~/Git/eyg-lang worktree repair <new path>/fixtures/d6752f1`, so it is
  `BACKLOG.md` B5's step, done when the session is closed. Records under `evals/runs/` keep the old
  absolute path in their `fixture.txt` and `.log` files: a record describes the run taken, not the
  directory that now holds it.

## 0.1.0 - 2026-11-18, second cut the same day

- The workspace is now `~/Git/pi-eyg-expressions` (was `~/Git/eyg-skill-lab`); `package.json` `name`
  is `pi-eyg-expressions`, the pi-package naming the other packages in this home use.
- `references/traps.md` grew a row for a pipe written before a second match arm (`unexpected '->'`;
  later arms are lines, `|` marks the else branch), shipped as an executed fence pair - the package
  gate is now 59 fences, 0 failed, 6.43 s wall.
- Three more eval cases on disk (`11-two-match-arms`, `12-no-type-annotations`,
  `13-conditional-is-match`), approved by the operator but re-derived: shadowing a name checks 0 and
  a Float literal does not parse, so neither was a trap. Their scoring rules are proven offline,
  not by a model request (`evals/runs/new-case-rules-selftest-2026-11-18/`); no sweep has asked them.
- `BACKLOG.md` carries the G6 delta gate the operator accepted as a measured FAIL, plus six other
  deferred items, each with a trigger and a cost.

## 0.1.0 - 2026-11-18

First cut of the `eyg-expressions` skill: SKILL.md within the 80-line budget, three
promoted rules (complete programs, overlay policy composition, hub-free reproducibility),
three one-level-deep references, two scripts, ten eval cases, and measured no-skill vs
with-skill scores on two providers with the FAIL verdicts stated.
