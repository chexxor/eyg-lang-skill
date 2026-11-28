#!/usr/bin/env bash
# instrument/ablate.sh - render the variant skill trees a leave-one-out ablation would run,
# and print the arms it would produce. It makes NO model request and runs NO arm: launching
# is instrument/sweep.sh, an event the operator starts (BACKLOG.md names its cost).
#
# Why it exists: ADR-004 step 5 - the cuts provable offline - is done
# (evals/runs/skill-loading-2026-11-20/12-shrink-provable.txt), and every cut the package did
# NOT make is a decision about effect, which only an arm can show. The cheap half of an
# ablation is assembling the arms; this script makes that half offline and repeatable, so the
# only thing the operator is asked to spend is the requests.
#
# usage:
#   instrument/ablate.sh                      # print the manifest, the cost, the commands (dry-run)
#   instrument/ablate.sh --emit               # write the variant trees under --work and verify each
#   instrument/ablate.sh --variant ID ...     # restrict to named variants (repeatable)
#   instrument/ablate.sh --work DIR           # where --emit writes (default $TMPDIR/eyg-ablation)
#   instrument/ablate.sh --repeat N           # repeats per arm, used to price the plan (default 1)
#   instrument/ablate.sh --self-test          # render everything into a temp dir, verify it, and
#                                             # require a planted bogus variant to fail; writes nothing
#                                             # in this repository
# exit: 0 plan or render clean; 1 a variant failed a gate or a selector matched nothing; 2 usage.
#
# A variant is a copy of skills/eyg-expressions/ with exactly ONE named unit removed: one
# `## heading` region, one markdown table, or one file/directory. The copy keeps the directory
# name `eyg-expressions`, because a skill's front-matter `name:` must equal the folder it sits
# in or no loader advertises it (skills/eyg-expressions/scripts/check-skill.sh, name-rule).
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
lab=$(cd "$here/.." && pwd)
pkg="$lab/skills/eyg-expressions"

mode=plan emit=0 repeat=1 work="${TMPDIR:-/tmp}/eyg-ablation"
variants=()
while [ $# -gt 0 ]; do
  case "$1" in
    --emit) emit=1; shift ;;
    --self-test) mode=self-test; shift ;;
    --variant) variants+=("${2:?--variant needs an id}"); shift 2 ;;
    --work) work="${2:?--work needs a dir}"; shift 2 ;;
    --repeat) repeat="${2:?--repeat N}"; shift 2 ;;
    -h|--help) sed -n '2,27p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1"; exit 2 ;;
  esac
done

dirty=$(git -C "$lab" status --porcelain | wc -l)
python3 - "$mode" "$emit" "$lab" "$pkg" "$work" "$repeat" "$dirty" "${variants[@]+"${variants[@]}"}" <<'PY'
import os, re, shutil, subprocess, sys, tempfile, datetime, hashlib

mode, emit, lab, pkg, work, repeat, dirty_before = sys.argv[1:8]
selected = sys.argv[8:]
emit = emit == "1"
now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")
CASES = sorted(f[:-5] for f in os.listdir(os.path.join(lab, "evals"))
               if re.match(r"^\d\d-.*\.json$", f))   # the 13 case files, not evals/hotpath.json

# id, kind, path, selector, the hypothesis one arm per case would settle. One entry per unit
# in evals/hotpath.json: `instrument/hotpath.sh --check` fails a catalog unit with no hypothesis
# here, so the manifest cannot fall behind the package (@measured 2026-11-28).
MANIFEST = [
  ("skill-read-first", "h2", "SKILL.md", "Read first",
   "the nudge to open references is what gets them opened (the report: 5 of 6 opened none)"),
  ("skill-quick-start", "h2", "SKILL.md", "Quick start",
   "the first runnable line is what makes an arm try EYG instead of guessing at bash"),
  ("skill-whole-program", "h2", "SKILL.md", "One whole program, printed at exit 0",
   "the complete program at the top is the artifact an arm copies instead of inventing one"),
  ("skill-idiom-sheet", "h2", "SKILL.md", "The four traps, each with the form that replaces it",
   "the loaded page's idiom sheet is what stops an invented builtin and an infix +"),
  ("skill-workflow", "h2", "SKILL.md", "Workflow",
   "the check-every-snippet loop is what stops an arm pasting code that does not compile"),
  ("skill-false-friends", "h2", "SKILL.md", "False friends",
   "the false-friend notes are what stop `!name` read as negation and `{a: 1}` read as a map"),
  ("skill-do-not", "h2", "SKILL.md", "Do not",
   "the prefer-EYG-over-bash rule is what stops a shell answer to an EYG question"),
  ("skill-read-when", "h2", "SKILL.md", "Read when you need more",
   "the routing line is what makes a stuck arm open the right reference instead of guessing"),
  ("skill-description", "fm", "SKILL.md", "description:",
   "the front-matter description is the only thing a loader reads, so it is the trigger itself"),
  ("syntax-contents", "h2", "references/syntax.md", "Contents",
   "the contents list is what makes a reader find the right section instead of reading all of it"),
  ("syntax-blocks-let", "h2", "references/syntax.md", "Blocks and let",
   "the block and let rules are what stop a statement-style arm and a trailing `let`"),
  ("syntax-functions", "h2", "references/syntax.md", "Functions and currying",
   "currying shown as application-by-space is what stops an arm writing `f(x)`"),
  ("syntax-numbers", "h2", "references/syntax.md", "Numbers",
   "the integer-only note is what stops a decimal literal and an invented `!float_parse`"),
  ("syntax-records", "h2", "references/syntax.md", "Records",
   "the record literal is what stops an arm writing a JSON object or a positional tuple"),
  ("syntax-lists", "h2", "references/syntax.md", "Lists",
   "the spread and one-type rules are what stop a heterogeneous list and a comma after a spread"),
  ("syntax-match", "h2", "references/syntax.md", "Tags and match",
   "the match forms on the grammar page are what stop a literal or an unbraced arm"),
  ("syntax-imports", "h2", "references/syntax.md", "Imports and references",
   "the import form is what stops an arm inventing a module path or a `@package` name"),
  ("builtins-general", "h2", "references/builtins.md", "General",
   "the general row is where an arm learns that a builtin is a call, not a keyword"),
  ("builtins-integers", "h2", "references/builtins.md", "Integers",
   "the integer builtins are what stop an invented `!abs` or an invented truncating divide"),
  ("builtins-strings", "h2", "references/builtins.md", "Strings",
   "the string table is what stops an arm reaching for a language it knows"),
  ("builtins-lists", "h2", "references/builtins.md", "Lists and binaries",
   "the list and binary rows are what stop a comprehension and an invented slice"),
  ("builtins-settle-name", "h2", "references/builtins.md", "Settle a name by running it",
   "the run-it-before-you-claim-it row is what stops an invented name surviving to the answer"),
  ("builtins-page", "file", "references/builtins.md", None,
   "the builtin table is what stops an invented name; the report's 5-57 errors were mostly this"),
  ("effects-perform", "h2", "references/effects.md", "perform and handle",
   "the two forms of an effect call are what stop an arm writing a bare `!println`"),
  ("effects-lifecycle", "h2", "references/effects.md", "What happens to an effect, in order",
   "the declared/implemented/installed ladder is what stops an arm assuming an effect ran"),
  ("effects-list", "h2", "references/effects.md", "The effects the CLI ships",
   "the effect menu is what stops an invented effect name"),
  ("effects-traps", "h2", "references/effects.md", "The traps",
   "the effect-shaped mistakes named here are what stop an arm blaming the runner"),
  ("effects-overlay", "h2", "references/effects.md", "An overlay policy is a record of decisions",
   "the overlay record is what lets an arm read which effects a module may use"),
  ("effects-adding", "h2", "references/effects.md", "Adding an effect",
   "the authoring path is what stops an arm editing the library to get an effect"),
  ("traps-table", "table", "references/traps.md", "Trap",
   "the index of wrong shape / right shape / exit status is what lets an arm name its error"),
  ("traps-donot", "h2", "references/traps.md", "Do not",
   "the prohibition list earns its bytes over the table and the fences alone"),
  ("traps-parse", "h2", "references/traps.md", "If the program will not parse",
   "the parse-failure routing is what stops an arm retrying the same broken source"),
  ("traps-proveit", "h2", "references/traps.md", "Prove it - every fence below is re-executed",
   "the executed fail/fix pairs are what let an arm repair its own error"),
  ("examples-dir", "file", "examples", None,
   "the graded whole programs are the artifact an arm copies instead of inventing one"),
  ("traps-dir", "file", "traps", None,
   "the two wrong programs teach the `eyg script` traps a fence cannot hold"),
]

def marker(kind, selector):
    if kind == "h2":
        return "## " + selector
    if kind == "fm":
        return selector
    return "| " + selector + " "

def cut(text, kind, selector):
    """(new_text, removed_text). Raise when the selector matches nothing: a silent no-op
    variant would measure the real skill and be labelled an ablation."""
    lines = text.split("\n")
    if kind == "fm":
        head = marker(kind, selector)
        if not any(l.startswith(head) for l in lines):
            raise LookupError("no front-matter key %r" % selector)
        i = next(n for n, l in enumerate(lines) if l.startswith(head))
        return "\n".join(lines[:i] + lines[i + 1:]), lines[i]
    if kind == "h2":
        head = marker(kind, selector)
        if head not in lines:
            raise LookupError("no heading %r" % head)
        i = lines.index(head)
        j = i + 1
        while j < len(lines) and not lines[j].startswith("## "):
            j += 1
    elif kind == "table":
        head = marker(kind, selector)
        starts = [n for n, l in enumerate(lines) if l.startswith(head)]
        if not starts:
            raise LookupError("no table header %r" % head)
        i = starts[0]
        j = i
        while j < len(lines) and lines[j].startswith("|"):
            j += 1
        if j < len(lines) and lines[j] == "":
            j += 1
    else:
        raise LookupError("unknown kind %r" % kind)
    return "\n".join(lines[:i] + lines[j:]), "\n".join(lines[i:j])

def digest(path):
    h = {}
    for dp, _, fs in os.walk(path):
        for f in fs:
            p = os.path.join(dp, f)
            h[os.path.relpath(p, path)] = hashlib.sha256(open(p, "rb").read()).hexdigest()
    return h

def render(entry, dest):
    vid, kind, path, selector, why = entry
    src = os.path.join(pkg, path)          # the original, read only
    dst = os.path.join(dest, path)         # the copy, the only thing ever written
    if kind == "file":
        if not os.path.exists(src):
            raise LookupError("no %s in the package to remove" % path)
    elif not os.path.isfile(src):
        raise LookupError("%s is not a file in the package" % path)
    if os.path.isdir(os.path.dirname(dest)):
        shutil.rmtree(os.path.dirname(dest))
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    shutil.copytree(pkg, dest, ignore=shutil.ignore_patterns("__pycache__"))
    orig = digest(pkg)
    if os.path.realpath(dst).startswith(os.path.realpath(pkg) + os.sep):
        raise LookupError("refusing to write inside the package: %s" % dst)
    if kind == "file":
        removed = sum(os.path.getsize(os.path.join(dp, f))
                      for dp, _, fs in os.walk(dst) for f in fs) if os.path.isdir(dst) else os.path.getsize(dst)
        shutil.rmtree(dst) if os.path.isdir(dst) else os.remove(dst)
    else:
        p = os.path.join(dest, path)
        text = open(p, encoding="utf-8").read()
        new, gone = cut(text, kind, selector)
        open(p, "w", encoding="utf-8").write(new)
        removed = len(gone.encode())
    nowd = digest(dest)
    touched = sorted(k for k in set(orig) | set(nowd) if orig.get(k) != nowd.get(k))
    fences = sum(open(os.path.join(dp, f), encoding="utf-8").read().count("```")
                 for dp, _, fs in os.walk(dest) for f in fs if f.endswith(".md")) // 2
    pkgbytes = sum(os.path.getsize(os.path.join(dp, f))
                   for dp, _, fs in os.walk(dest) for f in fs if f.endswith((".md", ".eyg")))
    # pointers: .md lines that still name the removed path - the caveat an ablation of a whole
    # file leaves behind, printed rather than hidden
    pointers = []
    if kind == "file":
        needle = path + (os.sep if os.path.isdir(src) else "")
        for dp, _, fs in os.walk(dest):
            for f in fs:
                if not f.endswith(".md"):
                    continue
                p = os.path.join(dp, f)
                for n, line in enumerate(open(p, encoding="utf-8"), 1):
                    if needle in line:
                        pointers.append("%s:%s" % (os.path.relpath(p, dest), n))
                        break
    return dict(id=vid, kind=kind, path=path, selector=selector, why=why, dest=dest,
                removed=removed, bytes=pkgbytes, fences=fences, touched=touched,
                pointers=pointers, orig=orig, after=nowd)

def gate(script, *args):
    r = subprocess.run(["sh", script] + list(args), capture_output=True, text=True)
    return r.returncode, r.stdout + r.stderr

def verdict(out, prefix):
    for line in out.split("\n"):
        if line.startswith(prefix):
            return line.strip()
    return out.strip().split("\n")[-1]

def verify(v):
    """A variant is only usable if a loader still advertises it and the removal is real.
    The budget gate is EXPECTED red for a whole-file variant: its ceiling table then names a
    file that is gone, which is exactly the disagreement that gate is built to catch."""
    problems = []
    code, out = gate(os.path.join(pkg, "scripts", "check-skill.sh"), "--root", os.path.dirname(v["dest"]))
    v["front_matter"] = verdict(out, "skill front matter:")
    if v["kind"] == "fm":
        # The description variant is EXPECTED red: no loader advertises a skill with no
        # description, which is the finding this variant exists to test (ADR-007: a name a
        # page needs to be runnable is never cut).
        if code == 0:
            problems.append("the description variant still loads - the description is not load-bearing")
    elif code:
        problems.append("front matter gate red: " + v["front_matter"])
    if v["kind"] != "file":
        if marker(v["kind"], v["selector"]) in open(os.path.join(v["dest"], v["path"]), encoding="utf-8").read():
            problems.append("the unit is still present in the variant")
    if v["kind"] == "file":
        expected = sorted(k for k in v["orig"] if k == v["path"] or k.startswith(v["path"] + os.sep))
    else:
        expected = [v["path"]]
    if sorted(v["touched"]) != expected:
        problems.append("touched %s, expected %s" % (v["touched"], expected))
    if v["removed"] <= 0:
        problems.append("the removal took 0 bytes - the selector matched nothing")
    code, out = gate(os.path.join(pkg, "scripts", "check-budget.sh"), "--package", v["dest"])
    v["budget"] = verdict(out, "TOTAL")
    want_red = v["kind"] == "file"
    if (code != 0) != want_red:
        problems.append("budget gate said %r, expected %s" % (v["budget"], "red" if want_red else "green"))
    return problems

entries = [m for m in MANIFEST if not selected or m[0] in selected]
unknown = [s for s in selected if s not in {m[0] for m in MANIFEST}]
if unknown:
    print("unknown variant id(s): %s\nknown: %s" % (", ".join(unknown), ", ".join(m[0] for m in MANIFEST)))
    sys.exit(2)

if mode == "self-test":
    tmp = tempfile.mkdtemp(prefix="ablate-selftest-")
    if os.path.realpath(tmp).startswith(os.path.realpath(lab)):
        print("FAIL self-test temp dir is inside the repository"); sys.exit(1)
    print("self-test in %s - the repository itself must stay untouched" % tmp)
    pkg_digest_start = digest(pkg)
    fails, rendered = [], []
    for m in entries:
        try:
            v = render(m, os.path.join(tmp, m[0], "eyg-expressions"))
        except LookupError as exc:
            print("FAIL %s did not render: %s" % (m[0], exc)); fails.append(m[0]); continue
        bad = verify(v)
        for b in bad:
            print("FAIL %s: %s" % (m[0], b))
        fails += bad and [m[0]] or []
        rendered.append(v)
    try:
        render(("bogus", "h2", "SKILL.md", "No Such Section As This", "planted"),
               os.path.join(tmp, "bogus", "eyg-expressions"))
        print("FAIL a planted selector that matches nothing rendered anyway")
        fails.append("planted")
    except LookupError as exc:
        print("planted bad variant refused as it must: %s" % exc)
    for v in rendered:
        print("  ok %-20s -%5d B  fences %3d  front matter: %s  budget: %s"
              % (v["id"], v["removed"], v["fences"], v["front_matter"].split(" (")[0],
                 v["budget"].split(" (")[0]))
    dirty_after = subprocess.run(["git", "-C", lab, "status", "--porcelain"],
                                 capture_output=True, text=True).stdout.count("\n")
    print("repository dirt lines: before %s, after %s" % (dirty_before, dirty_after))
    if str(dirty_after) != str(dirty_before):
        print("FAIL the self-test changed the working tree"); fails.append("tree")
    if digest(pkg) != pkg_digest_start:
        print("FAIL the self-test changed a byte of the package"); fails.append("package")
    shutil.rmtree(tmp)
    print("self-test: %s (%d variants rendered, %d problems)"
          % ("green" if not fails else "RED", len(rendered), len(fails)))
    sys.exit(0 if not fails else 1)

print("instrument/ablate.sh - leave-one-out variant trees, offline, 0 model requests")
print("mode: %s" % ("emit (variant trees written)" if emit else "dry-run (nothing written)"))
print("package: %s" % pkg)
print("cases:   %d under evals/: %s" % (len(CASES), " ".join(CASES)))
print("")
print("%-20s %-6s %-42s %9s %7s %9s" % ("variant", "kind", "unit removed", "bytes out", "fences", "pointers"))
bad, plans = [], []
tmpdir = tempfile.mkdtemp(prefix="ablate-plan-") if not emit else None
for m in entries:
    dest = os.path.join(work if emit else tmpdir, m[0], "eyg-expressions")
    try:
        v = render(m, dest)
    except LookupError as exc:
        print("%-20s %-6s %-42s  CANNOT RENDER: %s" % (m[0], m[1], m[2], exc))
        bad.append(m[0]); continue
    v["launch"] = os.path.join(work, m[0], "eyg-expressions")
    print("%-20s %-6s %-42s %9d %7d %9d" % (
        v["id"], v["kind"], v["path"].replace("references/", "") +
        (("::" + v["selector"][:24]) if v["selector"] else ""), v["removed"], v["fences"],
        len(v["pointers"])))
    if emit:
        for p in verify(v):
            print("     FAIL %s: %s" % (v["id"], p)); bad.append(v["id"])
    plans.append(v)
if tmpdir:
    shutil.rmtree(tmpdir)

arms = len(plans) * len(CASES) * int(repeat)
print("")
print("arms this plan would produce: %d variants x %d cases x %s repeat = %d arms = %d requests"
      % (len(plans), len(CASES), repeat, arms, arms))
print("cost, scaled from the recorded pass (13 cases x 2 arms x 3 repeats ~130 requests, sweep")
print("     1190-1321 s plus grade 216-259 s, @measured 2026-11-18 in AGENTS.md): this plan is")
print("     %.2fx that pass, so ~%d-%d s of sweep and ~%d-%d s of grading."
      % (arms / 130.0, 1190 * arms // 130, 1321 * arms // 130, 216 * arms // 130, 259 * arms // 130))
print("     Nothing in that line was measured by this script: 0 requests, 0 arms run.")
print("")
print("the launch, per variant. sweep.sh arms differ ONLY in --skill, so a score difference is a")
print("section difference and nothing else:")
for v in plans:
    print("  instrument/sweep.sh --provider <P> --model <M> --repeat %s --arm skill \\" % repeat)
    print("      --cwd %s --skill %s \\" % (os.path.join(lab, "fixtures/d6752f1"), v["launch"]))
    print("      --out evals/runs/ablation-%s/%s" % (now, v["id"]))
    if v["pointers"]:
        print("      caveat: %d line(s) still point at the removed %s (%s)"
              % (len(v["pointers"]), v["path"], ", ".join(v["pointers"][:4])))
if not emit:
    print("")
    print("nothing was written: the paths above are where --emit would put the trees (%s)" % work)
    print("compare each arm against the arm already on record for the whole package")
    print("(evals/runs/2026-11-18-clean-baseline-di and the passes AGENTS.md names), not against a new one.")
sys.exit(1 if bad else 0)
PY
