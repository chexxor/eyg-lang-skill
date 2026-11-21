#!/bin/sh
# check-skill.sh - does every SKILL.md in this repo actually load?
#
# A harness (pi, Claude Code, Hermes, the skills CLI) only advertises a skill whose
# front matter parses. This gate is that loader, run offline: PyYAML for the parse,
# plus the rules the Agent Skills spec states. It is run before the prose is fixed,
# so a broken skill fails here and passes nowhere.
#
# usage: check-skill.sh [--root DIR] [--self-test]
#   --root DIR     scan DIR for SKILL.md files (default: the repo root this script is in)
#   --self-test    plant four broken skills in a temp dir and require all four checks to fire
#
# Exit 0 = every front matter loads. Exit 1 = at least one would not be advertised.

set -u

mode=check
root=${SKILL_CHECK_ROOT:-}

if [ "${1:-}" = "--self-test" ]; then
  mode=self-test
elif [ "${1:-}" = "--root" ]; then
  root=${2:?--root needs a directory}
else
  root=${PWD}
fi

if [ "$mode" = self-test ]; then
  root=$(mktemp -d)
  for name in bad-yaml wrong-name no-description unknown-key; do
    mkdir -p "$root/skills/$name"
  done
  printf -- '---\nname: bad-yaml\ndescription: Has a bare scalar: with a colon in it.\nverified: 2026-11-20\n---\nbody\n' \
    > "$root/skills/bad-yaml/SKILL.md"
  printf -- '---\nname: not-the-directory\ndescription: The name does not match the folder it sits in.\nverified: 2026-11-20\n---\nbody\n' \
    > "$root/skills/wrong-name/SKILL.md"
  printf -- '---\nname: no-description\ndescription: ""\nverified: 2026-11-20\n---\nbody\n' \
    > "$root/skills/no-description/SKILL.md"
  printf -- '---\nname: unknown-key\ndescription: Carries a key no loader is told to expect.\nmode: aggressive\nverified: 2026-11-20\n---\nbody\n' \
    > "$root/skills/unknown-key/SKILL.md"
fi

python3 - "$root" "$mode" <<'PY'
import os, sys, yaml, re, tempfile

root, mode = sys.argv[1], sys.argv[2]
SPEC_KEYS = {
    "name", "description", "license", "compatibility", "metadata",
    "allowed-tools", "disable-model-invocation",
}
WORKSPACE_KEYS = {"verified"}
NAME_RE = re.compile(r"^[a-z0-9-]+$")
MAX_NAME = 64
MAX_DESC = 1024

CHECKS = ["yaml-parse", "name-rule", "description-rule", "key-rule"]
fired = {c: False for c in CHECKS}


def find_files(base):
    out = []
    for dirpath, dirnames, filenames in os.walk(base):
        if os.path.basename(dirpath) == "fixtures":
            dirnames[:] = []
            continue
        if "SKILL.md" in filenames:
            out.append(os.path.join(dirpath, "SKILL.md"))
            dirnames[:] = []
        dirnames[:] = [d for d in dirnames if not d.startswith("node_modules")]
    return sorted(out)


def check(path):
    """Return (reasons, warnings): reasons block the load, warnings do not."""
    text = open(path, encoding="utf-8").read()
    lines = text.split("\n")
    reasons = []
    warnings = []
    if not lines or lines[0].strip() != "---":
        reasons.append(("yaml-parse", "no front matter block: the file does not open with ---"))
        return reasons, warnings
    try:
        end = lines.index("---", 1)
    except ValueError:
        reasons.append(("yaml-parse", "front matter is never closed"))
        return reasons, warnings
    fm = "\n".join(lines[1:end])
    try:
        data = yaml.safe_load(fm)
    except yaml.YAMLError as exc:
        where = str(exc).replace("\n", " ")
        reasons.append(("yaml-parse", "front matter is not parseable YAML: %s" % where))
        return reasons, warnings
    if not isinstance(data, dict):
        reasons.append(("yaml-parse", "front matter parses but is not a mapping"))
        return reasons, warnings


    name = data.get("name")
    if not isinstance(name, str) or not name:
        reasons.append(("name-rule", "name is missing"))
    else:
        if len(name) > MAX_NAME:
            reasons.append(("name-rule", "name exceeds %d characters" % MAX_NAME))
        if not NAME_RE.match(name):
            reasons.append(("name-rule", "name is not lowercase a-z 0-9 hyphens"))
        parent = os.path.basename(os.path.dirname(path))
        if name != parent:
            reasons.append(("name-rule", "name (%s) is not the directory name (%s)" % (name, parent)))

    desc = data.get("description")
    if not isinstance(desc, str) or not desc.strip():
        reasons.append(("description-rule", "description is missing or empty"))
    elif len(desc) > MAX_DESC:
        reasons.append(("description-rule", "description exceeds %d characters" % MAX_DESC))

    for key in sorted(data):
        if key in SPEC_KEYS or key in WORKSPACE_KEYS:
            continue
        reasons.append(("key-rule", "top-level key %r is not in the Agent Skills spec" % key))

    verified = data.get("verified")
    if verified is None:
        warnings.append("no verified: date (the subject's own audit tool warns on this too)")
    elif not re.match(r"^\d{4}-\d{2}-\d{2}$", str(verified)):
        reasons.append(("key-rule", "verified is not a YYYY-MM-DD date (%r)" % verified))
    return reasons, warnings


def report(path, reasons, warnings):
    for key, why in reasons:
        fired[key] = True
    print("%s %s" % ("FAIL" if reasons else "PASS", path.replace(root + "/", "")))
    for _, why in reasons:
        print("     %s" % why)
    for why in warnings:
        print("     warn: %s" % why)
    return bool(reasons)


if mode == "self-test":
    files = find_files(root)
    failed = 0
    for f in files:
        if report(f, *check(f)):
            failed += 1
    print("self-test files: %d, failing: %d" % (len(files), failed))
    print("self-test: %d of %d checks fired on planted violations"
          % (sum(1 for v in fired.values() if v), len(CHECKS)))
    missing = [c for c, v in fired.items() if not v]
    if missing:
        print("self-test: red - these checks can never fail: %s" % ", ".join(missing))
        sys.exit(1)
    print("self-test: green (every check can fail)")
    sys.exit(0)

files = find_files(root)
fails = 0
for f in files:
    if report(f, *check(f)):
        fails += 1
print("skill front matter: %s (%d failing of %d SKILL.md files)"
      % ("red" if fails else "green", fails, len(files)))
sys.exit(1 if fails else 0)
PY
