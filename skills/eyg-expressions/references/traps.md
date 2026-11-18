# EYG traps, each with the exit status it produces

Contents: the table of traps (below) - `Do not` - `If the program will not parse` -
`Prove it` (one pair of executed fences per row, all fifteen).

Every row of the table is executed today by `scripts/verify-snippets.sh --subject <fixture>` run from
this package's own directory: the wrong shapes are declared `eyg-fail` (`eyg check -c` must
exit nonzero) and the fixes beside them `eyg` (must exit 0), except the standing `todo`, whose
shape parses and therefore declares `eyg-parse`. A row that stops behaving that
way is stale, and the code is right.

| Trap | Wrong | Right | Exit |
| --- | --- | --- | --- |
| infix operators | `1 + 2` | `!int_add(1, 2)` | 1, `unexpected '+' ... leftover tokens` |
| bare middle line | `let x = 1` then `x` then `x` | keep `x` only as the last line | 1, `unexpected 'x' ... leftover tokens` |
| zero-argument function | `() -> { 1 }` | `(_) -> { 1 }` | 1, `unexpected ')'` |
| matching a literal | `match 2 { 2 -> { 1 } }` | `match !int_compare(n, 2) { Eq(_) -> ... }` | 1, `unexpected '2'` |
| `_` as a match case | `match x { _ -> { 0 } }` | `match x { \| (_) -> { 0 } }` | 1, `unexpected '_'` |
| nested tag pattern | `Ok(Some(v)) -> { v }` | match the outer tag, then `match` inside the branch | 1, `unexpected 'Some'` |
| a second match arm after a pipe | `Lt(_) -> { 1 } \| Eq(_) -> { 2 }` | later arms go on new lines; `\|` marks the else branch only | 1, `unexpected '->'` |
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
- Do not chain match arms with `|`: `|` introduces the ONE else branch and expects
  `_` or `(_)`. Two named arms are two lines.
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

## Prove it - every fence below is re-executed

`eyg check -c` runs in the subject tree, so each exit status is the language's answer today,
not a note kept from an older session. Every row above is shown twice below: the shape that
fails, and the shape that checks clean; the error names the position and token, which is how
the fix is chosen.

### `+` is not an operator

```eyg-fail
let x = 1
x + 1
```

```eyg
!int_add(1, 2)
```

### a program ends with a bare expression, never a `let`

```eyg-fail
let inc = (x) -> { !int_add(x, 1) }
```

```eyg
let inc = (x) -> { !int_add(x, 1) }
inc(41)
```

### `match` does not match a literal

```eyg-fail
let n = 2
match n { 2 -> { 1 } }
```

```eyg
let n = 2
match !int_compare(n, 2) { Eq(_) -> { 1 } | (_) -> { 0 } }
```

### no comma after a `..` spread

```eyg-fail
let two = [1]
[2, ..two, ]
```

```eyg
let two = [1]
[2, ..two]
```

### a function takes at least one argument

```eyg-fail
let f = () -> { 1 }
f(_)
```

```eyg
let f = (_) -> { 1 }
f(1)
```

### one list holds one type

```eyg-fail
[1, "a"]
```

```eyg
{n: 1, s: "a"}
```

### only the last line is a bare expression

```eyg-fail
let x = 1
x
x
```

```eyg
let x = 1
x
```

### `match` needs an else branch, not `_`

```eyg-fail
let x = 1
match x { _ -> { 0 } }
```

```eyg
let x = 1
match x { | (_) -> { 0 } }
```

### a pipe introduces the else branch, not another arm

```eyg-fail
match !int_compare(1, 2) { Lt(_) -> { 1 } | Eq(_) -> { 2 } }
```

```eyg
match !int_compare(1, 2) {
  Lt(_) -> { 1 }
  Eq(_) -> { 2 }
  Gt(_) -> { 3 }
}
```

### `match` deconstructs one level of tags

```eyg-fail
let v = Ok(Some(1))
match v { Ok(Some(z)) -> { z } }
```

```eyg
let v = Ok(Some(1))
match v {
  Ok(w) -> {
    match w {
      Some(z) -> { z }
      Error(_) -> { 0 }
    }
  }
  Error(e) -> { 0 }
}
```

### `handle` is a keyword, so it is not a name

```eyg-fail
let handle = 1
handle
```

```eyg
let handler = 1
handler
```

### a record spread cannot add a field

```eyg-fail
let r = {a: 1}
{new: 1, ..r}
```

```eyg
let r = {a: 1}
{a: r.a, new: 1}
```

### `//` comments; `#` starts a package reference

```eyg-fail
let x = 1 # one
x
```

```eyg
let x = 1 // one
x
```

### `String` where a Binary is typed

```eyg-fail
perform WriteFile({path: "/tmp/x", contents: "hello"})
```

```eyg
perform WriteFile({path: "/tmp/x", contents: !string_to_binary("hello")})
```

### a standing `todo` checks, and says so

```eyg-fail
let x = todo
x
```

The same program is valid source: `eyg parse -c` exits 0, which is how the fix is chosen -
replace the `todo`, do not reformat the block.

```eyg-parse
let x = todo
x
```
