#!/usr/bin/env bash
# instrument/persona-run.sh - the persona lane: one session = one persona + one goal, run ONE AT
# A TIME on a declared-zero provider.
#
#   instrument/persona-run.sh --provider <name> --model <id> (--goal <label> | --all-goals)
#       [--persona FILE]... [--arms pkg,nopkg] [--cwd DIR] [--out DIR] [--timeout S] [--self-test]
#
# WHY THIS EXISTS AND WHY IT IS NOT sweep.sh. sweep.sh measures the G6 rubric: 13 case files, a
# forbid mark, a bar, a +20 rule. The persona lane asks a different question - what does this
# package change for a reader who already has modest, appropriate experience of the language? So
# it gets its own runner and its own offline grader (instrument/p-lane-score.mjs), and it never
# touches the G6 bar, the +20 rule, or the 13 case files. What it shares with sweep.sh is the arm
# command, copied from instrument/sweep.sh:134 (the same pi -p --no-session --no-skills, the same
# PATH that hides eyg, the same .txt/.err/.stat shape, the same retry test) so a persona wall is
# comparable to an arm wall, and the one-at-a-time rule B13 exists for.
#
# A session differs in exactly two things. The persona text (the persona file's ```persona block)
# is prepended to the goal text - prompt text only: no .pi/settings.json change, no new tool, and
# the persona adds or removes no skill file. And an arm either passes --skill <the package> (pkg)
# or passes nothing (nopkg). Everything else is the same, so a difference the grader sees is a
# difference the package made.
#
# The spend line prints BEFORE any session is sent, read from ~/.pi/agent/models.json, and lands
# in <out>/00-spend.txt. A provider that is not declared all-zero makes the runner REFUSE: the
# lane's record then proves 0 billed requests.
#
# --self-test sends 0 sessions: it checks the persona block and the goal blocks parse, and runs
# the grader's own self-test over two synthetic answer sets (a planted bad one, then a clean one),
# requiring red then green. 0 requests, ~0.05 s, and it needs no --provider or --model because no
# session is sent.
set -euo pipefail
start_cwd="$PWD"
lab="$(git rev-parse --show-toplevel 2>/dev/null || echo "$start_cwd")"

provider='' model='' all_goals=0 goal_sel=() persona_args=() arms='pkg,nopkg' cwd='' out='' timeout_s=1800 retry=3 retry_sleep=20 self_test=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --provider) provider="$2"; shift 2 ;;
    --model) model="$2"; shift 2 ;;
    --goal) goal_sel+=("$2"); shift 2 ;;
    --all-goals) all_goals=1; shift 1 ;;
    --persona) persona_args+=("$2"); shift 2 ;;
    --arms) arms="$2"; shift 2 ;;
    --cwd) cwd="$2"; shift 2 ;;
    --out) out="$2"; shift 2 ;;
    --timeout) timeout_s="$2"; shift 2 ;;
    --retry) retry="$2"; shift 2 ;;
    --retry-sleep) retry_sleep="$2"; shift 2 ;;
    --self-test) self_test=1; shift 1 ;;
    -h|--help) awk 'NR>1 && /^#/ {print; next} NR>1 {exit}' "$0"; exit 0 ;;
    *) echo "unknown argument: $1"; exit 2 ;;
  esac
done
# --self-test sends 0 sessions, so it needs no provider and no model: a synthetic name reads as
# BILLED at the spend gate below and would refuse a run that contacts nobody. Measured 2026-11-28
# before this fix: `persona-run.sh --self-test` alone exited 2 asking for --provider/--model, and
# with synthetic ones it exited 3 at the spend refusal. A self-test that cannot run is a gate that
# is not tested.
if [ "$self_test" = 1 ]; then
  all_goals=1
else
  [ -n "$provider" ] && [ -n "$model" ] || { echo "need --provider and --model"; exit 2; }
  [ "$all_goals" = 1 ] || [ "${#goal_sel[@]}" -gt 0 ] || { echo "need --goal <label> or --all-goals"; exit 2; }
fi

if [ "$self_test" = 1 ]; then
  echo "persona self-test: 0 sessions sent, 0 provider requests - the spend gate does not apply to a run that contacts nobody"
else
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
echo "$spend_line"
case "$spend_line" in
  *"0 requests billed"*) : ;;
  *) echo "the persona lane refuses to send sessions through a provider that is not declared all-zero:"
     echo "  $spend_line"
     exit 3 ;;
esac
fi

# ---------------------------------------------------------------- the persona and the goals
persona_files=()
for f in "${persona_args[@]}"; do
  [ -f "$f" ] || { echo "no such persona file: $f"; exit 2; }
  persona_files+=("$lab/$f")
done
[ "${#persona_files[@]}" -gt 0 ] || persona_files=("$lab/instrument/personas/regular-user.md")
goal_file="${persona_files[0]}"
declare -A goal_texts
mapfile -t goal_labels < <(awk '/^```goal /{sub(/^```goal /,"");print}' "$goal_file")
[ "${#goal_labels[@]}" -gt 0 ] || { echo "no goal blocks in $goal_file (want \`\`\`goal <label> blocks)"; exit 2; }
[ "$all_goals" = 1 ] && goal_sel=("${goal_labels[@]}")
for g in "${goal_sel[@]}"; do
  t="$(awk -v g="$g" '/^```goal /{f=($2==g);next} /^```/{if(f)exit} f' "$goal_file")"
  [ -n "$t" ] || { echo "no goal block for $g in $goal_file (labels: ${goal_labels[*]})"; exit 2; }
  goal_texts[$g]="$t"
done
persona_text=""
for f in "${persona_files[@]}"; do
  t="$(awk '/^```persona/{f=1;next} /^```/{if(f)exit} f' "$f")"
  [ -n "$t" ] || { echo "no persona block in $f"; exit 2; }
  persona_text="${persona_text:+$persona_text
}$t"
done
arm_list=(); IFS=, read -r -a arm_list <<< "$arms"
for a in "${arm_list[@]}"; do
  [ "$a" = pkg ] || [ "$a" = nopkg ] || { echo "unknown arm: $a (pkg or nopkg)"; exit 2; }
done

if [ "$self_test" = 1 ]; then
  # 0 sessions: the grader's own self-test (a planted bad set first, a clean set second) plus the
  # extraction this runner would do, so a broken persona file or a missing goal label is caught.
  [ -f instrument/p-lane-score.mjs ] || { echo "self-test: the grader is missing"; exit 1; }
  node instrument/p-lane-score.mjs --self-test > /dev/null 2>&1 || { echo "self-test: the grader did not go red on the planted set and green on the clean set"; exit 1; }
  echo "persona self-test: green - grader planted set red then clean set green; ${#persona_files[@]} persona file(s), ${#goal_labels[@]} goal labels parsed; 0 sessions sent"
  exit 0
fi

# ---------------------------------------------------------------- the record dir, then the sessions
[ -e "$out" ] && { echo "the persona run refuses an --out that exists: $out"; exit 2; }
[ "${out#/}" = "$out" ] && out="$start_cwd/$out"
mkdir -p "$out"
cwd="${cwd:-fixtures/d6752f1}"
[ "${cwd#/}" = "$cwd" ] && cwd="$lab/$cwd"
[ -d "$cwd" ] || { echo "no such --cwd: $cwd"; exit 2; }
fixture_commit="$(git -C "$cwd" rev-parse HEAD 2>/dev/null || echo no-git)"
printf 'provider: %s\nmodel: %s\nfixture-path: %s\nfixture-commit: %s\npersona-file: %s\ngoals: %s\narms: %s\ntimeout: %s\nwritten-by: instrument/persona-run.sh\n' \
  "$provider" "$model" "$cwd" "$fixture_commit" "${persona_files[*]}" "${goal_sel[*]}" "$arms" "$timeout_s" \
  > "$out/fixture.txt"
printf '%s\ngate: refuse unless declared cost all zero (the check that ran before any session was sent)\n' \
  "$spend_line" > "$out/00-spend.txt"

# The arms run with the same PATH sweep.sh uses, which hides eyg: an answer cannot lean on the
# CLI to check a builtin name, so the grader runs what the answer wrote on our side.
run_path="/home/chexxor/.pi/agent/bin:/home/chexxor/.nvm/versions/node/v24.22.1/bin:/usr/bin:/bin"
run_in="$(realpath "$cwd")"

run_one() {
  local goal="$1" arm="$2"
  local q base extra rc attempt start wall
  q="${persona_text}

${goal_texts[$goal]}"
  base="$out/$goal.$arm"
  extra=()
  [ "$arm" = nopkg ] || extra=(--skill "$lab/skills/eyg-expressions")
  attempt=0
  while :; do
    start="$(date +%s)"
    if ( cd "$run_in" && timeout "$timeout_s" env PATH="$run_path" pi -p --no-session --no-skills \
        --provider "$provider" --model "$model" --mode text "${extra[@]}" "$q" \
        > "$base.txt" 2> "$base.err" ); then rc=0; else rc="$?"; fi
    wall=$(( $(date +%s) - start ))
    if [ "$attempt" -lt "$retry" ] && { [ "$rc" = 124 ] || grep -q 'engine_overloaded\|rate limit\|^429\|Request was aborted' "$base.err" 2>/dev/null; }; then
      attempt=$(( attempt + 1 )); sleep $(( retry_sleep * attempt )); continue
    fi
    break
  done
  printf '%s %ss %s retries=%s\n' "$rc" "$wall" "$model" "$attempt" > "$base.stat"
  echo "session $goal arm=$arm rc=$rc wall=${wall}s retries=$attempt"
}

t0="$(date +%s)"
for g in "${goal_sel[@]}"; do
  for a in "${arm_list[@]}"; do
    run_one "$g" "$a"
  done
done
t1="$(date +%s)"

# ---------------------------------------------------------------- what the run cost, and the fixture
walls=()
for s in "$out"/*.stat; do [ -e "$s" ] && walls+=("$(awk '{gsub(/s/,"",$2);print $2}' "$s")"); done
sum=0; max=0
for w in "${walls[@]}"; do sum=$((sum+w)); [ "$w" -gt "$max" ] && max="$w"; done
IFS=$'\n' sorted=($(sort -n <<<"${walls[*]}")); unset IFS
mid="${sorted[$(( ${#sorted[@]} / 2 ))]}"
dead=0
for s in "$out"/*.stat; do
  [ -e "$s" ] || continue
  read -r rc _ rest <<< "$(cat "$s")"
  [ "$rc" = 0 ] || [ "$rc" = 1 ] || { dead=$((dead+1)); continue; }
  grep -q 'engine_overloaded\|rate limit\|^429\|Request was aborted' "${s%.stat}.err" 2>/dev/null && dead=$((dead+1))
done
n="${#walls[@]}"
printf 'persona run: %s sessions, one at a time: median %ss, slowest %ss, sum %ss (wall this run took %ss)\n' "$n" "$mid" "$max" "$sum" "$((t1-t0))"
printf 'persona run: requests sent %s (sessions x pkg/nopkg arms); answered %s of %s, aborted or timed out %s\n' "$n" "$((n-dead))" "$n" "$dead"
[ "$dead" = 0 ] || { printf 'persona run: %s of %s sessions answered nothing - the provider is the blocker, not the lane; recorded before the grader runs\n' "$dead" "$n"; }
printf 'fixture dirty lines after the run: %s (the arms run in %s; the lane never edits it, so this must be 0)\n' \
  "$(git -C "$cwd" status --porcelain 2>/dev/null | wc -l)" "$run_in" > "$out/99-fixture-after.txt"
cat "$out/99-fixture-after.txt"
echo "persona run: graded offline by instrument/p-lane-score.mjs over $out (a NEW channel, not the G6 rubric)"
