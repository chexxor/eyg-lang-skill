#!/usr/bin/env bash
# disc09.sh - append section 4 of 09-examples-executable.txt by running the commands.
# usage: bash disc09.sh <absolute path to the record>
# Every transcript line below is produced here, not typed by hand; the exit line is the
# status of the command, not of a pipe.
set -u
R=$1
S=$(mktemp -d)
cd "$S" || exit 2

run() { # run <label> <command...> - prints the label, the first 14 output lines, the exit
  local max=${MAXL:-14}

  local label=$1
  shift
  printf '$ %s\n' "$label" >> "$R"
  local out status
  out=$("$@" 2>&1)
  status=$?
  if [ -n "$out" ]; then printf '%s\n' "$out" | head -n "$max" >> "$R"; fi
  printf 'exit=%s\n\n' "$status" >> "$R"
}

cat >> "$R" <<'HDR'

== 4. the five behaviours the examples were written against

Every transcript below was produced on 2026-11-21 by a command run in one scratch
directory with eyg v0.1.0 (the runner is the tail of this file's own generation, and the
same commands re-run there). Each one is a fact the package needed and had not stated, so
the examples are written against the tool rather than against memory. errors-diagnosis
folds each message into references/traps.md with the call that produced it.

-- (a) a plain program is not a script module. 'eyg script' wants a record with a
   'script' field (the subject's guides/writing_scripts.md). That is why the gate runs
   minimal.eyg and typical.eyg with 'eyg run <file>' and tricky.eyg with
   'eyg script <file>'.

$ cat plain.eyg
perform StandardOut("hi\n")
HDR
printf 'perform StandardOut("hi\\n")\n' > plain.eyg
run 'eyg script ./plain.eyg' eyg script ./plain.eyg
run 'eyg run ./plain.eyg' eyg run ./plain.eyg

cat >> "$R" <<'HDR'
-- (b) an else arm cannot hand you the payload. A named arm 'Error(x) ->' binds it; the
   else arm '| (name) ->' catches every remaining tag but binds something whose type
   never resolves, printed as a bare [..n].

$ cat else_arm.eyg - an else arm that tries to read the reason
let w = perform WriteFile({path: "t.txt", contents: !string_to_binary("x")})
match w { Ok(_) -> { "wrote" } | (reason) -> { reason } }
HDR
printf 'let w = perform WriteFile({path: "t.txt", contents: !string_to_binary("x")})\nmatch w { Ok(_) -> { "wrote" } | (reason) -> { reason } }\n' > else_arm.eyg
run 'eyg check else_arm.eyg' eyg check else_arm.eyg
cat >> "$R" <<'HDR'
$ the same program with a named arm instead of an else arm:
HDR
printf 'let w = perform WriteFile({path: "t.txt", contents: !string_to_binary("x")})\nmatch w { Ok(_) -> { "wrote" } Error(reason) -> { reason } }\n' > named_arm.eyg
run 'eyg check named_arm.eyg' eyg check named_arm.eyg
cat >> "$R" <<'HDR'
$ and a payload pattern written on the else arm is a parse error at the arrow:
HDR
run 'eyg check -c '"'"'match !int_divide(3, 0) { Ok(q) -> { "ok" } | Error(why) -> { why } }'"'"'' \
  eyg check -c 'match !int_divide(3, 0) { Ok(q) -> { "ok" } | Error(why) -> { why } }'

cat >> "$R" <<'HDR'
-- (c) 'match (perform ...)' does not parse. Bind the effect with a let, then match the
   binding; that is the shape every effect example in this package uses.
HDR
run 'eyg check -c '"'"'match (perform WriteFile({..})) { Ok(_) -> { 0 } Error(_) -> { 1 } }'"'"'' \
  eyg check -c 'match (perform WriteFile({path: "t.txt", contents: !string_to_binary("x")})) { Ok(_) -> { 0 } Error(_) -> { 1 } }'

cat >> "$R" <<'HDR'
-- (d) 'eyg script' performs no type check, so a type error reaches run time and only
   bites on the path actually taken. bad_branch.eyg fails 'eyg check' and still runs; its
   exit code is the integer the script returned.
$ cat bad_branch.eyg
{
  script: (_) -> {
    let _ = perform StandardOut("ran anyway\n")
    match !int_parse("12") { Ok(n) -> { n } | (why) -> { why } }
  }
}
HDR
printf '{\n  script: (_) -> {\n    let _ = perform StandardOut("ran anyway\\n")\n    match !int_parse("12") { Ok(n) -> { n } | (why) -> { why } }\n  }\n}\n' > bad_branch.eyg
run 'eyg check bad_branch.eyg' eyg check bad_branch.eyg
run 'eyg script bad_branch.eyg' eyg script bad_branch.eyg
cat >> "$R" <<'HDR'
When the bad branch is the one taken, the same shape fails at the boundary instead:
HDR
printf '{\n  script: (_) -> {\n    match !int_parse("x") { Ok(n) -> { "ok" } | (why) -> { why } }\n  }\n}\n' > bad_taken.eyg
run 'eyg script bad_taken.eyg' eyg script bad_taken.eyg

cat >> "$R" <<'HDR'
-- (e) 'eyg check <file>' prints the inferred effect signatures, so the payload shapes
   (WriteFile {path, contents: Binary}, ReadFile {path, offset, limit}, DeleteFile a bare
   path) were read off the tool rather than remembered.
$ cat signatures.eyg
{
  script: (arguments) -> {
    let _ = perform WriteFile({path: "t.txt", contents: !string_to_binary("x")})
    let _ = perform ReadFile({path: "t.txt", offset: 0, limit: 1000})
    let _ = perform DeleteFile("t.txt")
    0
  }
}
HDR
printf '{\n  script: (arguments) -> {\n    let _ = perform WriteFile({path: "t.txt", contents: !string_to_binary("x")})\n    let _ = perform ReadFile({path: "t.txt", offset: 0, limit: 1000})\n    let _ = perform DeleteFile("t.txt")\n    0\n  }\n}\n' > signatures.eyg
MAXL=20 run 'eyg check signatures.eyg' eyg check signatures.eyg
cat >> "$R" <<'HDR'
Writing the same body without the enclosing record braces is itself a measured trap, kept
here because errors-diagnosis wants the string:
HDR
printf 'script: (arguments) -> {\n  let _ = perform StandardOut("x\\n")\n  0\n}\n' > bare_field.eyg
run 'eyg check bare_field.eyg' eyg check bare_field.eyg
rm -rf "$S"
