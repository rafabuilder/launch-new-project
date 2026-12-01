#!/usr/bin/env bash
set -u
. "$ROOT/tests/lib/assert.sh"
. "$ROOT/scripts/lib/stamp.sh"

tmp="$(mktemp -d)"
printf 'hello {{NAME}}, key={{TEAM_KEY}}\n' > "$tmp/in.txt"

# happy path
NAME="world" TEAM_KEY="MAP" stamp_file "$tmp/in.txt" "$tmp/out.txt"
assert_eq "$(cat "$tmp/out.txt")" "hello world, key=MAP" "substitutes all markers"

# missing var -> non-zero, marker preserved, listed on stderr
NAME="world" stamp_file "$tmp/in.txt" "$tmp/out2.txt" 2>"$tmp/err.txt"; rc=$?
assert_fail_exit "$rc" "fails when a marker is unresolved"
assert_contains "$(cat "$tmp/out2.txt")" "{{TEAM_KEY}}" "leaves unresolved marker in output"
assert_contains "$(cat "$tmp/err.txt")" "{{TEAM_KEY}}" "reports unresolved marker on stderr"


# conditional blocks: line + inline, nested, dropped blocks may hold unset markers
printf 'a{{#ON}} inline{{/ON}}{{#OFF}} gone{{/OFF}}\n{{#ON}}\nkeep {{NAME}}\n{{#OFF}}\nnested-off {{UNSET}}\n{{/OFF}}\n{{/ON}}\n{{#OFF}}\ndrop {{UNSET}}\n{{/OFF}}\nend\n' > "$tmp/blk.txt"
ON=1 OFF=0 NAME=x stamp_file "$tmp/blk.txt" "$tmp/blk.out"; rc=$?
assert_eq "$rc" "0" "blocks render with no leftover markers"
assert_eq "$(cat "$tmp/blk.out")" "$(printf 'a inline\nkeep x\nend')" "keeps ON blocks, drops OFF blocks"

rm -rf "$tmp"
exit "$FAILS"
