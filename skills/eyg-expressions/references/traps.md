# EYG traps, each with the exit status it produces

Every row was run through the CLI on 2026-11-17. `eyg check -c '<code>'` is the
command; the exit status and the first line of the error are what you will see.

| Trap | Wrong | Right | Exit |
| --- | --- | --- | --- |
| infix operators | `1 + 2` | `!int_add(1, 2)` | 1, `unexpected '+' ... leftover tokens` |
| bare middle line | `let x = 1` then `x` then `x` | keep `x` only as the last line | 1, `unexpected 'x' ... leftover tokens` |
| zero-argument function | `() -> { 1 }` | `(_) -> { 1 }` | 1, `unexpected ')'` |
| matching a literal | `match 2 { 2 -> { 1 } }` | `match !int_compare(n, 2) { Eq(_) -> ... }` | 1, `unexpected '2'` |
| `_` as a match case | `match x { _ -> { 0 } }` | `match x { \| (_) -> { 0 } }` | 1, `unexpected '_'` |
| nested tag pattern | `Ok(Some(v)) -> { v }` | match the outer tag, then `match` inside the branch | 1, `unexpected 'Some'` |
| binding a keyword | `let handle = 1` | rename to `let handler = 1` | 1, `unexpected 'handle'` |
| adding a record field | `{new: 1, ..r}` | list every field in a fresh record | 1, `missing record field: new` |
| String where Binary is typed | `contents: "hello"` | `contents: !string_to_binary("hello")` | 1, `type mismatch given: Binary expected: String` |
| a heterogeneous list | `[1, "a"]` | a record `{n: 1, s: "a"}` | 1, `type mismatch given: Integer expected: String` |
| comma after a spread | `[1, ..rest,]` | `[1, ..rest]` | 1, `unexpected ','` |
| a `#` comment | `let x = 1 # one` | `let x = 1 // one` | 1, `invalid content identifier (CID)` |
| a program ending in `let` | `let inc = (x) -> { !int_add(x, 1) }` alone | end with a bare use: `inc(41)` | 1, `unexpected end of input` |
| a standing `todo` | `eyg check` on a program holding `todo` | it parses; `eyg parse` proves the syntax | 1, `code incomplete` |

## Do not

- Do not use `+ - * / == != && || |>`, and do not "fix" a parse error of that
  kind by changing types - the expression is not parsed at all.
- Do not create `each`, `for` or `while`; they do not exist. `!list_fold` is the
  loop, `!fix` is the recursion.
- Do not match on literals, on `[]`, or on nested tags: `match` only deconstructs
  one level of tags. `!list_pop` and `!int_compare` return the tag you need.
- Do not put two types in one list, and do not trail a comma after a `..spread`.
- Do not use `let {}` for a rest pattern; there is no rest, unlisted fields are
  simply ignored.
- Do not shell out. If a task needs `ls`, `find`, `grep` or a file write, use the
  `fs` module (`eyg_packages/fs/`) or the `ReadFile`/`WriteFile`/`ReadDirectory`
  effects.
- Do not assume a `perform` worked. A refused effect is an `Error(...)` value,
  not a crash: bind it and match it.

## If the program will not parse

`eyg check -c` names the position and the offending token. Position 4 in
`let handle = ...` is the keyword, not the `let`; position 29 in a `match` is the
`_` where an else branch belongs. Fix the token it names, then re-run - do not
reformat the whole block.
