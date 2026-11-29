# eyg-lang-skill

This workspace is one pi package: the `eyg-expressions` EYG language skill for coding
agents, plus the instrument that measures it and the records of every measurement ever
taken. The language it measures lives in `~/Git/eyg-lang`; a detached worktree of it
lives here under `fixtures/` so an eval arm can never read the skill it is measuring
nor edit the library it is measuring against.

A human reader starts at [docs/guides/start-here.md](./docs/guides/start-here.md); this file is the
always-loaded layer for agents. Read [README](./README.md) for the three roles (subject / instrument / skill) and
[BACKLOG.md](./BACKLOG.md) for work that is parked - every item there names its trigger
and its cost. `docs/world/runbooks/runbook.finish-the-goal-here.md` is the ordered plan
for resuming the paused shipping goal in a session opened here.

## How to use this file

This file is the always-loaded layer. Deeper knowledge lives in
`.agents/skills/<name>/SKILL.md` (workspace skills) and in `skills/eyg-expressions/`
(the product), read on demand, one at a time.

1. Read this file.
2. Open only the skill whose `description` matches the task.
3. Follow that skill's "Read first" list - those are this workspace's own documents.
4. If a skill and the code disagree, the code is right and the skill is the bug: fix the
   skill in the same commit.

## Skills index

| Skill | Use when |
| --- | --- |
| eyg-expressions | writing, reading, fixing or reviewing `.eyg` source (the product itself) |
| eyg-run | running, evaluating, scripting or type-checking EYG with the CLI |
| note-keeping | the start and end of any non-trivial task |
| project-world-model | a claim in `docs/world/` is about to be acted on, or the map and the tree disagree |
| skill-editing | cutting, moving or budgeting anything on the loaded path of `skills/eyg-expressions/` |

`gleam-gate`, `snapshot-review`, `effect-change`, `eyg-test` and `fork-sync` are the
language repository's skills and are NOT ported here: this workspace ships no Gleam, no
birdie snapshots, no new effects and no `eyg_packages/`.

## Clock in (every session)

1. Read `docs/world/00-map.md` - the generated tier-0 index of this workspace.
2. `pi --world-model-check` - must exit **0**; it lints, checks the index and reports
   whether the `world_model` tool is registered. A non-zero exit stops the session.
3. Open `BACKLOG.md` and the runbook above; a parked item without a trigger is lost, not
   parked, so re-state it before resuming it.
4. `docs/world/invariants.md` before touching the product: the line budget and the clean
   fixture are invariants with commands, not house rules.

## The loops, and the cost of each (wall time, `@measured 2026-11-18`)

Anything under a second is a loop; anything slower is an event and names its cost.

| area | loop | cost |
| --- | --- | --- |
| the world model gate | `pi --world-model-check` | 18.5-19.0 s wall, dominated by pi starting a session (`@measured 2026-11-28`; 0.92 s on 2026-11-18) |
| the schema gate | `node pi-simple-world-model/bin/world_lint.mjs` | 0.05 s, offline, no token |
| index freshness | `node pi-simple-world-model/bin/world_map.mjs --check` | 0.07 s |
| every claim re-derived | `node pi-simple-world-model/bin/world_verify.mjs --all` | 17.8-18.1 s, 68 claims, 0 failed `@measured 2026-11-28` - the commands the claims name dominate |
| the product (every snippet executed) | `cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1` | 7.2-10.6 s, 81 blocks, 0 failed `@measured 2026-11-28` |
| the subject is unedited | `git -C fixtures/d6752f1 status --porcelain \| wc -l` | must print 0 |
| the harness parses | `bash -n instrument/*.sh && node --check instrument/score.mjs && node --check instrument/aggregate.mjs && node --check instrument/profile.mjs` | offline |
| why a recorded arm failed | `node instrument/profile.mjs <run-dir> [<run-dir> ...]` (`--self-test` proves it can classify) | 0.08 s, 260 arms read, 0 requests `@measured 2026-11-23` |
| what an arm really carried | `node instrument/load-table.mjs <run-dir> --tokens` (`--self-test` offline) | 0.24 s, 13 arms, 0 requests `@measured 2026-11-28` |
| the suite of the subject | `cd fixtures/d6752f1 && eyg script entry.eyg` | 6.1 s, 100 passed 0 failed |
| one eval pass over 13 cases | `instrument/sweep.sh` + `instrument/grade.sh` | **an event**: sweep 1190-1321 s plus grade 216-259 s, ~130 provider requests; the serial default adds the arm walls (1108 s each on the LAN server) |
| the launch gate (1-3 arms, never the pass) | `instrument/launch-gate.sh --provider <p> --model <m> --arms 3 --cwd fixtures/d6752f1 --out <run>` | **an event**: 1-3 arms, 0 spend on a declared-zero provider; it prints the wall twice (last attempt, then counting retried attempts at the cap); `--self-test` 3.2 s, 0 requests, defaults its subject to `fixtures/d6752f1` and records in the gitignored lab (`@measured 2026-11-29) |
| folding passes | `instrument/aggregate.mjs` | 0.03 s, 0 requests |
| the four artefacts that decide a score can be shown red | `node instrument/score.mjs --self-test`; `node instrument/aggregate.mjs --self-test`; `bash instrument/grade.sh --self-test`; `cd skills/eyg-expressions && ./scripts/check-builtins.sh --self-test` | 0.035-0.406 s each, 0 requests, planted red printed before clean green `@measured 2026-11-26` |
| every offline self-test, in one command | `bash instrument/all-red.sh` (`--list` prints the entries, `--with-checks` adds the world and doc gates) | 53 s for the 23 self-tests, 96-99 s with the checks, offline, 0 requests `@measured 2026-11-28` |
| the doc rules | `sh docs/check.sh` | 30.6-31.8 s wall, 31 checks, offline, 0 requests `@measured 2026-11-28` |
| a one-line change to product prose | the snippet gate above | the loop that keeps references from drifting |
| the package fits its declared budget | `./skills/eyg-expressions/scripts/check-budget.sh` (`--self-test` proves it can go red) | 0.085 s, 0 requests, 34,370 of 40,000 bytes `@measured 2026-11-25` |
| the package's citations | `cd skills/eyg-expressions && ./scripts/check-links.sh --subject ../../fixtures/d6752f1` (`--self-test` proves it can go red) | 0.03-0.05 s, 53 citations, 0 dead, 0 requests `@measured 2026-11-25` |
| the grammar the package teaches | `cd skills/eyg-expressions && ./scripts/check-grammar.sh --subject ../../fixtures/d6752f1` (`--self-test` proves it can go red) | 1.2-4.0 s, 22 productions, 43 parses, 0 drifted, 0 requests `@measured 2026-11-23` |
| the exit status and message each trap row quotes | `cd skills/eyg-expressions && ./scripts/check-exits.py` (`--self-test` proves it can go red) | 2.4 s, 23 rows, 26 claims, 0 drifted, 0 requests `@measured 2026-11-23` |
| the package directory holds only declared entries | `cd skills/eyg-expressions && ./scripts/check-tree.sh` (`--self-test` proves it can go red) | 0.10 s, 24 entries, 0 undeclared, 0 requests `@measured 2026-11-25` |
| the hot-path catalog is current | `bash instrument/hotpath.sh --check` (and `--ledger-check`; `--self-test` proves it can go red) | 0.048 s / 0.236 s, 35 units, 29,166 loaded bytes, 0 requests `@measured 2026-11-28` |
| the loaded pages obey the four rules | `bash instrument/loaded-path-rules.sh` (`--self-test` plants all four violations) | 0.048 s, 5 pages, 0 problems, 0 requests `@measured 2026-11-28` |
| the ablation plan still renders | `bash instrument/ablate.sh --self-test` | 4.9 s, 35 variants, 0 problems, 0 requests `@measured 2026-11-28` |
| what an arm actually opened | `node instrument/trace.mjs <arm.json>`; `node instrument/load-table.mjs <run-dir>` (`--self-test` on both) | 0.025-0.03 s offline, 0 requests `@measured 2026-11-28` |

The generated `00-map.md` footer names `npm run world`, `npm run world:lint` and `npm run world:map`
aliases that do not exist here: this `package.json` has no `scripts`. The real commands are the four
in the rows above, run from this root with no `--root`.

## Hard rules

- **A push is not a publish.** The workspace has a remote, `chexxor` ->
  `git@github.com:chexxor/eyg-lang-skill.git`, and `main` is pushed to it (`@measured 2026-11-28`).
  The package publish still needs a signatory and an administrator grant the operator holds
  (`BACKLOG.md` B5). Local commits are fine; anything that leaves this tree is the operator's call.
- **UNVERIFIED is not PASS.** The Gleam half of the language repository's gate cannot run
  on this host (`which escript erl` exits 2), so any claim about a Gleam package stays
  UNVERIFIED - `BACKLOG.md` B6.
- **The subject is read-only.** `fixtures/d6752f1` is a detached worktree of
  `~/Git/eyg-lang`; arms write into it only under the recorded revert, and a gate ends with
  `git -C fixtures/d6752f1 status --porcelain` printing 0 lines.
- **Do not edit the language repository from here.** Cross-workspace writes make the two
  trees drift; a needed change there is a patch plus a decision, not an edit.
- **Records keep their own paths.** `evals/runs/**` prints the old absolute path
  (`~/Git/eyg-skill-lab`) inside `fixture.txt` and `.log` files: they record runs taken
  there. Rewriting a historical path rewrites the record.
- **Ground every claim** with the file read, the command run and the date
  (`@measured 2026-11-18 by ...`).
- **Prefer EYG over prose for the language under test**; bash is the tool for the gates
  above. EYG itself has no effect that runs a shell command.

## Escalate, do not guess

Ask the operator before: adding an EYG effect, changing `spec/` or the library in
`~/Git/eyg-lang`, changing `.pi/settings.json` (which changes what tools a session here
gets), launching a sweep pass (an event of ~25 min and ~130 requests), or publishing.

## Definition of done

A change here is done when each line is true and stated with its command:

- [ ] the matching skill was read, not recalled;
- [ ] `pi --world-model-check` exits 0 and `world_lint.mjs` is clean on every claim page
      touched - UNVERIFIED is not PASS;
- [ ] `sh docs/check.sh` exits 0 after any page under `README.md` or `docs/guides/**` moved;
- [ ] `world_map.mjs` regenerated after any claim moved, and `--check` answers current;
- [ ] the product gate shows the block count moving by the fences added, still 0 failed;
- [ ] every snapshot/diff of a record was read line by line and is explained;
- [ ] a new case rule has an offline self-test under `evals/runs/<name>/`;
- [ ] a note written today is verified today or deleted;
- [ ] the commit message says what was tried and rejected, if anything was.

## Maintaining this file and the skills

- **Trigger, then edit.** A command that failed, a correction from the operator, or a
  lookup needed twice updates the matching skill in the same commit.
- **Budget.** This file stays under 160 lines (135 on 2026-11-18). A workspace skill stays
  under 80 lines; the product's `SKILL.md` stays at 80 and its detail lives in
  `references/`, one hop away.
- **Paths are claims.** Every path written here or in a skill is a claim about this tree.
- **`verified:` is a promise.** Bump a skill's `verified:` only after re-running its
  commands, never because the file was read.
- **Facts here, procedures in the guides.** Never put a procedure in this file; never put
  a workspace fact in a guide.

## Notes on this workspace's own state

- A session opened here owns its goal: `​.pi/goals/active_goal_*.md` is read from the
  workspace that runs the session, so the goal paused in `~/Git/eyg-lang` is not resumed
  from here - start a new one from `BACKLOG.md` and the runbook.
- The goal task pager is broken: `get_goal(section="tasks")` cursors answer
  `Invalid or stale cursor` after any task update. Query one id with `task_id`, or read
  the goal file (`docs/world/traps.md` trap-11).
- The world-model tool is **vendored here** (`pi-simple-world-model/`, declared in
  `.pi/settings.json`), not borrowed through `../eyg-lang`; `BACKLOG.md` B4 and
  `docs/world/decisions/ADR-002-world-model-tool-vendored.md` record why.
- `.pi/settings.json` is tracked and declares two project packages: the vendored world-model copy
  and `npm:@woksin/pi-context-budget`, whose installed copy sits in gitignored `.pi/npm/`. It also
  carries the compaction reserve for this host's model. `docs/guides/reference.md` owns the numbers;
  `BACKLOG.md` B12 keeps the half that lives in `~/.pi/agent/`.
