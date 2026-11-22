#!/usr/bin/env bash
# evals/runs/skill-loading-2026-11-21/probe-install.sh - the install proof, offline-ish.
# Five arms against this host's LOCAL strata server (0 provider spend). cwd = this repo root,
# because the proof is about a session OPENED IN THIS TREE.
# prompt tokens = usage.input + usage.cacheRead from pi's --mode json stream.
set -uo pipefail
out=evals/runs/skill-loading-2026-11-21/probe-install
mkdir -p "$out"
run() {
  local name="$1"; shift
  local start rc wall
  start=$(date +%s)
  pi -p --mode json --provider strata --model qwen3.8-flash-next-iq3_s --no-tools "$@" "$Q" \
    > "$out/$name.json" 2> "$out/$name.err"
  rc=$?; wall=$(( $(date +%s) - start ))
  tok=$(node -e '
    let t=0; const s=require("fs").readFileSync(process.argv[1],"utf8");
    for (const l of s.split("\n")) { try { const o=JSON.parse(l); if (o.usage) t=Math.max(t,(o.usage.input||0)+(o.usage.cacheRead||0)); } catch {} }
    console.log(t);' "$out/$name.json")
  printf '%s rc=%s wall=%ss prompt_tokens=%s\n' "$name" "$rc" "$wall" "$tok" >> "$out/arms.txt"
  grep -c '"type":"message_end"' "$out/$name.json" > /dev/null || echo "no message_end in $name"
}
Q='Reply with exactly: ok'
run A-floor --no-context-files --no-skills
run B-skills-on --no-context-files
run C-product-only --no-context-files --no-skills --skill skills/eyg-expressions
run D-three-known --no-context-files --no-skills --skill .agents/skills/eyg-run --skill .agents/skills/note-keeping --skill pi-simple-world-model/skills/project-world-model
Q='Answer with one line per skill: the name of every skill listed in your instructions inside the <available_skills> block. No prose, no markdown, one name per line, alphabetical.'
run E-names --no-context-files
node -e '
  const s=require("fs").readFileSync(process.argv[1],"utf8"); let last="";
  for (const l of s.split("\n")) { try { const o=JSON.parse(l); if (o.type==="message_end" && o.message && o.message.role==="assistant") { const c=o.message.content; last = Array.isArray(c)? c.filter(x=>x.type==="text").map(x=>x.text).join("") : String(c); } } catch {} }
  process.stdout.write(last+"\n");' "$out/E-names.json" > "$out/E-names.txt"
cat "$out/arms.txt"
