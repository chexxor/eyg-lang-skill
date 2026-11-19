---
name: eyg-run
description: Run, evaluate, script and type-check EYG with the CLI, and run the subject's own suite. Use when you need to execute EYG, or when a command involving `eyg` fails.
verified: 2026-11-18
---

# Running EYG (from this package workspace)

The CLI under test is installed on this host at `/home/chexxor/.local/bin/eyg`
(`command -v eyg` answers that path, measured 2026-11-18). The language source, and the
full CLI reference, live in the subject worktree: `fixtures/d6752f1/packages/gleam_cli/README.md`
and `fixtures/d6752f1/guides/` - read those files rather than guessing at flags. The subcommands
are defined in `fixtures/d6752f1/packages/gleam_cli/src/eyg/cli/args.gleam`.

## Which execute command
| Need | Do |
|---|---|
| Production script with args and an exit code | `eyg script <file>.eyg` |
| One-liner with side effects | `eyg run -c '<code>'` |
| Pure expression, want the value printed | `eyg eval -c '<code>'` |
| Type check without running | `eyg check <file>.eyg` |
| See the IR | `eyg parse <file>.eyg` (JSON to stdout) |
| The whole suite of the subject | `cd fixtures/d6752f1 && eyg script entry.eyg` |

`eval` is pure: it does not run effects. `script` returns the `Int` from the `script` field
as the exit code, so a script file must expose `{script: (List(String)) -> Int, ..}`.

## Repo-relative paths need the subject as cwd
A `-c` program that references `@package` or a relative import resolves against the shell
cwd, not against the calling script. Run it from the subject: `cd fixtures/d6752f1` first
(`instrument/grade.sh` calls this `--repo-cwd <fixture>`).

## Two traps this subject has already burned people on
- `eyg shell` is not a shell. It is the REPL, configured by a `shell:` field. EYG still has
  no effect that runs shell commands.
- `.env.eyg` files hold credentials. Do not read, print, commit or paste them.

## Prove it
```sh
command -v eyg                                   # /home/chexxor/.local/bin/eyg
cd fixtures/d6752f1 && eyg script entry.eyg       # 100 passed, 0 failed, 6.1 s wall
cd .. && cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1
```
The last line is the product's own gate: 59 blocks, 0 failed, 6.4-7.3 s (`@measured 2026-11-18`).
Report a result you could not produce as UNVERIFIED, never as passing.
