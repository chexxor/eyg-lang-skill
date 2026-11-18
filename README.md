eyg-expressions-skill
=====================

A pi package: the `eyg-expressions` language skill plus the instrument that proves it helps.

  skills/eyg-expressions/   the product - SKILL.md, references/, scripts/ (check-snippet.sh,
                          verify-snippets.sh). This is what `pi install` gives an agent.
  instrument/               the harness - sweep.sh runs the arms, grade.sh executes what an
                          answer produced and counts exits. Dev tooling, not shipped advice.
  evals/                    the cases, the run dirs, and measured.md (every score ever run).
  docs/world/               claims with `verify` commands; run the lint from this directory.
  fixtures/                 detached fixture trees of the language repo (gitignored, transient).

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
8437 s of arm wall. Gates: lint 0.05 s, map check 0.05 s, verify --all 0.3-1 s, verify-snippets
under 6 s.

The language repository keeps NO copy of this skill; the package is the single home.
