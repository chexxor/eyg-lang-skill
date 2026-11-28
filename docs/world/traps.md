# Traps - what looks right and is wrong

Append-only. One entry per trap, three lines at most, naming the wrong path taken
and the command that proves the trap still applies. Earn an entry only after losing at least five
tool calls to a wrong assumption.

- 2026-11-18 — an eval arm run in the language repository edits the library: the 2026-11-17
  sweep wrote 10 tracked files plus 13 new artefacts, all adopted. Fix: `sweep.sh --cwd <fixture>` and
  revert the list; see `evals/measured.md`. verify: `grep -q 'checkout HEAD' evals/measured.md`
- 2026-11-18 — a no-skill base arm in the language repository can READ the skill it is measuring,
  so the "baseline" is contaminated: 2 of 10 pass-2 base outputs cite `.agents/skills/eyg-expressions/SKILL.md`.
  Fix: sweep with `--cwd <fixture>` where the fixture worktree of HEAD has no untracked skill. verify: `grep -q 'contaminat' evals/measured.md && grep -q -- '--cwd' instrument/sweep.sh`
- 2026-11-18 — `--cwd <fixture>` with a relative `--out` wrote NOTHING: the shell cwd stays the caller's
  while the runner chdirs, so `out` resolved outside the package. `sweep.sh` absolutizes `--out` (grep `out:0:1`). verify: `grep -q 'out:0:1' instrument/sweep.sh`
- 2026-11-18 — a model id containing `/` (`inclusionAI/Ling-3.0-flash`) turns an `--out` name into a path
  into a nonexistent directory, and a probe then writes 0 bytes while exiting 0. Sanitize with
  `${mod//\//_}` before naming any file. verify: `grep -q 'A model id with a slash in it' evals/measured.md`
- 2026-11-18 — `grade.sh` grades from a scratch cwd, which cannot resolve repo-relative imports
  (`../eyg_packages/...` answers exit 1 `missing reference`) while `-c` resolves against grade.sh's own
  cwd. Fix: `--repo-cwd <fixture>` runs the check there (added 2026-11-18). verify: `grep -q -- '--repo-cwd' instrument/grade.sh`
- 2026-11-18 — a `--no-tools` probe whose `--out` path is bad leaves an empty file and a non-zero
  `.stat`, which reads as "the model said nothing": it said nothing because nothing was written. verify: `grep -q 'probe-noctx' evals/measured.md`
- 2026-11-18 — an arm whose answer has no `eyg` fence wrote its code as a file in the subject, so EXEC
  scores a correct answer as a failure (9th pass `01.skill.2`, 0 blocks). Fix: the uniform query
  suffix "in your answer". verify: `grep -q 'file inside the subject' evals/measured.md`
- 2026-11-18 — `cmd && cmd && nohup sweep &` starts nothing: the `&` backgrounds the whole chain and no
  log appears. Fix: `nohup ... & disown` as one statement, then poll `<run>/*.stat`. verify: `grep -q 'no log and no arms' evals/measured.md`
- 2026-11-18 — a sweep launched at 20 concurrent requests gets `429 engine_overloaded` empty answers that
  grade as failures (61 of 100 arms in the 11th pass). Fix: `--chunk C --retry-429 N` (added to sweep.sh).
  verify: `grep -q 'engine_overloaded' evals/measured.md && grep -q 'retry-429' instrument/sweep.sh`
- 2026-11-18 — `verify-snippets.sh` run from the lab root answers `no --subject dir`: a relative `--subject`
  resolves against the script's own directory. Fix: run it from `skills/eyg-expressions` (phrase in
  `evals/measured.md`). verify: `grep -q 'no --subject dir' evals/measured.md`
- 2026-11-18 — the goal task pager: `get_goal(section="tasks")` cursors answer `Invalid or stale cursor`
  after any task update, so pending task ids cannot be paged. Fix: query one id with `task_id`, or read
  `.pi/goals/active_goal_*.md` in the language repo. verify: `grep -q 'goal task pager' docs/world/traps.md`
- 2026-11-18 — an arm's `pi` shim that reads a variable exported by its caller counts nothing: `sweep.sh`
  runs `env PATH=...`, which clears the environment (so the retry loop saw 3 refusals and failed instead
  of `retries=2`). Fix: keep the shim's state next to itself (`dirname "$0"`). verify: `grep -q 'clears the' instrument/selftest-retry.sh && grep -q 'dirname' instrument/selftest-retry.sh`
- 2026-11-18 — refreshing a day's gate record over the same tracked name (`output.txt`) silently loses the
  earlier run of the same gate. Fix: one name per run, and recover the tracked copy with
  `git show HEAD:<path> > <archive>`. verify: `grep -q 'output-earlier-41-blocks.txt' evals/measured.md`
- 2026-11-18 — renaming the workspace moves the fixture worktree but not its gitdir pointer, so every
  gate command against the fixture then fails. Fix: `git -C ../eyg-lang worktree repair <new path>`;
  it fired again on the 2026-11-28 rename. verify: `git -C ../eyg-lang worktree list | grep -q 'eyg-lang-skill/fixtures/d6752f1'`
- 2026-11-18 — a `cp -r ../x/tool ./tool` typed from the session cwd copies a tree into itself and leaves
  `tool/tool/` in the source repo, which later reads as an identical copy. Fix: absolute paths in every
  `bash` call (the shell cwd is the session's, never the last `cd`'s). verify: `grep -q 'into itself' docs/world/traps.md && test ! -e ../eyg-lang/pi-simple-world-model/pi-simple-world-model`
- 2026-11-18 — a claim whose `verify` greps a shape the body does not have fails the day it is written, and
  the pass rewrites it to `status: suspect` and stamps `verified_at` with the tool's UTC date while `date +%Y-%m-%d`
  answers the local one. Fix: grep the text that is there, re-run before committing. verify: `grep -q 'UTC date' docs/world/traps.md`
- 2026-11-19 — `pi auth check --provider deepinfra` answers `not_ready` (`reason: provider_not_found`) and `--model inclusionAI/Ling-3.0-flash` answers `invalid` while a one-request `pi -p` probe on that model returns in 6 s: the check is not the call path. Fix: gate a launch on a probe arm (`auth-probe.{txt,err,stat}` in the run dir), not on the check. verify: `grep -q 'provider_not_found' evals/measured.md && grep -q 'auth-probe' evals/measured.md`
- 2026-11-19 — `instrument/score.mjs --verbose <run>` reads `--verbose` as the RUN DIR, opens `--verbose/grades.txt`, exits 1 and leaves a 0-line `scorecard.txt`; `aggregate.mjs` then prints `read 0 behaviours` and still exits 0, so the fold silently measures nothing. Fix: `score.mjs <run-dir> --verbose`, then check the `read N behaviours` line against the arm count. verify: `grep -q "read 0 behaviours" evals/measured.md && grep -q "takes .--verbose. AFTER the run dir" evals/measured.md`
- 2026-11-21 — a variant renderer built its removal path off the SOURCE (`os.path.join(pkg, path)`) and so deleted
  `references/builtins.md`, `examples/` and `traps/` from the live package; recovered by replaying this session's
  `write`/`edit` calls out of `~/.pi/agent/sessions/**.jsonl`. Fix: write only under the copy; digest-check the package. verify: `grep -q 'refusing to write inside the package' instrument/ablate.sh && sh instrument/ablate.sh --self-test | tail -1 | grep -q green`
- 2026-11-21 — `evals/runs/skill-loading-2026-11-20/08-additive-best-practices.txt` says "No fence
  and no builtin name was removed" while the one eyg fence in SKILL.md was swapped for a different program, so the fold example it taught is gone from the body. Fix: the swap, both blocks and the four executed surviving homes are in `evals/runs/skill-loading-2026-11-21/01-skillmd-fence-swap.txt`. verify: `grep -q 'THE OLD BLOCK' evals/runs/skill-loading-2026-11-21/01-skillmd-fence-swap.txt && grep -q 'THE NEW BLOCK' evals/runs/skill-loading-2026-11-21/01-skillmd-fence-swap.txt`
- 2026-11-22 — an arm runs with `cwd = fixtures/d6752f1`, and the SUBJECT's own `AGENTS.md` clocks in with `pi --world-model-check`, so every later arm re-stamps the subject's claim pages: the count is 20 mid-pass, 0 after the revert, then 20 AGAIN at the end of the same pass.
  Fix: the gate is `git -C fixtures/d6752f1 checkout HEAD -- .` run at the END of a gate (not once mid-pass), and the dirt is only `docs/world/` `verified_at` lines (`git -C fixtures/d6752f1 status --porcelain | grep -vc "docs/world/"` prints 0); no `.eyg` source is touched.
  verify: `grep -q 'checkout HEAD' evals/runs/2026-11-21-strata-iqs-n5/fixture-dirt.txt && test "$(git -C fixtures/d6752f1 status --porcelain | wc -l)" -eq 0`
- 2026-11-22 — `node pi-simple-world-model/bin/world_map.mjs` run without `--check` rewrites the caller's
  own claim pages in place (21 `verified_at` lines go dirty) and prints only `world map: regenerated.`,
  so `> new.md` yields a 1-line file. Fix: `--check` to ask, no flag to rewrite. verify: `grep -q '1-line file' docs/world/traps.md`
- 2026-11-23 — the SUBJECT page `docs/world/entities/cli.run-effect-path.md` groups `eyg eval` with `run`
  and `script` as handing unhandled effects to the host, and its own check greps only the shared `execute.gleam` path: `eval.gleam:21` calls `execute.pure_loop`, `eyg eval -c 'perform StandardOut("x")'` answers `error: unhandled effect` and prints nothing, while `eyg run -c` prints `x`. Fix: the package says eval stays pure.
  verify: `grep -q execute.pure_loop fixtures/d6752f1/packages/gleam_cli/src/eyg/cli/eval.gleam && grep -q 'stays pure and answers' skills/eyg-expressions/references/effects.md`
- 2026-11-23 — `python3 -m py_compile` on the new python gate left `scripts/__pycache__/` inside the package, and
  `instrument/ablate.sh --self-test` read the `.pyc` as a file every rendered variant had gained: 14 variants, 14 problems,
  world gate red on a claim it does not own. Fix: run a python gate as a script, never compile it into the tree; `__pycache__/` and `*.pyc` are ignored. verify: `grep -q '__pycache__' .gitignore && ! test -e skills/eyg-expressions/scripts/__pycache__ && sh instrument/ablate.sh --self-test | tail -1 | grep -q green`
- 2026-11-24 — `.pi/settings.json` sets a compaction `reserveTokens` of 20480, and a reader assumes that is the number in force here. It is keyed `strata/qwen3.8-flash-next-iq3_s`, the loopback provider; a session opened here today runs `strata-server/qwen3.8-flash-next-iq3_xxs`, whose reserve and handoff live in `~/.pi/agent/settings.json` and `~/.pi/agent/context-budget.json` - the reserve was 26214 on 2026-11-24, 40960 at 15:20 on 2026-11-27 and 20836 at 22:27 the same day, because the handoff extension recalibrates them. Fix: read the model pair first (`PI_PROVIDER` and `PI_MODEL`), then the override that matches it; `docs.gap.configuration` now states both. verify: `grep -q strata/qwen3.8-flash-next-iq3_s .pi/settings.json && ! grep -q strata-server .pi/settings.json && grep -q strata-server/qwen3.8-flash-next-iq3_xxs $HOME/.pi/agent/settings.json && grep -q strata-server/qwen3.8-flash-next-iq3_xxs $HOME/.pi/agent/context-budget.json`
- 2026-11-21 — a queued provider answers only when it reaches you, so launching arms in parallel makes every arm slower: `--chunk 5 --timeout 600` left 66 of 130 arms killed at the cap with `Request was aborted` in `.err`, and the retry list (`engine_overloaded|rate limit|^429`) matched none of them - a `timeout` kill writes NOTHING to `.err`, so all 66 graded as empty answers and four cases measured nothing.
  Fix: sweep.sh defaults to `--serial` (one `pi -p` in flight), retries that text and rc 124 with a growing backoff, and `instrument/launch-gate.sh` reports the natural per-arm wall and the spend before the pass is launched. verify: `grep -q 'chunk=0 serial=1' instrument/sweep.sh && grep -q 'Request was aborted' instrument/sweep.sh && grep -q 'launch-gate: every arm answered' instrument/launch-gate.sh && grep -q 'PASS' evals/runs/serial-path-selftest-2026-11-23/00-selftest.txt`
- 2026-11-27 — a claim whose `verify` command greps a NUMBER in a file this repository does not own goes red on its own.
  The same claim passed at 15:20 and failed at 22:27 the same day: the handoff extension rewrote
  `~/.pi/agent/settings.json` between the two runs. Fix: grep the key, never the value. verify: `grep -q strata-server/qwen3.8-flash-next-iq3_xxs docs/world/entities/docs.gap.configuration.md && grep -q strata-server/qwen3.8-flash-next-iq3_xxs docs/world/traps.md`
- 2026-11-24 — `instrument/launch-gate.sh --self-test` with no `--provider`/`--model` answers `need --provider and --model` (exit 2), and with them it wrote its shim records into `evals/runs/launch-gate-<date>/` and left them beside the real records. Fix: the shim run needs both flags, and `--self-test` now sends its records to the gitignored `.ai-work/launch-gate-shim/runs` it deletes at the end. Same correction: the 2026-11-21 entry says a `timeout` kill writes NOTHING to `.err`; measured 2026-11-24 all 66 rc=124 arms of that pass carry a 20-byte `Request was aborted` and 0 left an empty `.err`, so rc 124 is the belt signal, not the only handle. verify: `grep -q 'launch-gate-shim/runs' instrument/launch-gate.sh && grep -q 'have a NON-EMPTY' evals/runs/launch-gate-2026-11-23-strata-server/00-gate.txt`
- 2026-11-28 — a skill's front-matter `verified:` date is a promise its commands were re-run, and nothing
  checked it: `skills/eyg-expressions/SKILL.md` said 2026-11-18 while its path last changed 2026-11-26.
  Fix: `instrument/loaded-path-rules.sh`. verify: `bash instrument/loaded-path-rules.sh | grep -q green && grep -q RULE_CAP instrument/loaded-path-rules.sh`
- 2026-11-28 — a `pi -p` arm can exit 0 and answer nothing: the json stream ends with `"stopReason":"error"`,
  the `.txt` is empty and the `.stat` reads like a clean arm. Fix: `sweep.sh --trace` retries such a stream
  and writes `answered=no` in the `.stat`. verify: `grep -q '"stopReason":"error"' instrument/sweep.sh && node instrument/trace.mjs --self-test | grep -q 'planted dead arm caught'`
- 2026-11-28 — a page that lists its own gates is meta-prose, and it is counted nowhere: `SKILL.md` named
  7 gate scripts on 2026-11-28 while the ADR-004 ceiling is about seven rules per page. Fix: the ceiling is
  a number in the gate, not a sentence in an ADR. verify: `grep -q 'META_CAP = 7' instrument/loaded-path-rules.sh && bash instrument/loaded-path-rules.sh --self-test | grep -q 'meta-prose'`
- 2026-11-28 — a cut that "went to references/" is only real if the section is still there: four passes
  asserted homes without naming them. Fix: `instrument/hotpath.sh --emit` writes `evals/hotpath-ledger.md`,
  every row naming class, surviving home and gate, and a placeholder row is red. verify: `grep -q 'The refusals' evals/hotpath-ledger.md && bash instrument/hotpath.sh --self-test | grep -q 'ledger self-test: green'`
- 2026-11-28 — `sweep.sh`'s default `*.json` counted `evals/hotpath.json` as a case and died on a Node stack
  trace after 13 arms (`evals/runs/hotpath-trace-2026-11-28/02-case-glob-crash.txt`). Fix: the default is
  `[0-9]*.json` and a matched file with no string `query` is skipped out loud. verify: `grep -q "\[0-9\]\*\.json" instrument/sweep.sh && bash instrument/selftest-case-glob.sh | grep -q 'case-glob: PASS'`
- 2026-11-28 — a `.stat` line read as exactly four fields (`rc wall model retries=k`) mis-parses every arm once
  the load trace appends `loaded=` and `answered=`: the launch gate reported 0 arms and died in its own arithmetic,
  and `selftest-serial.sh` read the loaded model as the retry count. verify: `grep -qF "retries=[0-9]*" instrument/launch-gate.sh && grep -qF "retries_of" instrument/selftest-serial.sh && grep -qF "retries=2" instrument/selftest-retry.sh`
- 2026-11-28 — `--cwd <fixture>` keeps the arm out of the skill but puts the SUBJECT's own `AGENTS.md`
  (21,429 B at `fixtures/d6752f1/AGENTS.md`, which says "When writing eyg code read the syntax guide")
  beside this workspace's (12,189 B) in every arm's prompt: a base arm is not guidance-free. verify: `grep -qF 'fixtures/d6752f1/AGENTS.md' evals/runs/hotpath-trace-2026-11-28/03-token-share.txt && grep -q 'When writing eyg code' fixtures/d6752f1/AGENTS.md`
- 2026-11-28 — a pass is not context-frozen: `AGENTS.md` is read from the working tree at each arm's start,
  so the 13-arm trace pass carried two contexts (32,802 chars in 9 arms, 33,558 in 4) because the file was
  edited mid-pass. Fix: commit before launching; `load-table.mjs --tokens` warns when they differ. verify: `grep -q 'WARNING: the project instructions were not the same' evals/runs/hotpath-trace-2026-11-28/03-token-share.txt && grep -q 'were not the same for every arm' instrument/load-table.mjs`
