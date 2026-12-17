#!/usr/bin/env bash
# Assert that lint-app.sh reports the expected findings on the bad fixture and stays quiet on the template.
# Usage: test-lint.sh   (exit 1 on any mismatch)
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$here" || exit 2
errors=0
out="$(bash scripts/lint-app.sh scripts/fixtures/bad-app 2>&1 || true)"
expect() { # description, fixed-string that must appear
  if printf '%s\n' "$out" | grep -qF -- "$2"; then echo "ok    $1"; else echo "ERROR lint did not report: $1"; errors=$((errors + 1)); fi
}
refute() { # description, fixed-string that must not appear in a WARN/FAIL line
  if printf '%s\n' "$out" | grep -E '^(WARN|FAIL)' | grep -qF -- "$2"; then echo "ERROR lint wrongly flagged: $1"; errors=$((errors + 1)); else echo "ok    $1"; fi
}
expect "8/16/32 literal spacing" "literal margin/spacing 8, 16 or 32"
expect "px font-size in CSS" "font-size in px/pt in app CSS"
expect "hex colour in CSS" "hard-coded hex color in app CSS"
expect "dialog.run in GTK4" "dialog.run () does not exist in GTK4"
expect "po/ with neither POTFILES nor .pot is still flagged" "po/ without POTFILES or a .pot template"
expect "AI policy line is the exact wording" "must not include AI generated content, including, but not limited to, code, packaging, documentation, and artworks"
refute "application-menu-symbolic is an alias of the gear, not a hamburger" "application-menu"
# ---- Python (no meson.build): the checks must not be vacuous ----------------
pyout="$(bash scripts/lint-app.sh scripts/fixtures/bad-py-app 2>&1 || true)"
pyexpect() { # description, fixed-string that must appear in the Python-fixture output
  if printf '%s\n' "$pyout" | grep -qF -- "$2"; then echo "ok    py: $1"; else echo "ERROR py lint did not report: $1"; errors=$((errors + 1)); fi
}
pyexpect "GTK4 detected from gi.require_version without meson" "toolkit: GTK4 (detected from"
pyexpect "dlg.run ()" "[dialog-run]"
pyexpect "get_style_context / show_all" "[gtk3-api]"
pyexpect "Granite.STYLE_CLASS_*" "[granite-style-class]"
pyexpect "pack_start" "[gtk3-pack]"
pyexpect "Gtk.MessageDialog" "[gtk-message-dialog]"
pyexpect "hex colour in a Python string" "[hex-color-src]"
pyexpect "hamburger icon name" "[hamburger-icon]"
pyexpect "spacing=16 / set_margin_top(8) / margin_start=32 (3 hits)" "[spacing-literal] literal margin/spacing 8, 16 or 32 (8px-grid smell; first-party apps use 12/6/3/24, tokens/spacing.md) (3 hit(s))"
pyexpect "font-size px inside a CSS string" "[css-font-px]"
pyexpect "three dots in _()" "[i18n-ellipsis]"
pyexpect "untranslated label=" "[i18n-wrap]"
pyexpect "missing Granite.init () in Python" "WARN  [granite-init]"
pyexpect "css rule with no css files says n/a, not ok" "n/a   [hex-color-css]"
pyexpect ".pot-based po/ is accepted" "po/ has a .pot template"
if printf '%s\n' "$pyout" | grep -E '^(ok|WARN|FAIL)' | grep -F "[po-" | grep -qv '^ok'; then echo "ERROR po/ with a .pot flagged"; errors=$((errors + 1)); else echo "ok    py: no 'po/ without POTFILES' false positive"; fi
# a scan that saw no files of its languages must say n/a
empty="$(mktemp -d)"; echo hi > "$empty/README"
if bash scripts/lint-app.sh "$empty" 2>&1 | grep -E '^ok +\[(hex-color-src|spacing-literal|i18n-ellipsis)\]' | grep -q .; then
  echo "ERROR a check that scanned zero files printed ok"; errors=$((errors + 1)); else echo "ok    zero-file scan prints n/a, not ok"; fi
rm -rf "$empty"
# documented exceptions and lint-ignore
goodout="$(bash scripts/lint-app.sh scripts/fixtures/good-py-app 2>&1)"; goodrc=$?
if [ "$goodrc" = 0 ] && printf '%s\n' "$goodout" | grep -qF "exception: not an AppCenter app: ships on org.gnome.Platform"; then echo "ok    good Python app passes; exception reason is printed"; else echo "ERROR good-py-app (exit $goodrc) or exception reason missing"; errors=$((errors + 1)); fi
if printf '%s\n' "$goodout" | grep -qF "[spacing-literal] 1 hit(s) suppressed by lint-ignore" && printf '%s\n' "$goodout" | grep -qF "[hex-color-src] 1 hit(s) suppressed"; then echo "ok    lint-ignore works on the same line and on the previous line"; else echo "ERROR lint-ignore not honoured"; errors=$((errors + 1)); fi
noreason="$(bash scripts/lint-app.sh --allow runtime-platform= scripts/fixtures/bad-app 2>&1 || true)"
if printf '%s\n' "$noreason" | grep -qF "[exception-no-reason]" && printf '%s\n' "$noreason" | grep -qF "FAIL  [runtime-platform]"; then echo "ok    exception without a reason is a FAIL and is not applied"; else echo "ERROR reasonless exception was accepted"; errors=$((errors + 1)); fi
withflag="$(bash scripts/lint-app.sh --allow "runtime-platform=third-party app on org.gnome.Platform" scripts/fixtures/bad-app 2>&1 || true)"
if printf '%s\n' "$withflag" | grep -qF "exception: third-party app on org.gnome.Platform" && ! printf '%s\n' "$withflag" | grep -qF "FAIL  [runtime-platform]"; then echo "ok    --allow RULE=REASON prints the reason and downgrades the rule"; else echo "ERROR --allow not applied"; errors=$((errors + 1)); fi
if bash scripts/lint-app.sh templates/vala-gtk4 2>&1 | grep -qE '^(WARN|FAIL)'; then echo "ERROR template produces WARN/FAIL"; errors=$((errors + 1)); else echo "ok    template is clean"; fi
# new-app.sh, check-icons.sh, validate-spec.sh, counts.sh and gen-index.sh have no CI test step of their own: run their tests here
if ! bash scripts/test-scaffold.sh; then errors=$((errors + 1)); fi
if ! bash scripts/test-spec-scripts.sh; then errors=$((errors + 1)); fi
if [ "$errors" -gt 0 ]; then echo "$errors problem(s)"; exit 1; fi
echo "lint tests pass"
