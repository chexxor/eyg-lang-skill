---
id: lab.skill-loads
type: entity
owner: delegate
status: current
verified_at: 2026-11-26
verify: "sh skills/eyg-expressions/scripts/check-skill.sh --self-test > /dev/null && sh skills/eyg-expressions/scripts/check-skill.sh > /dev/null && grep -q '^name: eyg-expressions$' skills/eyg-expressions/SKILL.md"
confidence: high
sources: [skills/eyg-expressions/SKILL.md, skills/eyg-expressions/scripts/check-skill.sh, evals/runs/skill-loading-2026-11-20/00-record-load-failure.txt, evals/runs/skill-loading-2026-11-20/40-front-matter-fixed-green.txt]
supersedes: null
superseded_by: null
---

# The product skill parses, and a loader advertises it

Every `SKILL.md` in this repository has front matter that parses, and the gate that says so can
fail. `skills/eyg-expressions/scripts/check-skill.sh` is that loader run offline: PyYAML for the
parse, then the Agent Skills rules for `name`, `description` and top-level keys. It answers
`green, 0 failing of 4 SKILL.md files`, and `--self-test` plants four broken skills and requires
all four checks to fire.

It was not always true. Measured 2026-11-20 (`00-record-load-failure.txt`): the product front
matter was one unquoted scalar containing a colon, so the parse failed and pi's own loader
(`dist/core/skills.js`) advertised three skills from this tree and not the product one - a package
that declared a skill and shipped none. `40-front-matter-fixed-green.txt` records the same loader
after the fix, naming `eyg-expressions` with no diagnostics.

Two YAML readers describe that one defect differently, and the gate depends on this: PyYAML answers
"mapping values are not allowed here" at line 2 column 51, pi's reader answers "Nested mappings are
not allowed in compact mappings" at line 2 column 14. A check that matched message text would have
agreed with one reader and missed the other, so `check-skill.sh` tests the parse and never the
wording.

## Not this

- Not a claim that every harness advertises the skill. Only pi's loader was run here; Claude Code,
  Codex CLI and opencode are not installed on this host, so their loaders are UNVERIFIED.
- Not a claim about usefulness. Parsing is necessary and not sufficient: whether the skill changes
  an answer is what the eval arms measure, and the last measured pass is `evals/measured.md`.
- Not the owner of the line budget. `invariant.skill-line-budget` owns the 80 lines, and
  `invariant.package-fits-budget` owns the bytes.
