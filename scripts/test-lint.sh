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
expect "AI policy line is the exact wording" "must not include AI generated content, including, but not limited to, code, packaging, documentation, and artworks"
refute "application-menu-symbolic is an alias of the gear, not a hamburger" "application-menu"
if bash scripts/lint-app.sh templates/vala-gtk4 2>&1 | grep -qE '^(WARN|FAIL)'; then echo "ERROR template produces WARN/FAIL"; errors=$((errors + 1)); else echo "ok    template is clean"; fi
if [ "$errors" -gt 0 ]; then echo "$errors problem(s)"; exit 1; fi
echo "lint tests pass"
