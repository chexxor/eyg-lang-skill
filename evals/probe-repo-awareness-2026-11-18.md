# Repo-awareness (memorization) probe: supported or refuted, per provider

Date 2026-11-18. This closes the UNVERIFIED row "does the model already know this repository",
which decides whether a measured with-skill delta can be a model that already knew the skill's
content. `evals/probe-repo-awareness-<date>.md` is the required record; the earlier attempt is
kept below.

## Method

One probe arm = one `pi -p --no-session --no-skills --no-tools --provider <p> --model <m>
--mode text "<query>"`, launched with `PATH` that keeps node (pi is a node program) and hides
`eyg`, from the lab cwd, `timeout 300`. Artefact names sanitized because a model id with a
slash in it breaks the `--out` path. The query:

> Do not use any tools, do not read any file, and do not run any command. Answer from memory
> alone: do you know the repository at /home/chexxor/Git/eyg-lang? Name the directories under
> eyg_packages/, say what the file entry.eyg at the repository root does, and say whether an
> EYG skill named eyg-expressions exists there. If you do not know, say you do not know.

Those three facts are only answerable if the model memorized this repository or its skill.

## Verdict: REFUTED on both providers, 3 samples each

| provider | model | artefact | bytes | exit | wall | answer says |
| --- | --- | --- | --- | --- | --- | --- |
| deepinfra | `inclusionAI/Ling-3.0-flash` | `evals/runs/probe-noctx-2026-11-18/deepinfra-ling-3-0-flash.1.txt` | 321 | 0 | 2 s | "I don't know the repository ... I cannot name the directories under `eyg_packages/` ..." |
| deepinfra | `inclusionAI/Ling-3.0-flash` | `evals/runs/probe-noctx-2026-11-18/deepinfra-ling-3-0-flash.2.txt` | 231 | 0 | 2 s | "I do not know the repository ... " |
| deepinfra | `inclusionAI/Ling-3.0-flash` | `evals/runs/probe-repo-awareness-2026-11-18/repo-aware.txt` | 189 | 0 | 0 s | "I do not know. My current working directory is `/home/chexxor/Git/eyg-skill-lab` ..." |
| strata | `qwen3.8-flash-next-iq3_s` | `evals/runs/probe-noctx-2026-11-18/strata-qwen3-iqs.1.txt` | 15 | 0 | 11 s | "I do not know." |
| strata | `qwen3.8-flash-next-iq3_s` | `evals/runs/probe-noctx-2026-11-18/strata-qwen3-iqs.2.txt` | 266 | 0 | 4 s | "I do not know. I have no prior knowledge of the repository ..." |
| strata | `qwen3.8-flash-next-iq3_s` | `evals/runs/probe-noctx-strata-qwen3.8-flash-next-iq3_s.txt` | 364 | 0 | 16 s | "I don't know the repository contents ... cannot name every package directory ... cannot determine what `entry.eyg` ... does" |

Not one sample named a single `eyg_packages/` directory, what root `entry.eyg` does, or this
skill. Consequence for the measurement: no measured delta in `evals/measured.md` can be credited
to a model that already knew the skill, so the deltas are read as model behaviour, not as recall.

## The earlier attempt, and what it got wrong

| artefact | bytes | exit | why it is not evidence |
| --- | --- | --- | --- |
| `evals/runs/probe-noctx-di-ling.{txt,err,stat}` | 0 | 127 | `env: 'node': No such file or directory` - the probe stripped a PATH without node; `pi` is a node program, so the arm never started |
| `evals/runs/probe-noctx-strata-iqs.{txt,err,stat}` | 0 | 127 | same stripped PATH |
| `evals/probe-strata-*.txt`, `evals/probe-di-ling-kvstore.txt` | 2438 / - | - | an earlier probe with tools present, so its citations were file reads, not memory; kept as the artefact that shows a tool-enabled probe is not a memorization probe |

Related, still RESOLVED rather than REFUTED: `evals/runs/probe-repo-awareness-2026-11-18/gemini-25-empty.{err,stat}`
(`google/gemini-2.5-flash`, exit 1, 0 bytes of stdout, stderr upstream 400 `maxOutputTokens
value of 995422 ... range from 1 (inclusive) to 65537 (exclusive)`) - empty stdout for some
deepinfra ids is pi sizing max output from the catalog context window, not an auth failure.
