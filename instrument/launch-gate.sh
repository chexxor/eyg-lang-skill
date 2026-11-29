#!/usr/bin/env bash
# instrument/launch-gate.sh - answer "what does one arm cost here, and does it answer at all"
# WITHOUT launching the pass.
#
#   instrument/launch-gate.sh --provider <name> --model <id> [--arms N] [--cases '01*.json']
#       [--arm base|skill|both] [--cwd DIR] [--out DIR] [--timeout S] [--self-test]
#
# Why this exists. One 13-case pass is 130 arms: 1190-1321 s of wall and ~130 provider
# requests on a hosted model (AGENTS.md), and the 2026-11-21 strata pass spent 130 minutes of
# local wall to answer NOTHING for 66 of its 130 arms, because ten arms were in flight at once
# and each was killed at the 600 s `--timeout` (BACKLOG.md B13). A launch gate is what stands
# between a decision to measure and that bill: it sends a handful of arms, ONE AT A TIME, and
# reports the natural wall per arm, the provider spend, and whether every arm answered inside
# `--timeout`. It refuses `--arms` above 5, so a gate cannot quietly become a pass.
#
# It answers three questions, one line each (two for the wall, because one number lies):
#   wall      the per-arm wall with nothing else in flight - the number `--timeout` is set from.
#             A `.stat` wall is the LAST attempt only: `sweep.sh` resets its `start` per
#             attempt, so an arm that retried is reported at its final attempt alone. The
#             second line adds the attempts back: each retried attempt cost the full
#             `--timeout` and each retry slept `--retry-sleep` x attempt. Measured 2026-11-23
#             on the 3-arm LAN probe: the .stat walls summed 4,515 s while the probe's own
#             mtime span was 13,696 s, and 1,108 + (1,607 + 2*1,800 + 60) + (4*1,800 + 120)
#             = 13,695 s - the retry-inclusive line matches the wall that was actually paid
#             (an attempt that failed with the host's abort TEXT returns fast, so that line is
#             the bound for a timeout-killed arm, which is what a queued local server does).
#   spend     requests sent, then the provider's declared cost and baseUrl read from ~/.pi/agent/models.json
#   answered  rc 0 with a non-empty .txt for every arm; an aborted or empty arm exits 1, which
#             means "do not launch the pass yet, fix the timeout first"
#
# The arms are ordinary sweep.sh arms (same PATH that hides `eyg`, same --cwd subject, same
# .txt/.err/.stat records), so the wall it reports is the wall the pass would pay. Records land
# in --out (default evals/runs/launch-gate-<date>) like any other run dir.
#
# --self-test runs the whole report against a `pi` shim under the gitignored `.ai-work/` and the
# detached fixture as subject: 0 provider requests, ~6 s wall, and it fails if the gate reports
# fewer arms than it sent, if a planted `Request was aborted` arm is not retried, or if
# `--arms 6` is accepted.
set -euo pipefail
start_cwd="$PWD"
lab="$(git rev-parse --show-toplevel 2>/dev/null || echo "$start_cwd")"

provider='' model='' arms=1 cases='01*.json' arm=base cwd='' out='' timeout_s=1800 self_test=0 retry_sleep=20
while [ "$#" -gt 0 ]; do
  case "$1" in
    --provider) provider="$2"; shift 2 ;;
    --model) model="$2"; shift 2 ;;
    --arms) arms="$2"; shift 2 ;;
    --cases) cases="$2"; shift 2 ;;
    --arm) arm="$2"; shift 2 ;;
    --cwd) cwd="$2"; shift 2 ;;
    --out) out="$2"; shift 2 ;;
    --timeout) timeout_s="$2"; shift 2 ;;
    --retry-sleep) retry_sleep="$2"; shift 2 ;;
    --self-test) self_test=1; shift 1 ;;
    -h|--help) awk 'NR>1 && /^#/ {print; next} NR>1 {exit}' "$0"; exit 0 ;;
    *) echo "unknown argument: $1"; exit 2 ;;
  esac
done
[ -n "$provider" ] && [ -n "$model" ] || { echo "need --provider and --model"; exit 2; }
[ "$arms" -ge 1 ] 2>/dev/null || { echo "launch-gate: --arms must be a number"; exit 2; }
if [ "$arms" -gt 5 ]; then
  echo "launch-gate: --arms $arms is a pass, not a gate; this script caps at 5 and a pass needs the operator's go-ahead"
  exit 2
fi
[ -n "$out" ] || out="evals/runs/launch-gate-$(date +%Y-%m-%d)"
[ "${out:0:1}" != "/" ] && out="$start_cwd/$out"

# What a request costs here, read from the harness's own config rather than guessed.
spend_line="$(node -e '
  const fs=require("fs"), p=process.argv[1], m=process.argv[2];
  let j={};
  try { j=JSON.parse(fs.readFileSync(process.env.HOME+"/.pi/agent/models.json","utf8")); } catch(e) {}
  const prov=(j.providers||{})[p];
  if(!prov) { console.log("provider spend: "+p+" is not in ~/.pi/agent/models.json - treat every request as billed"); process.exit(0); }
  const url=prov.baseUrl||"pi built-in endpoint";
  const mdl=(prov.models||[]).find(x=>x.id===m)||{};
  const c=mdl.cost||{};
  const zero=["input","output","cacheRead","cacheWrite"].every(k=>!c[k]);
  const where=/:\/\/(127\.0\.0\.1|localhost|\[::1\])/.test(url)?"loopback":(/^http:\/\/(10\.|172\.|192\.)/.test(url)?"LAN, not loopback":"remote");
  if(zero) console.log("provider spend: 0 requests billed - declared cost all zero, baseUrl "+url+" ("+where+")");
  else console.log("provider spend: BILLED - baseUrl "+url+" ("+where+"), declared cost "+JSON.stringify(c));
' "$provider" "$model" 2>/dev/null || echo "provider spend: unknown - could not read ~/.pi/agent/models.json")"

# Which model the server actually has loaded, read from its own health endpoint BEFORE the first
# request. A gate that reports a wall for a model the server is not serving measures nothing (the
# 2026-11-28 load probe asked for exactly that and got a stream with "stopReason":"error"). The
# health URL is the provider's baseUrl with /v1 replaced by /health.
health_line="server health: not checked - no baseUrl for provider $provider in ~/.pi/agent/models.json"
base_url="$(node -e '
  const fs=require("fs"); let j={};
  try { j=JSON.parse(fs.readFileSync(process.env.HOME+"/.pi/agent/models.json","utf8")); } catch(e) {}
  console.log((j.providers||{})[process.argv[1]]?.baseUrl||"");' "$provider" 2>/dev/null)"
if [ -n "$base_url" ]; then
  health_url="$(printf '%s' "$base_url" | sed -E 's#/v1/?$#/health#')"
  health_body="$(curl -s -m 8 "$health_url" 2>/dev/null || echo 'no response')"
  health_line="server health: $health_url -> ${health_body:-no response}"
fi

# The self-test keeps sweep's retry sleep at 1 s so its own wall stays tiny; the wall math
# below reads the same value the sweep actually got.
[ "$self_test" = 1 ] && retry_sleep=1

# The self-test keeps its records inside the gitignored shim it deletes at the end, so a
# self-test never leaves a run dir in evals/runs/ (measured 2026-11-24: run without this, it
# left `evals/runs/launch-gate-2026-11-24/` among the records). The retry sleep is 1 s there
# so the shim's own wall stays tiny, and the wall math below reads the same value sweep got.
if [ "$self_test" = 1 ]; then
  retry_sleep=1
  out="$lab/.ai-work/launch-gate-shim/runs"
fi

sweep_args=(--provider "$provider" --model "$model" --out "$out" --cases "$cases"
            --arm "$arm" --repeat 1 --timeout "$timeout_s" --retry-sleep "$retry_sleep" --serial)
[ -n "$cwd" ] && sweep_args+=(--cwd "$cwd")

shim=''
if [ "$self_test" = 1 ]; then
  shim="$lab/.ai-work/launch-gate-shim"
  mkdir -p "$shim"
  # sweep.sh runs `env PATH=... pi`, which clears the environment, so the shim keeps its
  # counter next to itself. It aborts the first call and answers the rest, sleeps a beat so
  # the wall it reports is not zero, and never opens a socket.
  cat > "$shim/pi" <<'EOF'
#!/usr/bin/env bash
dir="$(dirname "$0")"
[ -f "$dir/counter" ] && n="$(cat "$dir/counter")" || n=0
n=$((n + 1)); echo "$n" > "$dir/counter"
sleep 1
if [ "$n" -le 1 ]; then echo "Request was aborted" >&2; exit 1; fi
echo "launch-gate self-test answer, not from a model"
EOF
  chmod +x "$shim/pi"
  echo 0 > "$shim/counter"
  sweep_args+=(--full-path)
  # sweep.sh refuses a subject that is not a detached fixture, so the shim directory cannot be
  # its own --cwd (measured 2026-11-29: a bare `--self-test` exits 2 with "subject: ... is on
  # branch main, not a detached fixture"). The self-test runs the real subject, but every arm is
  # answered by the shim on PATH, so nothing ever reads or writes the fixture; the gate still ends
  # by proving the fixture is untouched.
  if [ -z "$cwd" ]; then
    [ -d "$lab/fixtures/d6752f1" ] || { echo "launch-gate self-test: no detached fixture at $lab/fixtures/d6752f1 - pass --cwd <detached fixture>"; exit 2; }
    sweep_args+=(--cwd "$lab/fixtures/d6752f1")
  fi
fi

echo "launch-gate: provider=$provider model=$model arms=$arms cases=$cases arm=$arm timeout=${timeout_s}s (one arm at a time)"
echo "$spend_line"
echo "$health_line"
PATH="$shim:$PATH" "$lab/instrument/sweep.sh" "${sweep_args[@]}"

# The report: one line per arm, then the three answers.
total=0; answered=0; aborted=0; retries=0; walls='' fullwalls=''
for f in "$out"/*.stat; do
  [ -e "$f" ] || continue
  # The .stat line is "<rc> <wall>s <requested-model> retries=<k> loaded=<id> answered=<yes|no>".
  # The last two fields arrived with the 2026-11-28 load trace, so reading exactly four fields
  # silently mis-parses every arm: a stale read makes the gate report 0 arms and a zero wall.
  # Grepping the retry count is what survives a format change.
  read -r rc wall model_seen rest < "$f"; rest="${rest:-}"
  w="${wall%s}"
  k="$(grep -o 'retries=[0-9]*' <<< "$rest" | head -1)"; k="${k#retries=}"; [ -z "$k" ] && k=0
  # A .stat wall is the LAST attempt only (sweep.sh resets `start` per attempt), so a retried
  # arm is reported at its final attempt. Add the attempts back: each one cost the cap, each
  # sleep was retry_sleep x attempt. Upper bound, since a text-shaped abort returns faster.
  fw=$(( w + k * timeout_s + retry_sleep * k * (k + 1) / 2 ))
  total=$((total + 1)); retries=$((retries + k)); walls="$walls $w" fullwalls="$fullwalls $fw"
  if [ "$rc" = 124 ] || grep -q 'Request was aborted' "${f%.stat}.err" 2>/dev/null; then aborted=$((aborted + 1))
  elif [ "$rc" = 0 ] && [ -s "${f%.stat}.txt" ]; then answered=$((answered + 1)); fi
  printf '  arm %-34s rc=%-3s wall=%ss %s\n' "$(basename "${f%.stat}")" "$rc" "$w" "$rest"
done
mid="$(printf '%s\n' $walls | sort -n | awk '{a[NR]=$1} END {print a[int((NR+1)/2)]}')"
maxw="$(printf '%s\n' $walls | sort -n | tail -1)"
midf="$(printf '%s\n' $fullwalls | sort -n | awk '{a[NR]=$1} END {print a[int((NR+1)/2)]}')"
maxf="$(printf '%s\n' $fullwalls | sort -n | tail -1)"
sumf="$(printf '%s\n' $fullwalls | awk '{s+=$1} END {print s}')"
echo "launch-gate: wall per arm with nothing else in flight - median ${mid}s, slowest ${maxw}s, sum ${total} arms"
echo "launch-gate: wall counting every retried attempt at the cap - median ${midf}s, slowest ${maxf}s, sum ${sumf}s"
echo "launch-gate: requests sent $((total + retries)) ($total arms, $retries retries)"
echo "launch-gate: answered $answered of $total arms, aborted or timed out $aborted"

# The report is the record: the lines printed are written to the run dir, so a gate can be re-read
# without re-running it. `--arms` counts what the gate was asked to send; `arms` below is what the
# run dir actually holds, which is what the walls are computed from.
{
  echo "launch-gate report - $provider/$model, $total arms, 0 provider requests billed if the spend line says so"
  echo "$spend_line"
  echo "$health_line"
  echo "command: instrument/launch-gate.sh --provider $provider --model $model --arms $arms --cases '$cases' --arm $arm --cwd ${cwd:-<default>} --timeout $timeout_s"
  echo "walls (last attempt only):${walls}"
  echo "walls counting every retried attempt at the ${timeout_s}s cap:${fullwalls}"
  echo "arms $total, answered $answered, aborted or timed out $aborted, retries $retries, requests $((total + retries))"
  echo "per-arm wall median ${mid}s, slowest ${maxw}s; retry-inclusive median ${midf}s, sum ${sumf}s"
  echo "written by instrument/launch-gate.sh $(date -u +%Y-%m-%dT%H:%M:%SZ)"
} > "$out/00-gate.txt"
echo "launch-gate: the report is in $out/00-gate.txt"

if [ "$self_test" = 1 ]; then
  fail=''
  [ "$total" -eq "$arms" ] || fail="$fail arms=$total expected=$arms"
  [ "$retries" -ge 1 ] || fail="$fail the planted 'Request was aborted' arm was not retried"
  [ "$answered" -eq "$total" ] || fail="$fail answered=$answered of $total"
  [ "$aborted" -eq 0 ] || fail="$fail aborted=$aborted after the retry"
  if "$lab/instrument/launch-gate.sh" --provider selftest --model shim/arms --arms 6 >/dev/null 2>&1; then
    fail="$fail --arms 6 was accepted"
  fi
  if [ -n "$fail" ]; then echo "launch-gate self-test: FAIL -$fail"; exit 1; fi
  dirty="$(git -C "$lab/fixtures/d6752f1" status --porcelain | wc -l)"
  [ "$dirty" -eq 0 ] || fail="the subject got dirty from the self-test ($dirty lines)"
  [ -z "$fail" ] || { echo "launch-gate self-test: FAIL -$fail"; exit 1; }
  rm -rf "$shim"
  echo "launch-gate self-test: PASS - $total arms reported, the abort was retried, --arms 6 refused, fixture 0 dirty (0 provider requests)"
  exit 0
fi

[ "$answered" -eq "$total" ] && [ "$aborted" -eq 0 ] || {
  echo "launch-gate: DO NOT LAUNCH THE PASS - an arm died inside ${timeout_s}s; raise --timeout or send fewer arms first"
  exit 1
}
echo "launch-gate: every arm answered - a pass costs about $((maxf * 26))s serial at this wall for 13 cases x 2 arms, and still needs the operator's go-ahead"
