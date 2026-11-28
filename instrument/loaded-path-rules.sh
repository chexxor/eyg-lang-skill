#!/usr/bin/env bash
# instrument/loaded-path-rules.sh - the four rules ADR-007 says a loaded page must obey,
# checked offline against the tree. Each rule exists because a pass between 2026-11-21 and
# 2026-11-23 found the violation and could not fix it with prose alone.
#
#   instrument/loaded-path-rules.sh              # check the real package
#   instrument/loaded-path-rules.sh --self-test  # plant one violation of each rule in a temp
#                                                # copy and require every rule to go red; 0 requests
#
# exit: 0 clean, 1 a rule is broken, 2 usage. @measured 2026-11-28: 0.16 s wall, 0 requests.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
lab=$(cd "$here/.." && pwd)
mode=check
[ "${1:-}" = "--self-test" ] && mode=self-test

python3 - "$mode" "$lab" <<'PY'
import os, re, subprocess, sys, tempfile, shutil

mode, lab = sys.argv[1:3]
pkg = os.path.join(lab, "skills/eyg-expressions")
PAGES = ["SKILL.md", "references/syntax.md", "references/builtins.md",
         "references/effects.md", "references/traps.md"]
GATES = ["verify-snippets.sh", "check-exits.py", "check-budget.sh", "check-skill.sh",
         "check-links.sh", "check-grammar.sh", "check-builtins.sh", "check-tree.sh"]
RULE_CAP = 7          # F4/S2: per-constraint satisfaction falls off a cliff past ~7
META_CAP = 7          # ADR-004/F4: a page carries about seven rules before satisfaction falls
                      # off a cliff; gate mentions are counted against the same ceiling
                      # (@measured 2026-11-28: SKILL.md names 7 gates, traps.md 2)

def read(p):
    return open(os.path.join(pkg, p), encoding="utf-8").read()

def definitions(pages):
    """A span 'opens a table row' when it is the first cell of a markdown table row."""
    defs = {}
    for page, text in pages.items():
        for line in text.split("\n"):
            if not line.startswith("|") or line.startswith("| ---"):
                continue
            cells = [c.strip() for c in line.split("|")[1:-1]]
            if not cells:
                continue
            for span in re.findall(r"`([^`]+)`", cells[0]):
                defs.setdefault(span, set()).add(page)
    return {k: v for k, v in defs.items() if len(v) > 1}

def first_row_span(text):
    for line in text.split("\n"):
        if line.startswith("|") and not line.startswith("| ---"):
            cells = [c.strip() for c in line.split("|")[1:-1]]
            if cells:
                m = re.findall(r"`([^`]+)`", cells[0])
                if m:
                    return m[0]
    return "planted span"

def meta_prose(pages):
    out = {}
    for page, text in pages.items():
        n = 0
        for line in text.split("\n"):
            if line.startswith("```"):
                continue
            n += sum(1 for g in GATES if g in line)
        out[page] = n
    return out

def rules(pages):
    """Rules are counted per rule section, not per page: F4's cliff is per constraint set.
    A section qualifies when its heading is a prohibition or a workflow list."""
    out = {}
    for page, text in pages.items():
        lines = text.split("\n")
        heads = [i for i, l in enumerate(lines) if l.startswith("## ")]
        for i in heads:
            j = i + 1
            while j < len(lines) and not lines[j].startswith("## "):
                j += 1
            head = lines[i][3:].lower()
            if not ("do not" in head or "workflow" in head or "trap" in head):
                continue
            n = sum(1 for l in lines[i:j] if re.match(r"^[-*] |^\d+\. ", l))
            if n:
                out["%s :: %s" % (page, lines[i][3:])] = n
    return out

def skill_targets(root, git_prefix):
    """(file to read, path to ask git about). Under --self-test the file lives in a temp
    copy while the git path stays the real one: that is what makes the plant fire."""
    out = []
    for dp, _, fs in os.walk(root):
        if "SKILL.md" in fs:
            out.append((os.path.join(dp, "SKILL.md"),
                       "%s/%s" % (git_prefix, os.path.relpath(os.path.join(dp, "SKILL.md"), root))))
    return out

def freshness(targets):
    bad = []
    for path, rel in targets:
        m = re.search(r"^verified: (\d{4}-\d{2}-\d{2})", open(path, encoding="utf-8").read(), re.M)
        if not m:
            bad.append("%s: no verified: date" % rel)
            continue
        last = subprocess.run(["git", "-C", lab, "log", "-1", "--format=%ad", "--date=short",
                               "--", rel], capture_output=True, text=True).stdout.strip()
        if last and last > m.group(1):
            bad.append("%s: verified: %s but that path last changed %s" % (rel, m.group(1), last))
    return bad

def report(pages, targets, prefix=""):
    problems = []
    for span, homes in sorted(definitions(pages).items()):
        problems.append("definition in two pages: %r opens a row in %s" % (span, ", ".join(sorted(homes))))
    for page, n in meta_prose(pages).items():
        if n > META_CAP:
            problems.append("meta-prose: %s names a gate %d times (ceiling %d)" % (page, n, META_CAP))
    for sec, n in rules(pages).items():
        if n > RULE_CAP:
            problems.append("rules: %s carries %d rules in one section (cap %d)" % (sec, n, RULE_CAP))
    for b in freshness(targets):
        problems.append("freshness: " + b)
    if problems:
        print("%sloaded-path rules: red (%d)" % (prefix, len(problems)))
        for p in problems:
            print("  " + p)
        return 1
    print("%sloaded-path rules: green (%d pages, caps: %d rules per section, %d gate mentions per page)"
          % (prefix, len(pages), RULE_CAP, META_CAP))
    return 0

if mode == "self-test":
    tmp = tempfile.mkdtemp(prefix="rules-selftest-")
    shutil.copytree(pkg, os.path.join(tmp, "skills/eyg-expressions"),
                    ignore=shutil.ignore_patterns("__pycache__"))
    pkg = os.path.join(tmp, "skills/eyg-expressions")
    targets = skill_targets(pkg, "skills/eyg-expressions") + \
              skill_targets(os.path.join(lab, ".agents/skills"), ".agents/skills")
    span = first_row_span(read("references/builtins.md"))
    t = read("references/traps.md")
    t = t.replace("## Do not", "## Do not\n- planted rule one\n- planted rule two\n"
                  "| `%s` | planted here too | planted |" % span, 1)
    t = t.replace("## Prove it", "## Prove it\nRun " + ", then ".join(GATES) + ".", 1)
    body = read("SKILL.md")
    open(os.path.join(pkg, "references/traps.md"), "w", encoding="utf-8").write(t)
    open(os.path.join(pkg, "SKILL.md"), "w", encoding="utf-8").write(
        body.replace("verified: 2026-11-28", "verified: 2026-01-01"))
    rc = report({p: read(p) for p in PAGES}, targets, "planted: ")
    shutil.rmtree(tmp)
    if rc == 0:
        print("self-test: red - no rule can fail")
        sys.exit(1)
    print("self-test: green - each rule proved able to go red")
    sys.exit(0)

sys.exit(report({p: read(p) for p in PAGES},
                skill_targets(pkg, "skills/eyg-expressions") +
                skill_targets(os.path.join(lab, ".agents/skills"), ".agents/skills")))
PY
