#!/usr/bin/env bash
# instrument/selftest-retry.sh - prove that sweep.sh's retry path exists and works, WITHOUT a
# model request (0 tokens, ~3 s wall). A `pi` shim on PATH answers the first two calls like a
# refused request (`429 engine_overloaded`) and the third like an answer, so the retry loop,
# the sleep and the `retries=k` .stat field are checked against a real arm, not against prose.
#
#   instrument/selftest-retry.sh [OUT_DIR]     (default evals/runs/retry-path-selftest-<date>)
#
# It exits 0 and prints the .stat line when the loop retried exactly twice and the arm that
# succeeded exits 0; anything else is a failure of the harness, not of a model. The shim lives
# under the gitignored `.ai-work/` so it can never shadow a real `pi` in a real sweep: a real
# sweep sets its own PATH and does not put the shim on it.

set -euo pipefail
start_cwd="$PWD"
lab="$(git rev-parse --show-toplevel 2>/dev/null || echo "$start_cwd")"
out="${1:-evals/runs/retry-path-selftest-$(date +%Y-%m-%d)}"
[ "${out:0:1}" = "/" ] || out="$start_cwd/$out"

shim="$lab/.ai-work/selftest-shim"
mkdir -p "$shim"
cat > "$shim/pi" <<'EOF'
#!/usr/bin/env bash
# sweep.sh runs `env PATH=... pi`, which clears the environment, so the shim finds its own
# state next to itself rather than through a variable.
dir="$(dirname "$0")"
[ -f "$dir/counter" ] && n="$(cat "$dir/counter")" || n=0
n=$((n + 1)); echo "$n" > "$dir/counter"
if [ "$n" -le 2 ]; then
  echo "429 engine_overloaded: Model busy, retry later" >&2
  exit 1
fi
echo "selftest answer: produced by instrument/selftest-retry.sh, not by a model"
EOF
chmod +x "$shim/pi"
echo 0 > "$shim/counter"

# --full-path so the shim is reachable; a real sweep hides `eyg` and never sees this shim.
# --cwd names the detached fixture: sweep.sh refuses a live working copy (measured 2026-11-28,
# without it this self-test exits 2 before any arm runs), and the shim writes nothing anywhere.
PATH="$shim:$PATH" "$lab/instrument/sweep.sh" \
  --provider selftest --model shim/429-path --out "$out" --cases '06*.json' \
  --arm base --repeat 1 --retry-429 3 --retry-sleep 1 --full-path --cwd "$lab/fixtures/d6752f1" >/dev/null

line="$(cat "$out/06-no-trigger-gleam.base.stat")"
grep -q 'retries=2' <<< "$line" || { echo "selftest-retry: FAIL - the retry path did not run twice: $line"; exit 1; }
grep -q '^0 ' <<< "$line" || { echo "selftest-retry: FAIL - the arm that got an answer must exit 0: $line"; exit 1; }
[ -s "$out/06-no-trigger-gleam.base.txt" ] || { echo "selftest-retry: FAIL - the answer file is empty"; exit 1; }
dirty="$(git -C "$lab/fixtures/d6752f1" status --porcelain | wc -l)"
[ "$dirty" = 0 ] || { echo "selftest-retry: FAIL - the detached fixture gained $dirty line(s) during a shim run"; exit 1; }
rm -f "$shim/pi" "$shim/counter"
echo "selftest-retry: PASS - $line (0 provider requests, fixture 0 dirty; the 11th pass's 429 confound is now a tested path)"
