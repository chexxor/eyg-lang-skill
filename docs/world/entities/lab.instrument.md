---
id: lab.instrument
type: entity
owner: delegate
status: suspect
verified_at: 2026-11-28
verify: "test -x instrument/sweep.sh && test -x instrument/grade.sh && bash -n instrument/sweep.sh && bash -n instrument/grade.sh && node --check instrument/score.mjs && node --check instrument/aggregate.mjs && test -x instrument/selftest-retry.sh && bash -n instrument/selftest-retry.sh && test -x instrument/selftest-serial.sh && bash -n instrument/selftest-serial.sh && test -x instrument/launch-gate.sh && bash -n instrument/launch-gate.sh && grep -q 'Request was aborted' instrument/sweep.sh && grep -q 'chunk=0 serial=1' instrument/sweep.sh && grep -q 'launch-gate: every arm answered' instrument/launch-gate.sh && grep -q 'PASS' evals/runs/serial-path-selftest-2026-11-23/00-selftest.txt && grep -q 'not a detached fixture' instrument/sweep.sh && grep -q -- '--trace' instrument/sweep.sh && node --check instrument/trace.mjs && node --check instrument/load-table.mjs"
confidence: high
sources: [instrument/sweep.sh, instrument/grade.sh, instrument/score.mjs, instrument/aggregate.mjs, instrument/selftest-retry.sh, instrument/selftest-serial.sh, instrument/launch-gate.sh, skills/eyg-expressions/scripts/verify-snippets.sh, evals/measured.md, evals/runs/serial-path-selftest-2026-11-23/00-selftest.txt]
supersedes: null
superseded_by: null
---

# The instrument: sweep, grade, records

`instrument/sweep.sh` runs one `pi -p` call per case per arm and writes
`<case>.<arm>[.<n>].{txt,err,stat}` under an ABSOLUTE `--out`; arms differ only in `--skill`,
and `--cwd` is refused outright unless the directory is a detached worktree (`git rev-parse
--abbrev-ref HEAD` answers `HEAD`; `@measured 2026-11-28`: `--cwd .` exits 2 with
"is on branch main, not a detached fixture" before any arm is sent).
and `run_path` hides `eyg` so every arm resolves the CLI through the shipped checker. An arm
whose stderr names a rate limit, or the host's own abort text (`Request was aborted`), or that
exits 124 because `timeout` killed it, is re-run (`--retry N` - `--retry-429` is the same flag
under its older name, default 3) after `--retry-sleep` x attempt seconds (default 20, so 20 s then
40 s then 60 s) and records `retries=k` as a fourth `.stat` field. `--serial` (the default) keeps
exactly one `pi -p` in flight; `--chunk C` opts back into C cases at a time per repeat and `--chunk
0` launches all of them at once, which is what a hosted endpoint with a 429 budget wants (@measured
2026-11-18: 20 concurrent requests on the low-cost endpoint return `429 engine_overloaded` empty
answers; @measured 2026-11-21: `--chunk 5` on the local server left 66 of 130 arms killed at the
600 s `--timeout` with `Request was aborted` in `.err` and `retries=0`, which is BACKLOG.md B13).
`--timeout S` defaults to 1800 s, above the 598 s slowest answered arm of that starved pass.
`instrument/launch-gate.sh` sends 1-5 arms one at a time and prints the wall TWICE, because one
number lies: the `.stat` wall is the LAST attempt only (`sweep.sh` resets `start` per attempt) and
the second line counts every retried attempt back at the cap plus the backoff sleeps. @measured
2026-11-24: the 3-arm LAN probe printed last-attempt walls summing 4,515 s while its own mtime span
was 13,696 s, and 1,108 + (1,607 + 2*1,800 + 60) + (4*1,800 + 120) = 13,695 s matched the wall
actually paid to the second. The retry-inclusive figure is an upper bound: an attempt that fails
with the abort TEXT returns before the cap. Its `--self-test` (3.1 s, 0 provider requests) keeps its
records under the gitignored `.ai-work/` lab.
`instrument/grade.sh` executes each produced behaviour (`check -c`, `eval -c`, and the prepared
variants that drop a fragment into the file it claims via `evals/contexts/<case>/`) and counts
exit codes - it never reads the answer text. `instrument/score.mjs` turns grades into a per-case
table (`score.mjs <run-dir> --verbose` names which half of a rule failed - the flag goes after the
dir, a leading `--verbose` is read as the run dir and leaves a 0-line scorecard); `instrument/aggregate.mjs`
re-reads two or more scorecards into one verdict at N x passes, since a single N=5 pass resolves a
case only to 20.0 points and the model moves a case by that much between identical passes, and its
`read N behaviours` line must equal the arm count of that pass (@measured 2026-11-19: a fold
answering `read 0 behaviours` for a 130-arm pass exited 0 and measured nothing).
`skills/eyg-expressions/scripts/verify-snippets.sh` executes the fenced
blocks of the skill. `instrument/selftest-retry.sh` proves the retry path with 0 provider requests: a `pi` shim answers
the first two calls `429 engine_overloaded` and the third an answer, and the script asserts the
`.stat` says `retries=2` with exit 0 (@measured 2026-11-18: exit 0, 2.1 s wall, record
`evals/runs/retry-path-selftest-2026-11-18/`). `evals/` holds the cases, the run dirs and `measured.md`.

The subject is never this workspace: arms run in a detached fixture worktree of the language
repository (`--cwd`), which is what makes a no-skill baseline honest. The launch gate is a 1-request
probe, not `pi auth check`: @measured 2026-11-19 the check answers `not_ready` (`reason: provider_not_found`)
while a probe on the same model answers in 6 s with exit 0 (`evals/runs/2026-11-19-13cases-n5-di/auth-probe.{txt,err,stat}`).
Costs of one 13-case pass, @measured 2026-11-19 in the same run dir: sweep 1161 s for 130 arms at
`--chunk 5` (0 retries needed), grade.sh 281.98 s over 130 answer files with `--repo-cwd fixtures/d6752f1
--contexts evals/contexts` (1226 grade lines), score.mjs 0.06 s, aggregate 0.05 s; the arms left 6
paths in `fixture-dirt.txt`, and the clean gate is `git -C fixtures/d6752f1 status --porcelain` printing 0 lines.

## Not this

Not the subject: arms measure a detached fixture worktree of the language repository, not this
workspace and not a live working copy. Not the language repository either: since the layout move
(ADR-001-instrument-outside-language-repo) the product, the instrument and the records all live
HERE, and `~/Git/eyg-lang` keeps no copy of this skill (checked 2026-11-18:
`ls ~/Git/eyg-lang/.agents/skills` has no `eyg-expressions`).
