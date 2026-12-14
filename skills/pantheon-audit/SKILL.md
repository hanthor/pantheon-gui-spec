---
name: pantheon-audit
description: Audit an elementary OS app against this spec and write an audit report - toolkit probe, lint-app.sh, pattern harvest, verdict per area, using audits/TEMPLATE.md. Use when asked to review, grade or document a Pantheon app or to add a new audits/*.md entry.
---

# Auditing a Pantheon app

1. **Pin the source**: clone shallow, record commit and branch. State toolkit with `scripts/probe-toolkit.sh <checkout>` (never assume: `skills/toolkit-targeting`).
2. **Mechanical pass**: `scripts/lint-app.sh <checkout>`; read each WARN against the real code, because the linter is heuristic (it greps; it cannot see intent).
3. **Pattern harvest**: fill `audits/TEMPLATE.md` - toolkit and dependencies, window architecture, key patterns (each with file:line and a "when to copy" note), vitals (app id, runtime, permissions, OARS, plugin points), deviations, integration checklist.
4. **Rubric** (tick only with evidence):
   - Toolkit/runtime consistent (meson deps vs manifest runtime `io.elementary.Platform//9.1`).
   - Init order `base.startup (); Granite.init ();`; no manual dark-style code (`skills/dark-style-accent`).
   - Header bar / menu per `skills/header-bar-menus`; tooltips with accelerators.
   - Empty state, undo, autosave per `skills/empty-state`, `skills/always-saved`.
   - No deprecated `STYLE_CLASS_*`, no `dialog.run ()`, no hex colors outside `Application.css` palette use (`tokens/`).
   - i18n coverage (`skills/i18n-meson`), metainfo complete (`skills/appcenter-metainfo`), OARS, screenshot, `<developer>`.
   - Permissions minimal, portals used (`skills/notifications-portals`).
   - AppCenter policy: "must not include AI generated content, including, but not limited to, code, packaging, documentation, and artworks" (`skills/appcenter-metainfo`); no plugins-as-apps.
5. **Report**: findings split into "verified (with cite)", "inferred", and "unverified". Never describe look-and-feel from code alone; run the app under the elementary theme if a claim depends on it.
6. Add the new file under `audits/`, then `scripts/gen-index.sh` and `scripts/counts.sh --write`.
Existing audits are pinned to commits (see each header); re-clone before relying on them for a newer revision.
