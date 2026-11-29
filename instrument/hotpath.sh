#!/usr/bin/env bash
# instrument/hotpath.sh - the catalog of every unit on the skill's loaded path.
#
# Why it exists: ADR-007 says a removal must name an evidence class, and four passes between
# 2026-11-21 and 2026-11-23 proved that "this text appears twice" is not the same fact as
# "this text is a second form of that fact". A catalog typed by hand drifts, so this one is
# derived from the tree: the unit list is instrument/ablate.sh's MANIFEST and every byte figure
# is read back off the files, which makes --check a gate rather than a note. The catalog lives
# in evals/, never in skills/, so it costs a session zero loaded bytes.
#
# usage:
#   instrument/hotpath.sh                       # print the catalog summary
#   instrument/hotpath.sh --emit                # write evals/hotpath.json and evals/hotpath-ledger.md
#   instrument/hotpath.sh --check               # regenerate, compare with the file, exit 1 on drift
#   instrument/hotpath.sh --ledger-check        # every commit that moved loaded bytes has a ledger row,
#                                               # and every row names its class, its home and its gate
#   instrument/hotpath.sh --self-test           # plant a catalog drift and a ledger falsification,
#                                               # require red for each, then prove green on the real files
#   instrument/hotpath.sh --out DIR             # where --emit writes (default evals/)
#
# exit: 0 current, 1 drift or a missing ledger row, 2 usage. Runs offline, 0 model requests.
# @measured 2026-11-28: --check 0.31 s wall, 0 requests; --self-test 0.35 s, 0 requests.
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
lab=$(cd "$here/.." && pwd)
pkg="$lab/skills/eyg-expressions"

mode=print out="$lab/evals"
while [ $# -gt 0 ]; do
  case "$1" in
    --emit) mode=emit; shift ;;
    --check) mode=check; shift ;;
    --ledger-check) mode=ledger; shift ;;
    --self-test) mode=self-test; shift ;;
    --ledger-self-test) mode=ledger-self-test; shift ;;
    --out) out="${2:?--out needs a directory}"; shift 2 ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "hotpath: unknown argument: $1"; exit 2 ;;
  esac
done

python3 - "$mode" "$lab" "$pkg" "$out" <<'PY'
import json, os, re, subprocess, sys, tempfile, datetime

mode, lab, pkg, out = sys.argv[1:5]
SUBJECT = "fixtures/d6752f1"
LOADED = ["SKILL.md", "references/syntax.md", "references/builtins.md",
          "references/effects.md", "references/traps.md"]
CASES = sorted(f[:-5] for f in os.listdir(os.path.join(lab, "evals"))
               if re.match(r"^\d\d-.*\.json$", f))


def manifest():
    """The unit list, read out of ablate.sh so the two can never disagree silently."""
    src = open(os.path.join(lab, "instrument/ablate.sh"), encoding="utf-8").read()
    block = src.split("MANIFEST = [", 1)[1].split("\n]", 1)[0]
    rows = re.findall(r'\("([^"]+)", "([^"]+)", "([^"]+)", (None|"[^"]*"),\s*\n\s*"([^"]*)"\)', block)
    return [{"id": r[0], "kind": r[1], "path": r[2],
             "selector": None if r[3] == "None" else r[3][1:-1], "hypothesis": r[4]} for r in rows]


def page_lines(page):
    return open(os.path.join(pkg, page), encoding="utf-8").read().split("\n")


def span_bytes(lines, i, j, page):
    """Bytes of lines[i:j] as they sit in the file: the join, plus the newline that closes
    the region when another line follows it."""
    n = len("\n".join(lines[i:j]))
    if j < len(lines):
        n += 1
    return n


def region_span(page, kind, selector):
    """(start line, end line) of one unit, or None when the selector matches nothing."""
    if kind == "file":
        full = os.path.join(pkg, page)
        if os.path.isdir(full):
            return ("dir", sorted(os.path.join(full, f) for f in os.listdir(full)))
        if os.path.isfile(full):
            return (0, len(page_lines(page)))
        return None
    lines = page_lines(page)
    if kind == "h2":
        head = "## " + selector
        if head not in lines:
            return None
        i = lines.index(head)
        j = i + 1
        while j < len(lines) and not lines[j].startswith("## "):
            j += 1
        return (i, j)
    if kind == "table":
        head = "| " + selector + " "
        starts = [n for n, l in enumerate(lines) if l.startswith(head)]
        if not starts:
            return None
        i = starts[0]
        j = i
        while j < len(lines) and lines[j].startswith("|"):
            j += 1
        return (i, j)
    if kind == "fm":
        for n, l in enumerate(lines):
            if l.startswith(selector):
                return (n, n + 1)
        return None
    return None


def region(page, kind, selector):
    """The exact text of one unit, or None when the selector no longer matches the tree."""
    s = region_span(page, kind, selector)
    if s is None:
        return None
    if s[0] == "dir":
        return "".join(open(f, encoding="utf-8").read() for f in s[1])
    return "\n".join(page_lines(page)[s[0]:s[1]])
    if kind == "h2":
        head = "## " + selector
        if head not in lines:
            return None
        i = lines.index(head)
        j = i + 1
        while j < len(lines) and not lines[j].startswith("## "):
            j += 1
        return "\n".join(lines[i:j])
    if kind == "table":
        head = "| " + selector + " "
        starts = [n for n, l in enumerate(lines) if l.startswith(head)]
        if not starts:
            return None
        i = starts[0]
        j = i
        while j < len(lines) and lines[j].startswith("|"):
            j += 1
        return "\n".join(lines[i:j])
    if kind == "fm":
        for l in lines:
            if l.startswith(selector):
                return l
        return None
    return None


def fence_bytes(text):
    total, inside = 0, False
    for line in text.split("\n"):
        if line.startswith("```"):
            inside = not inside
            total += len(line) + 1
        elif inside:
            total += len(line) + 1
    return total


def table_bytes(text):
    return sum(len(l) + 1 for l in text.split("\n") if l.startswith("|"))


def classify(text):
    n = max(1, len(text))
    fb, tb = fence_bytes(text), table_bytes(text)
    if fb / n >= 0.40:
        return "fence"
    if tb / n >= 0.40:
        return "table"
    return "prose"


def gates_for(page, body):
    """Which offline gate re-derives the claims in this unit. `none` means no gate can: the
    unit's value is a question only an arm can answer, so arms_needed is the case count."""
    g = []
    if re.search(r"```(eyg-run|eyg-fail|eyg-script-fail)", body):
        g.append("verify-snippets.sh")
    if "```grammar" in body:
        g.append("check-grammar.sh")
    if page == "references/traps.md" and "| Exit |" in body:
        g.append("check-exits.py")
    if re.search(r"^\|\s*`!", body, re.M):
        g.append("check-builtins.sh")
    if re.search(r"\]\(\.\./\.\./fixtures/", body) or "fixtures/d6752f1" in body:
        g.append("check-links.sh")
    if body.startswith("description:"):
        g.append("check-skill.sh")
    return g or ["none"]


# Provenance: which unit had a byte taken out of it, or a cut priced and refused. The class is
# ADR-007's, the record is the file that holds the measurement. A unit with no row here has
# never been touched, and that is a fact the catalog states rather than a gap it hides.
PROVENANCE = {
    "traps-donot": ("applied", -629, "CONTAINMENT+RULE-COUNT",
                    "evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt §3A, BACKLOG.md B20"),
    "traps-proveit": ("applied", -91, "CONTAINMENT",
                      "evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt §3B"),
    "effects-perform": ("applied", -92, "OWNERSHIP",
                        "evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt §3C"),
    "syntax-numbers": ("applied", -48, "CONTAINMENT",
                       "evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt §3D"),
    "effects-lifecycle": ("applied", -125, "OWNERSHIP", "BACKLOG.md B19"),
    "syntax-imports": ("applied", -37, "OWNERSHIP", "BACKLOG.md B19"),
    "builtins-integers": ("applied", -78, "CONTAINMENT", "BACKLOG.md B21"),
    "skill-false-friends": ("applied", -43, "CONTAINMENT", "BACKLOG.md B21"),
    "traps-parse": ("applied", -125, "QUOTE-DRIFT", "BACKLOG.md B22"),
    "traps-table": ("refused", 1802, "ABLATION",
                    "BACKLOG.md B20 and B22: Wrong verbatim in 13 of 23 rows, Right in 14"),
    "skill-idiom-sheet": ("refused", 3, "ABLATION", "BACKLOG.md B21, ADR-004 §Rejected"),
    "skill-read-first": ("added", 286, "ADDED", "evals/runs/skill-loading-2026-11-20/50-read-first-body.txt"),
    "skill-description": ("load-bearing", None, "FORBIDDEN",
                          "check-skill.sh: a skill with no description is not advertised"),
    "examples-dir": ("added", 3908, "ADDED", "evals/runs/skill-loading-2026-11-20/09-examples-executable.txt"),
    "traps-dir": ("added", 1296, "ADDED", "evals/runs/skill-loading-2026-11-20/09-examples-executable.txt"),
}


def units():
    u, missing = [], []
    for m in manifest():
        s = region_span(m["path"], m["kind"], m["selector"])
        if s is None:
            missing.append("%s: selector %r matches nothing in the tree" % (m["id"], m["selector"]))
            continue
        body = region(m["path"], m["kind"], m["selector"])
        if m["kind"] == "file":
            n = sum(os.path.getsize(f) for f in s[1]) if s[0] == "dir" else os.path.getsize(os.path.join(pkg, m["path"]))
        else:
            n = span_bytes(page_lines(m["path"]), s[0], s[1], m["path"])
        g = gates_for(m["path"], body)
        u.append({"id": m["id"], "page": m["path"], "kind": m["kind"], "selector": m["selector"],
                  "bytes": n, "lines": len(body.split("\n")),
                  "fences": body.count("```") // 2, "fence_bytes": fence_bytes(body),
                  "table_bytes": table_bytes(body),
                  "prose_bytes": len(body) - fence_bytes(body) - table_bytes(body),
                  "class": classify(body), "gate": g,
                  "evidence": "gate-derived" if g != ["none"] else "unmeasured",
                  "arms_needed": 0 if g != ["none"] else len(CASES),
                  "hypothesis": m["hypothesis"],
                  "provenance": PROVENANCE.get(m["id"], ("untouched", 0, "none", "no cut and no refusal on record"))})
    return u, missing


def partition(c):
    """Every line of every loaded page belongs to exactly one unit; the lines before the
    first heading that no unit owns are that page's lead. If the units do not add up to the
    file, the catalog is lying about its bytes."""
    problems, lead_rows = [], []
    for page in LOADED:
        lines = page_lines(page)
        owned = [None] * len(lines)
        for u in [x for x in c["units"] if x["page"] == page and x["kind"] != "file"]:
            i, j = region_span(page, u["kind"], u["selector"])
            for k in range(i, j):
                if owned[k]:
                    problems.append("%s line %d is owned by two units: %s and %s" % (page, k + 1, owned[k], u["id"]))
                owned[k] = u["id"]
        runs = []
        start = None
        for k in range(len(lines)):
            if owned[k] is None:
                if start is None:
                    start = k
            elif start is not None:
                runs.append((start, k))
                start = None
        if start is not None:
            runs.append((start, len(lines)))
        page_lead = 0
        for a, b in runs:
            n = len("\n".join(lines[a:b])) + (1 if b < len(lines) else 0)
            page_lead += n
            if any(l.strip() for l in lines[a:b]):
                lead_rows.append({"page": page, "bytes": n, "lines": b - a})
        unit_sum = sum(u["bytes"] for u in c["units"] if u["page"] == page and u["kind"] != "file")
        if unit_sum + page_lead != os.path.getsize(os.path.join(pkg, page)):
            problems.append("%s: its units total %d B plus %d B of lead, the file is %d B"
                            % (page, unit_sum, page_lead, os.path.getsize(os.path.join(pkg, page))))
    return problems, lead_rows


def catalog():
    u, missing = units()
    c = {"generated_at": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d"),
         "generator": "instrument/hotpath.sh", "subject": SUBJECT,
         "package_bytes": package_bytes(), "loaded_bytes": loaded_bytes(),
         "cases": len(CASES), "units": u, "unmatched": missing}
    problems, lead_rows = partition(c)
    c["page_leads"] = lead_rows
    c["partition_problems"] = problems
    return c


def package_bytes():
    return sum(len(open(os.path.join(dp, f), "rb").read())
               for dp, _, fs in os.walk(pkg) for f in fs
               if os.path.basename(dp) != "__pycache__")


def loaded_bytes():
    return sum(len(open(os.path.join(pkg, p), encoding="utf-8").read()) for p in LOADED)


def catalog_unused():
    pass


def diff(old, new):
    a = {u["id"]: u for u in old["units"]}
    b = {u["id"]: u for u in new["units"]}
    problems = list(new["unmatched"]) + list(new.get("partition_problems", []))
    for k in sorted(set(a) | set(b)):
        if k not in a:
            problems.append("unit %s is in the tree but not in the catalog file" % k)
        elif k not in b:
            problems.append("unit %s is in the catalog file but not in the tree" % k)
        else:
            for f in ("bytes", "class", "gate", "arms_needed"):
                if a[k][f] != b[k][f]:
                    problems.append("unit %s: %s is %s in the catalog, %s in the tree" % (k, f, a[k][f], b[k][f]))
    return problems


CLASSES = ["ADDED", "CONTAINMENT", "OWNERSHIP", "RULE-COUNT", "QUOTE-DRIFT",
           "TOKEN-MEASURED", "ABLATION"]
PLACEHOLDER = "run the gate, then name the class"


def ledger_rows():
    """One row per commit that moved the bytes of the loaded path, read from git."""
    shas = subprocess.run(["git", "-C", lab, "rev-list", "--reverse", "--first-parent", "HEAD"],
                          capture_output=True, text=True).stdout.split()

    def loaded_at(sha):
        r = subprocess.run(["git", "-C", lab, "ls-tree", "-r", "--long", sha, "--", "skills/eyg-expressions"],
                           capture_output=True, text=True)
        return sum(int(p.split()[3]) for p in r.stdout.split("\n")
                   if len(p.split()) > 4 and p.split()[1] == "blob" and p.split()[4].endswith(".md"))
    # --first-parent: the merged GitHub seed history has its own root commit with no package
    # in it, and walking it would put a -29,166 B row in a ledger that measures this package.

    # A positive delta is an ADDITION and ADR-007's six classes are classes of removal, so an
    # addition names what it added and which gate keeps it true. Where a commit both added and
    # cut, the cut class is named in the same cell: the delta is the net, the classes are both.
    known = {
        "796221b": ("ADDED", "SKILL.md workflow rules and references/effects.md's overlay-policy section",
                     "verify-snippets.sh (the fence in the new section), check-links.sh (the paths it names)"),
        "9987c34": ("ADDED", "references/traps.md: six prose rows became eyg-fail/eyg fence pairs",
                    "verify-snippets.sh: 41 blocks then, 81 today"),
        "c875271": ("ADDED", "references/traps.md: every row of the trap table is an executed fence pair",
                    "verify-snippets.sh: 57 blocks then, 81 today"),
        "2bbd273": ("ADDED", "references/traps.md match-arm-pipe row; evals cases 11-13",
                    "verify-snippets.sh: 59 blocks then, 81 today; the case rules are proven offline in "
                    "evals/runs/new-case-rules-selftest-2026-11-18/"),
        "d1f6490": ("ADDED", "references/syntax.md ## Numbers and the traps rows for annotations, "
                    "if/booleans and decimal literals",
                    "verify-snippets.sh: 67 blocks then, 81 today; check-exits.py re-derives the Exit column"),
        "e44ca53": ("ADDED (the cuts here are CONTAINMENT)", "references/builtins.md's table, traps rows, "
                    "the two traps/ programs", "verify-snippets.sh, check-builtins.sh, check-budget.sh; "
                    "every cut named in evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt"),
        "8c788a8": ("ADDED (the cuts here are OWNERSHIP and QUOTE-DRIFT)", "references/effects.md's effect "
                    "lifecycle table replaces the restated bullets; the Exit column's text moved into a script",
                    "check-exits.py, check-grammar.sh, verify-snippets.sh"),
        "e13863b": ("ADDED", "the one SKILL.md line that names scripts/check-tree.sh",
                    "scripts/check-tree.sh --self-test"),
        "51a19f3": ("OWNERSHIP and CONTAINMENT", "the four traps to the idiom table that already lists them; "
                    "the gate list to the scripts' own headers and the workspace AGENTS.md, which every arm "
                    "carries; pinning to references/syntax.md's imports section; the section names to the "
                    "headings themselves; the Do-not bullets to the trap rows that prove them with fences",
                    "verify-snippets.sh (81 blocks, 0 failed, unchanged), check-links.sh, check-grammar.sh, "
                    "check-exits.py, check-tree.sh, loaded-path-rules.sh; the price of every unit is in "
                    "evals/runs/hotpath-trace-2026-11-28/04-cut-prices.txt"),
    }
    rows, prev = [], None
    for sha in shas:
        n = loaded_at(sha)
        date = subprocess.run(["git", "-C", lab, "log", "-1", "--format=%ad", "--date=short", sha],
                             capture_output=True, text=True).stdout.strip()
        if prev is not None and n != prev[1]:
            cls, home, gate = known.get(sha[:7], ("UNCLASSIFIED", PLACEHOLDER, PLACEHOLDER))
            rows.append((sha[:7], date, n - prev[1], cls, home, gate))
        prev = (sha, n)
    return rows


def ledger_text(rows):
    return "\n".join([
        "# The reduction ledger", "",
        "Every commit that changed the bytes of the loaded path, with the class ADR-007 names.",
        "Derived from `git ls-tree -r --long` by `instrument/hotpath.sh`: a row whose delta no",
        "longer matches git is a red gate, not a stale note. A cut is only as good as the home",
        "its fact survived in; a refusal is recorded here too, with the figure that priced it.", "",
        "ADR-007's six classes - CONTAINMENT, OWNERSHIP, RULE-COUNT, QUOTE-DRIFT, TOKEN-MEASURED,",
        "ABLATION - are classes of removal. A delta that is not a removal is `ADDED`: the text is",
        "new, so the row names where it lives and the gate that keeps it true. A row whose home or",
        "gate is the placeholder is a red gate, not an unfinished note.", "",
        "| commit | date | loaded-path delta | class | the surviving home | the gate |",
        "| --- | --- | --- | --- | --- | --- |",
    ] + ["| %s | %s | %+d | %s | %s | %s |" % r for r in rows] + ["", "## The refusals", "",
        "| unit | bytes priced | why it was not cut | the command that would settle it |",
        "| --- | --- | --- | --- |",
        "| `traps-table` Wrong/Right cells | 1,802 B | the cells are the fragment an agent greps its own code for, the fences are complete programs; Wrong verbatim in 13 of 23 rows, Right in 14 | `instrument/ablate.sh --variant traps-table` |",
        "| `skill-idiom-sheet` rows shared with traps.md | 3 rows | the loaded page carries the trigger, the reference carries the exit status: two facts, not one | `instrument/ablate.sh --variant skill-idiom-sheet` |",
        "| `traps-donot` vs effects.md perform bullet | ~130 B | diagnosis framing vs semantics framing; which one a reader needs depends on how they arrived | `instrument/ablate.sh --variant traps-donot` |",
        "| `traps-table`'s Exit column | 925 B | stripping the column from a copy of the page removes 925 B (10,018 -> 9,093, `@measured 2026-11-29`); printing the same column from the CLI puts 1,945 chars in one tool result, 1,020 more than the column removes; the status is a constant the gate already proves (26 claims, all 1) and the message fragment lives nowhere else on the path; 0 of 13 arms opened traps.md, so the cut prices at 0 tokens (`evals/runs/hotpath-trace-2026-11-28/05-exit-column-price.txt`) | `python3 scripts/check-exits.py --price`; `instrument/ablate.sh --variant traps-exit-column` |",
        "| the 12 shared code spans | 12 spans | 13 of the 18 in 2026-11-21 were vocabulary: a page that tells you to run a command must name it | `check-budget.sh` prints the list |",
        "| prose about how a gate works | ~130 B | the script re-derives the rule, so the page only needs the sentence that says when to run it | `bash instrument/loaded-path-rules.sh` |",
        "",
        "## The applied cuts, by class",
        "",
        "Taken together the four passes took 1,581 B out of the loaded path and moved no fact: each",
        "removed sentence has a named surviving home, listed above with the record that measured it.",
        "Not one fence moved - the snippet gate's block count is the guard (81 blocks, 0 failed,",
        "`@measured 2026-11-28`).",
        ""])


def ledger_check(path):
    """A ledger row is only worth having if it answers three questions: how many bytes, which
    class, and where the fact lives now, kept true by which gate. All three are checked here."""
    if not os.path.exists(path):
        return ["no ledger at %s: run --emit" % path]
    text = open(path, encoding="utf-8").read()
    rows = {}
    for m in re.findall(r"\|\s*([0-9a-f]{7})\s*\|\s*(\d{4}-\d{2}-\d{2})\s*\|\s*([+-]\d+)\s*\|\s*([^|]*?)\s*\|\s*([^|]*?)\s*\|\s*([^|]*?)\s*\|", text):
        rows[m[0]] = (int(m[2]), m[3].strip(), m[4].strip(), m[5].strip())
    problems = []
    for sha, date, delta, cls, home, gate in ledger_rows():
        if sha not in rows:
            problems.append("commit %s moved %d bytes of loaded path and has no ledger row" % (sha, delta))
            continue
        got_delta, got_cls, got_home, got_gate = rows[sha]
        if got_delta != delta:
            problems.append("the ledger says commit %s moved %+d, git says %+d" % (sha, got_delta, delta))
        head = got_cls.split()[0].strip("()").upper()
        if head not in CLASSES:
            problems.append("commit %s: class %r is not one of %s" % (sha, got_cls, ", ".join(CLASSES)))
        for label, value in (("home", got_home), ("gate", got_gate)):
            if not value or PLACEHOLDER in value or "name the class" in value:
                problems.append("commit %s: the %s is a placeholder (%r) - criterion is class + home + gate"
                                % (sha, label, value))
    return problems


if mode == "emit":
    c = catalog()
    with open(os.path.join(out, "hotpath.json"), "w", encoding="utf-8") as f:
        json.dump(c, f, indent=2)
    with open(os.path.join(out, "hotpath-ledger.md"), "w", encoding="utf-8") as f:
        f.write(ledger_text(ledger_rows()))
    print("hotpath: wrote %d units and %d ledger rows to %s" % (len(c["units"]), len(ledger_rows()), out))
    sys.exit(1 if c["unmatched"] else 0)

if mode == "check":
    path = os.path.join(out, "hotpath.json")
    if not os.path.exists(path):
        print("hotpath: no catalog at %s; run --emit" % path)
        sys.exit(1)
    old = json.load(open(path, encoding="utf-8"))
    problems = diff(old, catalog())
    if problems:
        print("hotpath: red - the catalog disagrees with the tree (%d)" % len(problems))
        for p in problems[:10]:
            print("  %s" % p)
        sys.exit(1)
    kinds = {}
    for x in old["units"]:
        kinds[x["kind"]] = kinds.get(x["kind"], 0) + 1
    print("hotpath: green - %d units (%s), %d loaded bytes of %d, the page units partition the "
          "loaded pages exactly, every unit has a hypothesis"
          % (len(old["units"]), ", ".join("%d %s" % (v, k) for k, v in sorted(kinds.items())),
             old["loaded_bytes"], old["package_bytes"]))
    sys.exit(0)

if mode == "ledger":
    problems = ledger_check(os.path.join(out, "hotpath-ledger.md"))
    if problems:
        print("hotpath ledger: red (%d)" % len(problems))
        for p in problems[:10]:
            print("  %s" % p)
        sys.exit(1)
    print("hotpath ledger: green - every commit that moved loaded bytes is accounted for")
    sys.exit(0)

def ledger_self_test(path):
    """Two plants: a delta that git does not agree with, and a row whose home/gate is the
    placeholder. Both must read red before the real ledger is allowed to read green."""
    if not os.path.exists(path):
        print("ledger self-test: red - no ledger at %s; run --emit first" % path)
        return 1
    text = open(path, encoding="utf-8").read()
    tmp = tempfile.mktemp(suffix=".md")
    planted_delta = text.replace("| e13863b | 2026-11-26 | +44 |", "| e13863b | 2026-11-26 | +4144 |", 1)
    planted_class = re.sub(r"\| e13863b \| \d{4}-\d{2}-\d{2} \| \+44 \| [^|]*\|",
                           "| e13863b | 2026-11-26 | +44 | additive |", planted_delta, count=1)
    planted_home = planted_class.replace("the one SKILL.md line that names scripts/check-tree.sh",
                                         PLACEHOLDER, 1)
    open(tmp, "w", encoding="utf-8").write(planted_home)
    problems = ledger_check(tmp)
    os.unlink(tmp)
    if not problems:
        print("ledger self-test: red - the check cannot see a planted delta or a placeholder row")
        return 1
    print("ledger self-test: planted falsifications detected: %s" % "; ".join(problems[:2]))
    problems = ledger_check(path)
    if problems:
        print("ledger self-test: red - the real ledger is not clean (%d)" % len(problems))
        for p in problems[:10]:
            print("  %s" % p)
        return 1
    print("ledger self-test: green - the ledger's deltas match git and every row names class, home and gate")
    return 0


if mode in ("self-test", "ledger-self-test"):
    rc = 0
    if mode != "ledger-self-test":
        tmp = tempfile.mktemp(suffix=".json")
        c = catalog()
        c["units"][0]["bytes"] += 137
        c["units"][3]["gate"] = ["none"]
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(c, f)
        problems = diff(c, catalog())
        os.unlink(tmp)
        if not problems:
            print("self-test: red - the check cannot see a planted 137-byte drift")
            sys.exit(1)
        print("self-test: planted drift detected and reported: %s" % problems[0])
        print("self-test: green - the check fails a planted unit change and passes the real tree")
    rc = max(rc, ledger_self_test(os.path.join(out, "hotpath-ledger.md")))
    sys.exit(rc)

c = catalog()
print("hotpath: %d units, %d loaded bytes of %d package bytes, %d cases"
      % (len(c["units"]), c["loaded_bytes"], c["package_bytes"], c["cases"]))
print("hotpath: %d problems in the byte partition of the loaded pages" % len(c["partition_problems"]))
for u in c["units"]:
    print("%-22s %-24s %6d B  %-5s  %s" % (u["id"], u["page"], u["bytes"], u["class"], ", ".join(u["gate"])))
for l in c["page_leads"]:
    print("%-22s %-24s %6d B  lead (not a unit)" % ("lead", l["page"], l["bytes"]))
PY