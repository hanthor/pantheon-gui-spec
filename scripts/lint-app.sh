#!/usr/bin/env bash
# Heuristic Pantheon lint for an app checkout. Greps; it cannot see intent.
# Usage: lint-app.sh [--strict] <checkout-dir>
# Exit: 0 no FAIL (WARN allowed; with --strict WARN also fails), 1 FAIL found, 2 usage.
# Levels: FAIL = violates a hard rule in this spec; WARN = smell to check by hand.
set -uo pipefail

strict=0
if [ "${1:-}" = "--strict" ]; then strict=1; shift; fi
dir="${1:-}"
if [ -z "$dir" ] || [ ! -d "$dir" ]; then
  echo "usage: $0 [--strict] <checkout-dir>" >&2
  exit 2
fi
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

fails=0
warns=0
fail() { echo "FAIL  $1"; fails=$((fails + 1)); }
warn() { echo "WARN  $1"; warns=$((warns + 1)); }
ok()   { echo "ok    $1"; }

# grep helper: first N hits as "file:line:text", restricted to source globs
src_grep() {
  grep -rnE "$1" "$dir" --include='*.vala' --include='*.vapi' --include='*.ui' --include='*.blp' \
    --exclude-dir=build --exclude-dir=.git --exclude-dir=subprojects 2>/dev/null | head -"${2:-3}"
}
report_hits() { # level, message, pattern
  local hits
  hits="$(src_grep "$3" 3)"
  if [ -n "$hits" ]; then
    "$1" "$2"
    echo "$hits" | sed -e "s#^$dir/##" -e 's/^/        /' | cut -c1-170
  else
    ok "$2 (none)"
  fi
}

# ---- toolkit -----------------------------------------------------------
meson_files=()
while IFS= read -r f; do meson_files+=("$f"); done < <(find "$dir" -name meson.build -not -path '*/build/*' -not -path '*/subprojects/*')
gtk=none
if [ "${#meson_files[@]}" -eq 0 ]; then
  fail "no meson.build (Pantheon apps build with Meson)"
else
  if grep -hq "gtk+-3.0" "${meson_files[@]}"; then gtk=3; fi
  if grep -hqE "dependency *\( *'gtk4'" "${meson_files[@]}"; then gtk=4; fi
  echo "info  toolkit: GTK$gtk"
  if [ "$gtk" = 4 ] && ! grep -hqE "'granite-7'|'granite-9'" "${meson_files[@]}"; then
    warn "GTK4 app without granite-7 dependency (Granite 7 is the GTK4 library in runtime 9.1)"
  fi
  if grep -hq "'granite-9'" "${meson_files[@]}"; then
    warn "depends on granite-9 (Granite main): it is not in the elementary runtime 9.1 and no audited app uses it"
  fi
  if [ "$gtk" = 4 ] && grep -hq "libhandy-1" "${meson_files[@]}"; then
    warn "libhandy-1 in a GTK4 app (use Gtk/Adw widgets)"
  fi
  if ! grep -rhq "i18n" "${meson_files[@]}"; then warn "no i18n usage in meson.build (translations)"; fi
fi

# ---- GTK4 source rules -----------------------------------------------
if [ "$gtk" = 4 ]; then
  report_hits warn "deprecated Granite.STYLE_CLASS_* constants (use Granite.CssClass.* / add_css_class)" \
    'Granite\.STYLE_CLASS_(H[1-4]_LABEL|ACCENT|CARD|CHECKERBOARD|DESTRUCTIVE|ERROR|SUCCESS|WARNING|SUGGESTED|DIM|SMALL|MONOSPACE|BACK_BUTTON|KEYCAP|MODE_SWITCH|RICH_LIST|CIRCULAR|ROUNDED)'
  report_hits fail "GTK3 API in a GTK4 project: Gtk.STYLE_CLASS_*, show_all, get_style_context" \
    'Gtk\.STYLE_CLASS_|\.show_all *\(|get_style_context *\(\)'
  report_hits fail "dialog.run () does not exist in GTK4 (use present () + response)" '(dialog|dlg|chooser|Dialog)[A-Za-z_]*\.run *\(\)'
  report_hits warn "GTK3 container API in GTK4 project (pack_start on Box, .add (child))" 'Box[^;]*\.pack_(start|end) *\(|\.add *\((new |[a-z_]+\))'
  report_hits warn "Granite.Widgets.* does not exist in Granite 7+" 'Granite\.Widgets\.'
  report_hits warn "removed/legacy: Granite.ModeButton, SettingsSidebar, SimpleSettingsPage" 'Granite\.(ModeButton|SettingsSidebar|SimpleSettingsPage|SettingsPage)'
fi
report_hits warn "hard-coded hex color in source (use palette via CSS named colors, tokens/palette.md)" '#[0-9a-fA-F]{6}\b'
report_hits warn "three ASCII dots in a _() string (HIG uses the single character ellipsis)" '_\("[^"]*\.\.\."'
report_hits warn "hamburger-style menu icon names (heuristic; elementary icons 9.0.0 have no hamburger: open-menu-symbolic is a gear and application-menu-symbolic is an alias of it, skills/header-bar-menus)" '"(open-menu-hamburger|view-list-bullet)[a-z-]*"'

# Core-app house style (reference/core-app-conventions.md): 18 first-party repos use 12/6/3 (24/18/9 rarely) and never 8 or 16
# (one 32) as literal margin or box spacing; they use theme classes instead of CSS font sizes and no hex colours in app CSS.
report_hits warn "literal margin/spacing 8, 16 or 32 (8px-grid smell; first-party apps use 12/6/3/24, tokens/spacing.md)" \
  '(margin_(top|bottom|start|end)|[a-z_]*spacing|border_width) *[:=] *(8|16|32)\b|Gtk\.Box *\([A-Za-z_.]+, *(8|16|32)\)'
css_grep() { # pattern, max hits
  grep -rnE "$1" "$dir" --include='*.css' --include='*.scss' \
    --exclude-dir=build --exclude-dir=.git --exclude-dir=subprojects 2>/dev/null | head -"${2:-3}"
}
css_report() { # level, message, pattern
  local hits
  hits="$(css_grep "$3" 3)"
  if [ -n "$hits" ]; then
    "$1" "$2"
    echo "$hits" | sed -e "s#^$dir/##" -e 's/^/        /' | cut -c1-170
  else
    ok "$2 (none)"
  fi
}
css_report warn "font-size in px/pt in app CSS (use title-N / Granite.CssClass.SMALL / dim-label; core apps use no px/pt sizes, tokens/typography.md)" 'font-size *: *[0-9.]+(px|pt)'
css_report warn "hard-coded hex color in app CSS (use @accent_color, @fg_color, palette @define-colors, tokens/palette.md)" '#[0-9a-fA-F]{6}\b'

# Granite.init order
if grep -rqE "Granite\.init *\(" "$dir" --include='*.vala' --exclude-dir=build 2>/dev/null; then
  ok "Granite.init () present"
else
  [ "$gtk" = 4 ] && warn "no Granite.init () call (dark style/accent/Application.css will not apply)"
fi
# user-visible strings not wrapped in _() (labels/titles)
hits="$(grep -rnE '(label|title|tooltip_text|text) *= *"[A-Z][a-z]+[^"]*"' "$dir" --include='*.vala' --exclude-dir=build 2>/dev/null | grep -v '_(' | head -3)"
if [ -n "$hits" ]; then
  warn "string literal assigned to label/title/tooltip without _()"
  echo "$hits" | sed -e "s#^$dir/##" -e 's/^/        /' | cut -c1-170
fi

# ---- data files --------------------------------------------------------
mi="$(find "$dir" \( -name '*.metainfo.xml*' -o -name '*.appdata.xml*' \) -not -path '*/build/*' | head -1)"
if [ -z "$mi" ]; then
  warn "no metainfo file (AppCenter needs one; plugs/indicators use type=\"addon\")"
else
  echo "info  metainfo: ${mi#"$dir"/}"
  grep -q "<developer" "$mi" || fail "metainfo missing <developer> (AppCenter requirement)"
  grep -q "<content_rating" "$mi" || warn "metainfo missing <content_rating> (OARS)"
  grep -q "<screenshot" "$mi" || warn "metainfo missing <screenshot> (AppCenter requirement for apps)"
  grep -q "<release " "$mi" || warn "metainfo has no <release> entries"
  grep -q "<translation" "$mi" || warn "metainfo has no <translation type=\"gettext\"> element"
fi
if [ "${#meson_files[@]}" -gt 0 ] && command -v desktop-file-validate >/dev/null 2>&1; then
  while IFS= read -r d; do
    case "$d" in *.in) continue ;; esac
    desktop-file-validate "$d" >/dev/null 2>&1 || warn "desktop-file-validate complains about ${d#"$dir"/}"
  done < <(find "$dir" -name '*.desktop' -not -path '*/build/*')
fi
if [ -f "$dir/po/POTFILES" ]; then
  missing=0
  while IFS= read -r line; do
    case "$line" in ''|'#'*) continue ;; esac
    [ -e "$dir/$line" ] || { warn "po/POTFILES lists missing file: $line"; missing=1; break; }
  done < "$dir/po/POTFILES"
  [ "$missing" = 0 ] && ok "po/POTFILES entries exist"
elif [ -d "$dir/po" ]; then
  warn "po/ without POTFILES"
fi

# ---- flatpak manifest --------------------------------------------------
man=""
while IFS= read -r cand; do
  if grep -qE '^(app-id|id):|"app-id"' "$cand" 2>/dev/null && grep -q 'runtime' "$cand"; then man="$cand"; break; fi
done < <(find "$dir" -maxdepth 2 \( -name '*.yml' -o -name '*.yaml' -o -name '*.json' \) -not -path '*/.github/*' 2>/dev/null)
if [ -z "$man" ]; then
  warn "no Flatpak manifest in repo (AppCenter needs one in the reviewed source; some first-party repos keep it elsewhere)"
else
  echo "info  manifest: ${man#"$dir"/}"
  grep -qE "io\.elementary\.(Platform|Sdk)" "$man" || fail "manifest does not use the io.elementary.Platform/Sdk runtime"
  grep -qE "(\\\$|\"?)(runtime-version)\"?: *'?\"?9\.1" "$man" || warn "runtime-version is not 9.1 (the runtime built at the audit date)"
  grep -qE -- "--filesystem=(host|home)|--device=all" "$man" && warn "broad Flatpak permission (host/home/device=all): justify and prefer portals"
fi

# ---- icons -------------------------------------------------------------
if [ -f "$here/../reference/icon-names.txt" ]; then
  out="$(bash "$here/check-icons.sh" "$dir" 2>/dev/null | grep -c '^unverified' || true)"
  if [ "${out:-0}" -gt 0 ]; then warn "$out icon name(s) not in the elementary catalog (run scripts/check-icons.sh)"; else ok "icon names in catalog"; fi
fi

# ---- generated-AI policy reminder -------------------------------------
echo "info  AppCenter hard requirement: \"Your app must not include AI generated content, including, but not limited to, code, packaging, documentation, and artworks.\" (docs.elementary.io/develop/appcenter/publishing-requirements; exact scope in skills/appcenter-metainfo)"

echo "---"
echo "summary: $fails FAIL, $warns WARN"
if [ "$fails" -gt 0 ]; then exit 1; fi
if [ "$strict" = 1 ] && [ "$warns" -gt 0 ]; then exit 1; fi
exit 0
