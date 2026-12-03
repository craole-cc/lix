#!/usr/bin/env bash
# Wrapper that runs statix check and fails if there are any diagnostics

set -euo pipefail

# Run statix with JSON output
output=$(statix check --format json "$@" 2>/dev/null || true)

# Check if there are any diagnostics in the JSON output
if echo "$output" | jq -e 'length > 0' >/dev/null 2>&1; then
    # Print the human-readable version to stderr
    statix check "$@" >&2
    exit 1
fi
