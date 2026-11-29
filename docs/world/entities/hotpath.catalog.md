---
id: hotpath.catalog
type: entity
owner: delegate
status: suspect
verified_at: 2026-11-29
verify: "bash instrument/hotpath.sh --check && bash instrument/hotpath.sh --ledger-check && bash instrument/hotpath.sh --self-test && sh instrument/ablate.sh --self-test | tail -1 | grep -q green && bash instrument/loaded-path-rules.sh"
confidence: high
sources: [instrument/hotpath.sh, instrument/ablate.sh, instrument/loaded-path-rules.sh, evals/hotpath.json, evals/hotpath-ledger.md, docs/world/decisions/ADR-007-removal-evidence-classes.md]
supersedes: null
superseded_by: null
---

# The hot-path catalog: every loaded unit, its bytes, its gate

`evals/hotpath.json` is one row per addressable unit of the loaded path: **34 units** - 29 `##`
sections, the traps table, the front-matter `description:` line, and 3 container units
(`examples/`, `traps/`, and `references/builtins.md` as a whole page, which is also decomposed
into its five sections). Each row carries `page`, `kind`, `selector`, `bytes`, `lines`, `fences`,
`fence_bytes`, `table_bytes`, `prose_bytes`, `class` (fence/table/prose), the gate that re-derives
it or `none`, `evidence` (`gate-derived` or `unmeasured`), `arms_needed` (0 when a gate settles it,
13 when only an arm can), the hypothesis an ablation would test, and its provenance.
`@measured 2026-11-29`: 27,457 loaded bytes of 106,736 package bytes (20 files under
`skills/eyg-expressions/`); 18 units gate-derived, 16 unmeasured; 7 fence units, 9 table units,
18 prose units. The 1,709-byte drop from 29,166 is
the `51a19f3` row in the ledger below.

The unit list is not typed by hand: it is read out of `instrument/ablate.sh`'s MANIFEST, so the
catalog and the variant plan cannot disagree, and every byte figure is read back off the files.
`--check` regenerates and diffs (`bytes`, `class`, `gate`, `arms_needed` per unit), and additionally
proves the **byte partition**: every line of every loaded page belongs to exactly one unit, the
lines no unit owns are that page's lead, and the units plus the leads add up to the file size
(`@measured 2026-11-28`: 0 partition problems; `--check` 0.04 s, 0 requests). `--self-test` plants
a 137-byte drift and a gate change, requires red, then passes the real tree. `--ledger-check`
walks `git rev-list --first-parent` and fails any commit that moved loaded-path bytes without a
row in `evals/hotpath-ledger.md` (`@measured 2026-11-29`: 7 commit rows, green; 6 refusals).
`instrument/load-table.mjs --price <run-dir>` prices each unit from the recorded arms - bytes,
fences, gate, how many arms opened the page, the measured fraction of that page they read, and the
chars and tokens an arm is expected to carry (`@measured 2026-11-28`: 12 of 34 units are offline-safe,
10,279 B, worth only 2,229 chars per arm because 13 of 13 arms never open `references/traps.md`).
Four of those 12 price at 0 chars per arm - no arm opened their page - so only 8 units can show a
paired difference, and the paired run that would settle them is priced in `BACKLOG.md` B14
(`@measured 2026-11-29`).

## Not this

The catalog is not in `skills/`: it lives in `instrument/` and `evals/` so it costs a session zero
loaded bytes (`invariant.package-fits-budget`, `@measured 2026-11-29: TOTAL 32,661 of 40,000`).
It is not a scoreboard: `evidence: unmeasured` means no gate can settle that unit and no arm has -
the number of arms needed is stated, not guessed.
