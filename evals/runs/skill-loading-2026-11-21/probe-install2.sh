#!/usr/bin/env bash
# evals/runs/skill-loading-2026-11-21/probe-install2.sh - the install proof, tools ON.
# probe-install.sh (tools OFF) proved the negative first: with `--no-tools` the model reports
# "No <available_skills> block exists in my instructions" and the prompt tokens do not move
# (A-floor 2243 = B-skills-on 2243 = C-product-only 2243), so a tools-off arm cannot see the
# skills block at all and cannot be the install proof. This run keeps the default tools.
# Five arms against this host's LOCAL strata server (0 provider spend). cwd = this repo root.
set -uo pipefail
out=evals/runs/skill-loading-2026-11-21/probe-install2
mkdir -p "$out"
run() {
  local name="$1"; shift
  local start rc wall tok
  start=$(date +%s)
  pi -p --mode json --provider strata --model qwen3.8-flash-next-iq3_s "$@" "$Q" \
    > "$out/$name.json" 2> "$out/$name.err"
  rc=$?; wall=$(( $(date +%s) - start ))
  tok=$(node -e '
    let t=0; const s=require("fs").readFileSync(process.argv[1],"utf8");
    for (const l of s.split("\n")) { try { const o=JSON.parse(l); if (o.usage) t=Math.max(t,(o.usage.input||0)+(o.usage.cacheRead||0)); } catch {} }
    console.log(t);' "$out/$name.json")
  printf '%s rc=%s wall=%ss prompt_tokens=%s\n' "$name" "$rc" "$wall" "$tok" >> "$out/arms.txt"
  node -e '
    const s=require("fs").readFileSync(process.argv[1],"utf8"); let last="";
    for (const l of s.split("\n")) { try { const o=JSON.parse(l); if (o.type==="message_end" && o.message && o.message.role==="assistant") { const c=o.message.content; last = Array.isArray(c)? c.filter(x=>x.type==="text").map(x=>x.text).join("") : String(c); } } catch {} }
    process.stdout.write(last+"\n");' "$out/$name.json" > "$out/$name.txt"
}
Q='Reply with exactly: ok'
run A2-floor --no-context-files --no-skills
run B2-discovered --no-context-files
run C2-product --no-context-files --no-skills --skill skills/eyg-expressions
run D2-three --no-context-files --no-skills --skill .agents/skills/eyg-run --skill .agents/skills/note-keeping --skill pi-simple-world-model/skills/project-world-model
Q='List the skill names from your instructions. One name per line, nothing else.'
run E2-names --no-context-files
cat "$out/arms.txt"
