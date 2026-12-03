#!/usr/bin/env bash
#DOC Wrapper that runs statix check and fails if there are any diagnostics

set -euo pipefail

#> Determine available tools
statix_cmd=$(command -v statix) || {
  printf "statix: command not found\n" >&2
  exit 127
}

if command -v jaq > /dev/null 2>&1; then
  CMD_JQ=$(command -v jaq)
elif command -v jq > /dev/null 2>&1; then
  CMD_JQ=$(command -v jq)
else
  printf "jaq or jq: command not found\n" >&2
  exit 127
fi

#> Run statix with JSON output
output=$("${statix_cmd}" check --format json "$@" 2> /dev/null || true)

#> Check if there are any diagnostics in the JSON output
if printf "%s" "${output}" | "${CMD_JQ}" -e 'length > 0' > /dev/null 2>&1; then
  #> Print the human-readable version to stderr
  "${statix_cmd}" check "$@" >&2
  exit 1
fi
