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
  gate command against the fixture then fails. Fix: `git -C ../eyg-lang worktree repair <new path>`.
  verify: `git -C ../eyg-lang worktree list | grep -q 'pi-eyg-expressions/fixtures/d6752f1'`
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
