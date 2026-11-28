#!/usr/bin/env bash
# instrument/sweep.sh - run the eval arms and record every answer under the lab.
#
#   instrument/sweep.sh --provider <name> --model <id> --out evals/runs/<name> \
#       [--arm both|base|skill] [--repeat N] [--cases-absolute DIR] [--cases '[0-9]*.json'] \
#       [--cwd DIR] [--skill PATH] [--timeout S] [--full-path] [--retry N] [--retry-429 N] \
#       [--retry-sleep S] [--serial | --chunk C] [--trace]
#
# `--trace` runs each arm in `pi --mode json` and keeps the stream as <case>.<arm>.json, then
# derives <case>.<arm>.trace.json (tool calls in order, every path under the skill the arm
# opened, prompt tokens, the model that ANSWERED) and the .txt grade.sh already reads. It also
# counts an arm whose stream carries "stopReason":"error" as unanswered: an arm that exits 0
# having answered nothing is a provider refusal, not a bad answer.
#
# A CASE FILE IS A JSON OBJECT WITH A `query` STRING. The default glob is `[0-9]*.json`: the
# evals directory also holds data files (evals/hotpath.json, the catalog), and on 2026-11-28 the
# `*.json` default counted the catalog as a case - the query extractor received `undefined`, the
# arm died with a Node ERR_INVALID_ARG_TYPE stack trace and no answer file was written; the trace
# is kept in evals/runs/hotpath-trace-2026-11-28/sweep.log and explained in
# evals/runs/hotpath-trace-2026-11-28/02-case-glob-crash.txt. Any matched file whose `query` is
# missing or not a string is skipped and counted out loud, so a data file can never be an arm.
# Prove the path offline with instrument/selftest-case-glob.sh (0 requests).
#
# ONE ARM AT A TIME IS THE DEFAULT. A provider that has a queue of other requests answers an
# arm only when it gets to it, so sending arms in parallel makes every arm slower and buys
# nothing: the 2026-11-21 strata pass launched 10 arms at a time (`--chunk 5`) and 66 of its
# 130 arms were killed at the 600 s `--timeout` with `Request was aborted` in `.err` - 130
# minutes of wall that measured nothing (BACKLOG.md B13). `--serial` keeps exactly one `pi -p`
# in flight and is the default; `--chunk C` opts back into C cases at a time per repeat, which
# is what a hosted endpoint with a 429 budget wants, and `--chunk 0` launches every case at
# once (the pre-2026-11-23 default).
#
# An arm whose .err names a rate limit (`429 ... engine_overloaded`, `rate limit`), or the
# host's own abort text (`Request was aborted`, which `pi` prints when `timeout` sends it
# SIGTERM), or that exited 124 from `timeout` with nothing on stderr, is NOT an answer: it is
# retried up to --retry times (default 3; --retry-429 is the same flag under its old name) after
# --retry-sleep x attempt seconds (default 20, so 20 s then 40 s then 60 s), and the attempt
# count is recorded as a fourth .stat field `retries=k`. A 429 or an abort left unretried scores
# as an empty answer, which is noise, not a skill difference (seen 2026-11-18: 61 of 100 arms of
# one pass came back `Model busy, retry later`; seen 2026-11-21: 66 of 130 arms read `retries=0`
# and graded as failures).
#
# One arm = one `pi -p` call over one case's `query`. Arms differ ONLY in --skill,
# so a score difference is a skill difference and nothing else. Outputs land in
# --out (made absolute against the caller's cwd) as <case>.<arm>[.<n>].{txt,err,stat}:
# txt is the answer, err its stderr, stat "<exit> <wall-seconds> <model>".
# Serial arms add their walls, so a pass costs sum(arm walls), not the slowest wall; wall
# time is recorded and never scored (a slow arm is not a worse answer). Cost, @measured 2026-11-17: 12 arms on strata 152-1357 s;
# 6 cases x 2 arms x 3 repeats on deepinfra/Ling-3.0-flash 30-120 s per arm;
# 10 cases x 2 arms x 3 repeats 14-380 s per arm, 788 s wall for the sample.
#
# `--timeout S` caps one arm (default 1800). The 2026-11-21 strata pass set 600 and 66 of 130
# arms hit it; its 64 answered arms took 136-598 s at `--chunk 5`, median 343 s, so a cap under
# ~1000 s measures the queue, not the model (BACKLOG.md B13). `--serial` costs provider spend
# either way but adds the walls, so a pass costs sum(arm walls); the launch gate in
# `instrument/launch-gate.sh` is what reports that wall before the pass is launched.
#
# --cwd DIR is the SUBJECT: a pinned detached fixture tree of the language
# repository (`git worktree add --detach fixtures/<sha> <sha>`), never a live
# working copy. It defaults to the caller's cwd; --skill and --cases-absolute
# must then be absolute, because the arms' cwd is not the lab.
set -euo pipefail

start_cwd="$PWD"
lab="$(git rev-parse --show-toplevel 2>/dev/null || echo "$start_cwd")"
# The product lives in this package; the fallback is a published in-tree copy of the
# subject (a fixture that carries `.agents/skills/eyg-expressions`).
skill_rel="skills/eyg-expressions"

provider='' model='' arm=both repeat=1 cases='' timeout_s=1800 out='' full_path=0 skill_path=''
trace=0
cwd='' cases_abs='' retry=3 retry_sleep=20 chunk=0 serial=1
while [ "$#" -gt 0 ]; do
  case "$1" in
    --provider) provider="$2"; shift 2 ;;
    --model) model="$2"; shift 2 ;;
    --arm) arm="$2"; shift 2 ;;
    --repeat) repeat="$2"; shift 2 ;;
    --cases) cases="$2"; shift 2 ;;
    --cases-dir) cases_abs="$2"; shift 2 ;;
    --cases-absolute) cases_abs="$2"; shift 2 ;;
    --out) out="$2"; shift 2 ;;
    --timeout) timeout_s="$2"; shift 2 ;;
    --skill) skill_path="$2"; shift 2 ;;
    --cwd) cwd="$2"; shift 2 ;;
    --full-path) full_path=1; shift 1 ;;
    --retry) retry="$2"; shift 2 ;;
    --retry-429) retry="$2"; shift 2 ;;
    --retry-sleep) retry_sleep="$2"; shift 2 ;;
    --trace) trace=1; shift 1 ;;
    --serial) serial=1; chunk=0; shift 1 ;;
    --chunk) serial=0; chunk="$2"; shift 2 ;;
    -h|--help) awk 'NR>1 && /^#/ {print; next} NR>1 {exit}' "$0"; exit 0 ;;
    *) echo "unknown argument: $1"; exit 2 ;;
  esac
done
[ -n "$provider" ] && [ -n "$model" ] && [ -n "$out" ] || {
  echo "need --provider, --model and --out"; exit 2; }
[ -n "$cases" ] || cases='[0-9]*.json'

case_dir="$lab/evals"
[ -n "$cases_abs" ] && case_dir="$cases_abs"
[ -d "$case_dir" ] || { echo "no cases dir at $case_dir"; exit 2; }

run_in="$start_cwd"
if [ -n "$cwd" ]; then
  [ -d "$cwd" ] || { echo "no --cwd dir at $cwd"; exit 2; }
  run_in="$cwd"
fi
# The subject must be a DETACHED fixture, never a live working copy: an arm that edits the tree
# it is measuring changes the language being measured (docs/world/traps.md, 2026-11-18 and 2026-11-22).
head_ref="$(git -C "$run_in" rev-parse --abbrev-ref HEAD 2>/dev/null || echo no-git)"
if [ "$head_ref" != "HEAD" ]; then
  echo "subject: $run_in is on branch $head_ref, not a detached fixture. Use --cwd fixtures/<sha>."
  exit 2
fi
echo "subject: $run_in (detached fixture, HEAD $(git -C "$run_in" rev-parse --short HEAD 2>/dev/null || echo none))"

# --out is made absolute here so arms that chdir still write the answers in the lab.
[ "${out:0:1}" != "/" ] && out="$start_cwd/$out"
[ -d "$out" ] || mkdir -p "$out"

if [ -n "$skill_path" ]; then
  [ "${skill_path:0:1}" = "/" ] || skill_path="$lab/$skill_path"
else
  skill_path="$lab/$skill_rel"
fi
[ -f "$skill_path/SKILL.md" ] || { echo "no SKILL.md at $skill_path"; exit 2; }

# Provenance first: a measured table that does not name the tree it was measured
# on cannot be re-run, so the run dir says it before the arms start.
fixture_commit="$(git -C "$run_in" rev-parse HEAD 2>/dev/null || echo no-git)"
cases_sha="$( (cd "$case_dir" && eval "printf '%s\n' $cases" | xargs -r sha256sum | sha256sum | cut -c1-16) )"
printf 'provider: %s\nmodel: %s\nfixture-path: %s\nfixture-commit: %s\nfixture-repeat: %s\ncases-dir: %s\ncases-sha: %s\nwritten-by: instrument/sweep.sh\n' \
  "$provider" "$model" "$run_in" "$fixture_commit" "$repeat" "$case_dir" "$cases_sha" \
  > "$out/fixture.txt"

# The arms run with a PATH that hides `eyg`, so an answer cannot find the CLI
# and lean on it: the eval measures what the model knows, and instrument/grade.sh
# executes what it wrote on our side. --full-path opts back in.
run_path="/home/chexxor/.pi/agent/bin:/home/chexxor/.nvm/versions/node/v24.22.1/bin:/usr/bin:/bin"
[ "$full_path" = 1 ] && run_path="$PATH"

list_raw=( $(cd "$case_dir" && eval "printf '%s\n' $cases") )
list=()
skipped=0
for f in "${list_raw[@]}"; do
  if node -e 'const o=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"));process.exit(typeof o.query==="string"&&o.query?0:1)' "$case_dir/$f" 2>/dev/null; then
    list+=("$f")
  else
    skipped=$(( skipped + 1 ))
  fi
done
if [ "$skipped" -gt 0 ]; then echo "sweep: skipped $skipped matched file(s) with no query string (data files are not cases)"; fi
[ "${#list[@]}" -gt 0 ] || { echo "no case files matched $cases"; exit 2; }

run_one() {
  local file="$1" tag="$2" n="$3"
  local q base start extra rc attempt wall
  q="$(node -e 'const o=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"));if(typeof o.query!=="string"||!o.query){console.error("sweep: case file has no query: "+process.argv[1]);process.exit(1)}process.stdout.write(o.query)' "$case_dir/$file")"
  base="$out/$(basename "$file" .json).$tag"
  [ "$n" -gt 1 ] && base="$base.$n"
  extra=()
  [ "$tag" = base ] || extra=(--skill "$skill_path")
  mode=text ext=txt
  if [ "$trace" = 1 ]; then mode=json; ext=json; fi
  attempt=0
  while :; do
    start="$(date +%s)"
    if ( cd "$run_in" && timeout "$timeout_s" env PATH="$run_path" pi -p --no-session --no-skills \
        --provider "$provider" --model "$model" --mode "$mode" "${extra[@]}" "$q" \
        > "$base.$ext" 2> "$base.err" ); then rc=0; else rc="$?"; fi
    wall=$(( $(date +%s) - start ))
    # rc 124 is `timeout` killing the arm; the abort text is what pi prints when it gets the
    # SIGTERM. Either way the arm answered nothing, so it is retried, not graded. A json arm
    # can exit 0 and still have answered nothing: `"stopReason":"error"` in the stream is the
    # provider refusing the request (the 2026-11-28 load probe asked for a model the local
    # server is not serving), and rc 0 alone would have counted it as an answer.
    if [ "$attempt" -lt "$retry" ] && { [ "$rc" = 124 ] ||
        grep -q 'engine_overloaded\|rate limit\|^429\|Request was aborted' "$base.err" 2>/dev/null ||
        grep -q '"stopReason":"error"' "$base.json" 2>/dev/null; }; then
      attempt=$(( attempt + 1 )); sleep $(( retry_sleep * attempt )); continue
    fi
    break
  done
  loaded="$model" answered="n/a"
  if [ "$trace" = 1 ]; then
    node "$lab/instrument/trace.mjs" "$base.json" --json > "$base.trace.json" 2>/dev/null
    answered=$(node -e 'const t=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"));console.log(t.answered?"yes":"no")' "$base.trace.json" 2>/dev/null || echo unknown)
    loaded=$(node -e 'const t=JSON.parse(require("fs").readFileSync(process.argv[1],"utf8"));console.log(t.loadedModel||"")' "$base.trace.json" 2>/dev/null || echo "")
    # grade.sh reads .txt, so a traced arm still leaves the answer text behind.
    node -e 'const fs=require("fs");let out="";for(const l of fs.readFileSync(process.argv[1],"utf8").split("\n")){try{const e=JSON.parse(l);if(e.message?.role==="assistant"){for(const c of e.message.content||[])if(c.type==="text")out+=c.text+"\n"}}catch{}}process.stdout.write(out)' "$base.json" > "$base.txt"
  fi
  printf '%s %ss %s retries=%s loaded=%s answered=%s\n' "$rc" "$wall" "$model" "$attempt" "$loaded" "$answered" > "$base.stat"
}

jobs=0
chunk_size="${#list[@]}"; [ "$chunk" -gt 0 ] && chunk_size="$chunk"
for n in $(seq 1 "$repeat"); do
  i=0
  for file in "${list[@]}"; do
    i=$(( i + 1 ))
    if [ "$serial" = 1 ]; then
      [ "$arm" = skill ] || run_one "$file" base "$n"
      [ "$arm" = base ] || run_one "$file" skill "$n"
      continue
    fi
    case "$arm" in
      base) run_one "$file" base "$n" ;;
      skill) run_one "$file" skill "$n" ;;
      both) run_one "$file" base "$n" & run_one "$file" skill "$n" & jobs=$((jobs + 2)) ;;
    esac
    [ $(( i % chunk_size )) -eq 0 ] && wait
  done
  wait
done
# an empty .err is not evidence, and 60 empty files is noise; the .stat has the exit.
find "$out" -name '*.err' -size 0 -delete
echo "sweep: provider=$provider model=$model cases=${#list[@]} arms=$arm repeat=$repeat -> $out"
