#!/usr/bin/env python3
"""check-exits.py - the Exit column of references/traps.md is a claim about what the CLI prints.

Every row of the trap table names an exit status and a message. Nothing ran that claim
until this script: `verify-snippets.sh` proves the wrong shape fails and the fix passes,
but it never compares the message the page quotes with the message the CLI emits. A row
whose text drifted is a lie an agent will route on.

Each row is linked here, in the script, to the program that shows it: the `eyg-fail` fence
under a named heading, a source string, or a file run with `eyg script`. The programs live
in the script so the page keeps one source of truth for its prose and this file keeps the
link. A row with no link, a link that stops failing, or a quoted message that stops
appearing is a violation and exits 1.

Message matching: the page writes `unexpected '+' ... leftover tokens`. A quote is split on
`...` and every fragment must appear in the CLI output, in order; `'` and the CLI's backticks
around a token are treated as the same quote.

Offline except for the `eyg` binary: 0 provider requests.

  ./check-exits.py [--page <traps.md>] [--eyg <binary>] [--verbose]
  ./check-exits.py --self-test    # plants five violations, each must go red
  ./check-exits.py --price        # what the Exit column costs on the page, and what printing it
                                  # from the CLI instead would cost: the number behind the refusal
                                  # recorded in evals/hotpath-ledger.md
"""
import argparse
import re
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PAGE = HERE.parent / "references" / "traps.md"

# row name in the table -> the programs that show it, in the order the Exit cell lists them.
# ("fence", heading)  the eyg-fail fence under that "### heading" in the page
# ("src", code)       this source, run with `eyg check -c`
# ("script", path)    this file, run with `eyg script <path>` (relative to the package root)
CHECKS = {
    "infix operators": [("fence", "`+` is not an operator")],
    "bare middle line": [("fence", "only the last line is a bare expression")],
    "zero-argument function": [("fence", "a function takes at least one argument")],
    "matching a literal": [("fence", "`match` does not match a literal")],
    "`_` as a match case": [("fence", "`match` needs an else branch, not `_`")],
    "nested tag pattern": [("fence", "`match` deconstructs one level of tags")],
    "a second match arm after a pipe": [("fence", "a pipe introduces the else branch, not another arm")],
    "binding a keyword": [("fence", "`handle` is a keyword, so it is not a name")],
    "adding a record field": [("fence", "a record spread cannot add a field")],
    "String where Binary is typed": [("fence", "`String` where a Binary is typed")],
    "a heterogeneous list": [("fence", "one list holds one type")],
    "comma after a spread": [("fence", "no comma after a `..` spread")],
    "a `#` comment": [("fence", "`//` comments; `#` starts a package reference")],
    "a program ending in `let`": [("fence", "a program ends with a bare expression, never a `let`")],
    # two shapes, two programs: a program may not end in `let`, so the second adds the bare use
    "a type annotation": [("src", "let total: Int = 1"), ("src", "let f = (x: Int) -> { x }")],
    "an `if` or a boolean literal": [("src", "if flag { 1 } else { 2 }"), ("src", "let flag = true\nflag")],
    "a decimal literal": [("src", "let half = 1.5"), ("src", "[1.0]")],
    "a standing `todo`": [("fence", "a standing `todo` checks, and says so")],
    "an invented builtin": [("fence", "a name that is not a builtin answers with the name")],
    "reading the reason out of an else arm": [("fence", "the else arm catches the rest; it does not hand you the payload")],
    "an effect in the scrutinee of `match`": [("fence", "an effect goes in a `let`, not inside `match (..)`")],
    "`eyg script` on a plain program": [("script", "traps/not-a-script.eyg")],
    "a script that hands back a non-Int": [("script", "traps/bad-exit-code.eyg")],
}

HEADER = "| Trap | Wrong | Right | Exit |"


def table_rows(lines):
    """The trap table: (name, exit_cell) for every row after the header."""
    start = lines.index(HEADER) + 2
    rows = []
    for line in lines[start:]:
        if not line.startswith("|"):
            break
        cells = [c.strip() for c in re.split(r"(?<!\\)\|", line.strip().strip("|"))]
        if len(cells) == 4:
            rows.append((cells[0], cells[3]))
    return rows


def fail_fences(text):
    """heading -> body of every ```eyg-fail fence that follows a ### heading."""
    return {h: b for h, b in re.findall(r"### ([^\n]*)\n+```eyg-fail\n(.*?)\n```", text, re.S)}


def parse_exit_cell(cell):
    r"""`1, `a`; 1, `b`` -> [(1, 'a'), (1, 'b')]."""
    pairs = []
    for m in re.finditer(r"(\d+)\s*,\s*`([^`]*)`", cell):
        pairs.append((int(m.group(1)), m.group(2)))
    return pairs


def normalise(s):
    return s.replace("`", "'").replace("\u2014", "-").replace("  ", " ")


def fragments(quote):
    return [normalise(f).strip() for f in quote.split("...") if normalise(f).strip()]


def run(eyg, program, root):
    kind, arg = program
    if kind == "script":
        cmd = [eyg, "script", str(root / arg)]
    else:
        src = arg if kind == "src" else None
        if src is None:
            return None, None, None
        cmd = [eyg, "check", "-c", src]
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
    return p.returncode, p.stdout + p.stderr, " ".join(cmd)


def check(page, eyg, root, verbose=False):
    text = Path(page).read_text()
    lines = text.splitlines()
    rows = table_rows(lines)
    fences = fail_fences(text)
    problems, checked = [], 0
    names = {n for n, _ in rows}
    for missing in sorted(names - set(CHECKS)):
        problems.append(f"row {missing!r} has no program linked in check-exits.py")
    for missing in sorted(set(CHECKS) - names):
        problems.append(f"check-exits.py links row {missing!r}, which the table no longer has")
    for name, cell in rows:
        programs = CHECKS.get(name)
        if not programs:
            continue
        pairs = parse_exit_cell(cell)
        if not pairs:
            problems.append(f"{name}: Exit cell {cell!r} names no 'N, message' pair")
            continue
        if len(pairs) != len(programs):
            problems.append(f"{name}: Exit cell claims {len(pairs)} pair(s), the script runs {len(programs)}")
            continue
        for (want_exit, quote), program in zip(pairs, programs):
            if program[0] == "fence" and program[1] not in fences:
                problems.append(f"{name}: no `eyg-fail` fence under heading {program[1]!r}")
                continue
            src = program[1] if program[0] in ("src", "script") else fences[program[1]]
            if program[0] == "fence":
                cmd = [eyg, "check", "-c", src]
            elif program[0] == "src":
                cmd = [eyg, "check", "-c", src]
            else:
                cmd = [eyg, "script", str(root / program[1])]
            try:
                p = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
            except subprocess.TimeoutExpired:
                problems.append(f"{name}: {' '.join(cmd)} timed out")
                continue
            out = normalise(p.stdout + p.stderr)
            if p.returncode == 0:
                problems.append(f"{name}: the wrong shape now succeeds (exit 0): {src!r}")
                continue
            if p.returncode != want_exit:
                problems.append(f"{name}: exit is {p.returncode}, the page claims {want_exit}")
                continue
            pos, missing = 0, None
            for frag in fragments(quote):
                at = out.find(frag, pos)
                if at < 0:
                    missing = frag
                    break
                pos = at + len(frag)
            if missing:
                first = next((l for l in (p.stdout + p.stderr).splitlines() if l.startswith("error:")), "(no error line)")
                problems.append(f"{name}: the page quotes {missing!r}, the CLI printed {first!r}")
                continue
            checked += 1
            if verbose:
                print(f"  ok  {name}: exit {want_exit}, {quote!r}")
    return rows, checked, problems


def derive(name, fences, root, eyg):
    """The Exit cell the CLI would print for a row: 'N, <first error line>' per linked program."""
    cells = []
    for program in CHECKS.get(name, []):
        src = fences[program[1]] if program[0] == "fence" else program[1]
        cmd = [eyg, "script", str(root / program[1])] if program[0] == "script" else [eyg, "check", "-c", src]
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=120)
        first = next((l for l in (p.stdout + p.stderr).splitlines() if l.startswith("error:")),
                     "(no error line)")
        cells.append(f"{p.returncode}, `{first}`")
    return "; ".join(cells)


def strip_column(text, col="Exit"):
    """The page with one column removed, measured rather than counted. A bare split on "|" is
    wrong here: traps.md escapes a pipe inside a cell (`\\|`), and counting that as a cell
    boundary misprices the column (@measured 2026-11-29: naive split 869 B, this split 925 B,
    the strip itself 925 B)."""
    cells = lambda s: re.split(r"(?<!\\)\|", s)
    lines = text.split("\n")
    i = next((n for n, l in enumerate(lines) if l.startswith("|") and f" {col} |" in l), None)
    if i is None:
        return text, 0
    k = [c.strip() for c in cells(lines[i])[1:-1]].index(col) + 1
    out = []
    for l in lines:
        if l.startswith("|"):
            c = cells(l)
            if len(c) >= k + 2:
                del c[k]
                l = "|".join(c)
        out.append(l)
    new = "\n".join(out)
    return new, len(text.encode()) - len(new.encode())


def price(page, eyg, root):
    """Two numbers, measured, not argued: the bytes the Exit column takes in the loaded page, and
    the characters a `--table` printing of the same column would put in a tool result."""
    text = Path(page).read_text()
    rows = table_rows(text.splitlines())
    fences = fail_fences(text)
    stripped, removed = strip_column(text)
    cells = sum(len(c) for _, c in rows)
    pipes = 3 * len(rows) + len("| Exit |")          # the column separator each row adds
    derived = [f"{name} | {derive(name, fences, root, eyg)}" for name, _ in rows]
    codes = {code for _, cell in rows for code, _ in parse_exit_cell(cell)}
    claims = sum(len(parse_exit_cell(c)) for _, c in rows)
    print(f"exit column, stripped from a copy of the page: {removed} B removed, "
          f"{len(text.encode())} B -> {len(stripped.encode())} B "
          f"(counted as {cells} chars of text + {pipes} chars of separator = {cells + pipes} B)")
    print(f"page total: {len(text.encode())} B, {len(rows)} rows, {claims} exit claims")
    printed = sum(len(d) for d in derived) + len("| Trap | Exit |\n| --- | --- |\n")
    print(f"printed from the CLI instead: {printed} chars in one tool result, {printed - removed} "
          "more than the column removes, after a tool call the reader would have to make")
    print(f"exit statuses: {sorted(codes)} - {'a constant the gate already proves' if len(codes) == 1 else 'not a constant'}")
    return 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--page", default=str(PAGE))
    ap.add_argument("--eyg", default="eyg")
    ap.add_argument("--root", default=str(PAGE.parent.parent), help="package root, for the traps/ files")
    ap.add_argument("--verbose", action="store_true")
    ap.add_argument("--self-test", action="store_true")
    ap.add_argument("--price", action="store_true")
    args = ap.parse_args()

    if args.price:
        return price(args.page, args.eyg, Path(args.root))
    if args.self_test:
        return self_test(args)

    rows, checked, problems = check(args.page, args.eyg, Path(args.root), args.verbose)
    for p in problems:
        print(f"FAIL {p}")
    print(f"check-exits: {len(rows)} rows, {checked} exit claims matched the CLI, {len(problems)} failed")
    return 1 if problems else 0


def self_test(args):
    """Plant four violations in a copy of the page; each must turn the checker red."""
    text = Path(args.page).read_text()
    plants = [
        ("a quoted message that is not what the CLI prints",
         "1, `unexpected '+' ... leftover tokens`", "1, `unexpected 'plus' ... leftover tokens`"),
        ("an exit status that is not the one the CLI returns",
         "1, `invalid content identifier (CID)`", "0, `invalid content identifier (CID)`"),
        ("a message the CLI stopped printing",
         "1, `missing variable '!list_map'`", "1, `builtin undefined: !list_map`"),
        ("a row the table has but the script does not link",
         "| a heterogeneous list |", "| an unlinked row |"),
        ("a row whose Exit cell has been deleted - the shape a move to `--table` would leave",
         "| a `#` comment | `let x = 1 # one` | `let x = 1 // one` | 1, `invalid content identifier (CID)` |",
         "| a `#` comment | `let x = 1 # one` | `let x = 1 // one` |"),
    ]
    bad = 0
    for label, old, new in plants:
        if old not in text:
            print(f"SELF-TEST SETUP FAIL: {old!r} is not in the page - the plant is stale")
            bad += 1
            continue
        with tempfile.TemporaryDirectory() as d:
            copy = Path(d) / "traps.md"
            copy.write_text(text.replace(old, new, 1))
            _, _, problems = check(copy, args.eyg, Path(args.root))
            if problems:
                print(f"  caught: {label} -> {problems[0][:90]}")
            else:
                print(f"  MISSED: {label}")
                bad += 1
    rows, checked, problems = check(args.page, args.eyg, Path(args.root))
    pairs = sum(len(parse_exit_cell(cell)) for _, cell in rows)
    print(f"self-test: {len(plants)} plants, {len(plants) - bad} caught; "
          f"clean page: {len(rows)} rows, {checked} of {pairs} claims hold, {len(problems)} failed")
    return 1 if bad or problems or checked != pairs else 0


if __name__ == "__main__":
    sys.exit(main())
