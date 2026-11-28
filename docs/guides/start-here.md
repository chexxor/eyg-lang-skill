# Start here

This package is one thing: the `eyg-expressions` language skill for coding agents, plus the
instrument and the records that show whether the skill helps. Read this page if you have never
opened the tree. Read [AGENTS.md](../../AGENTS.md) instead if you are an agent working inside it.

The four pages of this set answer different needs. This one gets you to a working first run.
See [how-to](how-to.md) for a specific task, [reference](reference.md) for every command, and
[explanation](explanation.md) for why the tree is split the way it is.

## 1. See what the package is

Run this from the repository root. It prints the layout and the claims, and it costs under a
second. The four areas you can run are named by `docs.gap.features`, and `lab.workspace` owns what
this directory is.

```sh
node pi-simple-world-model/bin/world_map.mjs --print
```

## 2. Create the subject

Gates and passes run inside a **subject**: a detached worktree of the language repository at a
named commit. It is gitignored and transient, so a fresh checkout has none: `docs.gap.edges` states
that edge, and `ADR-001-instrument-outside-language-repo` owns why the worktree exists.

```sh
git worktree add --detach fixtures/<sha> <sha>
```

The rule that keeps the measurement honest lives in
[invariant.subject-left-clean](../world/invariants.md). A pass that edits the subject edits
the library it is measuring, and the next measurement is of a different thing.

## 3. Run the gates

Every gate is offline and needs no model request. Run them in this order, cheapest first, and
expect every one to exit 0:

```sh
node pi-simple-world-model/bin/world_lint.mjs   # the claim schema, 0.05-0.07 s
node pi-simple-world-model/bin/world_map.mjs --check # is the index current, 0.05-0.08 s
node pi-simple-world-model/bin/world_verify.mjs --all # every claim's own command, 0.4-0.8 s
sh docs/check.sh # the doc rules and the product gates, 16.5 s @measured 2026-11-19
```

`pi --world-model-check` exits 0 when the world model is clean, and it reports whether the
`world_model` tool is registered for this session.

## 4. Read one verdict

The question this workspace exists to answer is "does the skill help?". One line answers it today:
see [BACKLOG.md](../../BACKLOG.md) B1 for the measured delta and the G6 verdict, and
[evals/measured.md](../../evals/measured.md) for every score ever taken. Do not read the score
sections in order; open the last one, which is dated.

## 5. What is not true of a fresh checkout

- Nothing is published as a package. `git remote -v` names the `chexxor` remote
  (`git@github.com:chexxor/eyg-lang-skill.git`, `main` pushed 2026-11-28), and publishing the package
  is [BACKLOG.md](../../BACKLOG.md) B5, which needs a signatory and an operator grant. There is therefore
  still no npm address to install this package from, and no install command for it has ever been run here.
  `docs.gap.install` states what an installed session gets and leaves that step open.
- A package path in a `.pi/settings.json` resolves against that file's own directory, not the
  repository root. See [docs.gap.configuration](../world/entities/docs.gap.configuration.md)
  for the command that proves it.
