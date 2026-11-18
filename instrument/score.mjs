#!/usr/bin/env node
// instrument/score.mjs - turn a graded run dir into a per-case score table.
//
//   instrument/score.mjs <run-dir>            # writes <run-dir>/scorecard.txt and prints it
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
const out2 = [];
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
    && !(rule.forbid ?? []).some((f) => code.includes(f))
    && !(rule.forbid_re ?? []).some((re) => new RegExp(re).test(code));
  const markMiss = [...(rule.all ?? []), ...(rule.any ?? []).filter((mk) => !code.includes(mk))]
    .filter((mk) => !code.includes(mk));
  const markHit = (rule.any ?? []).filter((mk) => code.includes(mk));
  const forbidHit = [...(rule.forbid ?? []).filter((f) => code.includes(f)),
    ...(rule.forbid_re ?? []).filter((re) => new RegExp(re).test(code))];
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
