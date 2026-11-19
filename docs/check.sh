#!/usr/bin/env bash
# docs/check.sh - the documentation gate, run from this root.
#
#   sh docs/check.sh              # every check, one line each, exit 1 if any fails
#   sh docs/check.sh --jsonl      # machine-readable, one record per check
#
# What it proves, and why each check exists: a doc page that no newcomer can reach is
# not documentation, and a page that points at a file that is not there is a lie. The
# world model's own lint already checks links inside docs/world/**; this gate covers the
# human pages (README.md, docs/guides/**) and the reachability rules the four doc kinds
# are supposed to hold. No claim calls this script, so running `world_verify.mjs --all`
# from here cannot recurse.
#
# @measured 2026-11-19: the gate runs offline in about 1 s plus the world gates it calls.

jsonl=0
[ "$1" = "--jsonl" ] && jsonl=1

fails=0
total=0
pass() { total=$((total + 1)); printf '%-22s %s\n' "PASS $1" "$2"; }
fail() { total=$((total + 1)); fails=$((fails + 1)); printf '%-22s %s\n' "FAIL $1" "$2"; }
report() { if [ "$1" = 0 ]; then pass "$2" "$3"; else fail "$2" "$3"; fi; }

# --- the four doc kinds exist, and the README opens with a brief overview ----------
for kind in start-here how-to reference explanation; do
  if [ -f "docs/guides/$kind.md" ]; then pass "kind-$kind" "$(wc -l < "docs/guides/$kind.md") lines"
  else fail "kind-$kind" "docs/guides/$kind.md does not exist"; fi
done

readme_lines=$(wc -l < README.md)
[ "$readme_lines" -le 32 ] && pass "readme-brief" "$readme_lines lines (cap 32)" \
  || fail "readme-brief" "README.md is $readme_lines lines; the overview cap is 32"

missing=0
for kind in start-here how-to reference explanation; do
  grep -q "docs/guides/$kind.md" README.md || { missing=$((missing + 1)); }
done
[ "$missing" = 0 ] && pass "readme-reach" "all four guides linked from README" \
  || fail "readme-reach" "$missing of four guides are not linked from README.md"

# --- every relative link in the human pages resolves -------------------------------
# A link resolves against the file that holds it, which is how a renderer and a
# filesystem agree. README.md sits at the root; a guide sits one directory in.
broken=""
for f in README.md docs/guides/*.md; do
  [ -f "$f" ] || continue
  d=$(dirname "$f")
  for link in $(grep -oE '\]\([^)]+\)' "$f" | sed 's/](//; s/)$//' |
    grep -vE '^(https?:|#|mailto:)' | sed 's/#.*//'); do
    [ -e "$d/$link" ] || broken="$broken $link in $f"
  done
done
if [ -z "$broken" ]; then pass "links-resolve" "0 broken links in README.md and docs/guides/**"
else fail "links-resolve" "broken:$broken"; fi

# --- every guide names the claims its facts lean on --------------------------------
# A directory path or the string "docs/world/" is not attribution: a guide must name the
# id of a claim that owns the facts it states. The ids are read from the claim pages, so
# the check follows the claim tree as it grows. Trap rows carry synthesized ids (trap-01..) that
# the world lib assigns, so a guide naming a trap is credited only if it also names a page id.
claim_ids=$(grep -hoE '^id: [A-Za-z0-9._-]+' docs/world/*.md docs/world/*/*.md 2>/dev/null | sed 's/^id: //' | sort -u)
for f in docs/guides/*.md; do
  [ -f "$f" ] || continue
  n=0
  for id in $claim_ids; do grep -q -- "$id" "$f" && n=$((n + 1)); done
  if [ "$n" -ge 3 ]; then pass "$(basename "$f" .md)-claims" "$n of $(echo "$claim_ids" | wc -w) claim ids named"
  else fail "$(basename "$f" .md)-claims" "names only $n claim ids; a guide must name at least 3"; fi
done

# --- the gap claims exist, are lint-clean, and are indexed ------------------------
gap_ids="docs.gap.install docs.gap.configuration docs.gap.features docs.gap.edges"
present=0
for id in $gap_ids; do
  grep -rq "^id: $id\$" docs/world && present=$((present + 1))
done
[ "$present" = 4 ] && pass "gap-claims" "4 of 4 gap claim ids present" \
  || fail "gap-claims" "only $present of 4 gap claim ids exist in docs/world"

indexed=0
runbook=docs/world/runbooks/runbook.close-doc-gaps.md
if [ -f "$runbook" ]; then for id in $gap_ids; do grep -q "$id" "$runbook" && indexed=$((indexed + 1)); done; fi
if [ -f docs/world/runbooks/runbook.close-doc-gaps.md ] && [ "$indexed" = 4 ]; then
  pass "gap-runbook" "runbook.close-doc-gaps indexes all 4 gap ids"
else
  fail "gap-runbook" "$indexed of 4 gap ids are indexed by docs/world/runbooks/runbook.close-doc-gaps.md"
fi

# --- the always-loaded layers keep their line budgets ------------------------------
# A guide can grow without end and the README stays reachable; the always-loaded layers cannot,
# because every session reads them. The product's own budget is a claim, not a rule here.
ag=$(wc -l < AGENTS.md)
[ "$ag" -le 160 ] && pass "agents-budget" "AGENTS.md $ag lines (cap 160)" \
  || fail "agents-budget" "AGENTS.md is $ag lines; the cap is 160 and overflow goes to docs/guides/"
over=0; n=0
for s in .agents/skills/*/SKILL.md; do
  [ -f "$s" ] || continue
  n=$((n + 1)); [ "$(wc -l < "$s")" -le 80 ] || { n=0; over=$((over + 1)); }
done
[ "$over" = 0 ] && pass "workspace-skills-budget" "$n workspace skills at or under 80 lines" \
  || fail "workspace-skills-budget" "$over workspace skill(s) over 80 lines"

# --- the world model and the product still hold ------------------------------------
node pi-simple-world-model/bin/world_lint.mjs >/dev/null 2>&1 && pass "world-lint" "clean" \
  || fail "world-lint" "world_lint.mjs exits nonzero: run it to see file:line rules"
node pi-simple-world-model/bin/world_map.mjs --check >/dev/null 2>&1 && pass "map-current" "tier-0 index current" \
  || fail "map-current" "the generated region of 00-map.md is stale"
node pi-simple-world-model/bin/world_verify.mjs --all >/dev/null 2>&1 && pass "claims-verify" "every claim's own command exits 0" \
  || fail "claims-verify" "at least one claim's verify command fails (run world_verify.mjs --all to see which)"
( cd skills/eyg-expressions && ./scripts/verify-snippets.sh --subject ../../fixtures/d6752f1 ) |
  tail -1 | grep -q '0 failed' && pass "product-gate" "the shipped skill's snippets still execute" \
  || fail "product-gate" "the product snippet gate now fails: the skill moved out of scope"
[ "$(cd fixtures/d6752f1 && eyg script entry.eyg 2>/dev/null | tail -1)" = "100 passed, 0 failed" ] \
  && pass "subject-suite" "the subject's own suite still passes" \
  || fail "subject-suite" "the subject suite no longer answers 100 passed, 0 failed"
[ "$(git -C fixtures/d6752f1 status --porcelain | wc -l)" = 0 ] && pass "subject-clean" "the detached subject is unedited" \
  || fail "subject-clean" "the subject worktree is dirty"
# untracked new records are allowed; a tracked record that moved is a rewrite of history
dirt=$(git status --porcelain evals/runs | grep -vc '^??')
[ "$dirt" = 0 ] && pass "records-quiet" "no tracked record under evals/runs moved" \
  || fail "records-quiet" "$dirt tracked file(s) under evals/runs changed"


if [ "$fails" = 0 ]; then echo "docs gate: green (${total} checks)"; exit 0; fi
echo "docs gate: red (${fails} failing of ${total})"
exit 1
