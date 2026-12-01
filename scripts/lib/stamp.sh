#!/usr/bin/env bash
# Render a template from environment variables. Fails if any {{VAR}} remains.
#
# Optional blocks: a line `{{#FLAG}}` ... a line `{{/FLAG}}` keeps the enclosed
# lines when $FLAG is set and not "0", and drops them otherwise (markers inside
# a dropped block need not be set). Blocks for different flags may nest.
# Inline form on one line: `text{{#FLAG}} kept if set{{/FLAG}} text`.
stamp_file() { # <template> <output>
  local tpl="$1" out="$2"
  mkdir -p "$(dirname "$out")"
  perl -0pe '
    1 while s{^\{\{\#(\w+)\}\}\n((?:(?!^\{\{/\1\}\}\n).)*?)^\{\{/\1\}\}\n}{(defined $ENV{$1} && $ENV{$1} ne "" && $ENV{$1} ne "0") ? $2 : ""}gems;
    1 while s{\{\{\#(\w+)\}\}([^\n]*?)\{\{/\1\}\}}{(defined $ENV{$1} && $ENV{$1} ne "" && $ENV{$1} ne "0") ? $2 : ""}ge;
    s/\{\{(\w+)\}\}/exists $ENV{$1} ? $ENV{$1} : "{{$1}}"/ge;
  ' "$tpl" > "$out"
  if grep -q '{{[#/]\{0,1\}[A-Za-z0-9_]\{1,\}}}' "$out"; then
    { echo "stamp: unresolved markers in $out:"; grep -o '{{[#/]\{0,1\}[A-Za-z0-9_]\{1,\}}}' "$out" | sort -u; } >&2
    return 1
  fi
}

stamp_dir() { # <src_dir> <dest_dir>
  local src="$1" dest="$2" f rel
  while IFS= read -r f; do
    rel="${f#"$src"/}"
    stamp_file "$f" "$dest/$rel" || return 1
  done < <(find "$src" -type f)
}
