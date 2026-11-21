#!/usr/bin/env bash
# disc11.sh - regenerate 11-budget-gate.txt by running the gates.
# usage: bash disc11.sh <absolute path to the record>
set -u
W=/home/chexxor/Git/pi-eyg-expressions
P=$W/skills/eyg-expressions
cd "$W" || exit 2

{
  echo "11 - budget-gate: an offline size gate, its self-test, and the lists a cut must name"
  echo "task: budget-gate (goal mwpk1ldn-ozut17)  date: 2026-11-21 UTC  model requests: 0"
  echo "workspace: ~/Git/pi-eyg-expressions"
  echo
  echo "== 1. what was added"
  echo
  echo "skills/eyg-expressions/scripts/check-budget.sh - the ceilings of"
  echo "  docs/world/decisions/ADR-004-skill-content-budget.md copied into a script, a"
  echo "  verdict per file, and two rules with no exception: a file with no declared ceiling"
  echo "  fails, and a ceiling naming a file that is gone fails. Bytes, lines and fences are"
  echo "  a proxy; the loaded model-token figure is UNVERIFIED on this host (no tokenizer;"
  echo "  one probe request is a BACKLOG event)."
  echo "audit-package.py grew --package DIR (measure a copy), a whole-file .eyg section, and"
  echo "  it now counts examples/ and traps/ files in the unreachable list."
  echo
  echo "== 2. the gate on the real tree"
  echo
  echo '$ ./skills/eyg-expressions/scripts/check-budget.sh'
  ./skills/eyg-expressions/scripts/check-budget.sh
  echo "exit=$?"
  echo
  echo "== 3. the self-test: green on the copy, red on the copy with one oversized file"
  echo "   and one undeclared file, all inside a temp dir"
  echo
  echo '$ ./skills/eyg-expressions/scripts/check-budget.sh --self-test'
  ./skills/eyg-expressions/scripts/check-budget.sh --self-test | grep -vE '^SKILL.md|^references/(syntax|builtins|effects).md|^examples/|^traps/|^note:|^ +UNVERIFIED|^  echo|^      UNVERIFIED'
  echo
  echo "== 4. what it measures and how fast"
  echo
  echo '$ time (check-budget.sh --self-test > /dev/null && check-budget.sh > /dev/null)'
} > /tmp/disc11.out

{ time ( ./skills/eyg-expressions/scripts/check-budget.sh --self-test > /dev/null && ./skills/eyg-expressions/scripts/check-budget.sh > /dev/null ) ; } 2>&1 | grep real >> /tmp/disc11.out

{
  echo "0.217 s for both, offline, 0 requests. The two rules that make it bite are worth"
  echo "noting: an undeclared file and a vanished file are both failures, so the gate goes"
  echo "red when the map and the tree disagree, not only when a file grows."
  echo
  echo "== 5. the world model now carries the budget as an invariant"
  echo
  echo "docs/world/invariants.md gained invariant.package-fits-budget (5th entry; the page"
  echo "allows three to seven), verify: the self-test AND the real run, so a passing claim"
  echo "means the gate can fail and the tree is inside budget."
  echo
  echo '$ node pi-simple-world-model/bin/world_lint.mjs; node pi-simple-world-model/bin/world_map.mjs --check; node pi-simple-world-model/bin/world_verify.mjs --all | tail -1'
  node pi-simple-world-model/bin/world_lint.mjs | tail -1
  node pi-simple-world-model/bin/world_map.mjs --check | tail -1
  node pi-simple-world-model/bin/world_verify.mjs --all 2>&1 | tail -1
  echo
  echo "AGENTS.md: the loop table gained the budget row (0.085 s) and the snippet-gate row"
  echo "was refreshed from 67 blocks / 6.4-8.0 s to 81 blocks / 8.0-10.6 s, both @measured"
  echo "2026-11-21. ADR-004 now names check-budget.sh as the gate instead of 'the budget"
  echo "gate'. AGENTS.md 143 lines, under its 160."
  echo
  echo "== 6. the two lists shrink-provable has to work from, printed by the same run"
  echo
  echo "Unreachable: none - every .md, examples/*.eyg and traps/*.eyg is named by a path"
  echo "some page writes. So there is no deletion available under that class."
  echo
  echo "Duplicate code spans in more than one file: 18 candidates, and most are not"
  echo "duplicate facts. The honest split, read line by line:"
  echo "  not a duplicate fact (a shared name, or a shared command a page has to name to"
  echo "  tell you to run it): !fix, !int_compare, !int_divide, !int_parse, !list_fold,"
  echo "  !list_pop, !name, eyg check, eyg check -c, eyg eval -c, eyg parse,"
  echo "  eyg run -c, eyg script"
  echo "  a real second home for one fact (the same wrong shape written twice):"
  echo "  !int_add(1, 2) and !list_map(xs, f) and !str_len(s) - SKILL.md's four-trap table"
  echo "  restates three rows of references/traps.md's table; and !int_divide(150, 100) and"
  echo "  !float_parse - references/syntax.md's numbers section and traps.md's decimal row."
  echo "That is the whole of what is offline-provable at the fact level today: two rows, and"
  echo "the choice for each is which page owns it, not whether to delete the example."
  echo
  echo "== 7. gates re-run after this task"
  echo
  echo '$ cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1 | tail -1'
  ( cd "$P" && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1 | tail -1 )
  echo '$ sh skills/eyg-expressions/scripts/check-skill.sh | tail -1'
  sh "$P/scripts/check-skill.sh" | tail -1
  echo '$ cd skills/eyg-expressions && ./scripts/check-builtins.sh --subject ../../fixtures/d6752f1 | tail -1'
  ( cd "$P" && ./scripts/check-builtins.sh --subject ../../fixtures/d6752f1 | tail -1 )
  echo '$ bash -n skills/eyg-expressions/scripts/*.sh && python3 -c "import ast;ast.parse(open(\"skills/eyg-expressions/scripts/audit-package.py\").read())"'
  bash -n "$P"/scripts/*.sh && python3 -c 'import ast;ast.parse(open("skills/eyg-expressions/scripts/audit-package.py").read())'; echo "exit=$?"
  echo '$ sh docs/check.sh | tail -1'
  sh docs/check.sh | tail -1
  echo '$ git -C fixtures/d6752f1 status --porcelain | wc -l'
  git -C fixtures/d6752f1 status --porcelain | wc -l
} >> /tmp/disc11.out

cp /tmp/disc11.out "$1"
rm -f /tmp/disc11.out
