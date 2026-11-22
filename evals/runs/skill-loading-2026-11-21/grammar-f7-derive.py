#!/usr/bin/env python3
# grammar-f7-derive.py - the per-block VALIDITY rate of the emitted EYG, read out of a
# graded run dir's grades.txt. Reads ONLY that file; writes nothing, runs nothing,
# sends nothing. Costs ~0.02 s wall.
#
#   ./evals/runs/skill-loading-2026-11-21/grammar-f7-derive.py [grades-file]
#
# A block is VALID when the library's own checker accepted it: any command grade.sh
# labelled with `check` (`check -c`, `check from repo-cwd`, `script-file check`) exited 0.
# `eval -c` / `run -c` exits are NOT validity - an unhandled effect is a runtime problem.
# `eyg blocks:` is grade.sh's own count of fenced ```eyg blocks, which is NOT score.mjs's
# blocks=/fences= count (score.mjs also counts fences with no `eyg` info string).
import re, sys, collections

path = sys.argv[1] if len(sys.argv) > 1 else \
    "evals/runs/2026-11-21-strata-iqs-n5/grades.txt"

blocks = collections.OrderedDict()
cur = None
for line in open(path):
    m = re.match(r"^=== (.+)\.txt ===$", line.strip())
    if m:
        cur = m.group(1)
        blocks[cur] = {}
        continue
    m = re.match(r"^block (\d+) \[([^\]]*)\] exit=(-?\d+)", line)
    if m and cur is not None:
        blocks[cur].setdefault(int(m.group(1)), []).append((m.group(2), int(m.group(3))))

def arm(name):
    return "base" if "base" in name.split(".") else "skill"

def case(name):
    m = re.search(r"(\d\d-[a-z-]+)\.(base|skill)", name)
    return m.group(1) if m else "?"

def valid(blk):
    return any(rc == 0 for cmd, rc in blk if "check" in cmd)

def agg(sel):
    arms = answered = nb = ok = 0
    for name, d in blocks.items():
        if not sel(name):
            continue
        arms += 1
        if d:
            answered += 1
        for blk in d.values():
            nb += 1
            if valid(blk):
                ok += 1
    return arms, answered, nb, ok

def fmt(label, a, ans, nb, ok):
    rate = f"{100*ok/nb:.1f}%" if nb else "n/a"
    return f"{label}: arms={a} answered={ans} blocks={nb} check_exit_0={ok} rejected={nb-ok} validity={rate}"

print(f"run dir read: {path}")
a, ans, nb, ok = agg(lambda n: True)
print("TOTAL    " + fmt("all", a, ans, nb, ok))
for cls in ("base", "skill"):
    print(fmt(cls, *agg(lambda n, cls=cls: arm(n) == cls)))
print("--- per case: blocks, accepted, rejected, answered arms ---")
for c in sorted({case(n) for n in blocks if case(n) != "?"}):
    row = [fmt(a, *agg(lambda n, c=c, a=a: case(n) == c and arm(n) == a))
           for a in ("base", "skill")]
    print(c, " | ".join(row))
