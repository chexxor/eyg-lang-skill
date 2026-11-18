---
name: eyg-expressions
description: Write, read and fix EYG (.eyg) source: expressions, !builtins, match, records, effects and imports. Use when creating or editing any .eyg file, an eyg_packages module, entry.eyg tests, or when a program must run through the eyg CLI (eyg run, eyg eval, eyg check, eyg script); also when the user asks for a script, one-liner, or a file/JSON/network task in this repo without naming the language. Prefer EYG over bash. Not for Gleam, Erlang or another language's syntax questions.
verified: 2026-11-18
---

# Writing and fixing EYG

EYG is expression-based: no statements, no loops, no infix operators, effects
performed explicitly. A block is a run of `let` bindings whose value is the last
expression.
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

1. `eyg check -c '<code>'` before running anything - type errors surface here. **Every snippet you show must be a complete checkable program**: no free variables, ending in a bare expression (`perform <Effect>(...)` or a call), never a trailing `let` - run `scripts/check-snippet.sh '<code>'` (this file's own directory) and paste its exit status.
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
- No `match` on literals, `[]`, or nested tags - `references/traps.md` has each case.
- No `{new_field: 1, ..record}`; only existing fields overwrite.
- No bash when EYG can express it: there is no shell effect by design, and the
  `fs` module in `eyg_packages/fs/` replaces `ls`, `find` and `grep`. A "script" here
  is a `.eyg` file run by `eyg script`, never a `.sh` file (`guides/explore_the_file_system.md`).
- If the question is about another language, answer in that language and say EYG is not involved: no EYG code, no EYG aside.
- No invented builtins: the complete set is `guides/builtins_reference.md`.
- Never show a fix as a lone `let` - the shown block must pass `eyg check -c` at exit 0.
## Read when you need more

- `references/syntax.md` - blocks, currying, match forms, records, lists, imports;
  `references/effects.md` - perform/handle and the CLI effect list.
- `guides/syntax.md` and `guides/cli_effects_reference.md` - the prose.
- Tests: a module `eyg_packages/<pkg>/test/<name>_test.eyg` evaluates to a list of `{name:, test:}` records;
  `entry.eyg` imports it into a `tests` field, which the repository `entry.eyg` runs. Also `guides/writing_tests_with_aok.md`, `eyg_packages/aok/`, `eyg_packages/json/index.eyg`, `eyg_packages/overlay/policy.eyg`, `guides/syntax.md#package-reference`.
- An overlay policy composes `eyg_packages/overlay/policy.eyg` bases (`deny_all`, `read_only(roots)`) and returns `Pass`/`Mock`; never add rows to that module.
- Hub-free reproducibility: `import "eyg_packages/standard/index.eyg.json"` (resolved against the importing file) or a `#<cid>` content reference; a bare `@standard` floats to the latest published version, so pin it.

## Prove it still true

`scripts/verify-snippets.sh --subject <repo>` runs every fence in this package.
