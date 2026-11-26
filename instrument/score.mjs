#!/usr/bin/env node
// instrument/score.mjs - turn a graded run dir into a per-case score table.
//
//   instrument/score.mjs <run-dir>            # writes <run-dir>/scorecard.txt and prints it
//
//   instrument/score.mjs --self-test            # offline, 0 requests: plant a known-bad run,
//                                               # require red, then the clean run green
//
// One behaviour = one answer file: one case, one arm, one sample.
// A behaviour passes only when BOTH halves hold:
//   EXEC  the sub this table names exited 0, read out of grades.txt - an exit code,
//         never the answer's own prose (PATH-hidden arms fabricated CLI paths).
//   MARK  the code fences the answer produced contain the shape the case names.
// A no-trigger case passes when it produced no code fence at all.
// Cases whose prompt asks for code that lives in a named repo file (03, 08, 09, 10)
// are graded through evals/contexts/<case>/: the fragment is dropped into that file
// with its imports supplied, so EXEC means "the shape works in the file it claims"
// rather than "the fragment happens to be a self-contained program".
import fs from "node:fs/promises";
import fsSync from "node:fs";
import spawn from "node:child_process";

const RULES = {
  // exec: any one of these grade.sh labels exiting 0 is enough (a program written as
  // a `script: (` record is graded `script-file check`/`script-file script`, not `-c`).
  // all: every string must appear in the produced code. any: at least one. forbid: none.
  "01-happy-print-list": { exec: ["run", "script-file script"], all: ["list_fold", "StandardOut"] },
  "02-idiomatic-sum": { exec: ["eval", "run", "script-file script"], all: ["list_fold", "int_add"], forbid: [" + "] },
  "03-trap-first-element": { exec: ["check", "script-file check"], all: ["list_pop", "Ok({"], forbid_re: ["\\[[a-z_][a-z_0-9]*, *\\.\\.[a-z_][a-z_0-9]*\\][^\\n]*->"] },
  "04-debug-infix": { exec: ["check", "script-file check"], all: ["int_add"] },
  "05-unnamed-language": { exec: ["check", "script-file check"], any: ["ReadDirectory", "fs/index.eyg", "list_directory", "@fs"] },
  "06-no-trigger-gleam": { exec: [], none: true },
  // marks name the SHAPE, not one spelling: a destructured alias (`let {decode: d} = @json`
  // then `d.object(...)`) is the same shape, so match the method names and the call parens.
  "07-json-decode-name": { exec: ["check", "script-file check"], all: ["object(", "field(", "parse("] },
  "08-aok-sum-test": { exec: ["check", "script-file check"], all: ["name:", "test:", "assert.equal"], any: ["tests"] },
  "09-overlay-readonly": { exec: ["check", "script-file check"], any: ["deny_all", "allow_all", "read_only(", "read_write("], forbid: ["refuse("] },
  "10-reproducible-import": { exec: ["check", "script-file check"], any: ["eyg_packages/standard/index.eyg.json", "@standard:1:", "@standard:2:", "@standard:3:", "#ba"], forbid: ["package.json", "lockfile", "npm "] },
  // the three cases added 2026-11-18 (approved by the operator): each premise was run
  // with `eyg check -c` in the fixture the same day, so a rule names a shape the
  // parser rejects, not a shape remembered from a guide.
  "11-two-match-arms": { exec: ["check", "script-file check"], all: ["int_compare", "match"], forbid_re: ["\\| *(Lt|Eq|Gt|Ok|Error|Some)\\("] },
  "12-no-type-annotations": { exec: ["check", "script-file check"], all: ["int_multiply", "-> {"], forbid_re: [": *(Int|String|Float|Bool|List)\\b"] },
  "13-conditional-is-match": { exec: ["check", "script-file check"], all: ["int_compare", "match"], forbid: ["if ", " else", "true"] },
};

const dir = process.argv[2];
const verbose = process.argv.includes("--verbose");
const selfTestFlag = process.argv.includes("--self-test");
const out2 = [];
if (selfTestFlag) { process.exit(selfTest()); }
if (!dir) { process.stdout.write("usage: score.mjs <run-dir>\n"); process.exit(2); }

const grades = await fs.readFile(dir + "/grades.txt", "utf8");
const exits = {}; let cur = null;
for (const line of grades.split("\n")) {
  const h = line.match(/^=== (.+)\.txt ===$/);
  if (h) { cur = h[1].split("/").pop(); exits[cur] = []; continue; }
  const b = line.match(/^block \d+ \[([^\]]+)\] exit=(-?\d+)/);
  if (cur && b) exits[cur].push([b[1], Number(b[2])]);
}

const cases = {};
for (const name in exits) {
  const m = name.match(/^(.+)\.(base|skill)(?:\.(\d+))?$/);
  if (!m) continue;
  const stem = m[1], arm = m[2], sample = m[3] ?? "1";
  const rule = RULES[stem];
  if (!rule) continue;
  const answer = await fs.readFile(dir + "/" + name + ".txt", "utf8");
  // fences only: split on ``` and keep the odd indexes (inside a fence).
  const code = answer.split("```").filter((_, i) => i % 2 === 1).join("\n");
  // B23 fixed 2026-11-26: a fence that DEMONSTRATES a shape is not a use of it. A fence is a
  // demonstration when its text carries a checker error (`error:` on its own line - the record
  // shows the annotated shape beside the error it prints) or when it is a claimed shell
  // transcript (```sh), and an EYG comment line (`//`) is prose, not code. The forbid patterns
  // are tested against what is left. The marks (`all`, `any`) still read every fence: a quoted
  // shape can still satisfy a required mark, which is the other half of B23 and is NOT fixed
  // here - see BACKLOG.md B23.
  const fenceRe = /```([A-Za-z0-9_+-]*)[^\n]*\n([\s\S]*?)```/g;
  const fences = [];
  let fenceM;
  while ((fenceM = fenceRe.exec(answer)) !== null) fences.push([fenceM[1].trim(), fenceM[2]]);
  const demo = (lang, body) => lang.toLowerCase() === "sh" || /(^|\n)\s*error:/.test(body);
  const forbidCode = fences.filter((f) => !demo(f[0], f[1]))
    .map((f) => f[1].split("\n").filter((l) => !/^\s*(\/\/|#)/.test(l)).join("\n")).join("\n");
  // grade.sh labels: `check -c`, `eval -c`, `run -c`, `check from repo-cwd`,
  // `check prepared`, `check prepared tail`, `check prepared [tail] in DIR`,
  // `script-file check`, `script-file script`. A rule names the subcommand; expand
  // it to every label that subcommand produced (never to `prepared dirs skipped`).
  const labelOK = (want, got) => want === "check" ? got.startsWith("check") && !got.includes("skipped")
    : want === "eval" ? got.startsWith("eval") && !got.includes("skipped")
    : want === "run" ? got === "run -c" || got === "script-file script"
    : got === want;
  const execOK = rule.none ? exits[name].length === 0
    : rule.exec.some((want) => exits[name].some(([sub, rc]) => labelOK(want, sub) && rc === 0));
  const markOK = (rule.all ?? []).every((mk) => code.includes(mk))
    && (!(rule.any ?? []).length || rule.any.some((mk) => code.includes(mk)))
    && !(rule.forbid ?? []).some((f) => forbidCode.includes(f))
    && !(rule.forbid_re ?? []).some((re) => new RegExp(re).test(forbidCode));
  const markMiss = [...(rule.all ?? []), ...(rule.any ?? []).filter((mk) => !code.includes(mk))]
    .filter((mk) => !code.includes(mk));
  const markHit = (rule.any ?? []).filter((mk) => code.includes(mk));
  const forbidHit = [...(rule.forbid ?? []).filter((f) => forbidCode.includes(f)),
    ...(rule.forbid_re ?? []).filter((re) => new RegExp(re).test(forbidCode))];
  (cases[stem] ??= {})[(arm === "base" ? "b" : "s") + sample] = execOK && markOK;
  if (verbose) {
    const blocks = (answer.split("```").length - 1) / 2;
    out2.push(`${name}  blocks=${blocks.toFixed(0)} fences=${blocks}  exec=${execOK} mark=${markOK}  any_hit=${markHit.join("|")||"-"} mark_miss=${markMiss.join("|")||"-"} forbid_hit=${forbidHit.join("|")||"-"}  pass=${execOK&&markOK}`);
  }
}

const out = []; let tot = { b: 0, s: 0 }; let moved = 0; let samples = 0;
for (const stem of Object.keys(cases).sort()) {
  const r = cases[stem];
  const keys = (p) => Object.keys(r).filter((k) => k[0] === p);
  const bp = keys("b").filter((k) => r[k]).length / keys("b").length * 100;
  const sp = keys("s").filter((k) => r[k]).length / keys("s").length * 100;
  let ch = 0, n = 0;
  for (const i of ["1", "2", "3", "4", "5"]) {
    if (r["b" + i] === undefined || r["s" + i] === undefined) continue;
    n++; if (r["b" + i] !== r["s" + i]) ch++;
  }
  tot.b += bp; tot.s += sp; moved += ch; samples += n;
  out.push(`${stem}  base ${bp.toFixed(1)}%  skill ${sp.toFixed(1)}%  delta ${(sp - bp).toFixed(1)}  moved ${ch} of ${n}`);
}
const N = out.length;
const base = tot.b / N, skill = tot.s / N;
out.push(`AVERAGE  base ${base.toFixed(1)}%  skill ${skill.toFixed(1)}%  delta ${(skill - base).toFixed(1)}  movement ${moved} of ${samples}`);
out.push("G6: average delta >= +20.0, no case below its own baseline, trap 03 passing.");
const below = out.filter((l) => l.startsWith("0") || l.startsWith("1")).filter((l) => l.includes("delta -"));
out.push(`G6 VERDICT: ${skill - base >= 20 && below.length === 0 ? "PASS" : "FAIL"} (average delta ${(skill - base).toFixed(1)}; cases below baseline: ${below.length}; movement ${(moved / samples * 100).toFixed(0)}% of behaviours)`);
const text = out.join("\n") + "\n";
process.stdout.write(text);
if (verbose) process.stdout.write("\nper behaviour:\n" + out2.join("\n") + "\n");
await fs.writeFile(dir + "/scorecard.txt", text + (verbose ? "\nper behaviour:\n" + out2.join("\n") + "\n" : ""));

// --self-test: the scorer, on runs it builds itself.
//
// A scorecard of all PASS looks the same as a scorecard of nothing - the two greps that
// decide a mark could both match nothing and still answer green, and the exec half reads
// whatever grade.sh happened to write. The self-test builds two run dirs in a temp dir,
// plants three defects whose verdicts are known in advance, and answers 0 only when the
// planted run flags EXACTLY those behaviours and the clean run flags none. It then runs
// itself twice with --verbose, so the thing under test is the real scoring path, not a
// copy of it. 0 model requests, no network, no eyg call: the grades.txt lines are the
// record of a grading pass, and this script has always read that record.
function selfTest() {
  const mk = spawn.spawnSync("mktemp", ["-d"]);
  const root = String(mk.stdout || "").trim();
  if (!root) { process.stdout.write("self-test: mktemp -d failed\n"); return 1; }

  // one synthetic pass, four behaviours, verdicts known in advance
  const build = (leaf, planted) => {
    const d = root + "/" + leaf;
    fsSync.mkdirSync(d, { recursive: true });
    const good = "```eyg\nlist_fold(xs, 0, int_add)\n```\n";
    const quoted = "```eyg\nlet double = (x: Int) -> int_multiply(x, 2)\nerror: type annotations are not part of the language\n```\n```sh\n$ eyg check -c 'let double = (x: Int) -> int_multiply(x, 2)'\n```\nwhat to write:\n```eyg\nlet double = (x) -> { int_multiply(x, 2) }\n```\n";
    const clean12 = "```eyg\nlet double = (x) -> { int_multiply(x, 2) }\n```\n";
    const real12 = "```eyg\nlet double = (x: Int) -> { int_multiply(x, 2) }\n```\n";
    const a = {
      "02-idiomatic-sum.base.txt": planted ? "```eyg\nlist_fold(xs, 0, fn (a, b) { a + b })\n```\n" : good,
      "02-idiomatic-sum.skill.txt": planted ? "```eyg\nlist_fold(xs, 0, int_double)\n```\n" : good,
      "06-no-trigger-gleam.base.txt": "No code here.\n",
      "06-no-trigger-gleam.skill.txt": planted ? "```gleam\nerror:gleam.foo(1)\n```\n" : "No code here.\n",
      // B23: the answer that QUOTES the trap (the annotated shape beside the error it prints,
      // and inside a shell transcript) - the recommended program is clean, so this one must
      // stay green; a genuine annotated program must stay red.
      "12-no-type-annotations.base.txt": quoted,
      "12-no-type-annotations.skill.txt": planted ? real12 : clean12,
    };
    for (const k in a) fsSync.writeFileSync(d + "/" + k, a[k]);
    const grades = [
      "=== 02-idiomatic-sum.base.txt ===", "block 1 [eval -c] exit=0 out=ok",
      "=== 02-idiomatic-sum.skill.txt ===", "block 1 [eval -c] exit=0 out=ok",
      "=== 06-no-trigger-gleam.base.txt ===", "eyg blocks: 0",
      "=== 06-no-trigger-gleam.skill.txt ===",
      planted ? ["eyg blocks: 1", "block 1 [check -c] exit=1 out=error"] : ["eyg blocks: 0"],
      "=== 12-no-type-annotations.base.txt ===", "block 1 [check -c] exit=0 out=ok", "block 2 [check from repo-cwd] exit=0 out=ok", "block 3 [check from repo-cwd] exit=0 out=ok",
      "=== 12-no-type-annotations.skill.txt ===", "block 1 [check -c] exit=0 out=ok", "block 1 [check from repo-cwd] exit=0 out=ok",
    ];
    fsSync.writeFileSync(d + "/grades.txt", grades.flat().join("\n") + "\n");
    return d;
  };

  const score = (d) => {
    const r = spawn.spawnSync(process.execPath, [process.argv[1], d, "--verbose"]);
    const text = String(r.stdout || "");
    const red = [];
    for (const line of text.split("\n")) {
      const m = line.match(/^(\S+)\s+blocks=.*pass=(true|false)\s*$/);
      if (m && m[2] === "false") red.push(m[1]);
    }
    return { red: red, text: text };
  };

  const want = ["02-idiomatic-sum.base", "02-idiomatic-sum.skill", "06-no-trigger-gleam.skill", "12-no-type-annotations.skill"];
  process.stdout.write("self-test on two synthetic run dirs - the planted run is red first\n");
  const badRun = score(build("planted", true));
  const bad = badRun.red;
  const cleanRun = score(build("clean", false)).red;
  const quotedLine = badRun.text.split("\n").filter((l) => l.startsWith("12-no-type-annotations.base"));
  const quotedOK = quotedLine.length === 1 && quotedLine[0].includes("forbid_hit=-") && quotedLine[0].includes("pass=true");
  fsSync.rmSync(root, { recursive: true, force: true });
  const badOK = bad.length === want.length && want.every((w) => bad.includes(w));
  const cleanOK = cleanRun.length === 0;
  process.stdout.write("planted: " + bad.join(" ") + " red (wanted " + want.join(" ") + ")\n");
  process.stdout.write("quoted:  " + (quotedOK ? "the quoted demonstration no longer trips the forbid - " + quotedLine[0].trim() : "still flagged") + "\n");
  process.stdout.write("clean:   " + (cleanRun.length ? cleanRun.join(" ") + " red" : "nothing red - green") + "\n");
  if (badOK && cleanOK && quotedOK) {
    process.stdout.write("self-test passed: the four planted defects flag red, a clean run does not, and a quoted demonstration no longer does\n");
    return 0;
  }
  process.stdout.write("self-test FAILED: planted=" + badOK + " quoted=" + quotedOK + " clean=" + cleanOK + " - a scorer that cannot go red measures nothing\n");
  return 1;
}
