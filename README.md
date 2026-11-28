# eyg-lang-skill

An EYG language skill for coding agents, plus the instrument and the records that show whether the
skill helps. If you have never opened this tree, start at [docs/guides/start-here.md](docs/guides/start-here.md).
If you are an agent working in it, read [AGENTS.md](AGENTS.md) instead.

| If you want | Go to |
| --- | --- |
| to install the package and run a first gate | [docs/guides/start-here.md](docs/guides/start-here.md) |
| to run, grade or fold a measurement | [docs/guides/how-to.md](docs/guides/how-to.md) |
| the verdict of one measurement, without reading every record | [measured index](docs/guides/measured-index.md) |
| every command, its cost, and what it proves | [docs/guides/reference.md](docs/guides/reference.md) |
| why the tree is split this way | [docs/guides/explanation.md](docs/guides/explanation.md) |
| claims with the command that re-checks each | [docs/world/00-map.md](docs/world/00-map.md) |
| work parked with its trigger and cost | [BACKLOG.md](BACKLOG.md) |
| the documentation work still open | [runbook](docs/world/runbooks/runbook.close-doc-gaps.md) |
| the gate that checks the docs themselves | [docs/check.sh](docs/check.sh) |

Three roles, kept apart deliberately. The **subject** is a detached worktree of
`~/Git/eyg-lang` under `fixtures/`. The **instrument** is `instrument/` and `evals/`. The **skill**
is `skills/eyg-expressions/`, the pi package an installed session gets.

The tree is on GitHub (`git remote get-url chexxor` prints `git@github.com:chexxor/eyg-lang-skill.git`,
`@measured 2026-11-28`); publishing the package is still `BACKLOG.md` B5.
Records under `evals/runs/` keep the workspace's old absolute path inside their `fixture.txt` and
`.log` files, because they record runs taken there. A fresh checkout has no subject: create one
before running the gates.
