---
id: lab.persona-lane
type: entity
owner: delegate
status: suspect
verified_at: 2026-11-29
verify: "test -f instrument/personas/regular-user.md && test -f instrument/personas/fresh-reader.md && grep -qE \"^...persona\" instrument/personas/regular-user.md && [ \"$(grep -cE \"^...goal \" instrument/personas/regular-user.md)\" -eq 3 ] && bash -n instrument/persona-run.sh && node --check instrument/p-lane-score.mjs && grep -q \"p-lane-score.mjs\" instrument/persona-run.sh && node instrument/p-lane-score.mjs --self-test > /dev/null && grep -q \"0 requests billed\" evals/runs/persona-2026-11-27/00-spend.txt"
confidence: high
sources: [instrument/personas/regular-user.md, instrument/personas/fresh-reader.md, instrument/persona-run.sh, instrument/p-lane-score.mjs, evals/runs/persona-2026-11-27/00-spend.txt, evals/runs/persona-2026-11-27/11-lane-verdict.txt, evals/measured.md]
supersedes: null
superseded_by: null
---

The persona lane measures what the rubric cannot ask: what the package changes for a reader who
already has modest, appropriate experience of the language. `instrument/personas/<name>.md` holds
one ```persona fence (the experience the reader has) and one ```goal fence per goal (labelled
`### goal: <name>`, one line per goal so the runner can split them); the persona is prompt TEXT
only - it adds or removes no skill file, no tool and no settings. `instrument/persona-run.sh` runs
each goal twice, one session at a time: arm `pkg` adds `--skill skills/eyg-expressions`, arm `nopkg`
adds nothing, and both get the persona text through `-p`. The record dir is the sweep's shape plus
`00-spend.txt` (the declared-zero check, run before the first session is sent) and
`99-fixture-after.txt` (the clean gate after).

`instrument/p-lane-score.mjs` is the NEW offline channel: it reads the answers against the SUBJECT
(`fixtures/d6752f1`'s own effect and builtin sets), never against its own prose, and it reads no
`cases/*.json`, uses no G6 bar and feeds nothing to `instrument/score.mjs` or `instrument/aggregate.mjs`.
Its `--self-test` plants two invented-name answers and one clean one and prints the red verdict
BEFORE the green one (rc 0, 0 model requests, 0.08 s). What the lane measured on 2026-11-27 is in
`evals/measured.md` ("Twenty-ninth: the persona lane") and in the run's `11-lane-verdict.txt`: the
package changed the ROUTE (the `@json`/`parse_bytes` byte route, 3 of 3 pkg answers vs 0 of 2 live
nopkg answers) and not the NAMES (0 unknown effects and 0 unknown builtins in all five live answers).

## Not this

Not the G6 rubric: it is a different channel, the bar and the `+20` rule are untouched and nothing
here is a re-grade. Not the sweep either: the sweep asks a 13-case rubric question, the lane asks
a reader-experience question over three goals, and the lane's arms are ~4x slower per arm than the
launch gate's single probe on the same provider (423 s there, median 1,772 s here - the answers are
longer and one arm loads the package).
