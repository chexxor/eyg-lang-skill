#!/usr/bin/env bash
# disc14.sh - the measurement behind record 14 (task install-multi-harness).
# Offline, 0 model requests, 0 arms. Writes only under /tmp: the installer refuses any
# target inside this repository, and that refusal is itself measured here. The operator's
# real harness directories are counted before and after every dry run, so "the default
# writes nothing" is a checked claim rather than a promise.
set -u
here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
pkg="$root/skills/eyg-expressions"
work=/tmp/eyg-install-14
home=$work/home
probe="$here/loader-probe.mjs"
skillsjs=$(ls -d ~/.pi/agent/install/releases/*/node_modules/@earendil-works/pi-coding-agent/dist/core/skills.js | tail -1)

sec() { printf '\n== %s\n' "$1"; }
run() { printf '$ %s\n' "$*"; "$@"; printf 'exit=%s\n' "$?"; }
pkgdigest() { find "$pkg" -type f -not -path '*__pycache__*' -exec sha256sum {} \; | sort | sha256sum | cut -c1-16; }
count() { [ -d "$1" ] && find "$1" -type f | wc -l || printf 'absent'; }

d0=$(pkgdigest); g0=$(git -C "$root" status --porcelain | wc -l)
settings0=$(sha256sum < "$root/.pi/settings.json" | cut -c1-16)
h0=$(count "$HOME/.claude/skills"); a0=$(count "$HOME/.agents/skills"); hr0=$(count "$HOME/.hermes/skills")

sec "0. the package as installed by pi, and the pi release this record was taken on"
printf '$ %s\n' "$skillsjs"
printf '$ pi --version\n'; pi --version 2>&1 | head -1
printf '$ one canonical skill directory in this repository:\n'
find "$root/skills" -maxdepth 1 -mindepth 1 -printf '%p\n'
printf '$ its contents (one copy, all its files): %s files, %s bytes\n' \
  "$(find "$pkg" -type f | wc -l)" "$(du -sb "$pkg" | cut -f1)"

sec "1. the harness table the installer knows (--list)"
# The paths and their sources, read 2026-11-21:
#   opencode.ai/docs/skills           - Discovery table: ~/.config/opencode/skills, .opencode/skills,
#                                       and the compatibility roots ~/.claude/skills, ~/.agents/skills,
#                                       .claude/skills, .agents/skills.
#   hermes-agent.nousresearch.com/docs/user-guide/features/skills
#                                    - ~/.hermes/skills is the source of truth; skills.external_dirs
#                                       scans extra folders; project tier is <root>/.hermes/skills and
#                                       <root>/.agents/skills behind `hermes skills trust`; a GitHub tap
#                                       with a skills/ directory installs with
#                                       `hermes skills tap add owner/repo`.
#   code.claude.com/docs/en/skills   - personal ~/.claude/skills/<name>, project .claude/skills/<name>.
#   agensi.io/learn/where-are-codex-cli-skills-stored and blog.fsck.com/2025-12-19/codex-skills
#                                    - Codex CLI: personal ~/.codex/skills, project .codex/skills.
run "$root/install-skill.sh" --list

sec "2. dry run is the default: the operator's harness roots do not move"
printf '$ file counts under the real harness roots before: .claude=%s .agents=%s .hermes=%s\n' "$h0" "$a0" "$hr0"
run "$root/install-skill.sh"
run "$root/install-skill.sh" --harness claude
run "$root/install-skill.sh" --harness hermes
printf '$ file counts after the three dry runs:           .claude=%s .agents=%s .hermes=%s\n' \
  "$(count "$HOME/.claude/skills")" "$(count "$HOME/.agents/skills")" "$(count "$HOME/.hermes/skills")"

sec "3. one real install, into a temp HOME only (the operator's harness is not touched)"
rm -rf "$work"; mkdir -p "$home/.claude/skills"
printf '$ %s --into %s --apply\n' "$root/install-skill.sh" "$home/.claude/skills"
"$root/install-skill.sh" --into "$home/.claude/skills" --apply; printf 'exit=%s\n' "$?"
printf '$ find %s -type f | sort | head -6 ; total files\n' "$home/.claude/skills"
find "$home/.claude/skills" -type f | sort | sed 's/^/   /' | head -6
printf '   %s\n' "$(find "$home/.claude/skills" -type f | wc -l) files total"
printf '$ the copy and the source are byte-identical per file:\n'
diff <(cd "$pkg" && find . -type f -exec sha256sum {} \; | sort) \
     <(cd "$home/.claude/skills/eyg-expressions" && find . -type f -exec sha256sum {} \; | sort) \
  && printf '   identical, 0 differing files\n'
printf '$ pi loader over the harness root the copy was installed into:\n'
run node "$probe" "$skillsjs" "$home/.claude/skills"

sec "4. what the installer refuses"
printf '$ a copy inside this repository (a second committed copy is the thing forbidden):\n'
printf '$ %s --harness claude-project --project %s --apply\n' "$root/install-skill.sh" "$root"
"$root/install-skill.sh" --harness claude-project --project "$root" --apply; printf 'exit=%s\n' "$?"
printf '$ the same with --into pointing inside the repo:\n'
"$root/install-skill.sh" --into "$root/.agents/skills" --apply; printf 'exit=%s\n' "$?"
printf '$ an existing target without --replace:\n'
"$root/install-skill.sh" --into "$home/.claude/skills"; printf 'exit=%s (no --replace, dry run)\n' "$?"
"$root/install-skill.sh" --into "$home/.claude/skills" --apply; printf 'exit=%s (--apply over an existing target, still no --replace)\n' "$?"
printf '$ pi is not a copy target:\n'
"$root/install-skill.sh" --harness pi; printf 'exit=%s\n' "$?"
printf '$ an unknown harness name:\n'
"$root/install-skill.sh" --harness kittycat; printf 'exit=%s\n' "$?"

sec "5. the installer's own self-test, and the parse check"
run bash -n "$root/install-skill.sh"
printf '$ time %s --self-test\n' "$root/install-skill.sh"
time "$root/install-skill.sh" --self-test; printf 'exit=%s\n' "$?"

sec "6. pi install of a scratch copy from a local path, and pi list naming it"
scratch=$work/scratch
mkdir -p "$scratch/pkg"
cp -R "$root/package.json" "$root/CHANGELOG.md" "$root/skills" "$scratch/pkg/"
printf '$ cd %s && ls pkg\n' "$scratch"
( cd "$scratch" && ls pkg )
printf '$ cd %s && time pi install ./pkg --local\n' "$scratch"
( cd "$scratch" && time pi install ./pkg --local ) ; printf 'exit=%s\n' "$?"
printf '$ cat .pi/settings.json (written by pi in the scratch workspace, not here):\n'
sed 's/^/   /' "$scratch/.pi/settings.json"
printf '$ pi list --approve (tail: the project section)\n'
( cd "$scratch" && pi list --approve | sed -n '/Project packages:/,$p' | sed 's/^/   /' )
printf '$ pi loader over the installed package skills dir:\n'
run node "$probe" "$skillsjs" "$scratch/pkg/skills"

sec "7. the repository afterwards - nothing here moved"
printf '$ package digest before %s, after %s\n' "$d0" "$(pkgdigest)"
printf '$ .pi/settings.json sha before %s, after %s\n' "$settings0" "$(sha256sum < "$root/.pi/settings.json" | cut -c1-16)"
printf '$ git status --porcelain | wc -l: before %s, after %s\n' "$g0" "$(git -C "$root" status --porcelain | wc -l)"
printf '$ directories named eyg-expressions under this root (depth 6, .git excluded):\n'
find "$root" -maxdepth 6 -type d -name eyg-expressions -not -path "$root/.git/*" | sed 's/^/   /'
printf '$ the last one, if any, is the subject worktree: a separate checkout of the language\n'
printf '  repository, not a copy this repository commits. Of the paths above, %s are\n' \
  "$(find "$root" -maxdepth 6 -type d -name eyg-expressions -not -path "$root/.git/*" -not -path "$root/fixtures/*" | wc -l)"
printf '  in this repository outside fixtures/, and that is the one canonical copy.\n'
run git -C "$root/fixtures/d6752f1" status --porcelain
( cd "$pkg" && printf '$ ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1\n' && ./scripts/verify-snippets.sh --subject "$root/fixtures/d6752f1" | tail -1; printf 'exit=%s\n' "${PIPESTATUS[0]}" )
( cd "$root" && printf '$ sh skills/eyg-expressions/scripts/check-skill.sh\n' && sh skills/eyg-expressions/scripts/check-skill.sh | tail -1; printf 'exit=%s\n' "${PIPESTATUS[0]}" )
( cd "$root" && printf '$ ./skills/eyg-expressions/scripts/check-budget.sh | grep -E "TOTAL|code spans"\n' && ./skills/eyg-expressions/scripts/check-budget.sh | grep -E 'TOTAL|code spans' )
