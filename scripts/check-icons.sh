#!/usr/bin/env bash
# List icon names used in a source tree that are not in reference/icon-names.txt.
# Names not found are "unverified" (they may still resolve through the Adwaita fallback).
# Usage: check-icons.sh <dir>
set -euo pipefail

dir="${1:-}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
catalog="$here/reference/icon-names.txt"
if [ -z "$dir" ] || [ ! -d "$dir" ]; then
  echo "usage: $0 <dir>" >&2
  exit 2
fi
[ -f "$catalog" ] || { echo "missing $catalog (run scripts/build-icon-catalog.sh)" >&2; exit 2; }

names="$(grep -rhoE '(icon_name|icon-name|\bThemedIcon|Gtk\.Image\.from_icon_name|from_icon_name|set_icon_name) *(=|\() *"[a-z0-9._-]+"|<property name="icon[-_]name">[a-z0-9._-]+<' \
  "$dir" --include='*.vala' --include='*.ui' --include='*.blp' --include='*.xml' --include='*.in' 2>/dev/null \
  | grep -oE '"[a-z0-9._-]+"|>[a-z0-9._-]+<' | tr -d '"<>' | sort -u || true)"

missing=0
for n in $names; do
  case "$n" in
    *.*.*) continue ;;                       # reverse-DNS app ids
  esac
  base="${n%-symbolic}"
  if ! grep -qxF "$n" "$catalog" && ! grep -qxF "$base" "$catalog"; then
    echo "unverified: $n"
    missing=$((missing + 1))
  fi
done
echo "icons not in catalog: $missing"
exit 0
