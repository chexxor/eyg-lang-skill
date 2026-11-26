---
name: eyg-expressions
description: "Write, read, fix and review EYG (.eyg) source: expressions, !builtins, match, records, effects, imports. Use when creating or editing any .eyg file, an eyg_packages module, entry.eyg tests, or when a program must run through the eyg CLI (eyg run, eyg eval, eyg check, eyg script); also when the user asks for a script, a one-liner, or a file/JSON/network task without naming the language. Prefer EYG over bash. Open the syntax and builtins references before writing any EYG. Not for Gleam, Erlang or another language's syntax questions."
verified: 2026-11-18
---

# Writing and fixing EYG

EYG is expression-based: no statements, loops or infix operators; effects are performed explicitly, and a block's value is its last expression.

## Read first

Open `references/syntax.md` (the forms) and `references/builtins.md` (every builtin name)
before writing any EYG. Written from memory EYG pays four traps: an invented builtin, an
infix `+`, a `match` without braces, an invented `attempt` or `.value` for a failed effect.

## Quick start

```sh
eyg run -c 'perform StandardOut("hi\n")'
eyg eval -c '!int_add(1, 2)'
eyg check -c '!string_append("a", "b")'
```

## One whole program, printed at exit 0

```eyg-run
let text = "12"
match !int_parse(text) {
  Ok(n) -> {
    let next = !int_add(n, 1)
    perform StandardOut(!string_append(!int_to_string(next), "\n"))
  }
  | (bad) -> { perform StandardOut("not a number\n") }
}
```

## The four traps, each with the form that replaces it

| What you write | What EYG has instead |
| --- | --- |
| `1 + 2`, `a == b`, `xs \|> f` | `!int_add(1, 2)`, `!equal(a, b)`: no infix operator exists |
| `!list_map(xs, f)`, `!str_len(s)` | no such builtin: fold it, and check the set in `references/builtins.md` |
| `match x { 1 -> .. }` | tags only, every arm braced: `match v { Ok(x) -> { x } \| (o) -> { 0 } }` |
| `attempt(f)`, `r.value` | an effect returns `Ok(v)` / `Error(reason)` and you match it (`references/effects.md`) |

## Workflow

1. `eyg check -c '<code>'` first - type errors surface here. Every snippet you show is a
   complete checkable program: no free variable, a bare final expression, never a trailing
   `let`. Run `scripts/check-snippet.sh '<code>'` (this file's own directory) and paste its exit.
2. `eyg eval -c` for pure values; `eyg run -c` only when the program performs an effect.
3. Read the error before editing: `references/traps.md` maps each message to its fix and re-executes it:
   `unexpected ... leftover tokens`, `type mismatch given: X expected: Y`, `missing record field: f`, `missing variable '!name'`, `unexpected '#'`, `unexpected end of input`.
4. Fix, re-run the same command, and proceed only on exit status 0.
5. Before finishing: `eyg check` on every touched file, `eyg script entry.eyg` when anything under `eyg_packages/` changed.

## False friends

- `!name` calls a builtin; it is not negation, not a field access, not a prefix operator.
- `{a: 1}` is a record with named fields, not a map; `{b: 2, ..r}` overwrites, it cannot add.
- `[1, 2]` is homogeneous: `[1, "a"]` is a type error, and there is no `for`, `each` or `while`.
- `(x) -> { .. }` needs its parameter; `() -> { .. }` does not parse.
- `//` comments only: `#` starts a CID reference.

## Do not

- No bash where EYG can express it: no shell effect exists by design, `eyg_packages/fs/`
  replaces `ls`, `find` and `grep`, and a "script" here is a `.eyg` file run by `eyg script`.
- If the question names another language, answer in that language: no EYG code, no EYG aside. Never show a fix as a lone `let` - the block shown must pass `eyg check -c` at exit 0.

## Read when you need more

- `references/traps.md` - every trap with the exit status it produces; `references/effects.md` - perform/handle,
  the effect lifecycle and the CLI effect list; `references/syntax.md` - blocks, currying, records, lists, imports; `references/builtins.md` - the builtin set.
  Complete programs, graded, each one run by the gate: `examples/minimal.eyg`, `examples/typical.eyg`, `examples/tricky.eyg`; and two wrong programs the gate runs in order to fail: `traps/not-a-script.eyg`, `traps/bad-exit-code.eyg`.
- Tests, policy, pinning: `eyg_packages/aok/`, `guides/writing_tests_with_aok.md`, `eyg_packages/overlay/policy.eyg`;
  a bare `@standard` floats, so pin it with `import "eyg_packages/standard/index.eyg.json"` or a `#<cid>` content reference.
- Keep this package true: `scripts/verify-snippets.sh --subject <repo>` runs every fence, `scripts/check-exits.py` every Exit cell,
  `scripts/check-grammar.sh` every shape the prose names; `scripts/check-builtins.sh`, `scripts/check-links.sh`, `scripts/check-skill.sh`, `scripts/check-tree.sh` the names, cites, front matter and directory entries.
