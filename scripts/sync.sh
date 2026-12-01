#!/usr/bin/env bash
set -u
HERE="$(cd "$(dirname "$0")/.." && pwd)"
DEST_DIR="${CLAUDE_HOME:-$HOME/.claude}/commands"
mkdir -p "$DEST_DIR"
for name in init-2env issue-setup; do
  src="$HERE/command/$name.md"
  [ -f "$src" ] || { echo "sync: $src not found" >&2; exit 1; }
  # Commands locate this repo's scripts/templates through __LNP_ROOT__.
  sed "s|__LNP_ROOT__|$HERE|g" "$src" > "$DEST_DIR/$name.md"
  echo "$DEST_DIR/$name.md"
done
