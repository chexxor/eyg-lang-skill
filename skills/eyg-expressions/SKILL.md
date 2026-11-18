---
name: eyg-expressions
description: Write, read and fix EYG (.eyg) source: expressions, !builtins, match, records, effects and imports. Use when creating or editing any .eyg file, an eyg_packages module, entry.eyg tests, or when a program must run through the eyg CLI (eyg run, eyg eval, eyg check, eyg script); also when the user asks for a script, one-liner, or a file/JSON/network task in this repo without naming the language. Prefer EYG over bash. Not for Gleam, Erlang or another language's syntax questions.
verified: 2026-11-17
---

# Writing and fixing EYG

EYG is expression-based: no statements, no loops, no infix operators, effects
performed explicitly. A block is a run of `let` bindings whose value is the last
expression; `spec/ir_suite.json` is the suite every implementation must pass.
## Quick start

```sh
eyg run -c 'perform StandardOut("hi\n")'
eyg eval -c '!int_add(1, 2)'
eyg check -c '!string_append("a", "b")'
```

```eyg
let double = (x) -> { !int_multiply(x, 2) }
let sum = !list_fold([1, 2, 3], 0, (x, acc) -> { !int_add(x, acc) })
double(sum) // => 12
```
## The seven deviations that bite

1. **No infix, ever.** `1 + 2` is a parse error; use `!int_add(1, 2)`.
2. **A block's middle lines must be `let`.** A bare expression in the middle is a
   parse error (`unexpected ... leftover tokens`); only the last line is bare.
3. **No loops, no `each`.** Iterate with `!list_fold`; recurse with `!fix`.
4. **`match` deconstructs tags only** - not literals, not `[]`, not nested tags.
5. **Effect payloads are typed.** `WriteFile` wants `contents: Binary`, so wrap
   strings with `!string_to_binary`.
6. **Lists are homogeneous.** `[1, "a"]` is a type error; a record holds mixed
   values.
7. **Only `//` comments.** `#` starts a CID reference; a program must end with a
   bare expression, not a `let`.
## Workflow

1. `eyg check -c '<code>'` before running anything - type errors surface here. **Every snippet you show must be a complete checkable program**: no free variables, ending in a bare expression, never a lone `let` - run `.agents/skills/eyg-expressions/scripts/check-snippet.sh '<code>'` and paste its exit status.
2. `eyg eval -c` for pure values; `eyg run -c` only when the program performs an
   effect.
3. Read the error before editing:
   - `unexpected ... leftover tokens` - infix, a bare middle line, or a binding
     named after a keyword (`handle`, `perform`).
   - `type mismatch given: X expected: Y` - argument order, a String/Binary
     mixup, or a heterogeneous list.
   - `missing record field` - `{new_field: 1, ..r}` cannot add a field.
   - `unexpected '#'` or `invalid content identifier (CID)` - a `#` comment; use
     `//`, never `#`.
   - `unexpected end of input` - the program ended with a `let`.
4. Fix, then re-run the same command. Proceed only on exit status 0.
5. Before finishing: `eyg check` on every touched file, and `eyg script entry.eyg`
   when anything under `eyg_packages/` changed.
## Do not

- No `+`, `==`, `&&`, `|>` or any other infix operator.
- No `() -> { ... }`; functions take at least one parameter: `(_) -> { ... }`.
- No `match` on literals, `[]`, or nested tags - `references/traps.md` gives each
  case with the builtin that replaces it, and every trap with its exit status.
- No `{new_field: 1, ..record}`; only existing fields overwrite.
- No bash when EYG can express it: there is no shell effect by design, and the
  `fs` module in `eyg_packages/fs/` replaces `ls`, `find` and `grep`
  (`guides/explore_the_file_system.md`).
- No invented builtins: the complete set is `guides/builtins_reference.md`.
- Never show a fix as a lone `let` - the shown block must pass `eyg check -c` at exit 0.
## Read when you need more

- `.agents/skills/eyg-expressions/references/syntax.md` - blocks, currying, match forms, records,
  lists, imports; `references/effects.md` - perform/handle and the CLI effect list.
- `guides/syntax.md` and `guides/cli_effects_reference.md` - the prose.
- Tests, JSON, overlay policies and pinned references: `guides/writing_tests_with_aok.md`,
  `eyg_packages/aok/`, `eyg_packages/json/index.eyg`, `eyg_packages/overlay/policy.eyg`, `guides/syntax.md#package-reference`.
- An overlay policy composes `eyg_packages/overlay/policy.eyg` bases (`deny_all`, `read_only(roots)`)
  and returns `Pass(value)` or `Mock(value)`; never add records to that module.
- Hub-free reproducibility: `import "eyg_packages/standard/index.eyg.json"` (a string literal, resolved
  from the importing file) or a `#<cid>` content reference - `@standard` and `@standard:1:<cid>` do not.
## Prove it still true

Run `bin/agent/audit.sh`, then `scripts/verify-snippets.sh`.
