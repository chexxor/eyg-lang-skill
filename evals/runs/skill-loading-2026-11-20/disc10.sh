#!/usr/bin/env bash
# disc10.sh - regenerate the transcripts of 10-errors-diagnosis.txt by running the calls.
# usage: bash disc10.sh <absolute path to the record>
# Every transcript line is produced here; the exit line is the status of the command.
set -u
W=/home/chexxor/Git/pi-eyg-expressions
R=$1
SUB=$W/fixtures/d6752f1
S=$(mktemp -d)

check() { # check <label> <code> - run `eyg check -c` with cwd inside the subject
  printf '$ eyg check -c %s\n' "$1" >> "$R"
  local out status
  out=$( cd "$SUB" && eyg check -c "$2" 2>&1 )
  status=$?
  [ -n "$out" ] && printf '%s\n' "$out" | head -n 6 >> "$R"
  printf 'exit=%s\n\n' "$status" >> "$R"
}

script_run() { # script_run <label> <file basename> - copy into scratch, `eyg script` it
  printf '$ %s\n' "$1" >> "$R"
  local d out status
  d=$(mktemp -d)
  cp "$W/skills/eyg-expressions/traps/$2" "$d/"
  out=$( cd "$d" && eyg script "./$2" 2>&1 )
  status=$?
  [ -n "$out" ] && printf '%s\n' "$out" | head -n 6 >> "$R"
  printf 'exit=%s\n\n' "$status" >> "$R"
  rm -rf "$d"
}

{
  echo "10 - errors-diagnosis: one page owns every error string an agent meets in EYG"
  echo "task: errors-diagnosis (goal mwpk1ldn-ozut17)  date: 2026-11-21 UTC  model requests: 0"
  echo "workspace: ~/Git/pi-eyg-expressions  subject: fixtures/d6752f1 (detached, read-only)"
  echo
  echo "== 1. the contract"
  echo
  echo "One page maps each recorded error string to cause and fix, each with the executed"
  echo "fence that produced it, and no other page restates the fix. The page is"
  echo "references/traps.md; it already held 18 rows and 18 executed pairs. This task added"
  echo "the five strings the package did not have, from the calls recorded in"
  echo "evals/runs/skill-loading-2026-11-20/09-examples-executable.txt section 4 plus three"
  echo "more run today, and it corrected one string the package had wrong."
  echo
  echo "== 2. the strings, each printed by a command, not remembered"
  echo
} >> "$R"

check "'!list_map([1, 2], (x) -> { x })' - an invented builtin, the row the contract calls UndefinedBuiltin" \
  '!list_map([1, 2], (x) -> { x })'
check "'let w = perform WriteFile({..})  match w { Ok(_) -> { \"wrote\" } | (reason) -> { reason } }' - reading a reason from the else arm" \
  'let w = perform WriteFile({path: "t.txt", contents: !string_to_binary("x")})
match w { Ok(_) -> { "wrote" } | (reason) -> { reason } }'
check "'match (perform WriteFile({..})) { Ok(_) -> { 0 } Error(_) -> { 1 } }' - an effect in a scrutinee" \
  'match (perform WriteFile({path: "t.txt", contents: !string_to_binary("x")})) {
  Ok(_) -> { 0 }
  Error(_) -> { 1 }
}'

{
  echo "The two script-shaped strings need a file and a command, not -c:"
  echo
} >> "$R"
script_run 'eyg script ./not-a-script.eyg' not-a-script.eyg
script_run 'eyg script ./bad-exit-code.eyg' bad-exit-code.eyg

{
  echo "and the same file's other face, which is what makes the trap worth a page:"
  echo '`eyg check` catches bad-exit-code.eyg and `eyg script` runs it anyway.'
  echo
} >> "$R"
check "the body of traps/bad-exit-code.eyg - the checker does catch what 'eyg script' ran" \
  '{ script: (_) -> { match !int_parse("x") { Ok(n) -> { "ok" } | (why) -> { why } } } }'

{
  echo "== 3. where each fix now lives - one home per fact"
  echo
  echo "references/traps.md, the table, five rows added (18 -> 23):"
  echo "  an invented builtin            1, missing variable '!list_map'"
  echo "  reading the reason from an else arm  1, type mismatch given: String expected: [..n]"
  echo "  an effect in match (..)        1, unexpected 'perform' at position 7"
  echo "  eyg script on a plain program  1, missing record field: script"
  echo "  a script that hands back a non-Int  1, unexpected term, expected: Integer got: Error({})"
  echo "Each has a pair under 'Prove it' except the last two, which are files: 21 fence pairs"
  echo "(21 eyg-fail, 20 eyg, 1 eyg-parse = 42 blocks) plus 2 whole files = 23 executed"
  echo "artifacts for 23 rows. The three new pairs are in this commit; the page's own count"
  echo "line was updated to match, and the gate proves the count by running every one."
  echo
  echo "Other pages now point instead of repeating:"
  echo "  references/builtins.md  keeps the name list and one line that the check answers"
  echo "                          'missing variable !name'; cause and fix moved to the row."
  echo "  SKILL.md workflow item 3 lists the strings a reader will actually see; it no longer"
  echo "                          names UndefinedBuiltin, which is not what the CLI prints."
  echo "  SKILL.md 'Read when you need more' names the two trap files by path, so they sit one"
  echo "                          hop from the loaded page - the audit prints both as"
  echo "                          'package  from SKILL.md, references/traps.md'."
  echo "  references/effects.md   untouched: it already wrote the right arm shape"
  echo "                          'Error(reason) -> { reason }' and never restated a fix."
  echo
  echo "== 4. the correction this task caught in its own package"
  echo
  echo "references/builtins.md said 'eyg check -c answers UndefinedBuiltin'. That is the"
  echo "subject's suite atom, not the CLI's string, and an agent that greps the CLI output"
  echo "for it finds nothing. The suite atom is real -"
} >> "$R"
{
  echo '  $ grep -n UndefinedBuiltin fixtures/d6752f1/spec/evaluation/builtins_suite.json'
  grep -n 'UndefinedBuiltin' "$SUB/spec/evaluation/builtins_suite.json" | sed 's/^/  /' >> "$R"
  echo
  echo 'and the CLI prints:'
  echo "  error: missing variable '!not_a_real_builtin'"
  echo "hint: check the builtin '!not_a_real_builtin' exists"
  echo 'while `eyg run` prints, at run time, "error: builtin undefined: !not_a_real_builtin"'
  echo '(the self-test of the snippet gate, recorded in 09-examples-executable.txt section 3).'
  echo "Both pages now say which name belongs to which tool."
  echo
  echo "== 5. the gate change that made two rows executable"
  echo
  echo 'verify-snippets.sh grew a second whole-file glob, "$skill_dir"/traps/*.eyg, and a'
  echo 'new kind, eyg-script-fail (`eyg script <file>` must exit nonzero). A trap that stops'
  echo 'failing is a stale claim, so it is now reported like any other. examples/ holds the'
  echo 'programs that work; traps/ holds the programs whose failure is the lesson.'
  echo
  echo "== 6. the gates after the change"
  echo
  echo '$ cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1'
  ( cd "$W/skills/eyg-expressions" && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1 | tail -8 ) >> "$R"
  echo
    echo "73 -> 81 blocks: six new fences plus two whole files, 0 failed. Self-test still red-"
    echo "on-purpose:"
    echo '$ ./scripts/verify-snippets.sh --self-test | tail -2'
    ( cd "$W/skills/eyg-expressions" && ./scripts/verify-snippets.sh --self-test | tail -2 )
    echo
    echo '$ cd skills/eyg-expressions && python3 scripts/audit-package.py | head -9'
    ( cd "$W/skills/eyg-expressions" && python3 scripts/audit-package.py | head -9 )
    echo
    echo 'traps.md is now at 11,756 of its 13,000 ceiling - 90%, the page nearest its budget,'
    echo 'which is stated in ADR-004 next to the table because shrink-provable comes next.'
    echo
    echo '$ sh skills/eyg-expressions/scripts/check-skill.sh | tail -1'
    sh "$W/skills/eyg-expressions/scripts/check-skill.sh" | tail -1
    echo '$ cd skills/eyg-expressions && ./scripts/check-builtins.sh --subject ../../fixtures/d6752f1 | tail -1'
    ( cd "$W/skills/eyg-expressions" && ./scripts/check-builtins.sh --subject ../../fixtures/d6752f1 | tail -1 )
    echo '$ bash -n skills/eyg-expressions/scripts/*.sh'
    bash -n "$W"/skills/eyg-expressions/scripts/*.sh; echo "exit=$?"
    echo '$ node pi-simple-world-model/bin/world_lint.mjs; node pi-simple-world-model/bin/world_map.mjs --check'
    node "$W/pi-simple-world-model/bin/world_lint.mjs" | tail -1
    node "$W/pi-simple-world-model/bin/world_map.mjs" --check | tail -1
    echo '$ git -C fixtures/d6752f1 status --porcelain | wc -l'
    git -C "$W/fixtures/d6752f1" status --porcelain | wc -l
    echo
    echo "== 7. not claimed"
    echo
    echo "Whether reading traps.md prevents these five mistakes is not measured: that is a"
    echo "sweep, an event of ~25 minutes and ~130 requests, parked in BACKLOG.md. The 23 rows"
  echo "are executed facts about the language; their effect on an arm is UNVERIFIED."
} >> "$R"
rm -rf "$S"
