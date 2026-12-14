#!/usr/bin/env bash
# Assert the behaviour of new-app.sh (argument checks, renames, substitutions)
# and check-icons.sh (catalog lookup). Run by test-lint.sh, which CI runs.
# Usage: test-scaffold.sh   (exit 1 on any mismatch)
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$here" || exit 2
errors=0
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

check() { # description, command...  (passes when the command succeeds)
  local desc="$1"; shift
  if "$@"; then echo "ok    $desc"; else echo "ERROR $desc"; errors=$((errors + 1)); fi
}
not() { ! "$@"; }
has() { printf '%s\n' "$2" | grep -qF -- "$1"; }
# expect_rc description wanted-rc actual-rc
expect_rc() { check "$1 (exit $2)" test "$3" -eq "$2"; }

# ---- new-app.sh: argument validation ----------------------------------------
out="$(bash scripts/new-app.sh 2>&1)"; rc=$?
expect_rc "new-app: no arguments" 2 "$rc"
check "new-app: no arguments prints usage" has "usage:" "$out"
out="$(bash scripts/new-app.sh io.github.me.notes Notes 2>&1)"; rc=$?
expect_rc "new-app: missing target" 2 "$rc"
for bad in io.notes Io.github.me.notes io.github.me.1notes io-github.me.notes; do
  out="$(bash scripts/new-app.sh "$bad" Notes "$tmp/bad" 2>&1)"; rc=$?
  expect_rc "new-app: rejects app id $bad" 2 "$rc"
  check "new-app: bad id $bad creates nothing" test ! -e "$tmp/bad"
done
check "new-app: bad id explains the rule" has "reverse-DNS lowercase" "$out"
mkdir "$tmp/full"; : > "$tmp/full/keep"
out="$(bash scripts/new-app.sh io.github.me.notes Notes "$tmp/full" 2>&1)"; rc=$?
expect_rc "new-app: refuses a non-empty target" 2 "$rc"
check "new-app: non-empty target is left untouched" test "$(ls -A "$tmp/full")" = keep
mkdir "$tmp/empty"
bash scripts/new-app.sh io.github.me.notes Notes "$tmp/empty" >/dev/null 2>&1; rc=$?
expect_rc "new-app: accepts an existing empty target" 0 "$rc"

# ---- new-app.sh: a generated project ----------------------------------------
t="$tmp/notes"
out="$(bash scripts/new-app.sh io.github.me.notes "My Notes" "$t" 2>&1)"; rc=$?
expect_rc "new-app: scaffolds a project" 0 "$rc"
check "new-app: reports the app id" has "(app id io.github.me.notes)" "$out"
check "new-app: no template id left in any file" test -z "$(grep -rlI -e io.github.example.helloapp -e helloapp "$t")"
check "new-app: no template name left in any file" test -z "$(grep -rlI "Hello App" "$t")"
check "new-app: no template id left in any file name" test -z "$(find "$t" -name '*helloapp*')"
check "new-app: renames the desktop file" test -f "$t/data/io.github.me.notes.desktop.in"
check "new-app: renames the manifest" test -f "$t/io.github.me.notes.yml"
check "new-app: renames the gresource file" test -f "$t/data/io.github.me.notes.gresource.xml"
check "new-app: rewrites the gschema path" grep -qF 'path="/io/github/me/notes/"' "$t/data/io.github.me.notes.gschema.xml"
check "new-app: substitutes the display name" grep -qF "Name=My Notes" "$t/data/io.github.me.notes.desktop.in"
check "new-app: manifest module takes the last id segment" grep -qF "name: notes" "$t/io.github.me.notes.yml"
check "new-app: metainfo URLs point at OWNER/<short>" grep -qF "https://github.com/OWNER/notes" "$t/data/io.github.me.notes.metainfo.xml.in"
check "new-app: no example/ owner URL left" test -z "$(grep -rlI "github.com/example/" "$t")"
check "new-app: keeps the scaffold's own sources" test -f "$t/src/MainWindow.vala"
out="$(bash scripts/new-app.sh io.github.me.notes "My Notes" "$t" 2>&1)"; rc=$?
expect_rc "new-app: a second run into the same target is refused" 2 "$rc"
check "new-app: the scaffold still passes lint-app.sh without FAIL" test -z "$(bash scripts/lint-app.sh "$t" 2>&1 | grep -E '^FAIL')"

# ---- check-icons.sh ----------------------------------------------------------
out="$(bash scripts/check-icons.sh 2>&1)"; rc=$?
expect_rc "check-icons: no argument" 2 "$rc"
check "check-icons: no argument prints usage" has "usage:" "$out"
out="$(bash scripts/check-icons.sh "$tmp/does-not-exist" 2>&1)"; rc=$?
expect_rc "check-icons: a missing directory" 2 "$rc"

src="$tmp/icons"; mkdir "$src"
cat > "$src/a.vala" <<'VALA'
var a = new Gtk.Button.from_icon_name ("list-add-symbolic");
var b = new Gtk.Button.from_icon_name ("zz-not-an-icon-symbolic");
var c = new Gtk.Image () { icon_name = "io.github.me.notes" };
VALA
echo 'from_icon_name ("zz-ignored-extension")' > "$src/skipped.txt"
out="$(bash scripts/check-icons.sh "$src" 2>&1)"; rc=$?
expect_rc "check-icons: unverified names do not fail the run" 0 "$rc"
check "check-icons: reports a name missing from the catalog" has "unverified: zz-not-an-icon-symbolic" "$out"
check "check-icons: counts the unverified names" has "icons not in catalog: 1" "$out"
check "check-icons: a catalogued symbolic name is accepted" not has "list-add-symbolic" "$out"
cat > "$src/b.ui" <<'UI'
<property name="icon-name">zz-ui-missing</property>
<property name="icon-name">open-menu</property>
UI
out="$(bash scripts/check-icons.sh "$src" 2>&1)"
check "check-icons: reports a missing name in a .ui property" has "unverified: zz-ui-missing" "$out"
check "check-icons: a catalogued name in a .ui property is accepted" not has "open-menu" "$out"
check "check-icons: reverse-DNS app ids are skipped" not has "io.github.me.notes" "$out"
check "check-icons: files with other extensions are ignored" not has "zz-ignored-extension" "$out"
printf 'var a = new Gtk.Button.from_icon_name ("list-add-symbolic");\n' > "$src/a.vala"
rm "$src/b.ui"
out="$(bash scripts/check-icons.sh "$src" 2>&1)"
check "check-icons: a clean tree reports zero" has "icons not in catalog: 0" "$out"
# -symbolic is accepted when only the base name is catalogued, via the base-name fallback
fakeroot="$tmp/fake"; mkdir -p "$fakeroot/scripts" "$fakeroot/reference"
cp scripts/check-icons.sh "$fakeroot/scripts/"
printf 'only-base\n' > "$fakeroot/reference/icon-names.txt"
printf 'x = Gtk.Image.from_icon_name ("only-base-symbolic")\n' > "$src/a.vala"
out="$(bash "$fakeroot/scripts/check-icons.sh" "$src" 2>&1)"
check "check-icons: name-symbolic matches a catalogued base name" has "icons not in catalog: 0" "$out"
rm "$fakeroot/reference/icon-names.txt"
out="$(bash "$fakeroot/scripts/check-icons.sh" "$src" 2>&1)"; rc=$?
expect_rc "check-icons: a missing catalog" 2 "$rc"
check "check-icons: a missing catalog names the rebuild script" has "build-icon-catalog.sh" "$out"

if [ "$errors" -gt 0 ]; then echo "$errors problem(s)"; exit 1; fi
echo "scaffold tests pass"
