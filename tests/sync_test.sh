#!/usr/bin/env bash
set -u
. "$ROOT/tests/lib/assert.sh"
home="$(mktemp -d)"
out="$(CLAUDE_HOME="$home/.claude" bash "$ROOT/scripts/sync.sh")"; rc=$?
assert_eq "$rc" "0" "succeeds"
assert_contains "$out" "$home/.claude/commands/init-2env.md" "prints destination"
assert_eq "$(cat "$home/.claude/commands/init-2env.md")" "$(cat "$ROOT/command/init-2env.md")" "copies content"
assert_contains "$out" "$home/.claude/commands/issue-setup.md" "installs issue-setup"
assert_contains "$(cat "$home/.claude/commands/issue-setup.md")" "$ROOT/scripts/issue-setup.sh" "issue-setup points at this repo"
case "$(cat "$home/.claude/commands/issue-setup.md")" in *__LNP_ROOT__*) echo "  FAIL: placeholder left"; FAILS=$((FAILS+1));; *) echo "  ok: placeholder resolved";; esac
rm -rf "$home"
exit "$FAILS"
