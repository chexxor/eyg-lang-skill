---
name: hotpath-catalog-shape
description: Why the hot-path catalog counts 35 units, why its bytes do not sum to the loaded bytes, and which seven variants the ablation should run first.
date: 2026-11-28
---

# The shape of the catalog, and the two decisions behind it

**The unit list is ablate.sh's, not a hand-typed table.** The catalog and the ablation plan are
the same list read by two different scripts (`instrument/hotpath.sh` parses
`instrument/ablate.sh`'s MANIFEST). The alternative - a JSON someone maintains - drifts the
moment a section is renamed, and a drifted catalog is worse than no catalog because it reads as
evidence. The cost is that the catalog cannot describe a unit the manifest does not name; when a
selector matches nothing, `--check` prints it under `unmatched` and exits 1, so an omission shows
up as a red gate rather than as a quiet absence.

**35 units, 29,166 loaded bytes: the numbers disagree on purpose.** Three units are containers -
`examples/`, `traps/` and `references/builtins.md` as a whole page - and a container overlaps the
sections inside it. So summing `bytes` over all units gives 37,090, not 29,166. Rather than hide
that, `--check` proves a partition: every line of every loaded page belongs to exactly one
non-container unit, the lines no unit owns are that page's lead, and units plus leads equal the
file size exactly. A reader who wants "how many bytes is this unit" gets a number that adds up;
a reader who wants "how many bytes does a session load" gets `loaded_bytes`. Both are derived,
neither is asserted.

**The prioritised ablation is seven variants, not thirty-five.** 35 x 13 = 455 arms is not a
decision anyone will make on a loopback server, so the plan prices the seven units that are both
ungated (no script can tell whether they work) and big (>=900 B). Bytes are the proxy for cost and
"no gate" is the proxy for ignorance: those two together are the only place an ablation can teach
something nobody knows. The gated units are deliberately excluded - their text is re-derived by a
script, so removing it would break a gate before it ever reached an arm, and that is a fact about
the gate, not about the skill.
