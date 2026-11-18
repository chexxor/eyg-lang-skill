#!/usr/bin/env node
// instrument/aggregate.mjs - one verdict over SEVERAL recorded passes.
//
//   node instrument/aggregate.mjs <run-dir> [<run-dir> ...]
//
// A pass at N=5 resolves a case to 20.0 points and the model moves a case by that much
// between identical passes (07 measured +40.0 in one pass and -40.0 in the next, @measured
// 2026-11-18), so a single pass cannot answer "does this rule change anything". This script
// re-reads the per-behaviour lines of each pass's scorecard.txt (already computed by score.mjs,
// so no answer is re-graded and no request is re-sent) and reports, per case, the number of
// passing behaviours out of the total samples for each arm.
//
// Cost: reading files, ~0.05 s wall. Exit 0 always unless a scorecard is missing (1), which
// is how a claimed pass that was never graded shows up.
//
// usage: node instrument/aggregate.mjs evals/runs/<a> evals/runs/<b>
// exit:  0 aggregated, 1 a named run dir has no scorecard.txt

import fs from "node:fs";
const dirs = process.argv.slice(2);
if (!dirs.length) { process.stdout.write("usage: aggregate.mjs <run-dir> ...\n"); process.exit(2); }

const tally = {};
for (const dir of dirs) {
  const card = dir + "/scorecard.txt";
  if (!fs.existsSync(card)) { process.stdout.write("missing " + card + " - that pass was never scored\n"); process.exit(1); }
  const text = fs.readFileSync(card, "utf8");
  const lines = text.split("\n").filter((l) => /^(\S+)\s+blocks=.*pass=(true|false)/.test(l));
  for (const line of lines) {
    const m = line.match(/^([A-Za-z0-9._-]+?)\.(base|skill)(?:\.(\d+))?\s+.*pass=(true|false)/);
    if (!m) continue;
    const stem = m[1], arm = m[2], pass = m[4] === "true";
    const t = tally[stem] ??= { base: [0, 0], skill: [0, 0], samples: {} };
    t[arm][1] += 1;
    if (pass) t[arm][0] += 1;
    // one sample = (case, repeat number, pass index): both arms see the same sample id, so
    // a pair of N=5 passes gives 10 paired samples per case and movement counts the pairs
    // whose verdicts differ between the arms.
    const seq = (m[3] ?? "1") + "@" + (dirs.indexOf(dir) + 1);
    (t.samples[seq] ??= {})[arm] = pass;
  }
  process.stdout.write("read " + lines.length + " behaviours from " + card + "\n");
}

const stems = Object.keys(tally).sort();
const out = [];
let baseSum = 0, skillSum = 0, n = 0, movementSum = 0;
for (const stem of stems) {
  const t = tally[stem];
  const b = (t.base[0] / t.base[1]) * 100, s = (t.skill[0] / t.skill[1]) * 100;
  baseSum += b; skillSum += s; n += 1;
  let moved = 0, paired = 0;
  for (const seq of Object.keys(t.samples)) {
    const both = t.samples[seq];
    if (both.base === undefined || both.skill === undefined) continue;
    paired += 1;
    if (both.base !== both.skill) moved += 1;
  }
  movementSum += moved;
  out.push(stem + "  base " + b.toFixed(1) + "% (" + t.base.join("/") + ")  skill " + s.toFixed(1) + "% (" + t.skill.join("/") + ")  delta " + (s - b >= 0 ? "+" : "") + (s - b).toFixed(1) + "  moved " + moved + " of " + paired);
}
out.forEach((l) => process.stdout.write(l + "\n"));
process.stdout.write("AGGREGATE (" + stems.length + " cases) base " + (baseSum / n).toFixed(1) + "% skill " + (skillSum / n).toFixed(1) + "% delta " + ((skillSum - baseSum) / n).toFixed(1) + " movement " + movementSum + "\n");
