#!/usr/bin/env python3
"""audit-package.py - measure what a harness would load for this skill, offline.

Prints, for the skill package in this directory's parent:
  1. size per markdown file: lines, words, bytes, fence count;
  2. the hop graph: which paths the skill body writes, and whether each resolves inside
     the package, inside the subject, or nowhere in this checkout;
  3. package files no written path reaches;
  4. duplicate-fact candidates: code spans and headings that appear in more than one file.

Nothing here is a judgement about quality. It is the number a budget gate holds and the
list a deletion decision has to name. Heuristic rows are labelled HEURISTIC.

usage: scripts/audit-package.py [--subject DIR] [--package DIR]
exit: 0 always; this script measures, the budget gate (check-budget.sh) is the one that
fails. --package points the measurement at a copy of a package rather than at this one,
which is how the budget gate's self-test proves it can go red without touching this tree.
"""
import os, re, sys, collections

here = os.path.dirname(os.path.abspath(__file__))
pkg = os.path.dirname(here)
subject = None
argv = sys.argv[1:]
while argv:
    if argv[0] == "--subject" and len(argv) > 1:
        subject = os.path.abspath(argv[1])
        argv = argv[2:]
    elif argv[0] == "--package" and len(argv) > 1:
        pkg = os.path.abspath(argv[1])
        argv = argv[2:]
    else:
        print(f"usage: {os.path.basename(__file__)} [--subject DIR] [--package DIR]")
        sys.exit(2)

print(f"package measured: {pkg}")

md = ["SKILL.md"] + sorted(
    "references/" + f for f in os.listdir(os.path.join(pkg, "references"))
    if f.endswith(".md")
)

print("== size per file (what a harness loads when it opens it)")
print(f"{'file':<28} {'lines':>6} {'words':>6} {'bytes':>7} {'fences':>7}")
tot = [0, 0, 0, 0]
texts = {}
for rel in md:
    t = open(os.path.join(pkg, rel), encoding="utf-8").read()
    texts[rel] = t
    row = [t.count("\n"), len(t.split()), len(t.encode()), len(re.findall(r"^```", t, re.M))]
    tot = [a + b for a, b in zip(tot, row)]
    print(f"{rel:<28} {row[0]:>6} {row[1]:>6} {row[2]:>7} {row[3]:>7}")
print(f"{'TOTAL':<28} {tot[0]:>6} {tot[1]:>6} {tot[2]:>7} {tot[3]:>7}")
print("note: bytes and words are a proxy. Loaded model tokens are not measured here;")
print("      a novel syntax costs more per character than prose, so treat this as a floor.")

print("\n== whole .eyg files the snippet gate runs (loaded only when something opens them)")
eyg_files = []
for d in ("examples", "traps"):
    if os.path.isdir(os.path.join(pkg, d)):
        eyg_files += sorted(f"{d}/{f}" for f in os.listdir(os.path.join(pkg, d)) if f.endswith(".eyg"))
ftot = 0
for rel in eyg_files:
    t = open(os.path.join(pkg, rel), encoding="utf-8").read()
    ftot += len(t.encode())
    print(f"  {rel:<34} {t.count(chr(10)):>4} lines {len(t.encode()):>7} bytes")
print(f"  {'subtotal':<34} {'':>4}        {ftot:>7} bytes   ({len(eyg_files)} files)")

paths = collections.OrderedDict()
for rel, t in texts.items():
    for m in re.finditer(r"`([A-Za-z0-9_][A-Za-z0-9_./-]*\.(?:md|eyg|sh|json|toml))`", t):
        paths.setdefault(m.group(1), []).append(rel)

print("\n== hops written in the package (HEURISTIC: backticked file names)")
inside, other, dead = [], [], []
for p, srcs in paths.items():
    if os.path.exists(os.path.join(pkg, p)):
        inside.append(p)
    elif subject and os.path.exists(os.path.join(subject, p)):
        other.append(p)
    else:
        dead.append(p)
    print(f"  {p:<52} {'package' if p in inside else ('subject' if p in other else 'MISSING'):>8}  from {', '.join(sorted(set(srcs)))}")
print(f"  resolves inside the package: {len(inside)}; resolves only in the subject tree: {len(other)}; resolves nowhere here: {len(dead)}")
if dead:
    print("  MISSING paths:", ", ".join(dead))

print("\n== package files no written path reaches (HEURISTIC)")
on_disk = []
for root, _, files in os.walk(pkg):
    if os.path.basename(root) == "scripts":
        continue
    for f in files:
        rel = os.path.relpath(os.path.join(root, f), pkg)
        if (rel.endswith(".md") and rel != "SKILL.md") or rel.endswith(".eyg"):
            on_disk.append(rel)
unreached = [p for p in on_disk if p not in inside]
print("  " + (", ".join(unreached) if unreached else "none"))

print("\n== duplicate-fact candidates (HEURISTIC: identical code spans / headings in >1 file)")
spans = collections.defaultdict(set)
heads = collections.defaultdict(set)
for rel, t in texts.items():
    for m in re.finditer(r"`([^`\n]{3,60})`", t):
        spans[m.group(1).strip()].add(rel)
    for m in re.finditer(r"^#{2,3} (.+)$", t, re.M):
        heads[m.group(1).strip()].add(rel)
dup = {k: v for k, v in spans.items() if len(v) > 1 and not k.startswith("!") is False or (len(v) > 1 and re.match(r"^(![a-z_0-9]+|\$|eyg |[a-z_]+\()", k))}
# a span is a DEFINITION in a file when it opens a table row there: that is the copy a
# dedup may cut. A span that only ever appears inside a sentence is a use, and cutting a
# use costs the reader a hop rather than a duplicate fact.
defs = collections.defaultdict(set)
for rel, t in texts.items():
    for m in re.finditer(r"^\| `([^`\n]{3,60})`", t, re.M):
        defs[m.group(1).strip()].add(rel)
for k in sorted(dup)[:25]:
    where = ", ".join(sorted(dup[k]))
    d = ("opens a table row in: " + ", ".join(sorted(defs[k]))) if k in defs else \
        "appears only inside sentences - no page defines it as a row"
    print(f"  {k:<44} in {where}\n  {'':<44} {d}")
print(f"  code spans appearing in more than one file: {len(dup)}")
for k in sorted(h for h, v in heads.items() if len(v) > 1):
    print(f"  heading reused: {k} in {', '.join(sorted(heads[k]))}")

# The vocabulary a dedup may never empty. The counts are printed, not asserted: a lane
# that cuts duplicate spans has to be able to show that every name kept an entry.
print("\n== vocabulary the package must keep (HEURISTIC: each name needs one full entry)")
row_names = sorted(set(re.findall(r"^\| `(![a-z_][a-z_0-9]*)`", texts.get("references/builtins.md", ""), re.M)))
span_names = sorted(set(m.group(1) for t in texts.values() for m in re.finditer(r"`(![a-z_][a-z_0-9]*)`", t)))
cmds = sorted(set(m.group(1) for t in texts.values() for m in re.finditer(r"`eyg ([a-z-]+)", t)))
cmd_spans = sorted(set(m.group(0).strip("`") for t in texts.values() for m in re.finditer(r"`eyg [a-z-]+(?: -c)?", t)))
print(f"  builtin names defined as a table row in references/builtins.md: {len(row_names)}")
print(f"  distinct `!name` code spans in the package: {len(span_names)} "
      f"({len(span_names) - len(row_names)} metasyntactic: "
      + ", ".join(sorted(set(span_names) - set(row_names))) + ")")
print(f"  distinct `eyg <subcommand>` names taught: {len(cmds)} ({', '.join(cmds)})")
print(f"  distinct `eyg ...` code spans: {len(cmd_spans)}")
print(f"  builtin rows + eyg command spans = {len(row_names) + len(cmd_spans)}")
for c in cmds:
    files = sorted(rel for rel, t in texts.items() if re.search(rf"`eyg {c}\b", t))
    print(f"  {c:<8} {len(files)} file(s): {', '.join(files)}")
missing = [n for n in row_names if n not in span_names]
print(f"  names with a row but no span anywhere: {len(missing)}" + (f" ({', '.join(missing)})" if missing else ""))
