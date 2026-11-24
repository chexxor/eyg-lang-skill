# Effects: perform, handle, and what the CLI provides

A builtin is pure and portable; an effect is the host's job. If a value has a
`!builtin`, never wrap it in an effect.

## perform and handle

`perform Name(payload)` sends an effect; the name starts uppercase. `handle Name`
returns a handler function, used when embedding EYG in a host.

```eyg-run
perform StandardOut("hello\n")
```

## What happens to an effect, in order

Those pages are in the EYG language repository this package is checked against, not in
this package - open them from that repository's root.

| Stage | What is true | The page that owns it |
| --- | --- | --- |
| declared | a name starting uppercase, described not implemented; the runner decides | `guides/syntax.md` (Effects) |
| performed | `perform Name(payload)` sends it; the line's value is what the handler returns | `guides/syntax.md` (Perform) |
| handed over | `eyg run` and `eyg script` give it to the host runner; `eyg eval` stays pure and answers `error: unhandled effect`, so keep evaluation pure | `docs/world/entities/cli.run-effect-path.md` |
| handled | your `handle Name` clause answers it, one label per `handle` expression | `guides/advanced_effects.md` |

Which clause answers is a decision in the code, not a column: branch on the payload with
`match`, and on the result with `Ok(_)`/`Error(_)` as in the block below. The operator's rule:
scripts `perform` and let the runner handle; you write `handle` only to embed EYG in a host,
and one `handle` expression answers one effect label - nest them for more.

## The effects the CLI ships

Full signatures are in `guides/cli_effects_reference.md`; this is the list, so
you do not invent one.

| Area | Effects |
| --- | --- |
| File system | `ReadFile` `WriteFile` `DeleteFile` `AppendFile` `MakeDirectory` `ReadDirectory` `Search` `CWD` |
| I/O | `StandardOut` `StandardError` `StandardIn` `Now` `Random` `Flip` `Sleep` `Env` `Exit` |
| Network | `Fetch` |
| Parsing | `DecodeJSON` `EYGParse` |

## The traps

- `WriteFile` and `AppendFile` take `contents: Binary`, not `String`:

```eyg
let bytes = !string_to_binary("hello")
let plan = {path: "out.txt", contents: bytes}
plan
```

```eyg-fail
perform WriteFile({path: "out.txt", contents: "hello"})
```

- `DeleteFile` errors on a missing file; match `Error(_)` when you want
  idempotency.
- `Fetch`, `Env` and `Exit` may be refused by a host policy. A refusal arrives as
  an ordinary `Error("... denied by policy: <path>")` value, so bind it and read
  it - do not assume the effect happened.

```eyg
let written = perform WriteFile({path: "./out.txt", contents: !string_to_binary("x")})
match written {
  Ok(_) -> { "wrote" }
  Error(reason) -> { reason }
}
```

## An overlay policy is a record of decisions

The bases live in `eyg_packages/overlay/policy.eyg` (`deny_all`, `allow_all`,
`read_only(roots)`, `read_write(roots)`), and `under`/`hide_secrets` compose them.
Start from a base, never name every effect from scratch, and give absolute paths.

```eyg
let policy = import "eyg_packages/overlay/policy.eyg"

policy.read_only(["/home/me/work"])
```

## Adding an effect

A feature that seems to need a new effect usually does not. If it genuinely
does, stop and follow the repository's `effect-change` skill - new effects are
a language and security decision.
