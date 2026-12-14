#!/usr/bin/env bash
# Heuristic Pantheon lint for an app checkout. Greps; it cannot see intent.
# Usage: lint-app.sh [--strict] <checkout-dir>
# Exit: 0 no FAIL (WARN allowed; with --strict WARN also fails), 1 FAIL found, 2 usage.
# Levels: FAIL = violates a hard rule in this spec; WARN = smell to check by hand.
set -uo pipefail

strict=0
allow_flags=()
while [ $# -gt 0 ]; do
  case "$1" in
    --strict) strict=1; shift ;;
    --allow) [ $# -ge 2 ] || { echo "--allow needs RULE=REASON" >&2; exit 2; }; allow_flags+=("$2"); shift 2 ;;
    --allow=*) allow_flags+=("${1#--allow=}"); shift ;;
    *) break ;;
  esac
done
dir="${1:-}"
if [ -z "$dir" ] || [ ! -d "$dir" ]; then
  cat >&2 <<'USAGE'
usage: lint-app.sh [--strict] [--allow RULE=REASON]... <checkout-dir>
  Rule ids are printed in [brackets] on every line.
  Suppress one hit:   a comment `lint-ignore: <rule>[, <rule>]` on the same or the previous line
                      (any comment style: #, //, /* */, <!-- -->); optional ` -- reason` after the ids.
  Documented repo-level exception: `--allow RULE=REASON`, or <checkout-dir>/.pantheon-lint.toml:
                      [[exception]]
                      rule = "runtime-platform"
                      reason = "not an AppCenter app; ships on org.gnome.Platform"
  The reason is mandatory and is printed in the output; an exception without one is a FAIL and is not applied.
USAGE
  exit 2
fi
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

fails=0
warns=0
excs=0
declare -A EXC=()

# ---- documented exceptions (flags and .pantheon-lint.toml) -------------
add_exception() { # rule, reason, origin
  local rule="$1" reason="$2"
  reason="${reason#"${reason%%[![:space:]]*}"}"; reason="${reason%"${reason##*[![:space:]]}"}"
  if [ -z "$reason" ] || [ "$rule" = "exception-no-reason" ]; then
    echo "FAIL  [exception-no-reason] exception for '$rule' ($3) has no reason; a reason string is mandatory, so it is not applied"
    fails=$((fails + 1))
  else
    EXC[$rule]="$reason"
    echo "info  documented exception [$rule]: $reason"
  fi
}
if [ -f "$dir/.pantheon-lint.toml" ]; then
  while IFS=$'\t' read -r r why; do
    [ -n "$r" ] && add_exception "$r" "$why" ".pantheon-lint.toml"
  done < <(awk '
    function flush() { if (inblk && rule != "") print rule "\t" reason; rule = ""; reason = "" }
    /^[[:space:]]*\[\[exception\]\]/ { flush(); inblk = 1; next }
    /^[[:space:]]*\[/ { flush(); inblk = 0; next }
    inblk && /^[[:space:]]*rule[[:space:]]*=/   { v = $0; sub(/^[^=]*=[[:space:]]*/, "", v); gsub(/^["\047]|["\047][[:space:]]*(#.*)?$/, "", v); rule = v }
    inblk && /^[[:space:]]*reason[[:space:]]*=/ { v = $0; sub(/^[^=]*=[[:space:]]*/, "", v); gsub(/^["\047]|["\047][[:space:]]*(#.*)?$/, "", v); reason = v }
    END { flush() }' "$dir/.pantheon-lint.toml")
fi
for a in "${allow_flags[@]+"${allow_flags[@]}"}"; do
  case "$a" in
    *=*) add_exception "${a%%=*}" "${a#*=}" "--allow" ;;
    *) add_exception "$a" "" "--allow" ;;
  esac
done

# emit LEVEL ID MSG: print the finding unless a documented exception covers ID. Returns 1 when excepted.
emit() {
  local level="$1" id="$2" msg="$3"
  if [ -n "${EXC[$id]+x}" ]; then
    echo "exc   [$id] $msg"
    echo "        exception: ${EXC[$id]}"
    excs=$((excs + 1))
    return 1
  fi
  if [ "$level" = FAIL ]; then fails=$((fails + 1)); else warns=$((warns + 1)); fi
  echo "$level  [$id] $msg"
}
fail() { emit FAIL "$1" "$2"; }   # id, message
warn() { emit WARN "$1" "$2"; }
ok()   { echo "ok    $1"; }

# ---- source files per language ----------------------------------------
# Test directories (tests/, test/) are not scanned: they hold deliberately bad snippets.
# Languages: vala (vala, vapi), ui (ui, blp), py, js (js, mjs, ts), rs, css (css, scss).
declare -A FILES=()
lang_files() { # lang -> newline list of files
  local pats=()
  case "$1" in
    vala) pats=(-name '*.vala' -o -name '*.vapi') ;;
    ui)   pats=(-name '*.ui' -o -name '*.blp') ;;
    py)   pats=(-name '*.py') ;;
    js)   pats=(-name '*.js' -o -name '*.mjs' -o -name '*.ts') ;;
    rs)   pats=(-name '*.rs') ;;
    css)  pats=(-name '*.css' -o -name '*.scss') ;;
  esac
  find "$dir" \( -name build -o -name .git -o -name subprojects -o -name node_modules -o -name target \
    -o -name __pycache__ -o -name .venv -o -name .ruff_cache -o -name tests -o -name test \) -prune -o -type f \( "${pats[@]}" \) -print 2>/dev/null | sort
}
for l in vala ui py js rs css; do FILES[$l]="$(lang_files "$l")"; done
files_of() { # comma-separated langs -> newline list
  local l out=""
  for l in ${1//,/ }; do [ -n "${FILES[$l]}" ] && out+="${FILES[$l]}"$'\n'; done
  printf '%s' "$out"
}

# lint-ignore: <rule> on the same or the previous line suppresses one hit.
ignored() { # text id
  case "$1" in *lint-ignore:*) ;; *) return 1 ;; esac
  local rest="${1#*lint-ignore:}" t
  rest="${rest%%\*/*}"; rest="${rest%%-->*}"; rest="${rest%% -- *}"; rest="${rest//,/ }"
  for t in $rest; do [ "$t" = "$2" ] && return 0; done
  return 1
}

# check LEVEL ID MESSAGE LANGS PATTERN [DROP-REGEX]: grep LANGS for PATTERN, report count and first hits.
# A check whose LANGS matched zero files prints "n/a (no <langs> files)" instead of "ok": it looked at nothing.
check() {
  local level="$1" id="$2" msg="$3" langs="$4" pat="$5" drop="${6:-}"
  local files hits kept="" suppressed=0 h file rest ln prev n
  files="$(files_of "$langs")"
  if [ -z "$files" ]; then
    echo "n/a   [$id] $msg (no ${langs//,/\/} files)"
    return
  fi
  hits="$(printf '%s' "$files" | xargs -r -d '\n' grep -nE -- "$pat" /dev/null 2>/dev/null)"
  if [ -n "$hits" ] && [ -n "$drop" ]; then hits="$(printf '%s\n' "$hits" | grep -vE -- "$drop")"; fi
  n=0
  while IFS= read -r h; do
    [ -z "$h" ] && continue
    file="${h%%:*}"; rest="${h#*:}"; ln="${rest%%:*}"
    # a hit on a pure comment line is not code
    case "$file" in
      *.py) [[ "${rest#*:}" =~ ^[[:space:]]*# ]] && continue ;;
      *.vala|*.vapi|*.js|*.mjs|*.ts|*.rs) [[ "${rest#*:}" =~ ^[[:space:]]*(//|\*|/\*) ]] && continue ;;
    esac
    if ignored "${rest#*:}" "$id"; then suppressed=$((suppressed + 1)); continue; fi
    if [ "$ln" -gt 1 ] 2>/dev/null; then
      prev="$(sed -n "$((ln - 1))p" "$file" 2>/dev/null)"
      if ignored "$prev" "$id"; then suppressed=$((suppressed + 1)); continue; fi
    fi
    n=$((n + 1))
    [ "$n" -le 3 ] && kept+="$h"$'\n'
  done <<< "$hits"
  [ "$suppressed" -gt 0 ] && echo "info  [$id] $suppressed hit(s) suppressed by lint-ignore"
  if [ "$n" -gt 0 ]; then
    if "$level" "$id" "$msg ($n hit(s))"; then
      printf '%s' "$kept" | sed -e "s#^$dir/##" -e 's/^/        /' | cut -c1-170
    fi
  else
    ok "[$id] $msg (none)"
  fi
}

# ---- toolkit -----------------------------------------------------------
meson_files=()
while IFS= read -r f; do meson_files+=("$f"); done < <(find "$dir" -name meson.build -not -path '*/build/*' -not -path '*/subprojects/*')
gtk=none
granite_dep=0
if [ "${#meson_files[@]}" -eq 0 ]; then
  fail no-meson "no meson.build (Pantheon apps build with Meson)"
else
  if grep -hq "gtk+-3.0" "${meson_files[@]}"; then gtk=3; fi
  if grep -hqE "dependency *\( *'gtk4'" "${meson_files[@]}"; then gtk=4; fi
  if grep -hqE "'granite-7'|'granite-9'" "${meson_files[@]}"; then granite_dep=1; fi
  if grep -hq "'granite-9'" "${meson_files[@]}"; then
    warn granite-9 "depends on granite-9 (Granite main): it is not in the elementary runtime 9.1 and no audited app uses it"
  fi
  if [ "$gtk" = 4 ] && grep -hq "libhandy-1" "${meson_files[@]}"; then
    warn libhandy-gtk4 "libhandy-1 in a GTK4 app (use Gtk/Adw widgets)"
  fi
  if ! grep -rhq "i18n" "${meson_files[@]}"; then warn i18n-meson "no i18n usage in meson.build (translations)"; fi
fi
# No meson dependency line (or no meson.build): detect the toolkit from what the sources import.
detected=""
if [ "$gtk" = none ]; then
  has() { # langs, ERE: any file matches
    local f; f="$(files_of "$1")"
    [ -n "$f" ] && printf '%s' "$f" | xargs -r -d '\n' grep -qE -- "$2" 2>/dev/null
  }
  if has py "require_version *\( *[\"']Gtk[\"'], *[\"']4" || has js "gi://Gtk\?version=4|versions\.Gtk *= *['\"]4" \
     || has ui "<requires lib=\"gtk\" version=\"4" || has ui "using Gtk 4" \
     || grep -rqE "^ *gtk4 *=|\"gtk4\"" "$dir/Cargo.toml" 2>/dev/null; then
    gtk=4; detected="python/js/rust imports or ui files"
  elif has py "require_version *\( *[\"']Gtk[\"'], *[\"']3" || has js "gi://Gtk\?version=3|versions\.Gtk *= *['\"]3" \
     || has ui "<requires lib=\"gtk\+\" version=\"3"; then
    gtk=3; detected="python/js imports or ui files"
  fi
fi
if [ "$gtk" = none ]; then echo "info  toolkit: not detected (no gtk dependency in meson.build, no Gtk 3/4 import found)"
else echo "info  toolkit: GTK$gtk${detected:+ (detected from $detected, not from meson.build)}"; fi
if [ "$gtk" = 4 ]; then
  has2() { local f; f="$(files_of py,js)"; [ -n "$f" ] && printf '%s' "$f" | xargs -r -d '\n' grep -qE -- "$1" 2>/dev/null; }
  if has2 "require_version *\( *[\"']Granite[\"'], *[\"']7|gi://Granite\?version=7"; then granite_dep=1; fi
  if [ "$granite_dep" = 0 ]; then
    warn granite-7-dep "GTK4 app without granite-7 dependency (Granite 7 is the GTK4 library in runtime 9.1)"
  fi
fi

# ---- GTK4 source rules (every language that has an equivalent) -------------
ALLSRC=vala,ui,py,js,rs
if [ "$gtk" = 4 ]; then
  check warn granite-style-class "deprecated Granite.STYLE_CLASS_* constants (use Granite.CssClass.* / add_css_class; Python: Granite.CSS_CLASS_*, unverified)" $ALLSRC \
    'Granite\.STYLE_CLASS_(H[1-4]_LABEL|ACCENT|CARD|CHECKERBOARD|DESTRUCTIVE|ERROR|SUCCESS|WARNING|SUGGESTED|DIM|SMALL|MONOSPACE|BACK_BUTTON|KEYCAP|MODE_SWITCH|RICH_LIST|CIRCULAR|ROUNDED)'
  check fail gtk3-api "GTK3 API in a GTK4 project: Gtk.STYLE_CLASS_*, show_all, get_style_context" $ALLSRC \
    'Gtk\.STYLE_CLASS_|\.show_all *\(|get_style_context *\(\)'
  check fail dialog-run "dialog.run () does not exist in GTK4 (use present () + response)" $ALLSRC '(dialog|dlg|chooser|Dialog)[A-Za-z_]*\.run *\(\)'
  check warn gtk-message-dialog "Gtk.MessageDialog is deprecated since GTK 4.10 (use Granite.MessageDialog, skills/dialogs-feedback)" $ALLSRC 'Gtk\.MessageDialog\b'
  check warn gtk3-pack "GTK3 container API in GTK4 project: Box.pack_start / pack_end (HeaderBar.pack_start is fine)" $ALLSRC 'Box[^;]*\.pack_(start|end) *\(|[a-z_]*box[a-z_]*\.pack_(start|end) *\('
  check warn gtk3-add "GTK3 container API in GTK4 project: .add (child) on a container" vala '\.add *\((new |[a-z_]+\))'
  check warn granite-widgets "Granite.Widgets.* does not exist in Granite 7+" $ALLSRC 'Granite\.Widgets\.'
  check warn granite-legacy "removed/legacy: Granite.ModeButton, SettingsSidebar, SimpleSettingsPage" $ALLSRC 'Granite\.(ModeButton|SettingsSidebar|SimpleSettingsPage|SettingsPage)'
fi
check warn hex-color-src "hard-coded hex color in source (use palette via CSS named colors, tokens/palette.md)" $ALLSRC '#[0-9a-fA-F]{6}\b'
check warn i18n-ellipsis "three ASCII dots in a translated string (HIG uses the single character ellipsis)" vala,ui,py,js,rs '(_|gettext|N_|C_)\([^)]*"[^"]*\.\.\."|(_|gettext|N_)\('"'"'[^'"'"']*\.\.\.'
check warn hamburger-icon "hamburger-style menu icon names (heuristic; elementary icons 9.0.0 have no hamburger: open-menu-symbolic is a gear and application-menu-symbolic is an alias of it, skills/header-bar-menus)" $ALLSRC '["'"'"'](open-menu-hamburger|view-list-bullet)[a-z-]*["'"'"']'

# Core-app house style (reference/core-app-conventions.md): 18 first-party repos use 12/6/3 (24/18/9 rarely) and never 8 or 16
# (one 32) as literal margin or box spacing; they use theme classes instead of CSS font sizes and no hex colours in app CSS.
check warn spacing-literal "literal margin/spacing 8, 16 or 32 (8px-grid smell; first-party apps use 12/6/3/24, tokens/spacing.md)" $ALLSRC \
  '(margin(_(top|bottom|start|end))?|[a-z_]*spacing|border_width) *[:=] *(8|16|32)\b|(Gtk\.Box|Granite\.Box) *\([A-Za-z_.]+, *(8|16|32)\)|set_(margin(_(top|bottom|start|end))?|[a-z_]*spacing|border_width) *\( *(8|16|32)\)|\.(margin(_(top|bottom|start|end))?|[a-z_]*spacing)\( *(8|16|32)\)'
check warn css-font-px "font-size in px/pt in app CSS or CSS strings (use title-N / Granite.CssClass.SMALL / dim-label; core apps use no px/pt sizes, tokens/typography.md)" css,vala,py,js,rs 'font-size *: *[0-9.]+(px|pt)'
check warn hex-color-css "hard-coded hex color in app CSS (use @accent_color, @fg_color, palette @define-colors, tokens/palette.md)" css '#[0-9a-fA-F]{6}\b'

# Granite.init: Vala and Python. Python apps import Granite through GI and must call Granite.init () themselves.
# Source-verified (granite tags 7.4.0 and 7.9.0, lib/Init.vala): Granite.init () is a plain function, [Version (since = "7.2.0")];
# it loads Granite.css and the app's Application.css (7.4: register_display; 7.9: StyleManager.init_for_display), the icon resource path and gettext.
# Unverified: running it from PyGObject (no Granite typelib on the audit host).
if [ "$gtk" = 4 ]; then
  vf="$(files_of vala)"; pf="$(files_of py)"
  pyg=""; [ -n "$pf" ] && pyg="$(printf '%s' "$pf" | xargs -r -d '\n' grep -lE "require_version *\( *[\"']Granite[\"']" 2>/dev/null)"
  if [ -z "$vf" ] && [ -z "$pyg" ]; then
    echo "n/a   [granite-init] Granite.init () call (no vala files and no Python file imports Granite)"
  elif { [ -n "$vf" ] && printf '%s' "$vf" | xargs -r -d '\n' grep -qE 'Granite\.init *\(' 2>/dev/null; } \
    || { [ -n "$pyg" ] && printf '%s' "$pyg" | xargs -r -d '\n' grep -qE '^[^#]*Granite\.init *\(' 2>/dev/null; }; then
    ok "[granite-init] Granite.init () present"
  else
    warn granite-init "no Granite.init () call (dark style/accent/Application.css will not apply)"
  fi
fi
# user-visible strings not wrapped in _() (labels/titles)
check warn i18n-wrap "string literal given to a label/title/tooltip/button without _()" vala,py \
  '(label|title|tooltip_text|text|primary_text|secondary_text) *= *["'"'"'][A-Z][a-z]+|set_(label|title|tooltip_text|text|markup) *\( *["'"'"'][A-Z][a-z]+|Gtk\.(Label|Button)(\.new(_with_label)?)? *\( *["'"'"'][A-Z][a-z]+' '_\(|gettext\(|N_\('

# ---- data files --------------------------------------------------------
mi="$(find "$dir" \( -name '*.metainfo.xml*' -o -name '*.appdata.xml*' \) -not -path '*/build/*' | head -1)"
if [ -z "$mi" ]; then
  warn metainfo-missing "no metainfo file (AppCenter needs one; plugs/indicators use type=\"addon\")"
else
  echo "info  metainfo: ${mi#"$dir"/}"
  grep -q "<developer" "$mi" || fail metainfo-developer "metainfo missing <developer> (AppCenter requirement)"
  grep -q "<content_rating" "$mi" || warn metainfo-content-rating "metainfo missing <content_rating> (OARS)"
  grep -q "<screenshot" "$mi" || warn metainfo-screenshot "metainfo missing <screenshot> (AppCenter requirement for apps)"
  grep -q "<release " "$mi" || warn metainfo-release "metainfo has no <release> entries"
  grep -q "<translation" "$mi" || warn metainfo-translation "metainfo has no <translation type=\"gettext\"> element"
fi
if [ "${#meson_files[@]}" -gt 0 ] && command -v desktop-file-validate >/dev/null 2>&1; then
  while IFS= read -r d; do
    case "$d" in *.in) continue ;; esac
    desktop-file-validate "$d" >/dev/null 2>&1 || warn desktop-validate "desktop-file-validate complains about ${d#"$dir"/}"
  done < <(find "$dir" -name '*.desktop' -not -path '*/build/*')
fi
# Translations: meson gettext apps list sources in po/POTFILES(.in); apps that run xgettext over Python (or ship
# a generated template) keep po/<domain>.pot instead, which is just as valid.
potlist=""
for c in "$dir/po/POTFILES" "$dir/po/POTFILES.in"; do [ -f "$c" ] && potlist="$c" && break; done
if [ -n "$potlist" ]; then
  missing=0
  while IFS= read -r line; do
    case "$line" in ''|'#'*|'[type:'*) continue ;; esac
    line="${line#'[encoding: UTF-8] '}"
    [ -e "$dir/$line" ] || [ -e "$dir/po/$line" ] || { warn potfiles-missing-file "${potlist#"$dir"/} lists missing file: $line"; missing=1; break; }
  done < "$potlist"
  [ "$missing" = 0 ] && ok "${potlist#"$dir"/} entries exist"
elif [ -d "$dir/po" ]; then
  if find "$dir/po" -maxdepth 1 -name '*.pot' | grep -q .; then
    ok "po/ has a .pot template (xgettext-based setup, no POTFILES needed)"
  else
    warn po-no-template "po/ without POTFILES or a .pot template"
  fi
fi

# ---- flatpak manifest --------------------------------------------------
man=""
while IFS= read -r cand; do
  if grep -qE '^(app-id|id):|"app-id"' "$cand" 2>/dev/null && grep -q 'runtime' "$cand"; then man="$cand"; break; fi
done < <(find "$dir" -maxdepth 2 \( -name '*.yml' -o -name '*.yaml' -o -name '*.json' \) -not -path '*/.github/*' 2>/dev/null)
if [ -z "$man" ]; then
  warn manifest-missing "no Flatpak manifest in repo (AppCenter needs one in the reviewed source; some first-party repos keep it elsewhere)"
else
  echo "info  manifest: ${man#"$dir"/}"
  grep -qE "io\.elementary\.(Platform|Sdk)" "$man" || fail runtime-platform "manifest does not use the io.elementary.Platform/Sdk runtime"
  grep -qE "(\\\$|\"?)(runtime-version)\"?: *'?\"?9\.1" "$man" || warn runtime-version "runtime-version is not 9.1 (the runtime built at the audit date)"
  grep -qE -- "--filesystem=(host|home)|--device=all" "$man" && warn broad-permission "broad Flatpak permission (host/home/device=all): justify and prefer portals"
fi

# ---- icons -------------------------------------------------------------
if [ -f "$here/../reference/icon-names.txt" ]; then
  out="$(bash "$here/check-icons.sh" "$dir" 2>/dev/null | grep -c '^unverified' || true)"
  if [ "${out:-0}" -gt 0 ]; then warn icon-names "$out icon name(s) not in the elementary catalog (run scripts/check-icons.sh)"; else ok "icon names in catalog"; fi
fi

# ---- generated-AI policy reminder -------------------------------------
echo "info  AppCenter hard requirement: \"Your app must not include AI generated content, including, but not limited to, code, packaging, documentation, and artworks.\" (docs.elementary.io/develop/appcenter/publishing-requirements; exact scope in skills/appcenter-metainfo)"

echo "---"
echo "summary: $fails FAIL, $warns WARN$([ "$excs" -gt 0 ] && echo ", $excs EXCEPTION(S) (documented, see above)")"
if [ "$fails" -gt 0 ]; then exit 1; fi
if [ "$strict" = 1 ] && [ "$warns" -gt 0 ]; then exit 1; fi
exit 0
