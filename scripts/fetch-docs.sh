#!/usr/bin/env bash
# Download the elementary HIG and developer docs as markdown into a local cache.
# The docs are NOT mirrored in this repo (license not stated on the site); fetch them yourself.
# Usage: fetch-docs.sh [dest-dir]     default: ./.cache/elementary-docs
set -euo pipefail
dest="${1:-.cache/elementary-docs}"
base="https://docs.elementary.io"
mkdir -p "$dest"
for book in hig develop; do
  mkdir -p "$dest/$book"
  # llms.txt lists every page of the GitBook; each page is also served as <path>.md
  curl -fsSL "$base/$book/llms.txt" -o "$dest/$book/llms.txt"
  grep -oE "https://docs\.elementary\.io/$book/[A-Za-z0-9_./-]+\.md" "$dest/$book/llms.txt" | sort -u | while IFS= read -r url; do
    rel="${url#"$base/$book/"}"
    mkdir -p "$dest/$book/$(dirname "$rel")"
    curl -fsSL "$url" -o "$dest/$book/$rel" || echo "failed: $url" >&2
  done
done
echo "docs cached in $dest"
