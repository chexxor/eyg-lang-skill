#!/usr/bin/env bash
# check-grammar.sh - do the syntax shapes this package teaches match the shapes the
# language's own parser accepts and rejects?
#
# references/syntax.md is prose about a grammar: "a block is successive let lines",
# "a function is `(params) -> { body }`", "there is no `Float`". Each sentence is a
# claim about a parser that is NOT in this package - it is in the language repository,
# as Gleam. A drifted sentence is the cheapest way this skill fails: an agent writes the
# shape the page shows and the parser answers something else.
#
# This script re-derives the claims from the parser itself, offline, with no model:
#   `eyg parse -c SRC` builds the parse tree and performs NOTHING - no effect, no write,
#   no read of the file system - so it is safe against the read-only subject. (`eyg check`
#   would type-check, and `eyg run` would execute; neither is used here.)
# For every production the page teaches, it runs the ACCEPT shape (must parse, rc 0) and
# the REJECT shape (must fail, rc 1, answering the error text the page describes), then
# greps the construct's token in the parser sources the subject carries and prints the
# file:line, so each row names the parser file it was checked against instead of asserting
# a grammar nobody in this package can see.
#
# A production whose parse answer disagrees with the page is DRIFT.
#
# usage: scripts/check-grammar.sh [--subject DIR] [--self-test]
#   --subject DIR  parse against this checkout of the language and read its parser
#                  sources here (default: ../../fixtures/d6752f1, this workspace's
#                  detached fixture of the language repository).
#   --self-test    run the machinery on planted rows instead: one accept shape the
#                  parser rejects, one reject shape the parser accepts. Pass only when
#                  BOTH go red - a gate that cannot be made red reports nothing.
# exit:  0 every production agrees with the parser, 1 at least one drifts,
#        2 no `eyg` on PATH or no parser sources in the subject to check against.
set -uo pipefail

here=$(cd "$(dirname "$0")" && pwd)
subject='../../fixtures/d6752f1'
mode=check
while [ $# -gt 0 ]; do
  case "$1" in
    --subject) subject=${2:-}; [ -d "$subject" ] || { echo "no --subject dir: $subject"; exit 2; }; shift 2 ;;
    --self-test) mode=self-test; shift ;;
    *) echo "usage: $0 [--subject DIR] [--self-test]"; exit 2 ;;
  esac
done

command -v eyg >/dev/null 2>&1 || { echo "no eyg on PATH: nothing to parse against"; exit 2; }

# the library's own sources, not a build copy of them: prefer the checkout path, then
# fall back to whatever parser tree the subject carries.
parser_dir="$subject/packages/gleam_parser/src/eyg/parser"
[ -d "$parser_dir" ] || parser_dir=$(find "$subject/packages" -type d -path '*src/eyg/parser' -not -path '*/build/*' -print -quit 2>/dev/null || true)
[ -n "${parser_dir:-}" ] || parser_dir=$(find "$subject/packages" -type d -path '*src/eyg/parser' -print -quit 2>/dev/null || true)
[ -n "$parser_dir" ] || { echo "no src/eyg/parser under $subject/packages: no parser to check against"; exit 2; }
[ "$(find "$parser_dir" -name '*.gleam' | wc -l)" -gt 0 ] || {
  echo "no .gleam parser sources in $parser_dir: no parser to check against"; exit 2; }
pdir=${parser_dir%/}

dirty_before=-
git -C "$subject" status --porcelain >/dev/null 2>&1 && dirty_before=$(git -C "$subject" status --porcelain | wc -l)

errf=$(mktemp)
trap 'rm -f "$errf"' EXIT

parse() { # parse <src> -> sets rc, out_bytes
  local out
  out=$( (cd "$subject" && eyg parse -c "$1") 2>"$errf" )
  rc=$?
  out_bytes=${#out}
}

home() { # home <token> -> the first parser source that mentions the construct
  local hit
  hit=$(grep -nF -- "$1" "$pdir"/*.gleam 2>/dev/null | head -1 || true)
  if [ -z "$hit" ]; then
    printf 'no parser source mentions this token - the row is asserting a grammar nobody has\n'
    return
  fi
  printf '%s\n' "${hit#"$pdir"/}"
}

bad=0
rows=0
parses=0
last=OK

check() { # check <label> <accept> <reject '' = none> <expected error substring> <parser token>
  local label=$1 pos=$2 neg=$3 want=$4 tok=$5
  local why=''
  rows=$((rows + 1))
  last=OK

  parse "$pos"; parses=$((parses + 1))
  printf 'production %02d  %s\n' "$rows" "$label"
  if [ "$rc" != 0 ]; then
    last=DRIFT
    why="the parser rejects a shape the page teaches ($out_bytes B): $(head -c 110 "$errf" | tr '\n' ' ')"
    printf '  accept  rc=%s  %s\n' "$rc" "$(head -c 110 "$errf" | tr '\n' ' ')"
  else
    printf '  accept  rc=0  %s B parse tree\n' "$out_bytes"
  fi

  if [ -n "$neg" ]; then
    parse "$neg"; parses=$((parses + 1))
    if [ "$rc" = 0 ]; then
      last=DRIFT; why="the parser accepts a shape the page calls a parse error ($out_bytes B parse tree)"
      printf '  reject  rc=0  %s B parse tree - should have failed\n' "$out_bytes"
    elif [ -n "$want" ] && ! grep -qF -- "$want" "$errf"; then
      last=DRIFT; why="the parser's complaint is not the one the page describes"
      printf '  reject  rc=1  %s\n' "$(head -c 110 "$errf" | tr '\n' ' ')"
    else
      printf '  reject  rc=1  %s\n' "$(head -c 110 "$errf" | tr '\n' ' ')"
    fi
  else
    printf '  reject  n/a (the page claims only that this shape parses)\n'
  fi

  printf '  checked %s\n' "$(home "$tok")"
  if [ "$last" = DRIFT ]; then
    printf '  verdict %s: %s\n' "$last" "$why"
  else
    printf '  verdict %s\n' "$last"
  fi
  [ "$last" = OK ] || bad=$((bad + 1))
}

if [ "$mode" = check ]; then
  # Each row is a sentence references/syntax.md states, plus the shape it prints beside it.
  check 'a block is successive let lines; its value is the last expression' \
    $'let x = 5\n!int_add(x, x)' $'1\nlet x = 5\nx' \
    'the expression is complete but there are leftover tokens' '"let" -> t.Let'
  check 'in expression position let takes its value and its continuation on one line' \
    $'let x = 5 x' $'let x = 5\nx\nlet y = x y' \
    'the expression is complete but there are leftover tokens' 't.Let ->'
  check 'let destructures records, renaming a field with :' \
    $'let {name: first} = {name: "Bob", age: 25}\nfirst' $'let {name: "Bob"} = {name: "Bob"}\nname' \
    'unexpected `:` at position 9' 'Destructure(List(Match))'
  check 'the shorthand {name} binds the same name and {} binds nothing' \
    $'let person = {name: "Bob", age: 25}\nlet {name, age} = person\n[name, !int_to_string(age)]' \
    $'{,}' 'unexpected `,` at position 0' 'Destructure(matches)'
  check 'a function is (params) -> { body }' \
    $'let add = (x, y) -> { !int_add(x, y) }\nadd(3, 4)' $'(x) -> x' \
    'expected `->` followed by `{` in function definition' 'MissingArrow(position: Int)'
  check 'a function takes at least one parameter; discard it with _' \
    $'let f = (_) -> { 1 }\nf(1)' $'let f = () -> { 1 }\nf(1)' \
    'unexpected `)` at position 9' '[#(t.RightArrow, _), #(t.LeftBrace, brace_at), ..rest] ->'
  check 'a number literal is digits, optionally with a leading -' \
    $'-5' $'1.5' 'unexpected `.` at position 1' 'fn is_digit_grapheme(grapheme)'
  check 'no digit separators: 1_000 is a number glued to a name' \
    $'1000' $'1_000' 'unexpected `_000` at position 1' 'is_digit_grapheme(next_byte)'
  check 'no base prefixes: 0b1010 is a number glued to a name' \
    $'007' $'0b1010' 'unexpected `b1010` at position 1' 'is_digit_grapheme(next_byte)'
  check 'records are named fields, not string keys' \
    $'{name: "Alice", age: 30}' $'{"k": 1}' 'unexpected `"k"` at position 0' '<<"{", rest:bits>> -> done(t.LeftBrace, 1, rest)'
  check 'the shorthand {name} equals {name: name}' \
    $'let name = "Alice"\n{name}' $'let person = {name: "Alice"}\n{name "Alice"}' \
    'unexpected `"Alice"` at position 29' '[#(t.Name(field), f), #(t.Colon, c), #(t.Name(var), v), ..rest] ->'
  check '..record overwrites existing fields' \
    $'let person = {name: "Alice", age: 30}\n{age: 31, ..person}' $'let person = {name: "Alice"}\n{name "Alice"}' \
    'unexpected `"Alice"` at position 29' '<<"..", rest:bits>> -> done(t.DotDot, 2, rest)'
  check 'lists are [] and ..expr spreads the tail; a trailing comma follows an item' \
    $'let rest = [2, 3]\nlet all = [1, ..rest]\n[all, [1, 2,]]' $'let rest = [2, 3]\n[1, ..rest,]' \
    'unexpected `,` at position 28' '<<"..", rest:bits>> -> done(t.DotDot, 2, rest)'
  check 'tags are applied like functions and take at least one value' \
    $'Ok(3)' $'Ok()' 'unexpected `)` at position 3' 't.Uppername(label) ->'
  check 'match deconstructs tags and nothing else' \
    $'match Ok(1) {\n  Ok(n) -> { n }\n  | (_) -> { 0 }\n}' $'match 2 { 2 -> { 1 } }' \
    'unexpected `2` at position 10' '"match" -> t.Match'
  check 'an else branch starts with | and catches every tag not handled above' \
    $'match Ok(1) {\n  Error(_) -> { 0 }\n  | (other) -> { 42 }\n}' \
    $'match Ok(1) { Ok(n) -> { n } _ -> { 0 } }' 'unexpected `_` at position 29' '<<"|", rest:bits>> -> done(t.Bar, 1, rest)'
  check 'match patterns are one tag deep' \
    $'match Ok(Ok(1)) { Ok(v) -> { 1 } }' $'match Ok(Ok(1)) { Ok(Ok(v)) -> { v } }' \
    'unexpected `Ok` at position 21' 'pub fn destructured'
  check 'a binding may not be named after a keyword' \
    $'let handler = 1\nhandler' $'let handle = 1\nhandle' 'unexpected `handle` at position 4' '"handle" -> t.Handle'
  check 'import takes a string literal path' \
    $'let {list} = import "./eyg_packages/standard/index.eyg.json"\nlist' \
    $'let p = import x\np' 'expected a string path after `import`' '"import" -> t.Import'
  check 'package references start @; a bare @ names nothing' \
    $'@standard:3' $'@' 'unexpected end of input' '<<"@", rest:bits>> -> done(t.At, 1, rest)'
  check '// comments to end of line and # is not a comment, it starts a content reference' \
    $'// a real comment\n42' $'// not a comment\n# not a CID\n42' \
    'invalid content identifier (CID)' '<<"//", rest:bits>> -> comment(<<>>, rest, done)'
  check 'todo is the vacant placeholder and parses where an expression does' \
    $'let pending = todo\npending' '' '' 't.Todo ->'

  dirty_after=$dirty_before
  git -C "$subject" status --porcelain >/dev/null 2>&1 && dirty_after=$(git -C "$subject" status --porcelain | wc -l)
  echo
  printf 'grammar: %s productions, %s parses, %s drifted\n' "$rows" "$parses" "$bad"
  printf 'parser read from: %s\n' "$pdir"
  [ "$dirty_before" = - ] && printf 'subject is not a git checkout - its dirt cannot be checked here\n' \
    || printf 'subject edits caused by this script: %s (parse performs no effect)\n' "$((dirty_after - dirty_before))"
  [ "$bad" = 0 ] && exit 0
  echo "$bad production(s) disagree with the parser: the page or the language moved, fix the page in the same commit"
  exit 1
fi

# ---------------------------------------------------------------- self-test
# Two plants, one per direction the gate can silently stop checking.
echo "== self-test: planting one accept the parser rejects and one reject the parser accepts"
red=0
check 'PLANT A: the page teaches a block that ends with a bare expression' \
  $'1\nlet x = 5\nx' '' '' '"let" -> t.Let'
[ "$last" = DRIFT ] && { echo "  plant A red (parser rejects it)"; red=$((red + 1)); } \
  || echo "  plant A GREEN - the accept side of the gate is not checking"
check 'PLANT B: the page calls one-line let a parse error' \
  $'let x = 5 x' $'let x = 5 x' 'no such error' '"let" -> t.Let'
[ "$last" = DRIFT ] && { echo "  plant B red (parser accepts the reject shape)"; red=$((red + 1)); } \
  || echo "  plant B GREEN - the reject side of the gate is not checking"
if [ "$red" = 2 ]; then
  echo "self-test passed: both plants red - the gate can be made red, so it reports something"
  exit 0
fi
echo "self-test FAILED: $red of 2 plants red"
exit 1
