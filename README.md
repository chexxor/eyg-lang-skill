pi-eyg-expressions
==================

A pi package: the `eyg-expressions` language skill plus the instrument that proves it helps.

  skills/eyg-expressions/   the product - SKILL.md, references/, scripts/ (check-snippet.sh,
                          verify-snippets.sh). This is what `pi install` gives an agent.
  instrument/               the harness - sweep.sh runs the arms, grade.sh executes what an
                          answer produced and counts exits. Dev tooling, not shipped advice.
  evals/                    the cases, the run dirs, and measured.md (every score ever run).
  docs/world/               claims with `verify` commands; run the lint from this directory.
  fixtures/                 detached fixture trees of the language repo (gitignored, transient).
  BACKLOG.md                work deferred on 2026-11-18; every item names its trigger and its cost.

Three roles, kept apart deliberately:

  subject    a DETACHED worktree of ~/Git/eyg-lang at a named sha:
             `git worktree add --detach fixtures/<sha> <sha>`; sweeps run there with --cwd,
             so an arm cannot read the skill it is measuring nor edit the library it is in.
  instrument this workspace, above.
  skill      skills/eyg-expressions, above.

Why the split exists: measured, not styled - on 2026-11-18 a base arm in the language repo
quoted the in-repo SKILL.md (2 of 10 outputs cite it), and arms wrote 10 tracked library
files plus 13 artefacts that had to be reverted by hand. Both confounds are now impossible.

Costs, wall time: 10 cases x 2 arms x 3 repeats on deepinfra/Ling-3.0-flash, 14-380 s per arm,
788 s wall for the sample (@measured 2026-11-17/18); a clean-baseline sweep of the same set summed
8437 s of arm wall. The set on disk is 13 cases as of 2026-11-18 - 11/12/13 carry rules proven
offline (`evals/runs/new-case-rules-selftest-2026-11-18/`) and have never been asked of a model.
Gates: lint 0.05 s, map check 0.05 s, verify --all 0.3-1 s, verify-snippets 6.4 s at 59 fences.

The language repository keeps NO copy of this skill; the package is the single home.

Renamed 2026-11-18 from `~/Git/eyg-skill-lab` to `~/Git/pi-eyg-expressions`, the pi-package naming
the other packages in this home use; `package.json` `name` moved with the directory. Records under
`evals/runs/` still print the old absolute path inside their `fixture.txt` and `.log` files, because
they are records of runs taken at that path.
