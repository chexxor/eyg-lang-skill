# Every builtin EYG has, and how each one bites

A builtin is runtime-provided and called with `!name`. There is no import for one and no way to
define one. If a name is not in this table, it does not exist: `eyg check -c` answers
`missing variable '!name'` and exits 1, and that is the cheapest way to settle an argument
about a name.

Sourced read-only from the subject tree at commit `d6752f1`: its `guides/builtins_reference.md` table
(29 names) and `spec/evaluation/builtins_suite.json` (70 executed cases), read 2026-11-21.
`scripts/check-builtins.sh --subject <repo>` re-checks this table against that source and prints the
sourced count; it fails on drift in either direction, so a name written here from memory cannot
survive. Every name in its table appears in exactly one row here.

## General

| Builtin | Signature | What bites |
| --- | --- | --- |
| `!equal` | `(a, a) -> True({}) \| False({})` | The result is a tagged value you match, never a boolean literal. |
| `!fix` | `((self) -> self) -> self` | The constructor must return a function; this is how recursion is named at all. |
| `!never` | `(Never) -> a` | Used as `!never(perform Abort(msg))`; it does not catch anything. |

## Integers

There is no decimal literal and no `!float_*` builtin of any kind.

| Builtin | Signature | What bites |
| --- | --- | --- |
| `!int_add` | `(Int, Int) -> Int` | The replacement for `+`, which is a parse error here. |
| `!int_subtract` | `(Int, Int) -> Int` | The replacement for `-`. |
| `!int_multiply` | `(Int, Int) -> Int` | The replacement for `*`. |
| `!int_absolute` | `(Int) -> Int` | Total. |
| `!int_to_string` | `(Int) -> String` | The only int-to-text path. |
| `!int_divide` | `(Int, Int) -> Ok(Int) \| Error({})` | Division is fallible; you match the result. No truncating `/`. |
| `!int_compare` | `(Int, Int) -> Lt({}) \| Eq({}) \| Gt({})` | Three tags, no boolean, and no `<` operator to begin with. |
| `!int_parse` | `(String) -> Ok(Int) \| Error({})` | `Error({})` carries no reason; test the input separately if you must say why. |

## Strings

| Builtin | Signature | What bites |
| --- | --- | --- |
| `!string_append` | `(String, String) -> String` | Two arguments only; folding a list of strings needs a seed. |
| `!string_length` | `(String) -> Int` | Graphemes, not bytes. Byte count is `!binary_size` after `!string_to_binary`. |
| `!string_uppercase` | `(String) -> String` | Total. |
| `!string_lowercase` | `(String) -> String` | Total; the pair of the row above. |
| `!string_starts_with` | `(String, String) -> True({}) \| False({})` | Tagged result, never a boolean. |
| `!string_ends_with` | `(String, String) -> True({}) \| False({})` | Tagged result; the pair of the row above. |
| `!string_replace` | `(String, String, String) -> String` | Argument order is `(input, from, to)`. |
| `!string_split` | `(String, String) -> {head: String, tail: List(String)}` | A record, not a list: the first piece is `head`, the rest is `tail`. |
| `!string_split_once` | `(String, String) -> Ok({pre: String, post: String}) \| Error({})` | `Error({})` when the separator is absent. |
| `!string_to_binary` | `(String) -> Binary` | UTF-8 encode. `WriteFile` wants `contents: Binary`, so this is the bridge. |
| `!string_from_binary` | `(Binary) -> Ok(String) \| Error({})` | UTF-8 decode; invalid bytes give `Error({})`. |

## Lists and binaries

| Builtin | Signature | What bites |
| --- | --- | --- |
| `!list_pop` | `(List(a)) -> Ok({head: a, tail: List(a)}) \| Error({})` | `Error({})` for the empty list; this is the only destructure a list gets. |
| `!list_fold` | `(List(a), b, (a, b) -> b) -> b` | Left fold with a seed. There is no `map`, `filter` or `each`: write them over this. |
| `!binary_size` | `(Binary) -> Int` | Bytes, the pair of `!string_length`. |
| `!binary_concat` | `(Binary, Binary) -> Binary` | Binary joins, and only binary. |
| `!binary_compare` | `(Binary, Binary) -> Lt({}) \| Eq({}) \| Gt({})` | Byte-wise. |
| `!binary_from_integers` | `(List(Int)) -> Binary` | Each integer must be 0..255. |
| `!binary_fold` | `(Binary, b, (Int, b) -> b) -> b` | Byte-by-byte fold, the binary twin of `!list_fold`. |

## Settle a name by running it

An invented builtin is the most common failure this package is measured on, and one call
settles it. The subject's own suite names that error `UndefinedBuiltin`
(`spec/evaluation/builtins_suite.json`); the CLI prints the name instead, as below. The
cause and the fix are the row in `references/traps.md` - this page owns the name list:

```eyg-fail
!not_a_real_builtin
```

Two shapes worth memorising instead of guessing, both checked, not remembered:

```eyg
let parts = !string_split("a,b,c", ",")
{first: parts.head, rest: parts.tail}
```

```eyg
match !list_pop([]) {
  Ok(r) -> { r.head }
  | (e) -> { 0 }
}
```

Read `references/effects.md` next: the effect result is the other tagged value a call hands back, and
it is matched the same way.
