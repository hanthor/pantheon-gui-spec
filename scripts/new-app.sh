#!/usr/bin/env bash
# Create a new Pantheon GTK4 app from templates/vala-gtk4.
# Usage: new-app.sh <app-id> "<App Name>" <target-dir>
# Example: new-app.sh io.github.me.notes "Notes" ~/dev/notes
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tpl="$here/templates/vala-gtk4"
old_id="io.github.example.helloapp"
old_name="Hello App"

id="${1:-}"; name="${2:-}"; target="${3:-}"
if [ -z "$id" ] || [ -z "$name" ] || [ -z "$target" ]; then
  echo "usage: $0 <app-id> \"<App Name>\" <target-dir>" >&2
  exit 2
fi
if ! [[ "$id" =~ ^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*){2,}$ ]]; then
  echo "app-id must be reverse-DNS lowercase, at least 3 parts (e.g. io.github.me.notes)" >&2
  exit 2
fi
if [ -e "$target" ] && [ -n "$(ls -A "$target" 2>/dev/null)" ]; then
  echo "target $target exists and is not empty" >&2
  exit 2
fi

mkdir -p "$target"
cp -r "$tpl"/. "$target"/

# rename files containing the old id
while IFS= read -r f; do
  nf="$(dirname "$f")/$(basename "$f" | sed "s/$old_id/$id/g")"
  [ "$f" != "$nf" ] && mv "$f" "$nf"
done < <(find "$target" -depth -name "*$old_id*")

# rename the reverse-DNS path form (/io/github/example/helloapp/) and id/name inside files
path_old="/${old_id//./\/}/"
path_new="/${id//./\/}/"
while IFS= read -r f; do
  sed -i -e "s#$path_old#$path_new#g" -e "s#$old_id#$id#g" -e "s#$old_name#$name#g" "$f"
done < <(grep -rlI -e "$old_id" -e "$old_name" "$target" 2>/dev/null || true)

# placeholders that are not the app id: the manifest module name, and example
# repo URLs in the metainfo (point them at your own repository)
short="${id##*.}"
while IFS= read -r f; do
  sed -i -e "s#github.com/example/helloapp#github.com/OWNER/$short#g" \
         -e "s#/example/helloapp/#/OWNER/$short/#g" \
         -e "s#helloapp#$short#g" "$f"
done < <(grep -rlI "helloapp" "$target" 2>/dev/null || true)

echo "created $target (app id $id)"
echo "next: cd $target && meson setup build --prefix=/usr && ninja -C build   (needs granite-7 >= 7.7.0, gtk4 >= 4.10, valac)"
echo "note: replace OWNER in the URLs and edit the placeholder summary/description/screenshots/developer in data/*.metainfo.xml.in; AppCenter: your app must not include AI generated content (code, packaging, documentation, artworks); this scaffold is itself agent-authored, see skills/appcenter-metainfo"
