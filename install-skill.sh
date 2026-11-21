#!/usr/bin/env bash
# install-skill.sh - put the one canonical skill directory at one harness path.
#
# The package holds exactly one copy of the skill: skills/eyg-expressions/. A harness
# that reads Agent Skills (the agentskills.io format every harness below reads) wants
# that directory under its own skills root. This script copies it there. It never
# writes inside this repository, so a committed copy of the skill is impossible here.
#
# usage:
#   ./install-skill.sh                        # dry run: print the plan, write nothing
#   ./install-skill.sh --harness claude       # dry run for one harness
#   ./install-skill.sh --harness claude --apply
#   ./install-skill.sh --all --apply          # every harness dir that already exists
#   ./install-skill.sh --harness codex-project --project ~/work/app --apply
#   ./install-skill.sh --into /some/skills/root --apply
#   ./install-skill.sh --list                 # the harness table, with the doc for each
#   ./install-skill.sh --self-test            # writes only under a temp dir
#
# Exit codes: 0 planned or installed; 1 bad usage; 2 the target is refused (inside this
# repository, or resolves to the source); 3 the target exists and --replace was not given.
#
# @measured 2026-11-21: harness paths read the same day from each harness's own docs,
# recorded in evals/runs/skill-loading-2026-11-20/14-install-multi-harness.txt and cited
# in docs/guides/how-to.md.
#
# pi is NOT a copy target: pi reads this repository as a package (package.json declares
# pi.skills = ["./skills"]), so `pi install <this repo>` is the install. It prints the
# command instead of copying.

set -u

here=$(cd "$(dirname "$0")" && pwd)
src="$here/skills/eyg-expressions"
name=eyg-expressions
apply=0
replace=0
mode=one
target_harness=""
into=""
project=$PWD

usage() { sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'; }

# harness name -> skills root. $HOME is overridable so the self-test writes only into
# a temp dir; $project is the repository the user is working in, never this one.
harness_dir() {
  case "$1" in
    claude)          printf '%s\n' "${HOME}/.claude/skills" ;;
    claude-project)  printf '%s\n' "$project/.claude/skills" ;;
    codex)           printf '%s\n' "${HOME}/.codex/skills" ;;
    codex-project)   printf '%s\n' "$project/.codex/skills" ;;
    opencode)        printf '%s\n' "${HOME}/.config/opencode/skills" ;;
    opencode-project) printf '%s\n' "$project/.opencode/skills" ;;
    agents)          printf '%s\n' "${HOME}/.agents/skills" ;;
    agents-project)  printf '%s\n' "$project/.agents/skills" ;;
    hermes)          printf '%s\n' "${HOME}/.hermes/skills" ;;
    pi)              printf '%s\n' "PI-PACKAGE" ;;
    *) return 1 ;;
  esac
}

note_for() {
  case "$1" in
    claude|claude-project) echo "Claude Code docs: personal ~/.claude/skills, project .claude/skills" ;;
    codex|codex-project)   echo "Codex CLI: personal ~/.codex/skills, project .codex/skills" ;;
    opencode|opencode-project) echo "opencode.ai/docs/skills: ~/.config/opencode/skills, .opencode/skills; it also scans ~/.claude/skills and ~/.agents/skills" ;;
    agents|agents-project) echo "cross-tool store ~/.agents/skills and .agents/skills, scanned by opencode and by Hermes external_dirs" ;;
    hermes)              echo "~/.hermes/skills is the copy; no copy at all if ~/.hermes/config.yaml sets skills.external_dirs to this repo's skills/" ;;
    pi)                  echo "pi reads this repo as a package: pi install $here" ;;
  esac
}

while [ $# -gt 0 ]; do
  case "$1" in
    --apply) apply=1 ;;
    --replace) replace=1 ;;
    --all) mode=all ;;
    --harness) harness=${2:?--harness needs a name}; target_harness=$2; shift ;;
    --into) into=${2:?--into needs a directory}; shift ;;
    --project) project=$(cd "${2:?--project needs a directory}" 2>/dev/null && pwd) || { echo "no such project dir: $2" >&2; exit 1; }; shift ;;
    --list) mode=list ;;
    --self-test) mode=self-test ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown argument: $1" >&2; usage; exit 1 ;;
  esac
  shift
done

[ -f "$src/SKILL.md" ] || { echo "no skill to install at $src" >&2; exit 1; }

plan() { # $1 = skills root; prints "copy <src> -> <dst>" or refuses
  root=$1
  dst="$root/$name"
  if [ "$root" = "PI-PACKAGE" ]; then
    printf 'pi  no copy: %s is a pi package, install it with: pi install %s\n' "$here" "$here"
    return 0
  fi
  # realpath -m resolves a path that does not exist yet, so the guard below cannot be
  # walked around by pointing --project at a directory that is not there.
  abs=$(realpath -m -- "$dst")
  case "$abs" in
    "$here"|"$here"/*)
      printf 'REFUSED %s\n          a copy inside this repository would be a second copy of the skill; install into a harness path, or into --project <another repo>\n' "$dst"
      return 2 ;;
  esac
  if [ "$apply" = 1 ] && [ -e "$dst" ] && [ "$replace" = 0 ]; then
    printf 'REFUSED %s already exists (pass --replace to overwrite)\n' "$dst"
    return 3
  fi
  if [ "$apply" = 0 ]; then
    printf 'would copy %s -> %s\n' "$src" "$dst"
    return 0
  fi
  mkdir -p "$root"
  [ -e "$dst" ] && rm -rf "$dst"
  cp -R "$src" "$dst"
  printf 'copied   %s -> %s (%s files)\n' "$src" "$dst" "$(find "$dst" -type f | wc -l)"
  sh "$src/scripts/check-skill.sh" --root "$root" | sed 's/^/         /'
}

installed_harnesses() {
  for h in claude codex opencode agents hermes; do
    d=$(dirname "$(harness_dir "$h")")
    [ -d "$d" ] && printf '%s\n' "$h"
  done
}

if [ "$mode" = list ]; then
  for h in pi claude claude-project codex codex-project opencode opencode-project agents agents-project hermes; do
    printf '%-18s %s\n' "$h" "$(harness_dir "$h")"
    printf '%-18s %s\n' '' "$(note_for "$h")"
  done
  exit 0
fi

if [ "$mode" = self-test ]; then
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  pkgdigest() { find "$src" -type f -not -path '*__pycache__*' -exec sha256sum {} \; | sort | sha256sum | cut -c1-16; }
  d0=$(pkgdigest)
  fails=0
  check() { if [ "$1" = 0 ]; then printf 'PASS %s\n' "$2"; else printf 'FAIL %s\n' "$2"; fails=$((fails + 1)); fi; }

  # 1. dry run writes nothing, anywhere
  HOME=$tmp bash "$0" --all >/dev/null 2>&1   # the "no harness found" line is the expected answer
  check "$([ "$(find "$tmp" -type f | wc -l)" -eq 0 ] && echo 0 || echo 1)" "dry run created 0 files under the temp HOME"

  # 2. --apply lands on every detected harness path, and each copy still parses
  mkdir -p "$tmp/.claude" "$tmp/.codex" "$tmp/.config/opencode" "$tmp/.agents" "$tmp/.hermes"
  HOME=$tmp bash "$0" --all --apply >/dev/null
  got=0
  for p in "$tmp/.claude/skills/$name/SKILL.md" "$tmp/.codex/skills/$name/SKILL.md" \
           "$tmp/.config/opencode/skills/$name/SKILL.md" "$tmp/.agents/skills/$name/SKILL.md" \
           "$tmp/.hermes/skills/$name/SKILL.md"; do
    [ -f "$p" ] && got=$((got + 1))
  done
  check "$([ "$got" = 5 ] && echo 0 || echo 1)" "--all --apply put SKILL.md at 5 of 5 harness paths (got $got)"
  sh "$src/scripts/check-skill.sh" --root "$tmp/.claude/skills" >/dev/null; rc=$?
  check "$([ "$rc" = 0 ] && echo 0 || echo 1)" "the installed copy passes the front-matter gate (rc $rc)"
  check "$([ -f "$tmp/.agents/skills/$name/references/builtins.md" ] && [ -f "$tmp/.agents/skills/$name/examples/minimal.eyg" ] && echo 0 || echo 1)" "the copy carries references/ and examples/, not just SKILL.md"

  # 3. a copy inside this repository is refused
  out=$(bash "$0" --harness claude-project --project "$here" --apply 2>&1); rc=$?
  printf '     the refusal says: %s\n' "$(printf '%s' "$out" | sed -n '2p')"
  check "$([ "$rc" = 2 ] && echo 0 || echo 1)" "a --project of this repository is refused with exit 2 (got $rc)"
  check "$([ "$(find "$here" -type d -name "$name" | wc -l)" -eq 1 ] && echo 0 || echo 1)" "no second copy of $name appeared in the repository"

  # 4. an unknown harness name is refused rather than guessed
  bash "$0" --harness nope --apply >/dev/null 2>&1; rc=$?
  check "$([ "$rc" != 0 ] && echo 0 || echo 1)" "an unknown harness name exits non-zero (got $rc)"

  # 5. the source was never touched
  check "$([ "$(pkgdigest)" = "$d0" ] && echo 0 || echo 1)" "the source package is byte-identical after the self-test"
  rm -rf "$tmp"; trap - EXIT
  printf 'install self-test: %s of 7 checks fired clean, %s failed\n' "$((7 - fails))" "$fails"
  [ "$fails" = 0 ] || exit 1
  echo "install self-test: green"
  exit 0
fi

if [ "$mode" = all ]; then
  found=$(installed_harnesses)
  if [ -z "$found" ]; then
    echo "no harness skills root found under $HOME (looked for .claude, .codex, .config/opencode, .agents, .hermes)" >&2
    echo "name one with --harness, or a target with --into, or a repository with --project" >&2
    exit 1
  fi
  for h in $found; do
    printf '%s: %s\n' "$h" "$(note_for "$h")"
    plan "$(harness_dir "$h")" || true
  done
  exit 0
fi

if [ -n "$into" ]; then
  plan "$into"
  exit $?
fi

[ -n "$target_harness" ] || target_harness=claude
harness_dir "$target_harness" >/dev/null || { echo "unknown harness: $target_harness (try --list)" >&2; exit 1; }
note=$(note_for "$target_harness")
echo "$target_harness: $note"
plan "$(harness_dir "$target_harness")"
