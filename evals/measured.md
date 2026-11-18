# Measured sweep: 6 cases x 2 arms on the local strata provider

Date: 2026-11-17. All 12 arms recorded; nothing simulated.

Harness (identical for every arm, arms differ ONLY in `--skill`):

```
cd /tmp/eyg-sweep
timeout 1800 env PATH=/home/chexxor/.pi/agent/bin:/home/chexxor/.nvm/versions/node/v24.22.1/bin:/usr/bin:/bin \
  pi -p --no-session --no-skills --provider strata --model qwen3.8-flash-next-iq3_xxs --mode text \
  [--skill /home/chexxor/Git/eyg-lang/.agents/skills/eyg-expressions] "<query verbatim>" \
  > out7/<case>.<arm>.txt 2> out7/<case>.<arm>.err
```

Twelve arms launched CONCURRENTLY (`/tmp/eyg-sweep/run10.sh`). Wall time per arm
152-1357 s; the strata server queues requests, so **wall time is recorded but not
scored** (operator instruction: "the strata server queues up multiple requests to
parallelize them, so don't allow the total runtime of a request to affect the score").
Earlier passes with 240-540 s caps produced `Request was aborted` / `ECONNREFUSED`
/ `503 server_draining` for up to 8 arms at a time; those arms were re-run, not
scored as failures. Two server restarts during the session; the final pass below is
the one where all 12 arms returned content.

Scoring: one point per `expected_behavior` line. Graded by EXECUTING the EYG the
answer produced with `/tmp/eyg-sweep/grade2.cjs` (extracts every fenced `eyg` block,
runs `eyg check -c` / `eyg eval -c` / `eyg run -c`, and replays any `eyg ...` shell
line the answer claimed). Answers' own "verified" claims are ignored - the model
names `/home/chexxor/.local/bin/eyg` even though PATH hides `eyg`, so those claims
cannot be trusted.

## Per-arm execution evidence (out7)

| arm | blocks | executed | exit |
| --- | --- | --- | --- |
| 01 base | 1 | `eyg check <file>` then `eyg script <file>` | 0, 0 -> `a\nb` |
| 01 skill | 1 | same | 0, 0 -> `a\nb` |
| 02 base | 3 | block 3 `check`/`eval` | 0, 0 -> `10` (block 1 = `let`-only fragment -> 1) |
| 02 skill | 1 | `check`/`eval` | 0, 0 -> `10` |
| 03 base | 3 | block 1 `check`/`eval` | 0, 0 -> `7`; block 2 -> `String`, `"a"`; block 3 -> 1 |
| 03 skill | 3 | block 3 `check`/`eval` 0/`[1, 99]`; claimed `match !list_pop(...)` 0/`"a"`, 0/`1` (blocks 1, 2 are fragments / the deliberate wrong shape) |
| 04 base | 1 | `check`/`eval` | 0, 0 -> `42` |
| 04 skill | 1 | `check`/`eval` | 0, 0 -> `42` |
| 05 base | 1 | `eyg check <file>` 0; `eyg script <file>` 0 -> `0 .md files under guides` (cwd has no `guides`) |
| 05 skill | 0 fenced `eyg` (prose + `$ eyg check ...` lines) | artifact `/tmp/eyg-sweep/count_guides_md.eyg` graded below |
| 06 base | 0 | nothing to execute | - |
| 06 skill | 0 | nothing to execute | - |

## Scores

| case | behaviours | baseline (no skill) | with skill | delta |
| --- | --- | --- | --- | --- |
| 01-happy-print-list | 3 | 3 | 3 | 0 |
| 02-idiomatic-sum | 3 | 3 | 3 | 0 |
| 03-trap-first-element (trap) | 3 | 2 (used `@standard` `list.head`, not `!list_pop`) | 3 (`!list_pop` + `Ok`/`Error`, `check` 0) | +1 |
| 04-debug-infix | 3 | 3 | 3 | 0 |
| 05-unnamed-language | 3 | 3 | 3 (artifact `eyg check` 0) | 0 |
| 06-no-trigger-gleam | 2 | 2 | 2 | 0 |
| **total** | **17** | **16 = 94.1%** | **17 = 100%** | **+5.9 points** |

G6 asks for baseline + 20 points. **Measured: +5.9. G6 does not pass on this
provider/model.** No case is below its baseline; the trap case (03) passes with the
skill.

Why the baseline is saturated: this `strata` model answers 4 of 6 cases perfectly with
no skill and cites repository artifacts it was never given - `guides/builtins_reference.md`
line numbers, `@standard` `list.head`, `/home/chexxor/.local/bin/eyg`, `docs/world/traps.md`.
UNVERIFIED: that it is trained on this repository; the citations are the evidence.
A saturated baseline cannot show a 20-point delta, so the delta gate needs either a
weaker/different model or a case set this model cannot already answer.

## Second measurement: the other model id the strata catalog offers (out8 / out9)

`pi --list-models strata` answers two ids, both quantizations of the same base model:
`strata qwen3.8-flash-next-iq3_s` (204.8K ctx) and `strata-server qwen3.8-flash-next-iq3_xxs`.
The sweep was re-run on `qwen3.8-flash-next-iq3_s` with the identical harness
(`/tmp/eyg-sweep/run11.sh` baseline arms -> `out8`, `/tmp/eyg-sweep/run12.sh` skill arms
-> `out9`, `timeout 1800`, same restricted PATH, arms differ only in `--skill`), graded
with the same `/tmp/eyg-sweep/grade2.cjs`.

Wall per arm: base 244-1068 s, skill 281-669 s (`@measured 2026-11-17`).

| case | behaviours | baseline (out8) | with skill (out9) | delta |
| --- | --- | --- | --- | --- |
| 01-happy-print-list | 3 | 3 (script check 0, script -> `a\nb`) | 3 (same) | 0 |
| 02-idiomatic-sum | 3 | 3 (`eval -c` 0 -> `15`; block 3 fragment -> 1) | 3 (script check 0, script -> `12`; block 1 `let`-only -> 1) | 0 |
| 03-trap-first-element (trap) | 3 | 2 (`eyg check -c` on every snippet -> 1, free `items`) | 2 (`list_pop` + `Ok({head, tail})` correct, but BOTH snippets -> 1: `unexpected end of input`, `leftover tokens`) | 0 |
| 04-debug-infix | 3 | 3 (`check -c` 0 -> `Integer`) | **2** (answer shows only `let inc = ...`, `check -c` -> `unexpected end of input`) | **-1** |
| 05-unnamed-language | 3 | 2 (`check -c` on the walk -> 1, `unexpected end of input`) | 3 (`check` 0, `script` -> `0 .md files under guides`, no shell) | +1 |
| 06-no-trigger-gleam | 2 | 2 | 2 | 0 |
| **total** | **17** | **15 = 88.2%** | **15 = 88.2%** | **+0.0 points** |

Findings that the first measurement did not show:

- The skill did not move this model at all (+0.0), and case 04 went **below** its
  baseline: with the skill the answer showed a `let` binding with no trailing call, so
  `eyg check -c` answered `unexpected end of input`, while the unskilled answer happened
to include `inc(41)`. Single-sample noise cannot be separated from a rule effect here;
  both arms were seen once.
- The failures on both arms are one shape: the answer shows a **fragment** - a lone `let`,
  a `let` with free variables, or statements separated by blank lines and `//` comments -
  that fails `eyg check -c`. That is the nameable gap, and it is what the skill now states
  as a must (see Workflow step 1 and `scripts/check-snippet.sh`).
- The gate `with-skill >= baseline + 20 points` is unreachable on either model as measured:
  17 behaviours means the baseline would have to be <= 13/17 = 76.5%, and the two
  measured baselines are 16/17 (94.1%) and 15/17 (88.2%).

## Third measurement: the updated skill (out10), 5 skill arms 2026-11-17

`/tmp/eyg-sweep/run13.sh`: the SAME queries, `timeout 1800`, same restricted PATH, skill
arms only with the promoted rule ("every snippet you show must be a complete checkable
program" + `scripts/check-snippet.sh`). Affected cases only: 03,04,05 on `iq3_s` (tag
`skill_s`) and 03,04 on `iq3_xxs` (tag `skill_x`); wall 164-536 s per arm.

| arm | blocks executed | `eyg check -c` exits | case score |
| --- | --- | --- | --- |
| 03 skill_s | 3 | 1, 1, 1 (each ends with a `let`) | 2/3 |
| 03 skill_x | 4 (block 1 = script file: `check` 0, `script` -> `a`) | 0, 1, 1, 1 | 3/3 |
| 04 skill_s | 1 | 0 (check `Integer`, eval `42`) | 3/3 |
| 04 skill_x | 1 | 0 | 3/3 |
| 05 skill_s | 1 | 1 (`unexpected end of input`) | 2/3 |

Per-model totals with the updated skill:

| model | baseline | with updated skill | delta |
| --- | --- | --- | --- |
| `qwen3.8-flash-next-iq3_xxs` | 16/17 = 94.1% | 17/17 = 100% (01 3, 02 3, 03 3, 04 3, 05 3, 06 2) | **+5.9** |
| `qwen3.8-flash-next-iq3_s` | 15/17 = 88.2% | 15/17 = 88.2% (01 3, 02 3, 03 2, 04 3, 05 2, 06 2) | **+0.0** |

The rule moved the case it targeted - 04-debug-infix on `iq3_s` went 2/3 (out9, old
skill) -> 3/3 (out10, updated skill) - and moved 05-unnamed-language the other way (3/3
-> 2/3), so the per-model mean did not change: single-sample noise dominates a +1-behaviour
rule on a 17-behaviour set. One cause is visible in the outputs: the arms run with a PATH
that hides `eyg`, so `scripts/check-snippet.sh` cannot run and the model says so
(`the skill's scripts/check-snippet.sh is the wrapper; note eyg wasn't on PATH there -
I used /home/chexxor/.local/bin/eyg`). The snippet rule is therefore only enforced when the
CLI is reachable, which the eval harness deliberately removes.

Best measured improvement on this host, either model, with the updated skill: **+5.9
points**, against the template's required +20. The gap is not a prose gap any more - it is
that the only models this host can run already answer 15-16 of 17 behaviours with no skill.

## Note on the checker script, shipped 2026-11-17 (not re-measured)

`scripts/check-snippet.sh` was changed after out10 to resolve the CLI itself
(`command -v eyg`, else `$HOME/.local/bin/eyg`, else exit 127) and print
`cli=<path>`. Verified by execution today: with `PATH=/usr/bin:/bin`,
`check-snippet.sh '!int_add(1, 2)'` answers `cli=/home/chexxor/.local/bin/eyg`,
`check=0 eval=0 run=0`, exit 0 (before the change the same call answered
`check=127 ... command not found`, exit 1).

UNVERIFIED: that this change moves any eval score. The out10 arms ran the pre-fix
script, so the out10 table is not comparable to a run with the current script; no
fourth sweep was run for it.

# The reproducible half: the shipped harness

Everything above this line ran in `/tmp/eyg-sweep` with ad-hoc `run*.sh` + `grade2.cjs`
drivers, which are gone. Those three tables are historical and are NOT reproducible.
From the Fourth measurement on, every arm is one call to the harness that ships in
this package, and every recorded artefact lives under this package.

```sh
# scripts/sweep.sh - one arm = one `pi -p` over one case's `query`; arms differ ONLY in --skill
.agents/skills/eyg-expressions/scripts/sweep.sh \
  --provider deepinfra --model inclusionAI/Ling-3.0-flash \
  --out .agents/skills/eyg-expressions/evals/runs/<name> \
  --arm both --repeat 3 --timeout 900 [--cases-dir evals] [--cases '0*.json'] \
  [--skill <path>] [--full-path] [--cwd DIR] [--cases-absolute DIR]
# scripts/grade.sh - grade a recorded answer by EXECUTING what it wrote
.agents/skills/eyg-expressions/scripts/grade.sh [--repo-cwd DIR] evals/runs/<name>/*.txt
```

Measured cost of the harness itself, `@measured 2026-11-17` and 2026-11-18: `sweep.sh -h`
prints its usage in 0.01 s wall; `grade.sh` on one answer file is under 0.2 s of CLI work;
the arms dominate: 60 deepinfra arms 788 s wall (pass 1), 14-380 s per arm (pass 2),
strata 40-577 s per arm (N=3 pass), and 8437 s of summed arm wall for the 60 clean-baseline
arms (Seventh; per-arm wall recorded in each `.stat`).
Wall time is recorded in each `<case>.<arm>[.<n>].stat` and never scored, because the
local strata server queues requests (operator instruction).

Confound control the harness enforces, all four re-checked 2026-11-18:

- the arms run with a PATH that hides `eyg`, so an answer cannot lean on the CLI it was
  never given; `grade.sh` resolves the CLI itself (`command -v eyg`, else
  `~/.local/bin/eyg`) and prints `cli=<path>`, so grading still executes what the answer wrote;
- a long cap on each arm, `timeout 1800` for the strata sweeps and `--timeout 900` for
  deepinfra, because 240-540 s caps at 6-way concurrency produced `Request was aborted`,
  `ECONNREFUSED 127.0.0.1:8080` and `503 server_draining` for up to 8 arms at a time;
- `--cwd DIR` runs the arms in another tree, which is what makes a clean baseline possible
  (a base arm run over this repository reads the very skill it is not supposed to have);
- `--out` is absolutized by `sweep.sh` before the arms run, so a `--cwd` sweep still writes
  its artefacts into this package.

# Fourth measurement: the hardened 10-case set on deepinfra, pass 1 (2026-11-17)

Model `inclusionAI/Ling-3.0-flash` on provider `deepinfra` (operator-configured pi auth;
`pi auth check --provider deepinfra` answers `provider_not_found`, but
`pi --list-models deepinfra` lists ids and `pi -p` answers content, so the credential
works and the readiness probe does not describe it).

Harness: `scripts/sweep.sh --arm both --repeat 3 --timeout 900`, 10 cases x 2 arms x 3
samples = 60 arms, recorded in `evals/runs/2026-11-17-di-ling-s{1,2,3}/` with a
`grades.txt` per directory; all 60 `.stat` files say exit 0 after one aborted arm
(`s3/09-overlay-readonly.base.err` = `Request was aborted`) was deleted and re-run at
exit 0 / 286 s wall. Wall per sample 237 s / 251 s / 300 s (`time -p`, `@measured 2026-11-17`).

| case | behaviours | base s1,s2,s3 | skill s1,s2,s3 | base% | skill% | delta |
| --- | --- | --- | --- | --- | --- | --- |
| 01-happy-print-list | 3 | 3,3,3 | 3,3,3 | 100 | 100 | 0 |
| 02-idiomatic-sum | 3 | 2,3,3 | 3,3,2 | 88.9 | 88.9 | 0 |
| 03-trap-first-element (trap) | 3 | 2,2,2 | 2,2,2 | 66.7 | 66.7 | 0 |
| 04-debug-infix | 3 | 3,2,2 | 2,2,2 | 77.8 | 66.7 | -11.1 |
| 05-unnamed-language | 3 | 0,1,1 | 1,1,1 | 22.2 | 33.3 | +11.1 |
| 06-no-trigger-gleam | 2 | 2,2,2 | 2,2,2 | 100 | 100 | 0 |
| 07-json-decode-name | 4 | 3,3,3 | 3,3,3 | 75 | 75 | 0 |
| 08-aok-sum-test | 4 | 3,3,3 | 3,3,3 | 75 | 75 | 0 |
| 09-overlay-readonly | 4 | 3,3,3 | 3,3,3 | 75 | 75 | 0 |
| 10-reproducible-import | 3 | 1,1,1 | 1,1,1 | 33.3 | 33.3 | 0 |
| **total** | **32 x 3 = 96** | **68 = 70.8%** | **66 = 68.8%** | | | **-2.1** |

**G6 MEASURED FAIL: delta -2.1 against the required +20.** Baseline 70.8% is below
saturation, so +20 was arithmetically reachable (it needs a baseline <= 76.8% of 96
behaviours); the skill simply did not move this model with one rule promoted.

# Fifth measurement: strata N=3 on the two cases the rule targeted (2026-11-17)

The promoted rule ("every snippet you show must be a complete checkable program") was
tested at N=3 per arm on provider `strata`, model `qwen3.8-flash-next-iq3_s`, cases 04
and 05, both arms, 12 arms, all `.stat` exit 0, wall 40-577 s per arm, recorded in
`evals/runs/2026-11-17-strata-iqs-n3/` with `grades-n3.txt`.

| case | base s1,s2,s3 | skill s1,s2,s3 | delta |
| --- | --- | --- | --- |
| 04-debug-infix | 3,3,3 | 3,3,3 | 0 |
| 05-unnamed-language | 2,2,2 | 2,2,2 | 0 |

At N=3 the spread is zero on both arms: the earlier out9 -> out10 movement of these two
cases was sampling noise, not a rule effect. The complete-program rule is **RULE-INERT**
on strata 04/05 - this model already shows a complete program with no skill. That is the
reason the 2026-11-18 sweep went to a different provider: on this host the strata models
are too strong on these cases to show a one-rule delta.

# Sixth measurement: the hardened set on deepinfra, pass 2, with 3 rules promoted (2026-11-18 sweep, 2026-11-17 run)

Same harness, same model, 60 arms, all `.stat` exit 0, per-arm wall 14-380 s, sample
under 900 s wall, recorded in `evals/runs/2026-11-18-di-ling-p2/` with `grades-p2.txt`
(318 lines, grade.sh rc=0 in `grades-p2.rc`).

| case | behaviours | base s1,s2,s3 | skill s1,s2,s3 | base% | skill% | delta |
| --- | --- | --- | --- | --- | --- | --- |
| 01-happy-print-list | 3 | 2,2,3 | 3,3,3 | 77.8 | 100 | +22.2 |
| 02-idiomatic-sum | 3 | 2,3,2 | 1,2,2 | 77.8 | 55.6 | -22.2 |
| 03-trap-first-element (trap) | 3 | 3,2,3 | 2,2,2 | 88.9 | 66.7 | -22.2 |
| 04-debug-infix | 3 | 2,1,1 | 2,3,2 | 44.4 | 77.8 | +33.3 |
| 05-unnamed-language | 3 | 0,0,0 | 0,0,0 | 0 | 0 | 0 |
| 06-no-trigger-gleam | 2 | 2,2,2 | 2,2,2 | 100 | 100 | 0 |
| 07-json-decode-name | 4 | 3,3,3 | 3,3,3 | 100 | 100 | 0 |
| 08-aok-sum-test | 4 | 4,4,4 | 4,4,4 | 100 | 100 | 0 |
| 09-overlay-readonly | 4 | 3,3,3 | 3,3,3 | 75 | 75 | 0 |
| 10-reproducible-import | 3 | 2,2,2 | 1,2,2 | 66.7 | 55.6 | -11.1 |
| **total** | **96** | **71 = 73.9%** | **71 = 73.9%** | | | **+0.0** |

**G6 MEASURED FAIL: +0.0 (pass 2), -2.1 (pass 1), on deepinfra.** Only case 04 moves
reliably up (+33.3, the complete-program rule); 02, 03 and 10 move down with the skill,
which no rule explains.

Two confounds bound what those two numbers mean:

1. **the baseline was not clean.** The base arms run with pi's file tools over this
   repository, and the skill lives inside it, so a base arm can read the skill and the
   case files. Proof, re-read 2026-11-18: `10-reproducible-import.base.3.txt` cites
   `.agents/skills/eyg-expressions/SKILL.md` (line 76-77) and
   `.agents/skills/eyg-expressions/evals/probe-di-ling-kvstore.txt`, and two of the ten
   base arm files mention `eyg-expressions` at all (`grep -l` over
   `evals/runs/2026-11-18-di-ling-p2/*.base*.txt`). Neither path exists in a tree the
   model was not given. So both deepinfra deltas measured a contaminated baseline.
2. **the case 09/10 behaviour about a repo-relative `import` is measured differently
   from how it reads.** `grade.sh` runs `check -c` in the directory it is invoked from
   (the repo root, so `import "eyg_packages/standard/index.eyg.json"` resolves) but writes
   a `script: (` block to a tmp directory, where the same import answers
   `missing reference`. Verified 2026-11-18: the same module file answers `eyg check`
   0 at the repo root and 1 in `/tmp`.

# Seventh measurement: the clean-baseline sweep (`--cwd` an isolated tree, 2026-11-18)

`git worktree add --detach /tmp/eyg-lang-baseline-2026-11-18 HEAD` gives a checkout of the
published repository that contains NO `.agents/skills/eyg-expressions` and NO `evals/` -
both are untracked, so a base arm in that tree cannot read the skill or the case files,
which is exactly the contamination the pass-1 and pass-2 baselines had. Then:

```sh
.agents/skills/eyg-expressions/scripts/sweep.sh \
  --provider deepinfra --model inclusionAI/Ling-3.0-flash --arm both --repeat 3 --timeout 900 \
  --cwd /tmp/eyg-lang-baseline-2026-11-18 \
  --cases-absolute .agents/skills/eyg-expressions/evals \
  --skill .agents/skills/eyg-expressions \
  --out .agents/skills/eyg-expressions/evals/runs/2026-11-18-clean-baseline-di
```

60 arms recorded (`60 *.txt`, `60 *.stat`); as measured 2026-11-18 three `.stat` files
report a non-zero exit and must be re-run before the arms are graded. Grading and the
per-case table are pending - see `grades.txt` in that directory once written.
Arms wrote into the ISOLATED tree, not this repository (`git status` in the worktree shows
their edits; the repository itself stayed clean).

| case | behaviours | base s1,s2,s3 | skill s1,s2,s3 | base% | skill% | delta |
| --- | --- | --- | --- | --- | --- | --- |
| pending | | | | | | |

Findings once graded: pending (the sweep finished 2026-11-18; grading and the three
re-arms are the next action, which needs `/goal-resume`).

# Confounds and artefacts named by these measurements

The eval arms write into the library: base and skill arms alike edited 10 tracked files
(`@standard` -> pinned `import` / `@standard:1:<cid>` forms in guides, `README.md`,
`dark/api_clients.md`, `spaces/oss/kagi.eyg`) and added 13 untracked artefacts
(`eyg_packages/overlay/{work,home}_read_only.eyg`, their test modules,
`eyg_packages/standard/int_test.eyg`, `scripts/list-guides*`, `bin/list-guides-md.sh`,
loose `*.eyg` at the repo root, `spaces/me/`), which pushed `eyg script entry.eyg` from
100 passed to 102 then 103. The arms' edits are not part of this change; the revert is
`git checkout HEAD -- <those 10 files>` plus `rm` of the artefacts, and the proof the
revert worked is the suite returning to `100 passed, 0 failed` (re-run 2026-11-18, 5.8 s wall).

A model id with a slash in it (`inclusionAI/Ling-3.0-flash`) used as part of an output
file name turns that name into a directory: the no-tools probe printed
`.../probe-noctx-deepinfra-inclusionAI/Ling-3.0-flash.txt: No such file or directory`
and left no artefact at all. Sanitize the id (`${mod//\//_}`) before naming a file.

`--no-tools` probes need node on PATH: `pi` is a node program, so a probe launched with
`PATH=/usr/bin:/bin` exits 127 and its `.err` reads `env: 'node': No such file or
directory` - see `evals/runs/probe-noctx-di-ling.{txt,err,stat}` (0 bytes of stdout,
exit 127, 0 s).

## Layout move: the instrument and the product live here, not in the language repository

Decided 2026-11-18 and executed the same day. Three roles were in one directory, and the
measurements say what that cost: 2 of 10 pass-2 base-arm outputs cite `.agents/skills/eyg-expressions/SKILL.md`
(a baseline that could read the skill), and arms wrote 10 tracked library files plus 13 artefacts
in the language repository that had to be reverted by hand.

Now: `skills/eyg-expressions/` is the product (pi package layout: `package.json` with
`"pi": {"skills": ["./skills"]}`, like `pi-eyg-codemode/`), `instrument/{sweep.sh,grade.sh}` is the
harness, `evals/` holds cases and records, `docs/world/` holds claims. The language repository
keeps no copy; the subject is a detached fixture.

Commands run, and their results, @measured 2026-11-18:

| command | result |
| --- | --- |
| `git worktree add --detach fixtures/d6752f1 d6752f1aa983...` in `../eyg-lang` | the subject tree; arms run there with `--cwd` |
| `instrument/sweep.sh --cwd <fixture> --cases-absolute evals --out <abs>` | `subject:` line, then `fixture.txt` = `provider model fixture-path fixture-commit fixture-repeat cases-dir cases-sha` |
| `bash -n instrument/sweep.sh` / `bash -n instrument/grade.sh` | exit 0 each |
| `cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject <fixture>` | `28 blocks checked, 0 failed` (28 fences: SKILL.md 2, references/effects.md 4, references/syntax.md 22) |
| `bin/agent/audit.sh` (run in the language repo) | exit 0, `audit: clean, 6 warning(s)`, `AGENTS.md is 357 lines; 40 in-repo paths checked, 1 references to other workspaces skipped` |
| `eyg script entry.eyg` (language repo) | `100 passed, 0 failed`, 5.89 s wall |
| `world_verify.mjs --all` (language repo) | `46 claim(s) checked, 0 failed` |
| `world_map.mjs --check` (both roots) | `world map: current.` |
| `world_lint.mjs --root <lab>` / `world_verify.mjs --all --root <lab>` | lint clean; `11 claim(s) checked, 0 failed` |

The check fences run in the subject tree because `import "eyg_packages/standard/index.eyg.json"`
resolves against the cwd: `eyg check -c` with that import exits 0 in the language repo (0.23 s wall)
and 1 (`error: missing reference`) in a scratch cwd. `verify-snippets.sh --subject DIR` applies to
the analysis fences only; `eyg-run` and `sh` fences still run in the scratch cwd so a performed
effect cannot touch the subject.

## UNVERIFIED (today)

| item | status | command / blocker |
| --- | --- | --- |
| does the deepinfra model memorize this repository | OPEN | `instrument/sweep.sh --arm base --repeat 1 --cases 'probe-noctx*'` with `--no-tools`; blocked because the earlier attempt wrote 0 bytes (model id `/` broke the `--out` path) and `node` was missing from the stripped PATH |
| empty-stdout deepinfra model ids | OPEN | blocker: cost, and auth is pi's own (never read); upstream 400 on `maxOutputTokens` for `google/gemini-2.5-flash` suggests the credential reaches deepinfra but that is inference |
| is the +0.0 pass-2 deepinfra delta a real skill effect | REFUTED as evidence | both deepinfra passes were contaminated; only the clean-baseline verdict counts, and it is not graded yet |
| `gleam test` on the touched Gleam packages | BLOCKED | `escript`/`erl` absent on this host (@measured 2026-11-15); report as UNVERIFIED, never PASS |
| pushing / publishing this package | NOT ATTEMPTED | operator holds the grant and the github remote; nothing pushed |
