#!/usr/bin/env bash
#DOC Wrapper that runs statix check and fails if there are any diagnostics

set -euo pipefail

#> Determine available tools
if [[ -n "${CMD_STATIX:-}" ]] && command -v "${CMD_STATIX}" > /dev/null 2>&1; then
  CMD_STATIX=$(command -v "${CMD_STATIX}")
elif command -v statix > /dev/null 2>&1; then
  CMD_STATIX=$(command -v statix)
else
  printf "statix: command not found\n" >&2
  exit 127
fi

if [[ -n "${CMD_JQ:-}" ]] && command -v "${CMD_JQ}" > /dev/null 2>&1; then
  CMD_JQ=$(command -v "${CMD_JQ}")
elif command -v jaq > /dev/null 2>&1; then
  CMD_JQ=$(command -v jaq)
elif command -v jq > /dev/null 2>&1; then
  CMD_JQ=$(command -v jq)
else
  printf "jaq or jq: command not found\n" >&2
  exit 127
fi

#> Run statix with JSON output
output=$("${CMD_STATIX}" check --format json "$@" 2> /dev/null || true)

#> Check if there are any diagnostics in the JSON output
if printf "%s" "${output}" | "${CMD_JQ}" -e 'length > 0' > /dev/null 2>&1; then
  #> Print the human-readable version to stderr
  "${CMD_STATIX}" check "$@" >&2
  exit 1
fi
