#!/usr/bin/env bash
# Report which toolkit a Pantheon app checkout targets, from its meson.build files.
# Usage: probe-toolkit.sh <checkout-dir>
set -euo pipefail

dir="${1:-}"
if [ -z "$dir" ] || [ ! -d "$dir" ]; then
  echo "usage: $0 <checkout-dir>" >&2
  exit 2
fi

files=()
while IFS= read -r f; do files+=("$f"); done < <(find "$dir" -name meson.build -not -path '*/build/*' -not -path '*/subprojects/*')
if [ "${#files[@]}" -eq 0 ]; then
  echo "no meson.build found in $dir" >&2
  exit 2
fi

has() { grep -hEq "$1" "${files[@]}"; }
show() { grep -hE "$1" "${files[@]}" | head -1 | sed 's/^[[:space:]]*//'; }

gtk="unknown"
if has "gtk\+-3\.0|'gtk\+-3\.0'"; then gtk="GTK3"; fi
if has "dependency *\( *'gtk4'"; then
  if [ "$gtk" = "GTK3" ]; then gtk="GTK3+GTK4 (mixed: check manually)"; else gtk="GTK4"; fi
fi

granite="none"
if has "'granite-9'"; then granite="granite-9 (main branch of Granite, not in the 9.1 runtime)";
elif has "'granite-7'"; then granite="granite-7 (GTK4)";
elif has "dependency *\( *'granite'"; then granite="granite (6.x, GTK3)"; fi

extras=()
has "libhandy-1" && extras+=("libhandy-1")
has "libadwaita-1" && extras+=("libadwaita-1")
has "libportal-gtk3" && extras+=("libportal-gtk3")
has "libportal-gtk4" && extras+=("libportal-gtk4")
has "switchboard-3" && extras+=("switchboard-3 (plug)")
has "wingpanel-9|wingpanel-8|'wingpanel'" && extras+=("wingpanel (indicator)")

echo "dir:      $dir"
echo "toolkit:  $gtk"
echo "granite:  $granite"
echo "extras:   ${extras[*]:-none}"
for p in "gtk\+-3\.0" "gtk4" "granite" "granite-7" "libadwaita-1" "libhandy-1"; do
  line="$(show "dependency *\( *'$p'" || true)"
  [ -n "$line" ] && echo "  meson:  $line"
done
rt="$(grep -rhE "^runtime(-version)?:|\"runtime(-version)?\"" "$dir" --include='*.yml' --include='*.yaml' --include='*.json' 2>/dev/null | head -3 | tr '\n' ' ' || true)"
echo "runtime:  ${rt:-no manifest found}"
exit 0
