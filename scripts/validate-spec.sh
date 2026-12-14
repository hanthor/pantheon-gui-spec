#!/usr/bin/env bash
# Validate this spec repo: frontmatter, SKILL.md router size, internal links and backticked repo paths.
# Usage: validate-spec.sh   (exit 1 on any problem)
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$here" || exit 2
errors=0
err() { echo "ERROR $1"; errors=$((errors + 1)); }

fm() { awk -v k="$2" 'NR==1 && $0!="---" {exit} NR>1 && $0=="---" {exit} index($0,k": ")==1 {sub(k": ",""); print; exit}' "$1"; }

# frontmatter
check_fm() { # file expected-name-or-empty
  local f="$1" name desc
  [ "$(head -1 "$f")" = "---" ] || { err "$f: no frontmatter"; return; }
  name="$(fm "$f" name)"; desc="$(fm "$f" description)"
  [ -n "$name" ] || err "$f: missing name"
  [ -n "$desc" ] || err "$f: missing description"
  [ "${#desc}" -ge 40 ] || err "$f: description too short to trigger on"
  if [ -n "${2:-}" ] && [ "$name" != "$2" ]; then err "$f: name '$name' != '$2'"; fi
}
check_fm SKILL.md ""
for f in skills/*/SKILL.md; do check_fm "$f" "$(basename "$(dirname "$f")")"; done
for f in components/*.md; do check_fm "$f" "component-$(basename "$f" .md)"; done
for f in tokens/*.md; do check_fm "$f" ""; done

# router size
lines="$(wc -l < SKILL.md | tr -d ' ')"
[ "$lines" -le 75 ] || err "SKILL.md has $lines lines (router should be about 60)"

# audits must cite a commit
for f in audits/*.md; do
  [ "$(basename "$f")" = TEMPLATE.md ] && continue
  grep -q "Audited commit" "$f" || err "$f: no 'Audited commit' header"
done

# markdown links [x](relative/path)
while IFS= read -r f; do
  d="$(dirname "$f")"
  while IFS= read -r link; do
    t="${link%%#*}"
    case "$t" in ''|http*|mailto:*) continue ;; esac
    [ -e "$d/$t" ] || err "$f: broken link ($link)"
  done < <(grep -oE '\]\([^)]+\)' "$f" | sed -E 's/^\]\(//; s/\)$//')
done < <(find . -name '*.md' -not -path './templates/*' -not -path './.git/*' -not -path './scripts/fixtures/*')

# backticked repo paths in skills/components/README-level docs
while IFS= read -r f; do
  # shellcheck disable=SC2016
  while IFS= read -r p; do
    case "$p" in *'<'*|*'*'*|*'{'*) continue ;; esac
    p="${p%%:*}"; p="${p%/}"
    [ -e "$p" ] || err "$f: references missing path \`$p\`"
  done < <(grep -oE '`(skills|components|tokens|reference|scripts|templates)/[A-Za-z0-9_./-]+[A-Za-z0-9_/]`' "$f" | tr -d '`' | sort -u)
done < <(find . -maxdepth 3 -name '*.md' -not -path './audits/*' -not -path './.git/*' -not -path './scripts/fixtures/*' -not -path './templates/*')

if [ "$errors" -gt 0 ]; then echo "$errors problem(s)"; exit 1; fi
echo "spec valid"
