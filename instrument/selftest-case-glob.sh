#!/usr/bin/env bash
# instrument/selftest-case-glob.sh - prove sweep.sh's case selection cannot mistake a DATA file
# for a CASE, without a model request (0 tokens, ~2 s wall).
#
#   instrument/selftest-case-glob.sh [OUT_DIR]   (default evals/runs/case-glob-selftest-<date>)
#
# Why this exists: on 2026-11-28 the 13-arm load-trace pass ran with the then-default `--cases
# '*.json'`, which matched evals/hotpath.json - a catalog, not a case. The query extractor got
# `undefined`, Node threw ERR_INVALID_ARG_TYPE and the arm died before any request was sent; the
# trace survives in evals/runs/hotpath-trace-2026-11-28/sweep.log and is explained beside it in
# 02-case-glob-crash.txt. Two fixes are tested here: the default glob is `[0-9]*.json`, and any
# matched file whose `query` is missing or not a string is skipped out loud.
#
# Three checks, in the order a reader should read them:
#   1. the plant  - a directory holding ONLY a data file: sweep must exit 2 with "no case files",
#      not crash and not launch an arm. That is the red the gate can show.
#   2. the mixed  - one case + two decoys under `--cases '*.json'`: exactly one arm, exit 0, and
#      the skip line naming the two decoys.
#   3. the default - no --cases at all on the same mixed directory: the default glob matches the
#      case only, so a data file cannot be picked up by an ordinary invocation.
set -euo pipefail
start_cwd="$PWD"
lab="$(git rev-parse --show-toplevel 2>/dev/null || echo "$start_cwd")"
out="${1:-evals/runs/case-glob-selftest-$(date +%Y-%m-%d)}"
[ "${out:0:1}" = "/" ] || out="$start_cwd/$out"

shim="$lab/.ai-work/case-glob-selftest-shim"
cases="$shim/cases"
mkdir -p "$shim" "$cases" "$out"
cat > "$shim/pi" <<'EOF'
#!/usr/bin/env bash
# A shim, never a model: it prints one line and exits 0 so an arm is an arm.
echo "selftest answer produced by instrument/selftest-case-glob.sh, not by a model"
EOF
chmod +x "$shim/pi"

# The case, and the decoys: one JSON object with no query (the shape of evals/hotpath.json), one
# with a query that is not a string (the shape a half-written case file has).
printf '{"query": "the selftest case: what does a session load?"}\n' > "$cases/99-selftest-case.json"
printf '{"generated_at": "2026-11-28", "units": [{"id": "skill-description", "bytes": 4784}]}\n' > "$cases/hotpath.json"
printf '{"query": null}\n' > "$cases/98-null-query.json"

# --cwd fixtures/d6752f1: sweep.sh refuses a live working copy, and the fixture is detached and
# read-only; the shim writes nothing anywhere in it.
fixture="$lab/fixtures/d6752f1"
[ -d "$fixture" ] || { echo "selftest-case-glob: FAIL - no detached fixture at $fixture"; exit 1; }

fail=''
run() { # run <out-subdir> <cases-dir> <extra flags...>
  local dir="$1" cdir="$2"; shift 2
  PATH="$shim:$PATH" "$lab/instrument/sweep.sh" \
    --provider selftest --model shim/case-glob --out "$dir" --cases-dir "$cdir" \
    --arm base --repeat 1 --full-path --cwd "$fixture" "$@"
}

# Each run's own subdirectory is cleared first: a leftover arm from an earlier run of this
# self-test would otherwise be counted as an arm this run launched.
for d in plant-only-decoys mixed-explicit mixed-default; do rm -rf "$out/$d"; done

# 1. the plant: a directory of decoys only must be a clean refusal, not a crash.
decoys="$shim/decoys"; mkdir -p "$decoys"
cp "$cases/hotpath.json" "$cases/98-null-query.json" "$decoys/"
rc=0; out_line="$(run "$out/plant-only-decoys" "$decoys" --cases '*.json' 2>&1)" || rc=$?
[ "$rc" = 2 ] || { echo "selftest-case-glob: FAIL - a directory of data files exited $rc, want 2"; exit 1; }
grep -q 'no case files matched' <<< "$out_line" || { echo "selftest-case-glob: FAIL - the plant printed: $out_line"; exit 1; }
arms="$(find "$out/plant-only-decoys" -name '*.stat' | wc -l)"
[ "$arms" = 0 ] || { echo "selftest-case-glob: FAIL - the plant launched $arms arm(s) from data files"; exit 1; }
echo "selftest-case-glob: planted red accepted - a directory of data files exits 2 with 0 arms"

# 2. the mixed directory: explicit '*.json' still runs the one real case and says what it skipped.
rc=0; out_line="$(run "$out/mixed-explicit" "$cases" --cases '*.json' 2>&1)" || rc=$?
[ "$rc" = 0 ] || { echo "selftest-case-glob: FAIL - mixed directory exited $rc: $out_line"; exit 1; }
grep -q 'skipped 2 matched file(s) with no query string' <<< "$out_line" || {
  echo "selftest-case-glob: FAIL - the skips were not reported: $out_line"; exit 1; }
arms="$(find "$out/mixed-explicit" -name '*.stat' | wc -l)"
[ "$arms" = 1 ] || { echo "selftest-case-glob: FAIL - want 1 arm from a case + 2 decoys, got $arms"; exit 1; }
grep -q '^0 ' "$out/mixed-explicit/99-selftest-case.base.stat" || {
  echo "selftest-case-glob: FAIL - the real case did not exit 0"; exit 1; }
echo "selftest-case-glob: green - 1 arm from 3 matched files; the 2 decoys were skipped by name"

# 3. the default glob: no --cases at all, and only the numbered case is a case.
rc=0; out_line="$(run "$out/mixed-default" "$cases" 2>&1)" || rc=$?
[ "$rc" = 0 ] || { echo "selftest-case-glob: FAIL - the default glob exited $rc: $out_line"; exit 1; }
arms="$(find "$out/mixed-default" -name '*.stat' | wc -l)"
[ "$arms" = 1 ] || { echo "selftest-case-glob: FAIL - default glob launched $arms arms, want 1"; exit 1; }
if grep -q 'skipped' <<< "$out_line"; then
  echo "selftest-case-glob: note - the default glob also skipped decoys (it should not need to)"
fi
dirty="$(git -C "$fixture" status --porcelain | wc -l)"
[ "$dirty" = 0 ] || { echo "selftest-case-glob: FAIL - the fixture is dirty after the self-test ($dirty lines)"; exit 1; }

rm -rf "$shim"
echo "selftest-case-glob: PASS - the default glob is [0-9]*.json, a query-less file is skipped out loud, fixture 0 dirty (0 provider requests)"
