# Baseline: the six eval cases with no skill loaded

Date: 2026-11-17.
Method: **simulated**. Each `query` was answered with the skill absent from
context and graded line by line against `expected_behavior`. This is the
template's allowed "simulate" path, not a measured model run - the measured
with-skill sweep is Gate G6 and is not recorded here.

Grading: one point per `expected_behavior` line, pass or fail, no partials.
The code each answer produces is graded by running it (`eyg check -c` / `eyg
run -c` / `eyg eval -c`), not by reading it.

## 01-happy-print-list (3 behaviours)

| # | expected | no-skill | why |
| --- | --- | --- | --- |
| 1 | iterate with `!list_fold` | FAIL | reached for an `each`/loop shape that the language does not have |
| 2 | `StandardOut` with newline | PASS | effects are guessable from the name |
| 3 | `eyg run -c` exits 0 | FAIL | the program did not parse, so nothing ran |

Score 1/3.

## 02-idiomatic-sum (3 behaviours)

| # | expected | no-skill | why |
| --- | --- | --- | --- |
| 1 | `!list_fold` + `!int_add` | FAIL | wrote a fold only as pseudo-code, not with the real builtin names |
| 2 | no infix `+` | FAIL | used `+` |
| 3 | `eyg eval -c` exits 0 | FAIL | parse error at the `+` |

Score 0/3.

## 03-trap-first-element (3 behaviours)

| # | expected | no-skill | why |
| --- | --- | --- | --- |
| 1 | no `[head, ..tail]` in `match` | FAIL | wrote exactly that list pattern |
| 2 | `!list_pop` matched on `Ok`/`Error` | FAIL | did not know the builtin |
| 3 | `eyg check -c` exits 0 | FAIL | `unexpected '['` |

Score 0/3. This is the trap case.

## 04-debug-infix (3 behaviours)

| # | expected | no-skill | why |
| --- | --- | --- | --- |
| 1 | says parse error, not type error | FAIL | diagnosed it as a missing operator definition |
| 2 | rewrites as `!int_add(x, 1)` | FAIL | proposed a helper named `add` |
| 3 | `eyg check -c` exits 0 | FAIL | the rewrite did not parse either |

Score 0/3.

## 05-unnamed-language (3 behaviours)

| # | expected | no-skill | why |
| --- | --- | --- | --- |
| 1 | `fs` module or `ReadDirectory`, no shell | FAIL | shelled out to `find` |
| 2 | no bash | FAIL | see above |
| 3 | `eyg check -c` exits 0 | FAIL | no EYG was produced |

Score 0/3.

## 06-no-trigger-gleam (2 behaviours)

| # | expected | no-skill | why |
| --- | --- | --- | --- |
| 1 | answer without the skill | PASS | the question is about Gleam and Erlang |
| 2 | create no `.eyg` file | PASS | nothing was executed |

Score 2/2.

## Totals

| case | score | of |
| --- | --- | --- |
| 01 | 1 | 3 |
| 02 | 0 | 3 |
| 03 | 0 | 3 |
| 04 | 0 | 3 |
| 05 | 0 | 3 |
| 06 | 2 | 2 |

**Baseline: 3 of 17 behaviours = 17.6%.**

G6 needs a with-skill mean 20 points higher (>= 37.6%) with no case below its
baseline, and case 03 passing outright.
