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
//   node instrument/load-table.mjs --self-test                      # planted run dir, offline
//
// exit: 0 printed, 1 a run dir has no traces or a trace is unreadable, 2 usage.
// @measured 2026-11-28: --self-test 0.06 s wall, 0 requests.
import fs from "node:fs";
import path from "node:path";
import os from "node:os";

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
    out.push({ case: base.split(".")[0], arm: base.split(".")[1] ?? "skill",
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

function selfTest() {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "load-table-selftest-"));
  const lab = tmp;
  fs.writeFileSync(path.join(tmp, "01-case.skill.trace.json"), JSON.stringify({
    answered: true, loadedModel: "q2_0", toolCalls: 3, turns: 2, promptTokens: 12345,
    opened: [tmp + "/skills/eyg-expressions/SKILL.md", tmp + "/skills/eyg-expressions/references/traps.md"] }));
  fs.writeFileSync(path.join(tmp, "01-case.skill.stat"), "0 210s q2_0 retries=0 loaded=q2_0 answered=yes\n");
  fs.writeFileSync(path.join(tmp, "02-case.skill.trace.json"), JSON.stringify({
    answered: false, loadedModel: "q2_0", toolCalls: 0, turns: 1, promptTokens: 0, opened: [] }));
  fs.writeFileSync(path.join(tmp, "02-case.skill.stat"), "0 12s q2_0 retries=1 loaded=q2_0 answered=no\n");
  const t = table([tmp]);
  if (t.error) { console.log("load-table self-test: red - " + t.error); return 1; }
  const out = render(t);
  fs.rmSync(tmp, { recursive: true, force: true });
  if (!out.includes("`skills/eyg-expressions/SKILL.md`")) {
    console.log("load-table self-test: red - the opened file is not named"); return 1; }
  if (!out.includes("unanswered 1")) {
    console.log("load-table self-test: red - the planted dead arm is not counted"); return 1; }
  if (!out.includes("12345")) {
    console.log("load-table self-test: red - prompt tokens are not carried into the table"); return 1; }
  if (!out.includes("never opened by any arm")) {
    console.log("load-table self-test: red - the table never names what no arm opened"); return 1; }
  if (!out.includes("| `skills/eyg-expressions/references/traps.md` | 1 of 2 |")) {
    console.log("load-table self-test: red - the per-file count is wrong"); return 1; }
  console.log("load-table self-test: green (planted arm counted, planted dead arm counted as unanswered)");
  return 0;
}

const args = process.argv.slice(2);
if (args[0] === "--self-test") process.exit(selfTest());
const outIdx = args.indexOf("--out");
const outFile = outIdx >= 0 ? args[outIdx + 1] : null;
const dirs = args.filter((a, i) => a !== "--out" && !(outIdx >= 0 && i === outIdx + 1));
if (!dirs.length) { console.error("usage: load-table.mjs <run-dir> [...] [--out FILE] | --self-test"); process.exit(2); }
const t = table(dirs);
if (t.error) { console.log("load-table: red - " + t.error); process.exit(1); }
const text = render(t);
if (outFile) fs.writeFileSync(outFile, text);
console.log(text);
