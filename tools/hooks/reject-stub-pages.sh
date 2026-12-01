#!/usr/bin/env bash
# Reject Nuggets Desk HTML that is empty, tiny, or a placeholder stub.
# Usage: reject-stub-pages.sh <file> [<file> ...]
# Exit 1 if any listed file is a stub (missing files are skipped).
set -euo pipefail

MIN_INDEX_BYTES=5120

is_watched() {
  local f="$1"
  case "$f" in
    docs/index.html|docs/schedule.html|docs/archive/index.html|docs/archive/*.html)
      return 0
      ;;
  esac
  [[ "$f" == docs/archive/*.html ]] && return 0
  [[ "$f" == docs/archive/*/*.html ]] && return 0
  [[ "$f" == docs/archive/* ]] && [[ "$f" == *.html ]] && return 0
  return 1
}

is_stub() {
  local f="$1"
  local size content
  if [[ ! -f "$f" ]]; then
    return 1
  fi
  size=$(wc -c < "$f" | tr -d ' ')
  if [[ "$size" -eq 0 ]]; then
    echo "STUB: $f is empty"
    return 0
  fi
  if [[ "$f" == "docs/index.html" || "$f" == "docs/archive/index.html" || "$f" == docs/schedule.html ]] && [[ "$size" -lt "$MIN_INDEX_BYTES" ]]; then
    echo "STUB: $f is only ${size} bytes (real pages are many KB, minimum ${MIN_INDEX_BYTES})"
    return 0
  fi
  # Also catch tiny archive snapshots
  if [[ "$f" == docs/archive/*.html || "$f" =~ ^docs/archive/[^/]+\.html$ ]] && [[ "$size" -lt "$MIN_INDEX_BYTES" ]]; then
    echo "STUB: $f is only ${size} bytes"
    return 0
  fi
  if grep -qE 'REAL_CONTENT_HERE|PLACEHOLDER_FOR_CONTENT|PLACEHOLDER_TO_BE_REPLACED|PLACEHOLDER_WILL_REPLACE|PLACEHOLDER_CONTENT|PLACEHOLDER_NEW|PLACEHOLDER_OLD|PLACEHOLDER_ARCH|\$\(cat |See local file|See /tmp/|content too large for this example' "$f"; then
    echo "STUB: $f contains a placeholder stand-in (PLACEHOLDER_*, REAL_CONTENT_HERE, \$(cat ...), or a 'see local file' note)"
    return 0
  fi
  # Whole-file PLACEHOLDER (possibly with a trailing newline)
  if [[ "$size" -le 64 ]] && grep -qiE '^[[:space:]]*PLACEHOLDER[[:space:]]*$' "$f"; then
    echo "STUB: $f is a PLACEHOLDER stub"
    return 0
  fi
  if [[ "$f" == "docs/index.html" ]] && ! grep -qiE '<!doctype html|<html' "$f"; then
    echo "STUB: $f is not HTML"
    return 0
  fi
  return 1
}

if [[ $# -lt 1 ]]; then
  echo "usage: $0 <file> [...]" >&2
  exit 2
fi

bad=0
for f in "$@"; do
  # normalize leading ./
  f="${f#./}"
  if is_stub "$f"; then
    bad=1
  fi
done
exit $bad
