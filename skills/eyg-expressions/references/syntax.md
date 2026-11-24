# EYG syntax, by task

Every fence below is executed by `scripts/verify-snippets.sh` in this package; a fence marked
`eyg-fail` is a shape the parser rejects, kept here so
you recognise the error.

The prose above the fences is checked too: `scripts/check-grammar.sh` parses the shapes this
page states against the language's own parser, prints the parser file each shape was checked
against, and goes red when the page and the parser disagree.

## Contents

- [Blocks and let](#blocks-and-let)
- [Functions and currying](#functions-and-currying)
- [Numbers](#numbers)
- [Records](#records)
- [Lists](#lists)
- [Tags and match](#tags-and-match)
- [Imports and references](#imports-and-references)

## Blocks and let

A block is successive `let` lines; its value is the last expression. A bare
expression anywhere but last is a parse error, and so a program that ends with a
`let` fails with `unexpected end of input`. Comments run `//` to end of line;
`#` is not a comment, it starts a CID reference (`guides/syntax.md`).

```eyg
let x = 5
let y = 10
!int_add(x, y)
```

In expression position `let` takes the value and its continuation on one line:

```eyg
let x = 5 x
```

`let` destructures records, renaming fields with `:`:

```eyg
let {name: first} = {name: "Bob", age: 25, admin: True({})}
first
```

The shorthand `{name}` binds the variable of the same name, and `{}` binds
nothing:

```eyg
let person = {name: "Bob", age: 25}
let {name, age} = person
[name, !int_to_string(age)]
```

```eyg
let {} = {a: 1}
42
```

`todo` is the vacant placeholder. It parses anywhere an expression does but never
type-checks; `references/traps.md` carries what each command answers for it:

```eyg-parse
let pending = todo
pending
```

## Functions and currying

`(params) -> { body }`. Multi-parameter functions are curried, and `f(a, b)` is
sugar for `f(a)(b)`.

```eyg
let add = (x, y) -> { !int_add(x, y) }
[add(3, 4), add(3)(4)]
```

A function always takes at least one parameter; discard it with `_`:

```eyg-fail
let f = () -> { 1 }
f(1)
```

Recursion needs `!fix`, which passes the function to itself:

```eyg
let factorial = !fix((self, n) -> {
  match !int_compare(n, 0) {
    Eq(_) -> { 1 }
    | (_) -> { !int_multiply(n, self(!int_subtract(n, 1))) }
  }
})
factorial(5)
```

## Numbers

Integers only. A number literal is digits, optionally with a leading `-`; there is no decimal
point, no `Float`, and no `!float_parse` - `guides/syntax.md` lists Integers as the only number
literal, and `guides/builtins_reference.md` names no Float builtin. Scale instead: cents, not
dollars.

```eyg
let cents = 1875
!int_divide(cents, 100)
```

```eyg-fail
let half = 1.5
half
```

`!int_divide` returns `Ok(Int)` and rounds down: `!int_divide(8, 3)` answers `Ok(2)` -
the remainder is discarded, so scale before you divide; `references/traps.md` runs the
scaled case.
A decimal that arrives as text is rejected, not converted: `!int_parse("2.0")` answers `Error({})`
while `!int_parse("2")` answers `Ok(2)`, and `guides/json.md` states "EYG does not support parsing
floats", so `decode.integer` is the JSON number decoder.

## Records

Records are ordered named fields. `..record` overwrites **existing** fields; it
cannot add one.

```eyg
let person = {name: "Alice", age: 30}
let older = {age: 31, ..person}
[older.age, person.age]
```

Adding a field is a type error, not an update:

```eyg-fail
let person = {name: "Alice"}
{boss: True({}), ..person}
```

Shorthand `{name}` equals `{name: name}`:

```eyg
let name = "Alice"
{name}
```

## Lists

Lists are `[]` and `..expr` spreads a list as the tail. A trailing comma is
allowed after an item (`[1, 2,]`) but **not** after a spread.

```eyg
let rest = [2, 3]
let all = [1, ..rest]
[all, [1, 2,]]
```

The spread with a trailing comma is a parse error:

```eyg-fail
let rest = [2, 3]
[1, ..rest,]
```

Lists are homogeneous. Two values of different types belong in a record:

```eyg-fail
[1, "a"]
```

## Tags and match

Tag names start uppercase and are applied like functions. `match` deconstructs
tags and nothing else.

```eyg
let pick = match {
  Ok(value) -> { value }
  Error(_) -> { -1 }
}
pick(Ok(3))
```

An else branch starts with `|` and catches every tag not handled above:

```eyg
match Ok(1) {
  Error(_) -> { 0 }
  | (other) -> { 42 }
}
```

Each of these is a parse error - see `references/traps.md` for the replacement:

```eyg-fail
match 2 { 2 -> { 1 } }
```

```eyg-fail
match Ok(1) { Ok(n) -> { n } _ -> { 0 } }
```

```eyg-fail
match Ok(Ok(1)) { Ok(Ok(v)) -> { v } }
```

Do not name a binding after a keyword (`handle`, `perform`, `match`, `import`);
the parser fails at that position, not at the keyword:

```eyg-fail
let handle = 1
handle
```

## Imports and references

`import` takes a string literal path, resolved from the importing file's
directory, and yields the module's exported value:

```eyg
let fs = import "./eyg_packages/fs/index.eyg"
let {list} = import "./eyg_packages/standard/index.eyg.json"
!equal(list, list)
```

Package references start `@`: `@standard` floats to the latest release,
`@standard:3` pins a version, `@standard:3:bafyrei...` pins version and module
CID. Shared or published code uses the fully pinned form
(`guides/syntax.md#package-reference`). A content reference is `#` followed by a
base32 CID.

Relative references resolve at run time and `eyg share` rewrites them into
content references before publishing.

Types are inferred structurally (`guides/embedding_in_gleam.md`): a record with the
right fields satisfies the type, so do not invent nominal types. Read
`guides/file_resolution.md` before writing any import.
