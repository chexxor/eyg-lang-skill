---
name: skill-compression-research
description: The operator-supplied research on compressing agent skill files and prompt context, logged with sources and evidence class so the ADR that acts on it can cite rows rather than a paragraph.
date: 2026-11-20
---

# The research, as supplied, with its sources

The operator supplied this research on 2026-11-20 and asked for it logged, analysed, then applied in
that order. **No number in this page was measured in this workspace.** Every figure is a source's own
measurement, reported by the operator's research pass on 2026-11-20 and not re-run here. The decision
that acts on it is `docs/world/decisions/ADR-004-skill-content-budget.md`.

## Evidence classes used below

- `EXTERNAL`: somebody else's measurement. Not reproducible on this host, so it is never a world claim.
- `LOCAL-TESTABLE`: this workspace can measure the same shape of thing, offline or through `instrument/`.

## Findings, one row per claim, each carrying its source

| id | what the source reports | class | what it would change here |
| --- | --- | --- | --- |
| F1 | On an unseen language, Sonnet 4.5 scored 16.5% on the full interpreter spec, 40.3% with code snippets added, 58.0% with snippets plus one syntax rule (S1) | EXTERNAL | Snippets are the highest-value tokens the package owns; prose grammar tours are the lowest |
| F2 | Rules without examples can hurt: on Sonnet 4, "rules only, no snippets" scored 8.2% against 12.5% for the spec alone, with more syntax errors (S1) | EXTERNAL | A do-not list may not be compressed into prohibitions; each needs a positive form next to it |
| F3 | Failures are implementational, not algorithmic: models pick their pretraining-language algorithm most of the time, and about 75% of failures are right algorithm, buggy implementation (S1) | EXTERNAL | The skill's job is fidelity: canonical idioms, boilerplate, indexing and scoping quirks. Algorithm advice is worthless |
| F4 | Per-constraint decay is gradual, but satisfying all k constraints falls off a cliff; a model near 41% per constraint at k=8 satisfies all eight in 5.7% of runs. Structural constraints degrade about twice as fast as lexical ones (S2) | EXTERNAL | Cap hard rules in `SKILL.md` at roughly 5 to 7; convert the rest to examples or enforce them in a script |
| F5 | Instruction load degrades generally: best frontier models reach about 68% on 500 keyword constraints; GPT-3.5 satisfies about 3 in a row (S3, S4) | EXTERNAL | A comprehensive rule section is a liar's token budget |
| F6 | More input hurts even with the task fixed; competing content costs far more than neutral filler, and mid-context material is used worst (S5, S6, S7) | EXTERNAL | Splitting files is a quality decision, not only a token one: a rule read beside two irrelevant files is diluted |
| F7 | A compact EBNF grammar plus identifier vocabulary in the prompt raises syntactic validity sharply, 80.5% to 99.4% in one DSL study; grammar prompting beat standard prompting and derivation-tree prompting (S8, S9) | EXTERNAL | One dense grammar block is worth pages of syntax tour prose |
| F8 | Lexical prompt compressors reach high ratios with little loss on prose (S10 up to 20x, S11 2-5x task-agnostic) by deleting tokens | EXTERNAL | Unsafe on EYG: a half snippet teaches a false idiom, so compressors may touch prose and never a fence |
| F9 | Skill guidance: treat the window as shared, add only what the model does not already know, keep `SKILL.md` near 5k tokens or under 500 lines, references one level deep, a contents list in long reference files, scripts executed rather than read (S12, S13) | LOCAL-TESTABLE | This is the progressive-disclosure shape the package already claims; each part is checkable offline |
| F10 | A suggested budget: `SKILL.md` 1.5-2.5k tokens; grammar 300-800; builtins table 500-1.5k; error file 500-1k; 3-6 graded example files; scripts at 0 context cost (S12) | LOCAL-TESTABLE | A budget gate can hold each file to its row, in bytes as a proxy until tokens are measured |
| F11 | Split by task rather than only by topic when the reading paths are mutually exclusive: write a file, modify a file, debug an error (S12) | LOCAL-TESTABLE | The package's `references/syntax.md` is by task today; the error path lives in `references/traps.md` |
| F12 | Cut in this order: what the model already knows; prohibitions with no replacement; redundant examples; prose operator and reserved-word lists; exhaustive option menus; anything rarely used (S12) | LOCAL-TESTABLE | Deletions must name which class they belong to, and the class decides whether a measurement is owed |
| F13 | Add while shrinking: false-friend notes for the places the language looks familiar and is not; boilerplate blocks verbatim; one front-loaded complete program (S1, S12) | LOCAL-TESTABLE | The package has no complete program at the top and no false-friend notes; both are additive |
| F14 | Measure, do not intuit: 20-40 held-out tasks with an automated check, baseline pass and tokens loaded, then leave-one-out per section, delete what has no effect, rewrite what has a negative one, log every deletion (S1, S12) | LOCAL-TESTABLE | `evals/*.json` and `instrument/sweep.sh` are the harness; a leave-one-out pass is N passes at the cost of one |
| F15 | Token counts lie for novel syntax: measure actual loaded tokens, since a language that tokenizes poorly costs more than its character count suggests (S1, S12) | LOCAL-TESTABLE | Bytes and words are a proxy only. The real figure needs a provider probe, which is an event, not a loop |
| F16 | If compression plateaus, the lever moves outside the prompt: a validator that rejects non-parsing output, or grammar-guided decoding (S8, S9) | LOCAL-TESTABLE | `eyg check -c` is already that validator, and the skill already orders its use before any claim |

## Reading of the rows against this package

Three rows land directly on measured local facts. F2 and F4 together question the shape of a skill
body that is mostly prohibitions: this package's `SKILL.md` carries a Do-not list inside an 80-line
budget, and `references/traps.md` carries 36 executed fences. F6 and F9 collide with the local record
that 5 of 6 sessions opened no reference at all, which means disclosure one hop away did not happen
often enough for the split to be trusted at face value. F13 is a gap this workspace can see without a
model: no complete program sits at the top of the skill, and no file names where EYG looks like a
familiar language.

Nothing in this page says the package should shrink. F12 and F14 say a shrink needs a class and a
number. The class is offline-checkable; the number is a sweep, and a sweep is an event.

## Sources, as supplied, read 2026-11-20

- S1 Syntax Without Semantics: Teaching Large Language Models to Code in an Unseen Language - https://arxiv.org/html/2605.15607v1
- S2 Large Language Models Can Follow Instructions, But Not Many at Once: Phase Transitions in Compositional Constraint Satisfaction - https://arxiv.org/abs/2608.12426
- S3 How Many Instructions Can LLMs Follow at Once? - https://arxiv.org/html/2507.11538v1
- S4 FollowBench: A Multi-level Fine-grained Constraints Following Benchmark - https://arxiv.org/abs/2310.20410
- S5 Length Is Cheap, Competition Is Not: Attention Predicts Context Rot in Retrieval - https://arxiv.org/abs/2611.04169
- S6 Context Rot: How Increasing Input Tokens Impacts LLM Performance - https://www.trychroma.com/research/context-rot
- S7 Lost in the Middle: How Language Models Use Long Contexts - https://arxiv.org/abs/2307.03172
- S8 Text2DSL: LLM-Based Code Generation for Domain-Specific Languages - https://arxiv.org/pdf/2606.22586v1
- S9 Grammar-prompting study, cited by the research pass without a title - https://arxiv.org/pdf/2305.19234v2
- S10 LLMLingua: Compressing Prompts for Accelerated Inference of Large Language Models - https://arxiv.org/abs/2310.05736
- S11 LLMLingua-2: Data Distillation for Efficient and Faithful Task-Agnostic Prompt Compression - https://aclanthology.org/2024.findings-acl.57/
- S12 Skill authoring best practices, Claude Platform docs - https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices
- S13 Agent Skills overview, Claude Platform docs - https://platform.claude.com/docs/en/agents-and-tools/agent-skills/overview

The research pass also cited one id, `ee885b#1078`, for the claim that a rarely-used file costs nothing
on disk. That id resolves to no source in the list above, so the claim is kept as F12's last item and
marked unattributed rather than dropped silently.
