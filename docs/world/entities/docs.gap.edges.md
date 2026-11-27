---
id: docs.gap.edges
type: entity
owner: delegate
status: current
verified_at: 2026-11-27
verify: "grep -q '^fixtures/' .gitignore && grep -rql 'eyg-skill-lab' evals/runs && test -d evals/runs/new-case-rules-selftest-2026-11-18"
confidence: high
sources: [.gitignore, evals, fixtures, docs/guides/explanation.md]
---

# The gap: the edge cases a reader trips on, unnamed

Three behaviours of this tree surprise every new reader, and no page states them. This claim
carries them; `docs/guides/explanation.md` explains why each exists.

## What is true today

- `fixtures/` is in `.gitignore` at line 1. A detached subject worktree is transient: a fresh
  checkout has none, and `git worktree add --detach fixtures/<sha> <sha>` makes one.
- Historical records keep an old path. `grep -rl eyg-skill-lab evals/runs` still answers hits,
  because those files record runs taken in the workspace's old name. Rewriting one rewrites the
  record, so the old path stays.
- The three newest cases are graded offline only. `evals/runs/new-case-rules-selftest-2026-11-18/`
  proves their scoring rules without a model request; the 13-case pass measures them at N=5, and
  earlier passes measured 10 cases, so a fold reports them at `(k/5)`.

## Not this

- It is not a fixture reference. The command that creates a subject worktree is in
  `docs/guides/reference.md`, and the invariant that keeps it clean is `invariant.subject-left-clean`.
- It is not permission to edit a record. Historical files under `evals/runs/` are left as they are.
- It is not a scoring rule. The case rules and their self-tests live under `evals/`.
