---
name: pantheon-audit
description: Audit an elementary OS app against this spec and write an audit report - toolkit probe, lint-app.sh, pattern harvest, verdict per area, using audits/TEMPLATE.md. Use when asked to review, grade or document a Pantheon app or to add a new audits/*.md entry.
---

# Auditing a Pantheon app

1. **Pin the source**: clone shallow, record commit and branch. State toolkit with `scripts/probe-toolkit.sh <checkout>` (never assume: `skills/toolkit-targeting`).
2. **Mechanical pass**: `scripts/lint-app.sh <checkout>`; read each WARN against the real code, because the linter is heuristic (it greps; it cannot see intent).
   - Read the language coverage: `ok` means the check scanned at least one file of its languages (Vala, `.ui`/`.blp`, Python, JS, Rust, CSS; `tests/` and `test/` are skipped); `n/a (no ... files)` means it looked at nothing and proves nothing. Every line carries a `[rule-id]` and a hit count. The first audit of a Python app (the TunaOS installer's Pantheon frontend) found the old linter printed `ok` for everything because it only read Vala/ui files.
   - A GTK4 app without `meson.build` is detected from `gi.require_version ("Gtk", "4.0")` / `gi://Gtk?version=4.0` / `gtk4` in `Cargo.toml`.
   - Suppress one false positive with a comment `lint-ignore: <rule-id>[, <rule-id>] -- reason` on the same or previous line (`#`, `//`, `/* */`, `<!-- -->`). Record a repo-wide, intentional departure (a third-party app on `org.gnome.Platform`, a Python app with no Meson) with `--allow RULE=REASON` or a `.pantheon-lint.toml`:
     ```toml
     [[exception]]
     rule = "runtime-platform"
     reason = "not an AppCenter app: ships on org.gnome.Platform//51"
     ```
     The reason is mandatory and is printed as `exc` lines (an exception without one is a FAIL and is not applied). Do not use it for an AppCenter submission.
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
