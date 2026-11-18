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
