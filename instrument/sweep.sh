#!/usr/bin/env bash
# instrument/sweep.sh - run the eval arms and record every answer under the lab.
#
#   instrument/sweep.sh --provider <name> --model <id> --out evals/runs/<name> \
#       [--arm both|base|skill] [--repeat N] [--cases-absolute DIR] [--cases '0*.json'] \
#       [--cwd DIR] [--skill PATH] [--timeout S] [--full-path]
#
# One arm = one `pi -p` call over one case's `query`. Arms differ ONLY in --skill,
# so a score difference is a skill difference and nothing else. Outputs land in
# --out (made absolute against the caller's cwd) as <case>.<arm>[.<n>].{txt,err,stat}:
# txt is the answer, err its stderr, stat "<exit> <wall-seconds> <model>".
# All arms launch at once, so wall = the slowest arm; wall time is recorded and
# never scored (the local strata server queues requests, so a slow arm is not a
# worse answer). Cost, @measured 2026-11-17: 12 arms on strata 152-1357 s;
# 6 cases x 2 arms x 3 repeats on deepinfra/Ling-3.0-flash 30-120 s per arm;
# 10 cases x 2 arms x 3 repeats 14-380 s per arm, 788 s wall for the sample.
#
# --cwd DIR is the SUBJECT: a pinned detached fixture tree of the language
# repository (`git worktree add --detach fixtures/<sha> <sha>`), never a live
# working copy. It defaults to the caller's cwd; --skill and --cases-absolute
# must then be absolute, because the arms' cwd is not the lab.
set -euo pipefail

start_cwd="$PWD"
lab="$(git rev-parse --show-toplevel 2>/dev/null || echo "$start_cwd")"
# The product lives in the language repository, which is the sibling of the lab.
skill_rel="../eyg-lang/.agents/skills/eyg-expressions"
[ -d "$lab/$skill_rel" ] || skill_rel=".agents/skills/eyg-expressions"

provider='' model='' arm=both repeat=1 cases='' timeout_s=600 out='' full_path=0 skill_path=''
cwd='' cases_abs=''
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
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "unknown argument: $1"; exit 2 ;;
  esac
done
[ -n "$provider" ] && [ -n "$model" ] && [ -n "$out" ] || {
  echo "need --provider, --model and --out"; exit 2; }
[ -n "$cases" ] || cases='*.json'

case_dir="$lab/evals"
[ -n "$cases_abs" ] && case_dir="$cases_abs"
[ -d "$case_dir" ] || { echo "no cases dir at $case_dir"; exit 2; }

run_in="$start_cwd"
if [ -n "$cwd" ]; then
  [ -d "$cwd" ] || { echo "no --cwd dir at $cwd"; exit 2; }
  run_in="$cwd"
fi
echo "subject: --cwd $run_in must be a detached fixture, not a live working copy"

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

list=( $(cd "$case_dir" && eval "printf '%s\n' $cases") )
[ "${#list[@]}" -gt 0 ] || { echo "no case files matched $cases"; exit 2; }

run_one() {
  local file="$1" tag="$2" n="$3"
  local q base start extra rc
  q="$(node -e 'process.stdout.write(JSON.parse(require("fs").readFileSync(process.argv[1],"utf8")).query)' "$case_dir/$file")"
  base="$out/$(basename "$file" .json).$tag"
  [ "$n" -gt 1 ] && base="$base.$n"
  extra=()
  [ "$tag" = base ] || extra=(--skill "$skill_path")
  start="$(date +%s)"
  if ( cd "$run_in" && timeout "$timeout_s" env PATH="$run_path" pi -p --no-session --no-skills \
      --provider "$provider" --model "$model" --mode text "${extra[@]}" "$q" \
      > "$base.txt" 2> "$base.err" ); then rc=0; else rc="$?"; fi
  printf '%s %ss %s\n' "$rc" "$(( $(date +%s) - start ))" "$model" > "$base.stat"
}

jobs=0
for n in $(seq 1 "$repeat"); do
  for file in "${list[@]}"; do
    case "$arm" in
      base) run_one "$file" base "$n" ;;
      skill) run_one "$file" skill "$n" ;;
      both) run_one "$file" base "$n" & run_one "$file" skill "$n" & jobs=$((jobs + 2)) ;;
    esac
  done
  wait
done
# an empty .err is not evidence, and 60 empty files is noise; the .stat has the exit.
find "$out" -name '*.err' -size 0 -delete
echo "sweep: provider=$provider model=$model cases=${#list[@]} arms=$arm repeat=$repeat -> $out"
