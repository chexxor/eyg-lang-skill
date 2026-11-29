---
id: lab.package-self-installed
type: entity
owner: delegate
status: current
verified_at: 2026-11-29
verify: "node -e 'const p=JSON.parse(require(\"fs\").readFileSync(\".pi/settings.json\")).packages; if (!p.includes(\"..\")) process.exit(1)' && grep -q 'eyg-expressions' evals/runs/skill-loading-2026-11-21/probe-install2/E2-names.txt && test -f evals/runs/skill-loading-2026-11-21/probe-install2/arms.txt && test -f evals/runs/skill-loading-2026-11-21/05-install-proof.txt"
confidence: high
sources: [.pi/settings.json, evals/runs/skill-loading-2026-11-21/05-install-proof.txt, evals/runs/skill-loading-2026-11-21/probe-install2/arms.txt, package.json]
supersedes: null
superseded_by: null
---

# A session opened in this repository gets the product skill

`pi install . -l` was run at this root on 2026-11-21, which appends `".."` to `.pi/settings.json`'s
`packages` - the path from that file to this repository root, the same form the existing
`../pi-simple-world-model` entry uses. `pi list` resolves it to
`/home/chexxor/Git/pi-eyg-expressions`, so this repository is a package of itself, and its skills
come from `skills/` at this root.

That contributes exactly one skill and no extension and no prompt template: `ls skills/` prints
`eyg-expressions`, and the two `find`es in `05-install-proof.txt` show `extensions/` and `prompts/`
exist only inside `pi-simple-world-model/`, not at this root - so installing the root scans nothing
under `fixtures/` and loads no second copy of anything.

The loader was measured through pi, not assumed: five arms against this host's local strata server
with the default tools and cwd = this repository. The three skill roots a session here had BEFORE
the install cost +445 prompt tokens on their own, the product costs +270 on its own, and what the
loader discovers now costs +645; asked to name the skills in its instructions, the model named four
and one of them is `eyg-expressions`
(`evals/runs/skill-loading-2026-11-21/05-install-proof.txt`, `probe-install2/arms.txt`). With
`--no-tools` pi attaches no skills block at all and the token delta is 0, which is why the token
figures in `02-token-probe.txt` are a floor and not the shape a real session pays.

## Not this

Not the steps a human types: those live in [docs/guides/how-to.md](../../guides/how-to.md), and
not the shape of the package or the one installer - `lab.install` owns those. Not a published
artifact: the tree is pushed to a remote, but the package is not published from this workspace, so
`docs.gap.install` stays open.
Not what other harnesses do with this package - their own documentation owns those roots.
