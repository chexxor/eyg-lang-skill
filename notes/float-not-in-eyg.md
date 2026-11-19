---
name: float-not-in-eyg
description: Why the product states that EYG has no decimal literal instead of staying silent, what wording was chosen, and which alternatives were rejected.
date: 2026-11-19
---

# EYG has no Float, and the product now says so

The fact is measured, not remembered (2026-11-19, `eyg check -c` in `fixtures/d6752f1`):
`let half = 1.5` answers `unexpected `.` at position 12`, `[1.0]` answers `unexpected `.` at
position 2`, and `!float_parse("1.5")` answers `missing variable '!float_parse'`. `guides/builtins_reference.md`
names no Float builtin; `guides/syntax.md` lists Integers as the only number literal;
`guides/json.md` states "EYG does not support parsing floats".

The trade-off is what to advise, and that is the part the language does not state. Three options
were considered and two rejected:

- **say nothing** (what shipped until today) - rejected: silence is what let a model invent `[1.0]`
  and then "fix" the parse error by changing types, which is the trap the row exists to prevent.
- **propose a decimal type** - rejected: that is a change to `spec/` and to the parser in
  `~/Git/eyg-lang`, out of scope here (the goal contract names `spec/**` out of scope; an EYG
  effect change is an escalation, not an edit).
- **ship the negative fact plus the integer idiom** - taken: state that there is no decimal
  literal, then name the two operations the language already has - `!int_divide` truncates
  (`spec/evaluation/builtins_suite.json` calls `!int_divide(8, 3)` "integer division rounds down",
  and today `!int_divide(150, 100)` answers `Ok(1)`), and `!int_parse("2.0")` answers `Error({})`,
  so text that looks like a decimal is rejected rather than silently truncated.

Wording is a language-surface decision, so it was drafted from `spec/` and the guides (read-only
in the fixture) and the operator confirmed it before the commit landed: **accepted as drafted, minus
the inline `spec/evaluation/builtins_suite.json` citation in the skill text** - a skill says what to
write, these records say why it is true. The `guides/syntax.md` and `guides/json.md` pointers were
kept, because the CLI resolves them and a model can follow the hop. The measured answers (`!int_divide(8, 3)`
-> `Ok(2)`, `!int_divide(150, 100)` -> `Ok(1)`) stayed in the skill text: behaviour is actionable,
the file path that proves it is not. A `Do not` bullet in `references/traps.md`
names `Float` and `!float_parse` because those are the spellings a model invents when it has seen
Gleam or Elixir, not because either file says they exist.
