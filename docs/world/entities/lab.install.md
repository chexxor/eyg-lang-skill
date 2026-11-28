---
id: lab.install
type: entity
owner: delegate
status: current
verified_at: 2026-11-28
verify: "test -x install-skill.sh && ./install-skill.sh --self-test > /dev/null && test \"$(find . -maxdepth 6 -type d -name eyg-expressions -not -path './.git/*' -not -path './fixtures/*' | wc -l)\" -eq 1"
confidence: high
sources: [install-skill.sh, package.json, evals/runs/skill-loading-2026-11-20/14-install-multi-harness.txt]
supersedes: null
superseded_by: null
---

# The package ships one skill directory and one installer

`skills/eyg-expressions/` is the only copy of the skill in this repository, and `install-skill.sh`
at the root is the only thing that copies it. The command is a dry run unless `--apply` is given,
and it refuses any target that resolves inside this repository, so a second committed copy is a
refusal rather than a rule. `--self-test` runs every path into a temporary `HOME` and digests the
package before and after, so the tool that installs a skill cannot eat the skill it installs.

| harness | skills root | how the path was read |
| --- | --- | --- |
| pi | no copy - `pi install <this repo>` | `package.json` declares `pi.skills = ["./skills"]` |
| Claude Code | `~/.claude/skills/<name>`, project `.claude/skills` | code.claude.com/docs/en/skills, read 2026-11-21 |
| Codex CLI | `~/.codex/skills/<name>`, project `.codex/skills` | agensi.io/learn/where-are-codex-cli-skills-stored and blog.fsck.com/2025-12-19/codex-skills/, read 2026-11-21 |
| opencode | `~/.config/opencode/skills/<name>`, project `.opencode/skills` | opencode.ai/docs/skills discovery table, read 2026-11-21 |
| Hermes | `~/.hermes/skills/<name>`, project `.hermes/skills` and `.agents/skills` | hermes-agent.nousresearch.com/docs/user-guide/features/skills, read 2026-11-21 |
| shared store | `~/.agents/skills/<name>`, project `.agents/skills` | the compatibility roots opencode scans, and `~/.agents/.skill-lock.json` on this host |

Measured 2026-11-21 (`evals/runs/skill-loading-2026-11-20/14-install-multi-harness.txt`): a copy
installed at a Claude-style root is advertised by pi's own loader with no diagnostics;
`pi install ./pkg --local` from a scratch workspace exits 0 in 0.31 s and `pi list` names it; this
workspace's own `.pi/settings.json` is byte-identical across that block.

## Not this

Not the instructions: the steps a human types live in [docs/guides/how-to.md](../../guides/how-to.md),
and this page owns only the shape of the package and the fact that one installer exists. Not the
published artifact: the tree is on a remote but the package is not published from it, so
`docs.gap.install` stays open. Not each harness's own loading rules - its documentation owns those, and this page quotes it.

## UNVERIFIED, on purpose

That Claude Code, Codex CLI or opencode advertises a copy at its own path is not measured here:
none of the three is installed on this host, and the paths are quoted from their docs. The
copy-free paths - Hermes `skills.external_dirs`, an opencode `skills` entry, a Hermes tap of this
repository - are documented and not executed, because each edits the operator's configuration or
needs a published package address this workspace does not yet have.
