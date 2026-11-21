---
id: lab.instrument
type: entity
owner: delegate
status: current
verified_at: 2026-11-21
verify: "test -x instrument/sweep.sh && test -x instrument/grade.sh && bash -n instrument/sweep.sh && bash -n instrument/grade.sh && node --check instrument/score.mjs && node --check instrument/aggregate.mjs && test -x instrument/selftest-retry.sh && bash -n instrument/selftest-retry.sh && node --check instrument/score.mjs"
confidence: high
sources: [instrument/sweep.sh, instrument/grade.sh, instrument/score.mjs, instrument/aggregate.mjs, instrument/selftest-retry.sh, skills/eyg-expressions/scripts/verify-snippets.sh, evals/measured.md]
supersedes: null
superseded_by: null
---

# The instrument: sweep, grade, records

`instrument/sweep.sh` runs one `pi -p` call per case per arm and writes
`<case>.<arm>[.<n>].{txt,err,stat}` under an ABSOLUTE `--out`; arms differ only in `--skill`,
and `run_path` hides `eyg` so every arm resolves the CLI through the shipped checker. An arm
whose stderr names a rate limit is re-run (`--retry-429 N`, `--retry-sleep S`, default 3/20) and
records `retries=k` as a fourth `.stat` field; `--chunk C` caps the requests in flight, because
20 concurrent requests on the low-cost endpoint return `429 engine_overloaded` empty answers
that would otherwise grade as failures (@measured 2026-11-18: 61 of 100 arms in one pass).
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
