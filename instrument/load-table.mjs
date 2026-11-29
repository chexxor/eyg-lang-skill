#!/usr/bin/env node
// instrument/load-table.mjs - fold a traced run dir into the table the catalog needs:
// per case, which package files a session opened, and what it cost in prompt tokens.
//
// Why it exists: every claim in this repository about progressive disclosure is a claim about
// what an agent opens. A .txt answer says what was written; the .trace.json beside it says what
// was read. This script reads the records; it never runs an arm and never asks a model anything.
//
//   node instrument/load-table.mjs <run-dir> [<run-dir> ...]        # print the table
//   node instrument/load-table.mjs <run-dir> --out <file>           # write it
//   node instrument/load-table.mjs <run-dir> --tokens               # where an arm's prompt tokens came from
//   node instrument/load-table.mjs --self-test                      # planted run dir, offline
//
// --tokens answers the question the byte tables cannot: a package byte is not an arm token. The
// .json stream beside each .trace.json holds the system prompt the harness assembled and every
// tool result the model saw, so the size of the fixed context and the size of what the package
// actually put into it are counted from records that already exist - no arm is run, no request made.
//
// exit: 0 printed, 1 a run dir has no traces or a trace is unreadable, 2 usage.
// @measured 2026-11-28: --self-test 0.06 s wall, 0 requests; --tokens over the 13-arm trace pass
// 0.06 s wall, 0 requests (the records were written by sweep.sh --trace on 2026-11-28).
import fs from "node:fs";
import path from "node:path";
import os from "node:os";

const LAB = path.dirname(path.dirname(new URL(import.meta.url).pathname)); // the repository root

function arms(dir) {
  const out = [];
  for (const f of fs.readdirSync(dir)) {
    if (!f.endsWith(".trace.json")) continue;
    const base = f.slice(0, -".trace.json".length);
    const stat = path.join(dir, base + ".stat");
    let wall = "", retries = "", answered = "", loaded = "";
    if (fs.existsSync(stat)) {
      const s = fs.readFileSync(stat, "utf8").trim().split(/\s+/);
      wall = s[1] ?? "";
      retries = s[3] ?? "";
      answered = s[4] ?? "";
      loaded = s[2] ?? "";
    }
    let t;
    try { t = JSON.parse(fs.readFileSync(path.join(dir, f), "utf8")); }
    catch { return null; }
    out.push({ base, case: base.split(".")[0], arm: base.split(".")[1] ?? "skill",
               opened: t.opened ?? [], toolCalls: t.toolCalls ?? 0,
               promptTokens: t.promptTokens ?? 0, turns: t.turns ?? 0,
               answered: t.answered, model: t.loadedModel ?? loaded,
               wall, retries, answeredField: answered });
  }
  return out.sort((a, b) => a.case.localeCompare(b.case));
}

function short(p) {
  // Arms speak in absolute paths; the record should read in package-relative ones.
  for (const root of ["skills/eyg-expressions", ".agents/skills"]) {
    const i = p.indexOf(root);
    if (i >= 0) return p.slice(i).replace(/\/+$/, "");
  }
  return p.replace(/\/+$/, "");
}

function isFile(p) { return /[.][A-Za-z0-9]+$/.test(p); }

// Count from the raw json stream: the system prompt the harness assembled, and the characters each
// tool result returned. A read of a package file is matched to its call by toolCallId.
const LOADED = ["skills/eyg-expressions/SKILL.md", "skills/eyg-expressions/references/syntax.md",
                "skills/eyg-expressions/references/builtins.md", "skills/eyg-expressions/references/effects.md",
                "skills/eyg-expressions/references/traps.md"];

function context(dir, base) {
  const f = path.join(dir, base + ".json");
  if (!fs.existsSync(f)) return null;
  let system = 0, projectContext = 0, agentsBlocks = 0, toolOut = 0, pkg = 0, pkgLoaded = 0;
  const agentsPaths = [];
  const reads = new Map();
  const starts = new Map();
  for (const line of fs.readFileSync(f, "utf8").split("\n")) {
    let o; try { o = JSON.parse(line); } catch { continue; }
    if (o.type === "message_start" && o.message?.role === "system") {
      const s = o.message.sections;
      if (s) {
        for (const [k, v] of Object.entries(s)) {
          const len = String(v ?? "").length;
          system += len;
          if (k === "project_context") {
            projectContext += len;
            for (const m of String(v ?? "").matchAll(/<project_instructions path="([^"]+)"/g)) {
              agentsBlocks += 1;
              agentsPaths.push(m[1]);
            }
          }
        }
      } else system += String(o.message.content ?? "").length;
    }
    if (o.type === "tool_execution_start") starts.set(o.toolCallId, { path: o.args?.path ?? "", cmd: o.args?.command ?? "" });
    if (o.type === "tool_execution_end") {
      const chars = Array.isArray(o.result?.content)
        ? o.result.content.reduce((a, c) => a + String(c?.text ?? "").length, 0)
        : String(o.result ?? "").length;
      toolOut += chars;
      const st = starts.get(o.toolCallId) ?? { path: "", cmd: "" };
      let p = short(st.path);
      if (!p.startsWith("skills/eyg-expressions/")) {            // a cat or grep of a page is still a read
        const m = st.cmd.match(/skills\/eyg-expressions\/[^\s'"|)>]+/);
        if (m) p = m[0];
      }
      if (p.startsWith("skills/eyg-expressions/") && isFile(p)) {
        pkg += chars;
        if (LOADED.includes(p)) pkgLoaded += chars;
        reads.set(p, (reads.get(p) ?? 0) + chars);
      }
    }
  }
  return { system, projectContext, agentsBlocks, agentsPaths, toolOut, pkg, pkgLoaded, reads };
}

// Catalog pages are package-relative ("SKILL.md", "references/builtins.md"); the token table
// speaks in full repo-relative paths. A base is tried before the repo so a self-test can plant its
// own page instead of measuring the real one.
function resolve(rel, base) {
  for (const b of base ? [base, path.join(LAB, "skills/eyg-expressions"), LAB]
                      : [path.join(LAB, "skills/eyg-expressions"), LAB]) {
    const p = path.join(b, rel);
    if (fs.existsSync(p)) return p;
  }
  return null;
}

function fileBytes(rel, base) {
  const p = resolve(rel, base);
  return p ? fs.readFileSync(p, "utf8").length : null;
}

// A page is a file, or a directory of files. The catalog's own unit bytes overlap (a page can carry
// both a whole-file unit and its section units), so the denominator comes from the filesystem.
function pageSize(rel, base) {
  const p = resolve(rel, base);
  if (!p) return 0;
  if (fs.statSync(p).isDirectory())
    return fs.readdirSync(p).reduce((a, f) => a + (fileBytes(rel + "/" + f, base) ?? 0), 0);
  return fs.readFileSync(p, "utf8").length;
}

export function table(dirs) {
  const rows = [];
  for (const d of dirs) {
    const a = arms(d);
    if (!a) return { error: "unreadable trace in " + d };
    if (!a.length) return { error: "no .trace.json in " + d };
    rows.push({ dir: d, arms: a });
  }
  return { rows };
}

function render(t) {
  const lines = [];
  for (const r of t.rows) {
    lines.push("# " + r.dir);
    lines.push("");
    lines.push("| case | files opened | directories listed | tool calls | prompt tokens | turns | wall | retries | answered | loaded model |");
    lines.push("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |");
    let filesTotal = 0, tokenTotal = 0, unanswered = 0;
    for (const a of r.arms) {
      const files = a.opened.map(short).filter(isFile);
      const dirsSeen = [...new Set(a.opened.map(short).filter(p => !isFile(p)))];
      lines.push(`| ${a.case} | ${files.length ? files.map(f => "`" + f + "`").join(", ") : "none"} | ${dirsSeen.length ? dirsSeen.map(d => "`" + d + "`").join(", ") : "-"} | ${a.toolCalls} | ${a.promptTokens} | ${a.turns} | ${a.wall} | ${a.retries} | ${a.answered ? "yes" : "NO"} | ${a.model} |`);
      filesTotal += files.length;
      tokenTotal += a.promptTokens;
      if (!a.answered) unanswered += 1;
    }
    const perFile = {};
    for (const a of r.arms) for (const p of a.opened.map(short).filter(isFile))
      perFile[p] = (perFile[p] ?? 0) + 1;
    lines.push("");
    lines.push("Arms: " + r.arms.length + ", answered " + (r.arms.length - unanswered) +
               ", unanswered " + unanswered + ", mean prompt tokens " +
               Math.round(tokenTotal / r.arms.length) + ", " + filesTotal + " file opens across them.");
    lines.push("");
    lines.push("| package file | arms that opened it |");
    lines.push("| --- | --- |");
    for (const [p, n] of Object.entries(perFile).sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0])))
      lines.push(`| \`${p}\` | ${n} of ${r.arms.length} |`);
    const never = ["skills/eyg-expressions/SKILL.md", "skills/eyg-expressions/references/syntax.md",
                   "skills/eyg-expressions/references/builtins.md",
                   "skills/eyg-expressions/references/effects.md",
                   "skills/eyg-expressions/references/traps.md", "skills/eyg-expressions/examples/minimal.eyg",
                   "skills/eyg-expressions/examples/typical.eyg", "skills/eyg-expressions/examples/tricky.eyg",
                   "skills/eyg-expressions/traps/not-a-script.eyg",
                   "skills/eyg-expressions/traps/bad-exit-code.eyg"].filter(p => !perFile[p]);
    if (never.length) lines.push("");
    for (const p of never) lines.push(`never opened by any arm: \`${p}\``);
  }
  return lines.join("\n") + "\n";
}

function renderTokens(t) {
  const lines = [];
  for (const r of t.rows) {
    const counted = r.arms.filter(a => a.context);
    lines.push("# " + r.dir + " - the context an arm actually carried (read from the records, 0 requests)");
    lines.push("");
    lines.push("| case | system chars | project_context chars | AGENTS.md blocks | tool output chars | package chars read | prompt tokens | package tokens | share |");
    lines.push("| --- | --- | --- | --- | --- | --- | --- | --- | --- |");
    for (const a of r.arms) {
      const c = a.context;
      if (!c) { lines.push(`| ${a.case} | no .json stream beside the trace - not counted | - | - | - | - | ${a.promptTokens} | - | - |`); continue; }
      const pkgTokens = c.pkg / 3.26;
      lines.push(`| ${a.case} | ${c.system} | ${c.projectContext} | ${c.agentsBlocks} | ${c.toolOut} | ${c.pkg} | ${a.promptTokens} | ${Math.round(pkgTokens)} | ${a.promptTokens ? (pkgTokens / a.promptTokens * 100).toFixed(1) + "%" : "-"} |`);
    }
    if (!counted.length) { lines.push(""); lines.push("No arm in this run dir has a .json stream, so nothing can be counted."); return lines.join("\n") + "\n"; }
    const n = counted.length;
    const sum = (f) => counted.reduce((a, x) => a + f(x.context), 0);
    const meanSystem = Math.round(sum(c => c.system) / n);
    const meanPkg = Math.round(sum(c => c.pkg) / n);
    const meanTokens = Math.round(counted.reduce((a, x) => a + x.promptTokens, 0) / n);
    const perFile = {};
    for (const a of counted) for (const [f, c] of a.context.reads) perFile[f] = (perFile[f] ?? 0) + c;
    lines.push("");
    const agentsSet = [];
    for (const a of counted) for (const p of a.context.agentsPaths) {
      const rel = p.replace(LAB + "/", "");
      if (!agentsSet.includes(rel)) agentsSet.push(rel);
    }
    lines.push(`Mean per arm over ${counted.length} arms: ${meanSystem} system chars = ` +
               `${Math.round(meanSystem / 3.26)} tokens, ` +
               `${(meanSystem / 3.26 / meanTokens * 100).toFixed(1)}% of the mean ${meanTokens} prompt tokens; ` +
               `${Math.round(sum(c => c.projectContext) / n)} of those chars are project instructions read from ` +
               `${Math.round(sum(c => c.agentsBlocks) / n)} AGENTS.md file(s) per arm (${agentsSet.join(", ")}). ` +
               `${meanPkg} chars of the package reached the model (${Math.round(sum(c => c.pkgLoaded) / n)} of them ` +
               `from the five loaded-path pages) = ${Math.round(meanPkg / 3.26)} tokens, ` +
               `${(meanPkg / 3.26 / meanTokens * 100).toFixed(1)}% of the prompt. ` +
               `A byte cut from the loaded path only saves an arm something if the arm opens that page.`);
    const ctxValues = [...new Set(counted.map(a => a.context.projectContext))];
    if (ctxValues.length > 1) {
      lines.push(`WARNING: the project instructions were not the same for every arm of this pass - ` +
                 ctxValues.map(v => `${v} chars in ${counted.filter(a => a.context.projectContext === v).length} arm(s)`).join(", ") +
                 `. AGENTS.md is read from the working tree when the arm starts, so a pass that straddles a commit measures more than one context.`);
    }
    lines.push("");
    lines.push("| package file | arms that read it | chars returned, total across the arms | size of the file |");
    lines.push("| --- | --- | --- | --- |");
    for (const [f, c] of Object.entries(perFile).sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0])))
      lines.push(`| \`${f}\` | ${counted.filter(a => a.context.reads.has(f)).length} of ${n} | ${c} | ${fileBytes(f) ?? "-"} |`);
    const never = ["skills/eyg-expressions/SKILL.md", "skills/eyg-expressions/references/syntax.md",
                   "skills/eyg-expressions/references/builtins.md",
                   "skills/eyg-expressions/references/effects.md",
                   "skills/eyg-expressions/references/traps.md"].filter(p => !perFile[p]);
    if (never.length) { lines.push(""); for (const p of never) lines.push(`read by no arm: \`${p}\``); }
  }
  return lines.join("\n") + "\n";
}

function priceTable(t, catPath, pageBase) {
  if (!fs.existsSync(catPath)) return { text: "price: red - no catalog at " + catPath, ok: false };
  let cat;
  try { cat = JSON.parse(fs.readFileSync(catPath, "utf8")); } catch { return { text: "price: red - the catalog does not parse", ok: false }; }
  const arms = t.rows.flatMap(r => r.arms).filter(a => a.context);
  const n = arms.length;
  if (!n) return { text: "price: red - no arm has a .json stream, so nothing is measured", ok: false };
  const pageRead = {}, pageBytes = {};
  for (const a of arms)
    for (const [f, c] of a.context.reads) {
      const page = f.replace("skills/eyg-expressions/", "");
      pageRead[page] = (pageRead[page] ?? 0) + c;
    }
  for (const u of cat.units) pageBytes[u.page] = pageBytes[u.page] ?? pageSize(u.page, pageBase);
  const frac = (page) => Math.min(1, pageBytes[page] ? (pageRead[page] ?? 0) / (n * pageBytes[page]) : 0);
  const rows = cat.units.map(u => {
    const f = frac(u.page);
    const chars = Math.round(u.bytes * f);
    return { id: u.id, page: u.page, selector: u.selector || u.kind, bytes: u.bytes, fences: u.fences,
             gate: (u.gate || []).filter(g => g !== "none"), evidence: u.evidence, hypothesis: u.hypothesis,
             frac: f, chars, tokens: chars / 3.26, forbidden: u.fences > 0 };
  });
  rows.sort((a, b) => (b.chars - a.chars) || a.id.localeCompare(b.id));
  const lines = [];
  lines.push("# What cutting each catalog unit would cost an arm - estimated from " + n + " recorded arms, 0 requests");
  lines.push("");
  lines.push("Expected chars per arm = unit bytes x the fraction of its page the arms read. ADR-007 forbids cutting a unit");
  lines.push("that carries a fence; a unit with a gate may only be cut if that gate still passes after the cut. The fraction");
  lines.push("is measured on the pages as they are now, so it drifts as pages shrink.");
  lines.push("");
  lines.push("| unit | page | selector | bytes | fences | gate | arms that opened the page | page read fraction | expected chars per arm | expected tokens per arm | can a cut be proven offline? | evidence |");
  lines.push("| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |");
  for (const u of rows) {
    const opened = arms.filter(a => a.context.reads.has("skills/eyg-expressions/" + u.page)).length;
    const verdict = u.forbidden ? "no - carries a fence (ADR-007)"
                : u.gate.length ? "maybe - " + u.gate.join(", ") + " must still pass after the cut"
                : "yes - no fence, nothing depends on it";
    lines.push(`| ${u.id} | ${u.page} | ${u.selector} | ${u.bytes} | ${u.fences} | ` +
               `${u.gate.length ? u.gate.join(",") : "none"} | ` +
               `${opened} of ${n} | ${(u.frac * 100).toFixed(1)}% | ${u.chars} | ${u.tokens.toFixed(1)} | ${verdict} | ${u.evidence} |`);
  }
  const safe = rows.filter(r => !r.forbidden && !r.gate.length);
  const safeBytes = safe.reduce((a, r) => a + r.bytes, 0);
  const safeChars = safe.reduce((a, r) => a + r.chars, 0);
  lines.push("");
  lines.push(`Offline-safe (no fence, no gate): ${safe.length} of ${rows.length} units, ${safeBytes} bytes, worth ` +
             `${safeChars} chars per arm on these ${n} arms = ${Math.round(safeChars / 3.26)} tokens.`);
  lines.push("Read the two columns separately: the BYTES column is what the loaded path loses, the TOKENS column is what an " +
             "arm actually pays. A paired ablation can only measure the second.");
  return { text: lines.join("\n") + "\n", ok: true };
}

function selfTest() {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "load-table-selftest-"));
  fs.writeFileSync(path.join(tmp, "01-case.skill.trace.json"), JSON.stringify({
    answered: true, loadedModel: "q2_0", toolCalls: 3, turns: 2, promptTokens: 12345,
    opened: [tmp + "/skills/eyg-expressions/SKILL.md", tmp + "/skills/eyg-expressions/references/traps.md"] }));
  fs.writeFileSync(path.join(tmp, "01-case.skill.stat"), "0 210s q2_0 retries=0 loaded=q2_0 answered=yes\n");
  fs.writeFileSync(path.join(tmp, "02-case.skill.trace.json"), JSON.stringify({
    answered: false, loadedModel: "q2_0", toolCalls: 0, turns: 1, promptTokens: 0, opened: [] }));
  fs.writeFileSync(path.join(tmp, "02-case.skill.stat"), "0 12s q2_0 retries=1 loaded=q2_0 answered=no\n");
  fs.writeFileSync(path.join(tmp, "03-case.skill.trace.json"), JSON.stringify({
    answered: true, loadedModel: "q2_0", toolCalls: 1, turns: 1, promptTokens: 9000, opened: [] }));
  fs.writeFileSync(path.join(tmp, "03-case.skill.stat"), "0 90s q2_0 retries=0 loaded=q2_0 answered=yes\n");
  fs.writeFileSync(path.join(tmp, "02-case.skill.json"), JSON.stringify({
    type: "message_start", message: { role: "system", sections: {
      project_context: '<project_instructions path="/lab/AGENTS.md">' + "a".repeat(400) + "</project_instructions>" } } }) + "\n");
  fs.writeFileSync(path.join(tmp, "01-case.skill.json"), [
    JSON.stringify({ type: "message_start", message: { role: "system", sections: {
      preamble: "p".repeat(126),
      project_context: '<project_instructions path="/lab/AGENTS.md">' + "a".repeat(200) +
                       '</project_instructions><project_instructions path="/lab/fixtures/x/AGENTS.md">' +
                       "b".repeat(300) + "</project_instructions>" } } }),
    JSON.stringify({ type: "tool_execution_start", toolCallId: "c1", toolName: "read",
                     args: { path: "/lab/skills/eyg-expressions/SKILL.md" } }),
    JSON.stringify({ type: "tool_execution_end", toolCallId: "c1",
                     result: { content: [{ type: "text", text: "c".repeat(4784) }] } }),
    JSON.stringify({ type: "tool_execution_start", toolCallId: "c2", toolName: "bash", args: {} }),
    JSON.stringify({ type: "tool_execution_end", toolCallId: "c2",
                     result: { content: [{ type: "text", text: "d".repeat(500) }] } }),
  ].join("\n") + "\n");
  // The read the self-test plants is 4,784 chars of SKILL.md; the planted page is 4,784 bytes, so
  // over two arms the measured fraction of the page is exactly 50.0% and the safe unit is priced at
  // 2,000 chars. The numbers here are derived from files this test writes, never from the real page.
  fs.writeFileSync(path.join(tmp, "SKILL.md"), "x".repeat(4784));
  fs.writeFileSync(path.join(tmp, "catalog.json"), JSON.stringify({ units: [
    { id: "skill-safe-unit", page: "SKILL.md", kind: "h2", selector: "Safe unit", bytes: 4000, lines: 6,
      fences: 0, fence_bytes: 0, table_bytes: 0, prose_bytes: 3999, class: "prose", gate: ["none"],
      evidence: "unmeasured", arms_needed: 13, hypothesis: "planted: a cuttable unit" },
    { id: "skill-fenced-unit", page: "SKILL.md", kind: "h2", selector: "Fenced unit", bytes: 784, lines: 5,
      fences: 1, fence_bytes: 684, table_bytes: 0, prose_bytes: 100, class: "fence", gate: ["verify-snippets.sh"],
      evidence: "gate-derived", arms_needed: 0, hypothesis: "planted: a unit ADR-007 protects" }
  ] }));
  const t = table([tmp]);
  if (t.error) { console.log("load-table self-test: red - " + t.error); return 1; }
  for (const r of t.rows) for (const a of r.arms) a.context = context(r.dir, a.base);
  const out = render(t);
  const tk = renderTokens(t);
  if (!out.includes("`skills/eyg-expressions/SKILL.md`")) {
    console.log("load-table self-test: red - the opened file is not named"); return 1; }
  if (!out.includes("unanswered 1")) {
    console.log("load-table self-test: red - the planted dead arm is not counted"); return 1; }
  if (!out.includes("12345")) {
    console.log("load-table self-test: red - prompt tokens are not carried into the table"); return 1; }
  if (!out.includes("never opened by any arm")) {
    console.log("load-table self-test: red - the table never names what no arm opened"); return 1; }
  if (!out.includes("| `skills/eyg-expressions/references/traps.md` | 1 of 3 |")) {
    console.log("load-table self-test: red - the per-file count is wrong"); return 1; }
  if (!tk.includes("4784")) {
    console.log("load-table self-test: red - the read of SKILL.md is not counted in chars"); return 1; }
  if (!tk.includes("645")) {
    console.log("load-table self-test: red - the planted project_context is not measured"); return 1; }
  if (!tk.includes("no .json stream beside the trace")) {
    console.log("load-table self-test: red - an arm with no record is not marked uncounted"); return 1; }
  if (!tk.includes("AGENTS.md file(s)")) {
    console.log("load-table self-test: red - the AGENTS.md blocks are not counted"); return 1; }
  if (!tk.includes("WARNING: the project instructions were not the same for every arm")) {
    console.log("load-table self-test: red - two planted contexts are not reported as a warning"); return 1; }
  if (!tk.includes("1 of 2")) {
    console.log("load-table self-test: red - the per-file read count is wrong"); return 1; }
  const pr = priceTable(t, path.join(tmp, "catalog.json"), tmp);
  if (!pr.ok) { console.log("load-table self-test: red - the price table refused to build"); return 1; }
  if (!pr.text.includes("skill-safe-unit") || !pr.text.includes("no - carries a fence")) {
    console.log("load-table self-test: red - the price table does not name the safe unit or protect the fence"); return 1; }
  if (!pr.text.includes("yes - no fence, nothing depends on it")) {
    console.log("load-table self-test: red - the price table never says which unit is safe to cut"); return 1; }
  if (!pr.text.includes("| 2000 |") || !pr.text.includes("50.0%")) {
    console.log("load-table self-test: red - the price table never uses the measured read of SKILL.md (expected 2000 chars at 50.0%)"); return 1; }
  const missing = priceTable(t, path.join(tmp, "no-such-catalog.json"));
  if (missing.ok) { console.log("load-table self-test: red - a missing catalog read as green"); return 1; }
  fs.rmSync(tmp, { recursive: true, force: true });
  console.log("load-table self-test: green (planted read counted, planted project_context counted, planted dead arm counted as unanswered, planted fence protected in the price table)");
  return 0;
}

const args = process.argv.slice(2);
if (args[0] === "--self-test") process.exit(selfTest());
const outIdx = args.indexOf("--out");
const outFile = outIdx >= 0 ? args[outIdx + 1] : null;
const wantTokens = args.includes("--tokens");
const wantPrice = args.includes("--price");
const catIdx = args.indexOf("--catalog");
const catPath = catIdx >= 0 ? args[catIdx + 1] : path.join(LAB, "evals/hotpath.json");
const dirs = args.filter((a, i) => a !== "--out" && a !== "--tokens" && a !== "--price" && a !== "--catalog" &&
                             !(outIdx >= 0 && i === outIdx + 1) && !(catIdx >= 0 && i === catIdx + 1));
if (!dirs.length) { console.error("usage: load-table.mjs <run-dir> [...] [--out FILE] [--tokens] [--price] [--catalog FILE] | --self-test"); process.exit(2); }
const t = table(dirs);
if (t.error) { console.log("load-table: red - " + t.error); process.exit(1); }
for (const r of t.rows) for (const a of r.arms) a.context = context(r.dir, a.base);
if (wantPrice) {
  const pr = priceTable(t, catPath);
  if (outFile) fs.writeFileSync(outFile, pr.text);
  console.log(pr.text);
  process.exit(pr.ok ? 0 : 1);
}
const text = wantTokens ? renderTokens(t) : render(t);
if (outFile) fs.writeFileSync(outFile, text);
console.log(text);
