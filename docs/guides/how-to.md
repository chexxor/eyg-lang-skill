# How to work in this tree

Each section is one task, with its cost and the gate that proves it did it. The commands are on
[reference](reference.md); the reasons are on [explanation](explanation.md). Every fact names the
claim that owns it, so a page can go stale without lying about the tree.

## Resume parked work

1. Open [BACKLOG.md](../../BACKLOG.md) and pick the item whose trigger matches what you are doing.
   Every item names its trigger and its cost (`lab.workspace` owns the file's role).
2. Open [the goal plan](../world/runbooks/runbook.finish-the-goal-here.md) for the ordered steps of
   the shipping goal, or [runbook.close-doc-gaps](../world/runbooks/runbook.close-doc-gaps.md) for
   the documentation milestone.
3. Run the gates on [start-here](start-here.md) before any edit. A red gate stops the session
   (`pi --world-model-check` and `lab.instrument` own what those gates are).

## Change the product

The line budget is `invariant.skill-line-budget`, and the four areas you can change are named by
`docs.gap.features`.

1. Read `skills/eyg-expressions/SKILL.md` and the reference it points at. Do not recall the rule;
   read it.
2. Write the wrong shape and the right shape as two fences, `eyg-fail` and `eyg`.
3. Run the product gate:

   ```sh
   cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1
   ```

   Expect the block count to move by the fences you added, and 0 failed. Save the output under
   `evals/runs/verify-snippets-<date>/`.

## Install the skill into a harness

One copy of the skill lives in the package: `skills/eyg-expressions/`. `./install-skill.sh` puts
that directory at a harness path. The default is a dry run, and a target inside this repository is
refused, so a second copy cannot be committed here. `lab.install` owns the path table and its
sources, each read 2026-11-21; `docs.gap.install` stays open until anything is published.

```sh
./install-skill.sh --list            # every harness root, one note per harness
./install-skill.sh --harness claude  # dry run: prints the plan, writes nothing
./install-skill.sh --harness hermes --apply
./install-skill.sh --all --apply     # every harness root found under $HOME
./install-skill.sh --harness codex-project --project ~/work/app --apply
./install-skill.sh --self-test       # the same paths inside a temp HOME, 7 checks
```

pi needs no copy: it reads this repository as a package, so `pi install <this repo>` is the
install. opencode, Hermes and the shared `~/.agents/skills` store can also scan extra roots, so a
clone can be pointed at instead of copied. `lab.install` names each config key and marks that path
UNVERIFIED: none of the three harnesses is installed on this host.

Read the harness's own page before repeating a path: [Claude Code skills](https://code.claude.com/docs/en/skills), [opencode skills discovery](https://opencode.ai/docs/skills/), [Hermes skills](https://hermes-agent.nousresearch.com/docs/user-guide/features/skills), [Codex CLI skill paths](https://www.agensi.io/learn/where-are-codex-cli-skills-stored), the [Agent Skills specification](https://agentskills.io/specification).

## Run a measurement pass

A pass is an event, not a loop. Thirteen cases, two arms and five repeats cost about 1161 s of
sweep plus 282 s of grading. That is roughly 130 model requests. `lab.instrument` owns the
instrument and its costs, and `ADR-001-instrument-outside-language-repo` owns why the pass runs in
the subject.

1. Confirm the subject is clean, and stop if it is not (`invariant.subject-left-clean` is that rule):

   ```sh
   git -C fixtures/d6752f1 status --porcelain
   ```

2. Prove the provider answers before the batch. Use a one-request probe, not `pi auth check`:
   `trap-17` records that the check answers `not_ready` for a path this host does not take while
   the probe answers in 6 s.
3. Launch, then record the pass's own fixture dirt in `<run-dir>/fixture-dirt.txt` and revert it
   before grading (`invariant.subject-left-clean` ends the gate at 0 dirt lines).
4. Grade by executing what each answer produced (`lab.instrument` owns `grade.sh`):

   ```sh
   instrument/grade.sh --repo-cwd fixtures/d6752f1 --contexts evals/contexts <run>/*.txt
   ```

5. Score with the flag after the run directory (`trap-18` is the flag-order trap):

   ```sh
   node instrument/score.mjs <run-dir> --verbose
   ```

6. Fold, and read the behaviour count it prints. A fold that reports `read 0 behaviours` exits 0
   and proves nothing (`invariant.harness-parses` and `trap-18` own that shape):

   ```sh
   node instrument/aggregate.mjs <run-dir> <earlier-run-dir> ...
   ```

7. Name the fixture and the cases in the record, or the table cannot be re-run. `layout-provenance`
   owns that rule. Expect some cases to report `(k/5)` because fewer passes covered them;
   `docs.gap.edges` states which.

## Write a doc page

1. One page owns one fact. `ADR-003-doc-audiences-and-kinds` owns the four kinds and which page
   serves which audience; link the claim that owns the fact you state, from
   [docs/world/entities/](../world/entities/).
2. A claim gets a `verify:` command that runs offline, under 20 s, and can fail. `docs.gap.install`,
   `docs.gap.configuration`, `docs.gap.features` and `docs.gap.edges` are four claims written that
   way today.
3. Run [docs/check.sh](../check.sh) after writing. It gates the four doc kinds, the README length,
   that every relative link resolves, and that every guide names the claims it leans on.
4. Keep persistent narrative in `notes/`, never in `docs/world/`. `lab.context` owns what this
   workspace loads, and the workspace's `note-keeping` skill owns the note front-matter.
