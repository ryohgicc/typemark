#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$ROOT_DIR"

FORBIDDEN_PATTERN='URLSession|URLRequest|NSURLConnection|import[[:space:]]+Network|NWConnection|NWListener|\.dataTask|\.uploadTask|\.downloadTask|http://|https://'

matches="$(
  {
    printf '%s\n' Package.swift
    find Sources scripts -type f \
      ! -name check_no_network.sh \
      ! -path '*/.build/*' \
      ! -path '*/dist/*' \
      | sort
  } | xargs rg -n "$FORBIDDEN_PATTERN" -- 2>/dev/null || true
)"

if [[ -n "$matches" ]]; then
  echo "Network usage guard failed. TypeMark v1 must not add networking by default." >&2
  echo "$matches" >&2
  exit 1
fi

echo "No forbidden network usage found in Package.swift, Sources, or scripts."
