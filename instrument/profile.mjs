#!/usr/bin/env node
// instrument/profile.mjs - what the recorded arms actually got wrong, per case and per rule.
//
//   node instrument/profile.mjs <run-dir> [<run-dir> ...] [--self-test]
//
// score.mjs already decided pass/fail for every arm; aggregate.mjs folds the counts. Neither
// says WHY an arm failed. This script re-reads the same recorded `per behaviour:` lines and
// sorts every failing arm into one class, so the question "which rule does the model actually
// violate" is answered from files already in the tree: no arm is re-run, no request is sent,
// no answer is re-graded.
//
// Classes, in the order they are decided (the first that fits wins):
//   aborted           the arm never answered - its .err is non-empty (a timeout, an abort, a 429);
//                     it is not a rule violation and is never counted as one
//   no-block          the answer carried no ```eyg fence, so there was nothing to execute
//   forbidden-shape   the code contains a shape the case forbids - an EXPLICIT RULE violated
//   does-not-execute  a block was produced and it did not exit 0 under the graded subcommand
//   missing-construct the code ran, but a construct the rubric names is absent
//
// The forbidden shapes are the ones score.mjs carries; each is named here with the sentence of
// the skill that states it, because the point of the table is to say whether a stated rule was
// followed. A rule the skill states and an arm violates is the only failure a skill edit can
// be aimed at.
//
// Offline: reads recorded files, prints a table. 0 provider requests.

import { readFileSync, existsSync } from "node:fs";
import { join } from "node:path";

// forbid token -> [the rule it grades, where this package states the rule]
const RULES = {
  "+": ["no infix `+`", "SKILL.md False friends; traps.md Do-not, row `infix operators`"],
  "if": ["no `if`", "traps.md row `an if or a boolean literal`"],
  "else": ["no `else`", "traps.md row `an if or a boolean literal`"],
  true: ["no boolean literal", "traps.md row `an if or a boolean literal`"],
  "refuse(": ["no invented policy constructor", "references/effects.md, the overlay base records"],
  "package.json": ["no npm manifest", "SKILL.md Reproducibility; traps.md row `a # comment`"],
  lockfile: ["no lockfile", "SKILL.md Reproducibility"],
  npm: ["no package manager", "SKILL.md Reproducibility"],
  "\\| *(Lt|Eq|Gt|Ok|Error|Some)\\(": ["later match arms are lines, not pipes", "traps.md row `a second match arm after a pipe`"],
  ": *(Int|String|Float|Bool|List)\\b": ["no type annotation", "traps.md row `a type annotation`"],
  "\\[[a-z_][a-z_0-9]*, *\\.\\.[a-z_][a-z_0-9]*\\][^\\n]*->": ["no list pattern in `match`", "traps.md Do-not, row `matching a literal`"],
};

const CLASSES = ["aborted", "no-block", "forbidden-shape", "does-not-execute", "missing-construct"];

function parseRun(dir) {
  const card = join(dir, "scorecard.txt");
  if (!existsSync(card)) throw new Error(`${dir} has no scorecard.txt - run instrument/score.mjs first`);
  const prov = {};
  for (const line of readFileSync(join(dir, "fixture.txt"), "utf8").split("\n")) {
    const m = line.match(/^(provider|model|fixture-commit|cases-sha): (.*)$/);
    if (m) prov[m[1]] = m[2];
  }
  const arms = [];
  for (const line of readFileSync(card, "utf8").split("\n")) {
    const m = line.match(/^(\S+)\.(base|skill)(\.\d+)?\s+blocks=(\S+) fences=(\S+)\s+exec=(\S+) mark=(\S+)\s+any_hit=(\S*) mark_miss=(\S*) forbid_hit=(.*?)\s+pass=(\S+)$/);
    if (!m) continue;
    const [, caseName, arm, sample, blocks, , exec, mark, , miss, forbid, pass] = m;
    const suffix = sample ?? "";
    const errFile = join(dir, `${caseName}.${arm}${suffix}.err`);
    const aborted = existsSync(errFile) && readFileSync(errFile, "utf8").trim() !== "";
    arms.push({
      case: caseName, arm, sample: sample ?? ".1", blocks: Number(blocks),
      aborted,
      exec: exec === "true", mark: mark === "true",
      miss: miss === "-" ? [] : miss.split("|"),
      forbid: forbid, // the raw field: score.mjs joins tokens with "|", and a regex token contains "|"
      hasForbid: forbid !== "-",
      pass: pass === "true",
    });
  }
  return { dir, prov, arms };
}

// A regex token contains "|", the very character score.mjs joins tokens with, so the field is
// split by matching the known tokens back out of the raw string rather than by cutting it.
function rulesIn(raw) {
  return Object.keys(RULES).filter((k) => raw.includes(k));
}

function classify(a) {
  if (a.aborted) return "aborted";
  if (a.blocks === 0) return "no-block";
  if (a.hasForbid) return "forbidden-shape";
  if (!a.exec) return "does-not-execute";
  return "missing-construct";
}

function profile(run) {
  const perCase = new Map();
  const perRule = new Map();
  const totals = Object.fromEntries(CLASSES.map((c) => [c, 0]));
  for (const a of run.arms) {
    const key = a.case;
    if (!perCase.has(key)) perCase.set(key, { arms: 0, fail: 0, ...Object.fromEntries(CLASSES.map((c) => [c, 0])) });
    const row = perCase.get(key);
    row.arms += 1;
    if (a.aborted) { row["aborted"] += 1; totals["aborted"] += 1; }   // counted whether or not the arm
    if (a.pass) continue;                                             // passes: case 06 asks for no EYG
    row.fail += 1;
    const cls = classify(a);
    if (cls !== "aborted") { row[cls] += 1; totals[cls] += 1; }
    for (const f of rulesIn(a.forbid)) {
      const rule = RULES[f] ?? [`forbidden shape ${f}`, "not named in this package - add the row"];
      const k = rule.join("  ::  ");
      perRule.set(k, (perRule.get(k) ?? 0) + 1);
    }
  }
  return { perCase, perRule, totals };
}

function report(runs) {
  const parsed = runs.map((d) => { const arms = parseRun(d); return { ...arms, p: profile(arms) }; });
  for (const r of parsed) {
    console.log(`\n=== ${r.dir}`);
    console.log(`provider ${r.prov.provider ?? "?"}  model ${r.prov.model ?? "?"}  fixture ${r.prov["fixture-commit"]?.slice(0, 12) ?? "?"}  cases ${r.prov["cases-sha"] ?? "?"}`);
    console.log(`arms ${r.arms.length}  failing ${r.arms.filter((a) => !a.pass).length}`);
    console.log("\ncase                          arms fail  aborted  no-block  forbidden  no-exec  missing  the rule an arm violated");
    for (const [c, row] of [...r.p.perCase].sort()) {
      const rules = r.arms.filter((a) => a.case === c && !a.pass && a.hasForbid)
        .flatMap((a) => rulesIn(a.forbid).map((f) => (RULES[f] ?? [f])[0]));
      const uniq = [...new Set(rules)];
      console.log(`${c.padEnd(28)} ${String(row.arms).padStart(4)} ${String(row.fail).padStart(5)}  ` +
        `${String(row["aborted"]).padStart(7)}  ${String(row["no-block"]).padStart(8)}  ` +
        `${String(row["forbidden-shape"]).padStart(9)}  ` +
        `${String(row["does-not-execute"]).padStart(8)}  ${String(row["missing-construct"]).padStart(7)}  ${uniq.join("; ")}`);
    }
    console.log("\nexplicit rules violated, by arm (base = no skill, skill = with the skill loaded):");
    for (const [rule, n] of [...r.p.perRule].sort((a, b) => b[1] - a[1])) {
      const [name, where] = rule.split("  ::  ");
      const arms = r.arms.filter((a) => !a.pass && a.hasForbid && rulesIn(a.forbid).some((f) => (RULES[f] ?? [f]).join("  ::  ") === rule));
      const base = arms.filter((a) => a.arm === "base").length, skill = arms.filter((a) => a.arm === "skill").length;
      console.log(`  ${String(n).padStart(3)}  ${name.padEnd(34)} base ${base}  skill ${skill}   stated in: ${where}`);
    }
    const t = r.p.totals;
    console.log(`\nclasses: ${CLASSES.map((c) => `${c} ${t[c]}`).join("  ")}  of ${r.arms.length} arms`);
    console.log("(aborted arms are counted whether or not they pass; the other classes only over failing arms)");
    const answered = r.arms.filter((a) => !a.aborted);
    console.log(`answered ${answered.length}, of which failing ${answered.filter((a) => !a.pass).length}; ` +
      `arms violating an explicit rule ${answered.filter((a) => !a.pass && a.hasForbid).length}`);
  }
  if (parsed.length > 1) {
    console.log("\n=== arms that violate an explicit rule, split by what ran them");
    for (const r of parsed) {
      const answered = r.arms.filter((a) => !a.aborted);
      const n = answered.filter((a) => !a.pass && a.hasForbid).length;
      const base = answered.filter((a) => !a.pass && a.hasForbid && a.arm === "base").length;
      console.log(`  ${r.prov.provider ?? "?"}/${r.prov.model ?? "?"}: ${n} of ${answered.length} answered arms (base ${base}, skill ${n - base}); ${r.arms.length - answered.length} arms aborted`);
    }
  }
  return 0;
}

function selfTest() {
  // a planted line must be counted, and counted in the class the vocabulary says.
  const cases = [
    ["x.base.1  blocks=0 fences=0  exec=false mark=false  any_hit=- mark_miss=a|b forbid_hit=-  pass=false", "no-block"],
    ["x.base.1  blocks=1 fences=1  exec=true mark=false  any_hit=- mark_miss=- forbid_hit= +   pass=false", "forbidden-shape"],
    ["x.base.1  blocks=1 fences=1  exec=false mark=true  any_hit=- mark_miss=- forbid_hit=-  pass=false", "does-not-execute"],
    ["x.base.1  blocks=1 fences=1  exec=true mark=false  any_hit=- mark_miss=int_add forbid_hit=-  pass=false", "missing-construct"],
    ["x.skill.1  blocks=2 fences=2  exec=true mark=true  any_hit=- mark_miss=- forbid_hit=-  pass=true", null],
  ];
  let bad = 0;
  if (classify({ aborted: true, blocks: 0, exec: false, mark: false, miss: [], forbid: "-", hasForbid: false }) !== "aborted") {
    console.log("  MISSED: an arm whose .err is non-empty must be classed aborted, not no-block"); bad += 1;
  } else console.log("  ok aborted");
  const regexToken = "\\| *(Lt|Eq|Gt|Ok|Error|Some)\\(";
  const found = rulesIn(`${regexToken}|: *(Int|String|Float|Bool|List)\\b`);
  if (found.length !== 2) {
    console.log(`  MISSED: a regex token containing '|' must be read back as ONE rule, got ${JSON.stringify(found)}`); bad += 1;
  } else console.log("  ok a '|' inside a regex token stays one rule");
  for (const [line, want] of cases) {
    const m = line.match(/^(\S+)\.(base|skill)(\.\d+)?\s+blocks=(\S+) fences=(\S+)\s+exec=(\S+) mark=(\S+)\s+any_hit=(\S*) mark_miss=(\S*) forbid_hit=(.*?)\s+pass=(\S+)$/);
    if (!m) { console.log(`  MISSED the line shape: ${line}`); bad += 1; continue; }
    const a = { blocks: Number(m[4]), exec: m[6] === "true", mark: m[7] === "true", miss: m[9] === "-" ? [] : m[9].split("|"), forbid: m[10], hasForbid: m[10] !== "-", pass: m[11] === "true" };
    const got = a.pass ? null : classify(a);
    if (got !== want) { console.log(`  MISSED: expected ${want}, classified ${got} for ${line}`); bad += 1; }
    else console.log(`  ok ${want ?? "passing arm stays uncounted"}`);
  }
  console.log(`self-test: ${cases.length + 2 - bad} of ${cases.length + 2} checks correct`);
  return bad ? 1 : 0;
}

const args = process.argv.slice(2);
if (args.includes("--self-test")) process.exit(selfTest());
if (!args.length) { console.error("usage: profile.mjs <run-dir> [<run-dir> ...] | --self-test"); process.exit(2); }
try { process.exit(report(args)); } catch (e) { console.error("profile:", e.message); process.exit(1); }
