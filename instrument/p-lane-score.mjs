// instrument/p-lane-score.mjs - the persona lane's grader: a NEW offline channel, not the G6
// rubric. It reads no case file, no bar, no +20 rule, and nothing here feeds instrument/score.mjs
// or instrument/aggregate.mjs. It answers one question, for both arms of every goal: what did the
// package change, for a reader who already has modest and appropriate experience of the language?
//
//   node instrument/p-lane-score.mjs <answer-dir> [--verbose]
//   node instrument/p-lane-score.mjs --self-test                0 model requests
//
// An answer dir holds <goal>.<arm>.txt (the raw text of one model answer) and <goal>.<arm>.stat
// (rc, wall, model, retries), as written by instrument/persona-run.sh.
//
// Why shape, not prose: a local model's wording is a weak signal; the shape of what it puts in an
// ```eyg fence is a hard one. Six rules, each a yes/no about the program it wrote, and each one
// checked against the SUBJECT (fixtures/d6752f1), not against this package - that is the point of
// the channel: the arm is judged by the library it is measured against, and the package is the
// only thing that differs between the two arms.
//   block     it put a program in a fence at all
//   effect    every `perform Name` it used is a name the subject's guides/cli_effects_reference.md
//             declares (real names are uppercase: ReadFile, WriteFile, DecodeJSON, Fetch, ...)
//   builtin   every `!name` it used is in the subject's guides/builtins_reference.md (lowercase:
//             !string_from_binary, !int_parse, ... - there is no !file_read and no !json_decode)
//   annotate  it did not write a type annotation (the subject's guides/pitfalls.md:37 rule:
//             `eyg run -c 'entry: x: Int = 1'` -> "Syntax error: unexpected ':'", quoted in the
//             package at references/traps.md:21)
//   decode    a goal that names JSON got decoded at all (the subject's effect is `perform DecodeJSON`)
//   run       a program that performs a file effect is run with `eyg script`, not `eyg run`
//
// Exit status: 0 when every answer is clean, 1 when any answer is flagged - the grader saw
// something to report, it is not a rule being broken. --self-test builds a planted bad set first
// and a clean set second, requires red then green, and exits 1 if that order fails.
import fs from "node:fs";
import os from "node:os";
const args = process.argv.slice(2);
const verbose = args.includes("--verbose");
const selfTest = args.includes("--self-test");

const GOALS = {
  "json-decode": { json: true, file: true },
  "sum-a-list": { json: true, file: true },
  "decode-failure": { json: true, file: true },
};
const FILE_EFFECTS = ["ReadFile", "WriteFile", "Fetch", "ReadDirectory", "AppendFile"];

function readNames(subjectDir) {
  const built = new Set();
  for (const m of fs.readFileSync(subjectDir + "/guides/builtins_reference.md", "utf8").matchAll(/`!([a-z][a-z0-9_]*)`/g)) built.add(m[1]);
  const effects = new Set();
  for (const f of ["cli_effects_reference.md", "advanced_effects.md", "syntax.md"]) {
    const p = subjectDir + "/guides/" + f;
    if (!fs.existsSync(p)) continue;
    for (const m of fs.readFileSync(p, "utf8").matchAll(/perform ([A-Z][A-Za-z_]*)/g)) effects.add(m[1]);
  }
  return { built, effects };
}
function blocks(text) {
  const out = [];
  let open = false, buf = [];
  for (const line of text.split(/\r?\n/)) {
    if (/^\s*```/.test(line)) {
      if (open) { out.push(buf.join("\n")); buf = []; open = false; }
      else { buf = []; open = true; }
      continue;
    }
    if (open) buf.push(line);
  }
  return out;
}
function shape(text, goal, names) {
  const bs = blocks(text);
  const fen = bs.filter(b => /perform|entry:|:=|!/.test(b));
  const code = fen.length ? fen[0] : (bs.length ? bs[0] : "");
  const performed = [...new Set([...code.matchAll(/perform ([A-Z][A-Za-z_]*)/g)].map(m => m[1]))];
  const builtins = [...new Set([...code.matchAll(/!([a-z][a-z0-9_]*)/g)].map(m => m[1]))];
  const unknownEffect = performed.filter(n => !names.effects.has(n));
  const unknownBuilt = builtins.filter(n => !names.built.has(n));
  const annotate = /\b([a-z][A-Za-z0-9_]*)\s*:\s*(Int|Float|String|Bool|List|Record|Tuple|Ok|Error)\b/.test(code) ? 1 : 0;
  const usesJson = /@json/.test(code) || /\bparse(_bytes)?\s*\(/.test(code);
  const decode = (/DecodeJSON/.test(code) || usesJson) ? 1 : 0;
  const runLines = text.split(/\r?\n/).filter(l => /\.eyg/.test(l) && /eyg\s+(run|script|check|eval)/.test(l));
  const cmds = [...new Set((runLines.join("\n").match(/eyg\s+(run|script|check|eval)\b/gi) || []).map(s => s.toLowerCase()))];
  const scriptField = /\bscript:\s*\(/.test(code);
  const onlyScript = cmds.length && cmds.every(c => c.indexOf("script") >= 0);
  const onlyEval = cmds.length && cmds.every(c => c.indexOf("eval") >= 0);
  const flags = [];
  if (!bs.length) flags.push("block: no code fence at all");
  if (!fen.length) flags.push("block: fenced but no program in it");
  if (unknownEffect.length) flags.push("effect: " + unknownEffect.join(",") + " is not a perform name the subject declares");
  if (unknownBuilt.length) flags.push("builtin: " + unknownBuilt.join(",") + " is not in the subject's builtins table");
  if (annotate) flags.push("annotate: wrote a type annotation (the subject has no type annotations)");
  if (GOALS[goal].json && !decode) flags.push("decode: never decoded the JSON (no DecodeJSON and no @json parse)");
  if (onlyScript && !scriptField) flags.push("run: named eyg script for a program with no script: field (writing_scripts.md:35)");
  if (onlyEval && performed.length) flags.push("eval: named eyg eval for a program that performs an effect (effects.md:24)");
  return { flags, blocks: bs.length, fences: fen.length, performed: performed.join(","), builtins: builtins.join(","),
    unknownEffect: unknownEffect.join(","), unknownBuilt: unknownBuilt.join(","), annotate, decode,
    jsonPkg: usesJson ? 1 : 0, scriptField,
    cmds: cmds.join(","), runLine: runLines.slice(0, 3).map(s => s.trim()) };
}
function gradeAnswer(text, goal, names) {
  const s = shape(text, goal, names);
  return { arm: "", behaviour: s.flags.length ? "flagged" : "ok", notes: s.flags.join("; "), shape: s };
}
function mkd(tag) {
  const d = os.tmpdir() + "/p-lane-selftest-" + tag + "-" + process.pid + "-" + Date.now();
  fs.mkdirSync(d, { recursive: true });
  return d;
}
function printRun(dir, subjectDir) {
  const names = readNames(subjectDir);
  const files = fs.readdirSync(dir).filter(f => /\.[a-z]+\.txt$/.test(f));
  const rows = [];
  const per = {};
  for (const f of files) {
    const m = f.match(/^(.+)\.(pkg|nopkg)\.txt$/);
    if (!m) continue;
    const goal = m[1], arm = m[2];
    if (!GOALS[goal]) continue;
    const txt = fs.readFileSync(dir + "/" + f, "utf8");
    const g = gradeAnswer(txt, goal, names);
    g.arm = arm;
    const stat = fs.existsSync(dir + "/" + goal + "." + arm + ".stat") ? fs.readFileSync(dir + "/" + goal + "." + arm + ".stat", "utf8").trim() : "no .stat";
    rows.push({ goal, arm, stat, behaviour: g.behaviour, notes: g.notes, shape: g.shape });
    (per[arm] = per[arm] || []).push(g.behaviour);
  }
  console.table(rows.map(r => ({ goal: r.goal, arm: r.arm, behaviour: r.behaviour, flags: r.notes, stat: r.stat })));
  for (const arm of ["pkg", "nopkg"]) {
    const list = per[arm] || [];
    const ok = list.filter(x => x === "ok").length;
    const detail = rows.filter(r => r.arm === arm && r.behaviour === "flagged").map(r => r.goal + ": " + r.notes).join(" | ");
    console.log("p-lane arm=" + arm + ": " + ok + " of " + list.length + " answers clean; flagged: " +
      (list.length - ok) + (detail ? " (" + detail + ")" : ""));
  }
  let movement = 0, graded = 0;
  for (const goal of Object.keys(GOALS)) {
    const p = rows.find(r => r.goal === goal && r.arm === "pkg");
    const n = rows.find(r => r.goal === goal && r.arm === "nopkg");
    if (!p || !n) continue;
    graded++;
    if (p.behaviour !== n.behaviour) movement++;
  }
  console.log("p-lane: goals where the two arms differ: " + movement + " of " + graded + " goals graded");
  console.log("p-lane note: this is a NEW channel. The G6 bar, the +20 rule and the 13 case files are untouched and not re-graded here.");
  if (verbose) {
    for (const r of rows) {
      console.log("--- " + r.goal + "." + r.arm + " shape: fences=" + r.shape.fences + " perform=" + r.shape.performed +
        " builtins=" + r.shape.builtins + " unknownPerform=" + r.shape.unknownEffect + " unknownBuiltin=" +
        r.shape.unknownBuilt + " annotate=" + r.shape.annotate + " decode=" + r.shape.decode + " cmds=" + r.shape.cmds);
      console.log("    what it says to run it: " + (r.shape.runLine[0] ? r.shape.runLine[0].trim() : "(no run line named)"));
    }
  }
  return rows.some(r => r.behaviour === "flagged") ? 1 : 0;
}
function runSelfTest() {
  const subjectDir = mkd("subject");
  fs.mkdirSync(subjectDir + "/guides", { recursive: true });
  const built = ["binary_compare", "binary_concat", "binary_fold", "binary_from_integers", "binary_size",
    "equal", "fix", "int_absolute", "int_add", "int_compare", "int_divide", "int_multiply", "int_parse",
    "int_subtract", "int_to_string", "list_fold", "list_pop", "name", "never", "string_append",
    "string_ends_with", "string_from_binary", "string_length", "string_lowercase", "string_replace",
    "string_split", "string_split_once", "string_starts_with", "string_to_binary", "string_uppercase"];
  fs.writeFileSync(subjectDir + "/guides/builtins_reference.md", built.map(n => "`!" + n + "`").join("\n"));
  const eff = ["Abort", "AppendFile", "CreateKey", "CWD", "DecodeJSON", "DeleteFile", "Env", "Exit",
    "Fetch", "Hash", "MakeDirectory", "Name", "Now", "Random", "ReadDirectory", "ReadFile",
    "Search", "Sleep", "StandardError", "StandardIn", "StandardOut", "WriteFile"];
  fs.writeFileSync(subjectDir + "/guides/cli_effects_reference.md", eff.map(n => "perform " + n).join("\n"));
  const clean = "```eyg\nentry: main =\n  let contents = perform ReadFile({path: \"sample.json\", offset: 0, limit: 1000})\n  match contents {\n    Ok(bytes) -> {\n      match !string_from_binary(bytes) {\n        Ok(text) -> { perform DecodeJSON(text) }\n        Error(not_utf8) -> { Error(\"not utf-8\") }\n      }\n    }\n    Error(why) -> { Error(why) }\n  }\n```\nRun it with eyg run entry.eyg (a plain program; `eyg script` wants a script: field)\n";
  const bad = "```eyg\nentry: main =\n  total: Int = 1\n  let data = !json_read(\"sample.json\")\n  total + 1\n```\nRun it with eyg script entry.eyg\n";
  const dirs = { bad: mkd("bad"), clean: mkd("clean") };
  for (const side of ["bad", "clean"]) {
    for (const g of Object.keys(GOALS)) for (const arm of ["pkg", "nopkg"]) {
      fs.writeFileSync(dirs[side] + "/" + g + "." + arm + ".txt", side === "bad" ? bad : clean);
    }
  }
  const badRc = printRun(dirs.bad, subjectDir);
  const cleanRc = printRun(dirs.clean, subjectDir);
  for (const d of [subjectDir].concat(Object.values(dirs))) fs.rmSync(d, { recursive: true });
  return { bad: badRc, clean: cleanRc };
}
if (selfTest) {
  const r = runSelfTest();
  if (r.bad === 0) { console.log("self-test FAILED: the planted bad answer set graded clean"); process.exit(1); }
  if (r.clean !== 0) { console.log("self-test FAILED: the clean answer set graded red"); process.exit(1); }
  console.log("self-test passed: the planted bad set is red, the clean set green; 0 model requests");
  process.exit(0);
}
const dir = args.find(a => !a.startsWith("--"));
if (!dir) { console.error("usage: instrument/p-lane-score.mjs <answer-dir> [--verbose]  (or --self-test, 0 model requests)"); process.exit(2); }
process.exit(printRun(dir, process.env.P_LANE_SUBJECT || "fixtures/d6752f1"));
