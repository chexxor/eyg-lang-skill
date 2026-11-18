# Invariants - what must never become false

Owner-edited only. Three to seven entries, each with a verify command that can fail.

---
id: invariant.example
type: invariant
owner: human
status: draft
verified_at: 2026-11-18
verify: "test -f docs/world/invariants.md"
confidence: low
sources: [docs/world/invariants.md]
supersedes: null
superseded_by: null
---

Replace this record with the real invariant, and give it a command that can fail. A
claim with no command that can fail is a wish, not an invariant.
---
id: layout-provenance
type: invariant
owner: delegate
status: current
verified_at: 2026-11-18
verify: "test -f evals/runs/2026-11-18-clean-baseline-di/fixture.txt"
confidence: high
sources: [evals/runs/2026-11-18-clean-baseline-di/fixture.txt, instrument/sweep.sh]
supersedes: null
superseded_by: null
---

# Every recorded run names its fixture

A measured table without the fixture it was measured on cannot be re-run. Each run dir carries
`fixture.txt`: `provider model fixture-repeat fixture-commit cases-sha cases-count`.
