#!/usr/bin/env bash
# gen-palette.sh - print the Granite palette as a markdown table.
# Usage: scripts/gen-palette.sh <path-to-granite>/lib/Styles/Common/_palette.scss
set -euo pipefail

src="${1:?usage: gen-palette.sh path/to/_palette.scss}"
[ -r "$src" ] || { echo "gen-palette: cannot read $src" >&2; exit 2; }

echo "| Hue | 100 | 200 | 300 | 400 | 500 | 600 | 700 | 800 | 900 |"
echo "|-----|-----|-----|-----|-----|-----|-----|-----|-----|-----|"

# Lines look like:    --STRAWBERRY-100: #ff8c82;
grep -E '^[[:space:]]*--[A-Z]+-[0-9]+:' "$src" \
  | sed -E 's/^[[:space:]]*--([A-Z]+)-([0-9]+):[[:space:]]*([^;]+);.*/\1 \2 \3/' \
  | awk '
      { hue=$1; n=$2; val[hue, n]=$3; if (!(hue in seen)) { seen[hue]=1; order[++c]=hue } }
      END {
        for (i = 1; i <= c; i++) {
          h = order[i]
          name = substr(h, 1, 1) tolower(substr(h, 2))
          row = "| " name " |"
          for (n = 100; n <= 900; n += 100) row = row " `" val[h, n] "` |"
          print row
        }
      }'
