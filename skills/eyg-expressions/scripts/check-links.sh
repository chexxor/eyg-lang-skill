#!/usr/bin/env bash
# check-links.sh - is every path this package cites a page that is actually there?
#
# A citation is a path written in prose, in a code span, or as a markdown link, in
# SKILL.md or in references/*.md. The package cites two homes, and an agent can only
# open one of them from where it stands:
#   package - a file of this package (`references/traps.md`, `scripts/check-builtins.sh`)
#   subject - a page of the language repository this package is checked against
#             (`guides/syntax.md`, `eyg_packages/overlay/policy.eyg`)
# A citation whose page is gone is a DEAD LINK: the agent is sent to open a page that
# is not there, so the fact it was sent to support becomes unfalsifiable and stays
# printed in the skill long after the page moved, was renamed or was deleted. This gate
# is that check, run offline with no model: it re-derives nothing about EYG itself, it
# only asks whether the page exists - and, for a `path#anchor` cite, whether the
# heading it points at is still in that page.
#
# usage: scripts/check-links.sh [--subject DIR] [--self-test]
#   --subject DIR  resolve the language-repository citations against DIR (default:
#                  ../../fixtures/d6752f1, this workspace's detached fixture of it).
#                  Pass the repository a session is actually opened in.
#   --self-test    run the checker on a temp copy of this package twice: first clean,
#                  then with one citation to a page that exists nowhere and one
#                  heading cite whose anchor is gone. Pass only when clean is green
#                  and BOTH plants go red - a gate that cannot be made red reports
#                  nothing.
# exit:  0 every citation resolves, 1 at least one is dead, 2 bad usage.
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
pkg=$(cd "$here/.." && pwd)
subject='../../fixtures/d6752f1'
mode=check
while [ $# -gt 0 ]; do
  case "$1" in
    --subject) subject=${2:-}; [ -d "$subject" ] || { echo "no --subject dir: $subject"; exit 2; }; shift 2 ;;
    --self-test) mode=self-test; shift ;;
    *) echo "usage: $0 [--subject DIR] [--self-test]"; exit 2 ;;
  esac
done

python3 - "$pkg" "$subject" "$mode" <<'PY'
import os, re, shutil, sys, tempfile

pkg, subject, mode = sys.argv[1], sys.argv[2], sys.argv[3]

# ---------------------------------------------------------------- citations
# A path token: at least one '/', an optional '#anchor', and either a known
# extension or a trailing '/'. Absolute paths, URLs and EYG's own references
# (`@pkg`, `#cid`, `!builtin`) are not filesystem cites - the first two are not
# the package's to resolve, the last two are checked by other gates.
EXT = r'(?:md|eyg|sh|gleam|json|txt|json5|jsonl|reference)'

def is_cite(tok):
    if not tok or ' ' in tok or '\t' in tok:
        return False
    if tok[0] in '/@#!.~$*+':          # absolute, EYG ref, cid, builtin, shell glob
        if not tok.startswith('./'):
            return False
    head = tok.split('#', 1)[0]
    if head.endswith('/'):
        return head.count('/') >= 1
    return bool(re.fullmatch(r'[\w.:@+-]+(?:/[\w.:@+*-]+)*\.' + EXT, head))

def anchors_of(path):
    """The anchors a markdown page offers, in GitHub's form."""
    out, fence = set(), False
    for line in open(path, errors='replace'):
        if line.startswith('```'):
            fence = not fence
            continue
        if fence:
            continue
        m = re.match(r'#{1,6}\s+(.*)', line)
        if m:
            text = m.group(1).strip()
            a = re.sub(r'[^a-z0-9\s-]', '', text.lower()).replace(' ', '-')
            out.add(a)
    return out

def cites(files, root):
    """Every citation in the loaded files, with the line it sits on.
    Fenced blocks are skipped: the snippet gate executes those, and an import
    inside an `eyg` fence is EYG source, not a citation of this package."""
    found = []
    for f in files:
        if not os.path.isfile(f):
            continue
        fence = False
        for no, line in enumerate(open(f, errors='replace'), 1):
            if line.startswith('```'):
                fence = not fence
                continue
            if fence:
                continue
            stripped = re.sub(r'`[^`\n]*`', ' ', line)   # prose only, for bare cites
            toks = [m.group(1) for m in re.finditer(r'`([^`\n]+)`', line)]
            toks += [m.group(1) for m in re.finditer(r'\[[^\]]*\]\(([^)\s]+)\)', stripped)]
            toks += [m.group(1) for m in re.finditer(r'(?<![\w/.])([\w.:@+-]+(?:/[\w.:@+*-]+)+\.?' + EXT + r'/?)(?![\w.])', stripped)]
            seen = set()
            for t in toks:
                t = t.strip()
                if is_cite(t) and t not in seen:
                    seen.add(t)
                    found.append((t, f, no))
    return found

def loaded(d):
    files = [os.path.join(d, 'SKILL.md')]
    if os.path.isdir(os.path.join(d, 'references')):
        files += sorted(os.path.join(d, 'references', n)
                        for n in os.listdir(os.path.join(d, 'references')) if n.endswith('.md'))
    return files

def run_gate(pkg_dir, subject_dir):
    """Print one row per citation; return (citations, dead)."""
    rows, dead = [], 0
    for tok, f, no in cites(loaded(pkg_dir), pkg_dir):
        head, _, anchor = tok.partition('#')
        want_dir = head.endswith('/')
        rel = head.rstrip('/')
        home, where = '', ''
        if os.path.exists(os.path.join(pkg_dir, rel)):
            home, where = 'package', os.path.join(pkg_dir, rel)
        elif subject_dir and os.path.exists(os.path.join(subject_dir, rel)):
            home, where = 'subject', os.path.join(subject_dir, rel)
        verdict = 'OK'
        if home:
            if anchor:
                if not os.path.isfile(where) or anchor not in anchors_of(where):
                    verdict = 'DEAD - no such heading'
            elif want_dir and not os.path.isdir(where):
                verdict = 'DEAD - wants a directory, the path is a file'
            elif not want_dir and os.path.isdir(where):
                verdict = 'DEAD - cites a file, the path is a directory'
        else:
            verdict = 'DEAD - in neither home'
        if verdict != 'OK':
            dead += 1
        rows.append((tok, home or '-', os.path.relpath(f, pkg_dir), no, verdict))
    rows.sort(key=lambda r: (r[4] != 'OK', r[0]))
    print('%-52s %-8s %-26s %4s %s' % ('cite', 'home', 'file', 'line', 'verdict'))
    for r in rows:
        print('%-52s %-8s %-26s %4s %s' % r)
    return len(rows), dead

def report(label, c, d):
    print('%s: %d citations checked, %d dead' % (label, c, d))

if mode == 'check':
    c, d = run_gate(pkg, subject)
    report('check', c, d)
    sys.exit(1 if d else 0)

# ---------------------------------------------------------------- --self-test
tmp = tempfile.mkdtemp()
p2 = os.path.join(tmp, 'pkg')
os.makedirs(p2)
shutil.copy(os.path.join(pkg, 'SKILL.md'), os.path.join(p2, 'SKILL.md'))
shutil.copytree(os.path.join(pkg, 'references'), os.path.join(p2, 'references'))
s2 = os.path.join(tmp, 'subject')
os.makedirs(s2)

# Build a subject stub that has every page this copy cites, so a clean copy must be
# green. An anchored cite gets a heading whose anchor matches, so only the plants can
# go red.
for tok, f, no in cites(loaded(p2), p2):
    head, _, anchor = tok.partition('#')
    rel = head.rstrip('/')
    if os.path.exists(os.path.join(p2, rel)):
        continue
    target = os.path.join(s2, rel)
    if head.endswith('/') or os.path.isdir(target):
        os.makedirs(target, exist_ok=True)
        continue
    os.makedirs(os.path.dirname(target), exist_ok=True)
    if os.path.isdir(target):
        continue
    open(target, 'w').close()
    if anchor:
        open(target, 'w').write('# %s\n' % anchor.replace('-', ' '))

c0, d0 = run_gate(p2, s2)
report('clean copy', c0, d0)

# Plant 1: a citation to a page that exists in neither home.
open(os.path.join(p2, 'SKILL.md'), 'a').write(
    '\n- A page that is not there: `references/no-such-page.md`.\n')
# Plant 2: a heading cite whose anchor is gone.
for f in loaded(p2):
    txt = open(f).read()
    if 'guides/syntax.md#package-reference' in txt:
        open(f, 'w').write(txt.replace('guides/syntax.md#package-reference',
                                      'guides/syntax.md#heading-nobody-writes'))
        break
else:
    open(os.path.join(p2, 'references', 'syntax.md'), 'a').write(
        '\n`guides/syntax.md#heading-nobody-writes`\n')

c1, d1 = run_gate(p2, s2)
report('planted copy', c1, d1)
shutil.rmtree(tmp, ignore_errors=True)
if d0 == 0 and d1 >= 2:
    print('self-test passed: the planted dead link and the planted dead anchor went red')
    sys.exit(0)
print('self-test FAILED: the plants did not go red (%d clean, %d planted dead)' % (d0, d1))
sys.exit(1)
PY
