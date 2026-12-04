#!/usr/bin/env bash
# Stamp /issue and /close-issue into a repo from its .claude/issue-flow.json.
# Usage: scripts/issue-setup.sh <repo_dir>
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
. "$HERE/scripts/lib/stamp.sh"

REPO="${1:?usage: issue-setup.sh <repo_dir>}"
CFG="$REPO/.claude/issue-flow.json"
[ -f "$CFG" ] || { echo "issue-setup: $CFG not found" >&2; exit 1; }
command -v jq >/dev/null || { echo "issue-setup: jq is required" >&2; exit 1; }

get() { jq -r --arg k "$1" '.[$k] // empty | tostring' "$CFG"; }
flag() { [ "$(get "$1")" = "true" ] && echo 1 || echo 0; }

for k in team_key team_name author_prefix build_cmd lint_cmd install_cmd backend; do
  [ -n "$(get "$k")" ] || { echo "issue-setup: missing \"$k\" in $CFG" >&2; exit 1; }
done

export TEAM_KEY="$(get team_key)" TEAM_NAME="$(get team_name)" AUTHOR_PREFIX="$(get author_prefix)"
export BUILD_CMD="$(get build_cmd)" LINT_CMD="$(get lint_cmd)" INSTALL_CMD="$(get install_cmd)"
export MIGRATION_DOC="$(get migration_doc)"
export STAGING_URL="$(get staging_url)"
export IF_STAGING=$([ -n "$STAGING_URL" ] && echo 1 || echo 0)
export IF_NO_STAGING=$((1 - IF_STAGING))
export IF_WORKTREES="$(flag worktrees)" IF_REVMUX="$(flag revmux)"
export IF_NO_WORKTREES=$((1 - IF_WORKTREES))
case "$(get backend)" in
  supabase) export IF_SUPABASE=1 IF_CONVEX=0
            [ -n "$MIGRATION_DOC" ] || { echo "issue-setup: backend=supabase needs \"migration_doc\"" >&2; exit 1; } ;;
  convex)   export IF_SUPABASE=0 IF_CONVEX=1 ;;
  none)     export IF_SUPABASE=0 IF_CONVEX=0 ;;
  *) echo "issue-setup: backend must be supabase|convex|none" >&2; exit 1 ;;
esac

stamp_dir "$HERE/templates/claude-commands" "$REPO/.claude/commands" || exit 1

if [ "$IF_WORKTREES" = 1 ] && ! git -C "$REPO" check-ignore -q .worktrees/x 2>/dev/null; then
  printf '\n.worktrees/\n' >> "$REPO/.gitignore"
  echo "added .worktrees/ to $REPO/.gitignore"
fi
echo "$REPO/.claude/commands/issue.md"
echo "$REPO/.claude/commands/close-issue.md"
