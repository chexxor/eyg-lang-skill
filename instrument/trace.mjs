#!/usr/bin/env node
// instrument/trace.mjs - read one arm's pi JSON stream and print what it actually loaded.
//
// Why it exists: the package's whole design is progressive disclosure, and every claim about
// it ("the references are one hop away, so an agent opens them") was assumed, not observed.
// A .txt answer says what the model wrote; it does not say which file the model opened to
// write it. This reads the stream an arm produced and prints the tool calls in order, every
// path under skills/eyg-expressions that the arm opened, the prompt tokens the arm cost, and
// the model that ANSWERED - which is not necessarily the model the arm asked for.
//
//   node instrument/trace.mjs <arm.json>            # print the trace
//   node instrument/trace.mjs <arm.json> --json     # machine-readable
//   node instrument/trace.mjs --self-test           # a planted stream: dead arm and a loaded
//                                                   # skill path, offline, 0 model requests
//
// exit: 0 answered, 1 the arm did not answer (stopReason error or an empty stream), 2 usage.
// @measured 2026-11-28: --self-test 0.19 s wall, 0 requests.
import fs from "node:fs";

const SKILL = "skills/eyg-expressions";

function parse(text) {
  const events = [];
  for (const line of text.split("\n")) {
    if (!line.trim()) continue;
    try { events.push(JSON.parse(line)); } catch { /* a torn line is not an event */ }
  }
  return events;
}

function callsFrom(content) {
  if (!Array.isArray(content)) return [];
  return content.filter(c => c && c.type === "toolCall");
}

function pathsIn(arg) {
  // A path is whatever the arm typed: a read/edit path, a grep path, or a command mentioning
  // the package. Quote characters and escapes are stripped so a JSON-in-shell call still shows.
  const s = typeof arg === "string" ? arg : JSON.stringify(arg ?? "");
  const hits = s.match(/[A-Za-z0-9_./-]*(?:skills\/eyg-expressions|\.agents\/skills)[A-Za-z0-9_./-]*/g) || [];
  return hits.map(h => h.replace(/^["']+/, "").replace(/["']+$/, "").replace(/\\/g, ""))
             .filter(h => h && !h.endsWith("SKILL.md/"));
}

export function trace(text) {
  const events = parse(text);
  const calls = [];
  let model = null, asked = null, stop = null, error = null;
  let promptTokens = 0, outputTokens = 0, turns = 0;
  for (const e of events) {
    if (e.type === "session") asked = e.model ?? asked;
    if (e.type === "message_start" && e.message?.role === "user") {
      // pi records the model on the assistant message; the session line has the requested one.
    }
    if (e.type === "message_end") {
      const m = e.message;
      if (m?.role === "assistant") {
        model = m.model ?? model;
        stop = m.stopReason ?? stop;
        error = m.errorMessage ?? error;
        turns += 1;
        const u = m.usage || {};
        promptTokens = Math.max(promptTokens, (u.input ?? 0) + (u.cacheRead ?? 0) + (u.cacheWrite ?? 0));
        outputTokens += (u.output ?? 0) + (u.reasoning ?? 0);
      }
      for (const c of callsFrom(m?.content)) calls.push({ tool: c.name, args: c.arguments });
    }
    if (e.type === "tool_start" && e.name) calls.push({ tool: e.name, args: e.arguments });
  }
  const opened = [];
  for (const c of calls) {
    for (const p of pathsIn(c.args ?? c.arguments)) if (!opened.includes(p)) opened.push(p);
  }
  const answered = events.length > 0 && stop !== "error" && (outputTokens > 0 || calls.length > 0);
  return { answered, asked, model, loadedModel: model, stopReason: stop, error,
           turns, toolCalls: calls.length, opened, promptTokens, outputTokens,
           calls: calls.map(c => ({ tool: c.tool, path: pathsIn(c.args)[0] ?? null })) };
}

function selfTest() {
  const planted = [
    JSON.stringify({ type: "session", model: "qwen3.8-flash-next-iq3_s" }),
    JSON.stringify({ type: "message_end", message: { role: "assistant", model: "qwen3.8-flash-next-q2_0",
      content: [{ type: "toolCall", name: "read", arguments: { path: "/x/skills/eyg-expressions/SKILL.md" } }],
      usage: { input: 300, cacheRead: 12000, output: 500 }, stopReason: "error",
      errorMessage: "404: model not loaded" }}),
  ].join("\n");
  const t = trace(planted);
  if (t.answered) {
    console.log("trace self-test: red - a stream with stopReason error counted as an answer");
    return 1;
  }
  if (t.loadedModel !== "qwen3.8-flash-next-q2_0" || t.asked === t.loadedModel) {
    console.log("trace self-test: red - the loaded model is not reported separately from the asked one");
    return 1;
  }
  if (t.opened.length !== 1) {
    console.log("trace self-test: red - the planted skill path was not recorded as opened");
    return 1;
  }
  if (t.promptTokens !== 12300) {
    console.log("trace self-test: red - prompt tokens are not summed from input+cacheRead");
    return 1;
  }
  console.log("trace self-test: planted dead arm caught (stopReason error, asked iq3_s, served q2_0)");
  console.log("trace self-test: green (an unanswered arm is unanswered, the loaded model is named, the opened path is listed)");
  return 0;
}

if (process.argv[2] === "--self-test") process.exit(selfTest());
const file = process.argv[2];
if (!file) { console.error("usage: trace.mjs <arm.json> [--json] | --self-test"); process.exit(2); }
const t = trace(fs.readFileSync(file, "utf8"));
if (process.argv[3] === "--json") { console.log(JSON.stringify(t, null, 2)); process.exit(t.answered ? 0 : 1); }
console.log("model asked: %s   model that answered: %s   stopReason: %s%s",
            t.asked ?? "unknown", t.loadedModel ?? "unknown", t.stopReason ?? "none",
            t.error ? " - " + String(t.error).slice(0, 90) : "");
console.log("answered: %s   turns %d   tool calls %d   prompt tokens %d   output tokens %d",
            t.answered ? "yes" : "NO", t.turns, t.toolCalls, t.promptTokens, t.outputTokens);
console.log("package files the arm opened (%d):", t.opened.length);
for (const p of t.opened) console.log("  %s", p);
if (!t.opened.length) console.log("  none - the arm answered without opening the skill");
process.exit(t.answered ? 0 : 1);
