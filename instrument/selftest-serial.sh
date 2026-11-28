#!/usr/bin/env bash
# instrument/selftest-serial.sh - prove sweep.sh's two queue fixes WITHOUT a model request
# (0 tokens, ~15 s wall): that the default keeps exactly one arm in flight, and that an arm
# killed by `--timeout` or aborted by the host is retried instead of graded as an empty answer.
#
#   instrument/selftest-serial.sh [OUT_DIR]   (default evals/runs/serial-path-selftest-<date>)
#
# A `pi` shim under the gitignored `.ai-work/` stamps the millisecond it starts and ends each
# call, so "one arm at a time" is measured off a real sweep, not asserted from prose. Four checks:
#
#   1. serial default, `--arm both` over 3 cases - no two of the 6 calls may overlap; `both`
#      is the only shape that used to background a pair, so this is the check that matters
#   2. the plant               - the same 3 cases with `--chunk 3 --arm both` MUST overlap, or
#                                check 1 measured nothing and the self-test is a lie
#   3. the abort text          - a first call answering `Request was aborted` is retried
#                                (retries=1) and the arm that answers exits 0
#   4. the timeout kill        - a call that outlives `--timeout 2` exits 124 with an EMPTY
#                                .err and is still retried (retries=1), because a killed arm
#                                that answered nothing is not an answer
#
# Anything else is a failure of the harness, not of a model. The shim lives under `.ai-work/`
# so it can never shadow a real `pi`: a real sweep sets its own PATH and does not put it there.
set -euo pipefail
start_cwd="$PWD"
lab="$(git rev-parse --show-toplevel 2>/dev/null || echo "$start_cwd")"
out="${1:-evals/runs/serial-path-selftest-$(date +%Y-%m-%d)}"
[ "${out:0:1}" = "/" ] || out="$start_cwd/$out"

shim="$lab/.ai-work/serial-selftest-shim"
mkdir -p "$shim"
cat > "$shim/pi" <<'EOF'
#!/usr/bin/env bash
# sweep.sh runs `env PATH=... pi`, which clears the environment, so the shim keeps its state
# next to itself. MODE picks the behaviour: sleep = answer after a beat, abort = fail once with
# the host's abort text then answer, hang = never answer so `timeout` kills it.
dir="$(dirname "$0")"
mode="$(cat "$dir/mode")"
[ -f "$dir/counter" ] && n="$(cat "$dir/counter")" || n=0
n=$((n + 1)); echo "$n" > "$dir/counter"
t() { date +%s%3N; }
case "$mode" in
  sleep) echo "S $n $(t)" >> "$dir/log"; sleep 2; echo "E $n $(t)" >> "$dir/log";
         echo "selftest answer $n, not from a model" ;;
  abort) if [ "$n" -le 1 ]; then echo "Request was aborted" >&2; exit 1; fi
         echo "selftest answer after an abort, not from a model" ;;
  hang)  sleep 30 ;;
esac
EOF
chmod +x "$shim/pi"

sweep() { # sweep <mode> <out-subdir> <extra flags...>
  local mode="$1" dir="$2"; shift 2
  echo "$mode" > "$shim/mode"; echo 0 > "$shim/counter"; : > "$shim/log"
  PATH="$shim:$PATH" "$lab/instrument/sweep.sh" \
    --provider selftest --model shim/serial --out "$dir" --cases '0[123]*.json' \
    --arm base --repeat 1 --retry-429 1 --retry-sleep 0 --full-path --cwd "$lab/fixtures/d6752f1" "$@" >/dev/null
}

fail=''
check() { local label="$1" want="$2" got="$3"; [ "$got" = "$want" ] || fail="$fail
  $label: want '$want' got '$got'"; }

# 1 + 2: the overlap question, answered for the default and for the plant.
overlap_of() { # overlap_of <dir> -> prints the number of overlapping call pairs
  node -e '
    const fs=require("fs");
    const L=fs.readFileSync(process.argv[1],"utf8").trim().split("\n").filter(x=>x).map(l=>l.split(" "));
    const iv={};
    for(const [k,n,t] of L) (iv[n]=iv[n]||{})[k]=Number(t);
    const ks=Object.keys(iv).map(Number).sort((a,b)=>a-b);
    let bad=0;
    for(let i=0;i<ks.length;i++) for(let j=i+1;j<ks.length;j++){
      const a=iv[ks[i]], b=iv[ks[j]];
      if(a.S < b.E && b.S < a.E) bad++;
    }
    console.log(bad);
  ' "$shim/log"
}
sweep sleep "$out/serial-default" --arm both
check "serial-default overlaps" 0 "$(overlap_of)"
sweep sleep "$out/plant-chunk-3" --arm both --chunk 3
plant="$(overlap_of)"
[ "$plant" -gt 0 ] || fail="$fail
  plant-chunk-3: --chunk 3 --arm both did NOT overlap, so the serial check proves nothing (overlaps=$plant)"

# 3: the host's abort text is a retry, not an answer.
sweep abort "$out/abort-text"
# The .stat line is "<rc> <wall>s <model> retries=<k> loaded=<id> answered=<yes|no>"; the last two
# fields arrived with the 2026-11-28 load trace, so reading exactly four fields puts the loaded
# model into the retry variable. Grep the retry count instead - it survives a format change.
retries_of() { grep -o 'retries=[0-9]*' "$1" | head -1; }
read -r rc wall _ < "$out/abort-text/01-happy-print-list.base.stat"
retries="$(retries_of "$out/abort-text/01-happy-print-list.base.stat")"
check "abort-text rc" 0 "$rc"
check "abort-text retries" "retries=1" "$retries"

# 4: a `timeout` kill with an empty .err is a retry too.
sweep hang "$out/timeout-kill" --timeout 2
read -r rc wall _ < "$out/timeout-kill/01-happy-print-list.base.stat"
retries="$(retries_of "$out/timeout-kill/01-happy-print-list.base.stat")"
check "timeout-kill rc" 124 "$rc"
check "timeout-kill retries" "retries=1" "$retries"
[ ! -s "$out/timeout-kill/01-happy-print-list.base.err" ] || fail="$fail
  timeout-kill: expected an empty .err for a killed arm, so the rc=124 rule is the only thing that can catch it"

dirty="$(git -C "$lab/fixtures/d6752f1" status --porcelain | wc -l)"
[ "$dirty" = 0 ] || fail="$fail
  the detached fixture gained $dirty line(s) during a shim run"

if [ -n "$fail" ]; then echo "selftest-serial: FAIL -$fail"; exit 1; fi
rm -rf "$shim"
echo "selftest-serial: PASS - default keeps one arm in flight (the --chunk 3 plant overlaps $plant pair(s)), an aborted arm and a timeout-killed arm are both retried (0 provider requests, fixture 0 dirty)"
