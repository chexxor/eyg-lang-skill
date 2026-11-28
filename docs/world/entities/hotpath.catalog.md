---
id: hotpath.catalog
type: entity
owner: delegate
status: current
verified_at: 2026-11-28
verify: "bash instrument/hotpath.sh --check && bash instrument/hotpath.sh --ledger-check && bash instrument/hotpath.sh --self-test && sh instrument/ablate.sh --self-test | tail -1 | grep -q green && bash instrument/loaded-path-rules.sh"
confidence: high
sources: [instrument/hotpath.sh, instrument/ablate.sh, instrument/loaded-path-rules.sh, evals/hotpath.json, evals/hotpath-ledger.md, docs/world/decisions/ADR-007-removal-evidence-classes.md]
supersedes: null
superseded_by: null
---

# The hot-path catalog: every loaded unit, its bytes, its gate

`evals/hotpath.json` is one row per addressable unit of the loaded path: **35 units** - 30 `##`
sections, the traps table, the front-matter `description:` line, and 3 container units
(`examples/`, `traps/`, and `references/builtins.md` as a whole page, which is also decomposed
into its five sections). Each row carries `page`, `kind`, `selector`, `bytes`, `lines`, `fences`,
`fence_bytes`, `table_bytes`, `prose_bytes`, `class` (fence/table/prose), the gate that re-derives
it or `none`, `evidence` (`gate-derived` or `unmeasured`), `arms_needed` (0 when a gate settles it,
13 when only an arm can), the hypothesis an ablation would test, and its provenance.
`@measured 2026-11-28`: 29,166 loaded bytes of 104,724 package bytes; 18 units gate-derived,
17 unmeasured; 7 fence units, 9 table units, 19 prose units.

The unit list is not typed by hand: it is read out of `instrument/ablate.sh`'s MANIFEST, so the
catalog and the variant plan cannot disagree, and every byte figure is read back off the files.
`--check` regenerates and diffs (`bytes`, `class`, `gate`, `arms_needed` per unit), and additionally
proves the **byte partition**: every line of every loaded page belongs to exactly one unit, the
lines no unit owns are that page's lead, and the units plus the leads add up to the file size
(`@measured 2026-11-28`: 0 partition problems; `--check` 0.04 s, 0 requests). `--self-test` plants
a 137-byte drift and a gate change, requires red, then passes the real tree. `--ledger-check`
walks `git rev-list --first-parent` and fails any commit that moved loaded-path bytes without a
row in `evals/hotpath-ledger.md` (`@measured 2026-11-28`: 8 rows, green).

## Not this

The catalog is not in `skills/`: it lives in `instrument/` and `evals/` so it costs a session zero
loaded bytes (`invariant.package-fits-budget`, `@measured 2026-11-28: TOTAL 34,370 of 40,000`).
It is not a scoreboard: `evidence: unmeasured` means no gate can settle that unit and no arm has -
the number of arms needed is stated, not guessed.
