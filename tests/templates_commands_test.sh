#!/usr/bin/env bash
set -u
. "$ROOT/tests/lib/assert.sh"
tmp="$(mktemp -d)"

write_cfg() { # <repo> <backend> <worktrees> <revmux>
  mkdir -p "$1/.claude"
  git -C "$1" init -q 2>/dev/null
  cat > "$1/.claude/issue-flow.json" <<EOF
{"team_key":"MAP","team_name":"Maputo","author_prefix":"RR","build_cmd":"npm run build","lint_cmd":"npm run lint",
 "install_cmd":"npm install","backend":"$2","migration_doc":"docs/DB.md","worktrees":$3,"revmux":$4}
EOF
}

# Convex, no worktrees, no revmux
write_cfg "$tmp/c" convex false false
bash "$ROOT/scripts/issue-setup.sh" "$tmp/c" >/dev/null; assert_eq "$?" "0" "convex config stamps cleanly"
issue="$(cat "$tmp/c/.claude/commands/issue.md")"; close="$(cat "$tmp/c/.claude/commands/close-issue.md")"
assert_contains "$issue" 'MAP-\d+' "issue.md uses team key in the ID regex"
assert_contains "$issue" "RR-<LINEAR-ID>" "issue.md uses author prefix in branch format"
assert_contains "$issue" "convex/schema.ts" "issue.md has Convex note"
assert_contains "$issue" "Levantado por" "issue.md analysis shows who raised the issue"
assert_contains "$issue" "git checkout -b" "no-worktree flow uses checkout -b"
assert_contains "$close" "gh pr create --base dev" "close-issue is PR-based"
assert_contains "$close" "npm run build" "close-issue uses build command"
for bad in "supabase/migrations" ".worktrees" "revmux" "{{"; do
  case "$issue$close" in *"$bad"*) echo "  FAIL: convex output contains '$bad'"; FAILS=$((FAILS+1));; *) echo "  ok: no '$bad'";; esac
done

# Supabase, worktrees, revmux
write_cfg "$tmp/s" supabase true true
bash "$ROOT/scripts/issue-setup.sh" "$tmp/s" >/dev/null; assert_eq "$?" "0" "supabase config stamps cleanly"
issue="$(cat "$tmp/s/.claude/commands/issue.md")"; close="$(cat "$tmp/s/.claude/commands/close-issue.md")"
assert_contains "$issue" "git worktree add" "worktree flow creates a worktree"
assert_contains "$issue" "supabase/migrations/YYYYMMDDHHMMSS_MAP-" "issue.md has Supabase migration hint"
assert_contains "$close" "MIGRATION DRIFT WARNING" "close-issue has migration drift check"
assert_contains "$close" "revmux:revmux" "close-issue runs revmux skill"
assert_contains "$close" "Skill," "close-issue allows the Skill tool"
assert_contains "$close" "docs/DB.md" "close-issue points at migration doc"
assert_contains "$(cat "$tmp/s/.gitignore")" ".worktrees/" "adds .worktrees/ to .gitignore"
case "$issue$close" in *"convex"*|*"{{"*) echo "  FAIL: supabase output has convex/markers"; FAILS=$((FAILS+1));; *) echo "  ok: no convex leftovers";; esac

# Missing config / bad backend
bash "$ROOT/scripts/issue-setup.sh" "$tmp/none" 2>/dev/null; assert_fail_exit "$?" "fails without issue-flow.json"
write_cfg "$tmp/b" mongo true true
bash "$ROOT/scripts/issue-setup.sh" "$tmp/b" 2>/dev/null; assert_fail_exit "$?" "rejects unknown backend"

rm -rf "$tmp"
exit "$FAILS"
