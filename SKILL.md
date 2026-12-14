---
name: pantheon-gui
description: Router for building, auditing and packaging elementary OS Pantheon apps (GTK4 + Granite 7, Vala + Meson, Flatpak runtime io.elementary.Platform//9.1, AppCenter). Use for any elementary OS / Granite / Switchboard plug / Wingpanel indicator / AppCenter task; it only routes, the skills teach.
---

# Pantheon GUI - Router

Read only the one or two files your task needs. Do not read INDEX.md unless routing fails.
**First, for any task: `skills/toolkit-targeting/SKILL.md`** (GTK3 vs GTK4 differs per app; verify with `scripts/probe-toolkit.sh <dir>`).
**Policy: AppCenter forbids generative-AI-authored content in submitted apps: "must not include AI generated content, including, but not limited to, code, packaging, documentation, and artworks"** (exact wording and scope: `skills/appcenter-metainfo/SKILL.md`). Say so before helping publish.

## Route by task

| Task | Read |
|------|------|
| New app, end to end | `QUICKSTART.md`, then `skills/quick-start/SKILL.md` |
| Which toolkit / Granite version / runtime | `skills/toolkit-targeting/SKILL.md` |
| Make it feel native, review for "port smells" | `skills/native-ness/SKILL.md` |
| Match the core apps' measured house style (spacing, windows, dialogs) | `skills/pantheon-look-and-feel/SKILL.md` |
| Audit or review an app | `skills/pantheon-audit/SKILL.md` (then `scripts/lint-app.sh <dir>`) |
| Dark style, accent, app CSS | `skills/dark-style-accent/SKILL.md` |
| Header bar, menus, popovers | `skills/header-bar-menus/SKILL.md` |
| Empty or first-launch state | `skills/empty-state/SKILL.md` |
| Dialogs, toasts, errors, undo | `skills/dialogs-feedback/SKILL.md` |
| Save, restore state, quit, background | `skills/always-saved/SKILL.md` |
| Lists, sidebars, tabs | `skills/lists-sidebars/SKILL.md` |
| Search and find | `skills/search-find/SKILL.md` |
| Actions and keyboard shortcuts | `skills/actions-shortcuts/SKILL.md` |
| Notifications, dock badge, portals | `skills/notifications-portals/SKILL.md` |
| Translations, meson.build, code style | `skills/i18n-meson/SKILL.md` |
| Metainfo, AppCenter submission | `skills/appcenter-metainfo/SKILL.md` |
| Flatpak manifest, permissions | `skills/flatpak-packaging/SKILL.md` |
| CI | `skills/github-actions-ci/SKILL.md` |
| Settings pane (Switchboard plug) | `skills/switchboard-plug/SKILL.md` |
| Panel indicator (Wingpanel) | `skills/wingpanel-indicator/SKILL.md` |
| Working in Files, Code, Mail or Photos (GTK3) | `skills/legacy-gtk3/SKILL.md` |

## Lookup tables

| Need | Read |
|------|------|
| A Granite widget (API, since-version, example) | `components/<name>.md` (list in INDEX.md) |
| Colors, spacing, type, style classes, icons | `tokens/palette.md`, `spacing.md`, `typography.md`, `style-classes.md`, `icons.md` |
| How a real app does X | `audits/<app>.md` |
| Measured style facts of a core app, cross-app numbers | `reference/core-apps/<app>.md`, `reference/core-app-conventions.md`, `tokens/theme-metrics.md` |
| Open questions, resolved and unknown | `reference/open-questions.md` |
| Does this icon exist | `scripts/check-icons.sh <dir>` or `reference/icon-names.txt` |
| Doc sources, known upstream gaps | `reference/sources.md` |
| Common mistakes | `reference/anti-patterns.md` |

## Rules for agents

1. Cite file:line from this repo or upstream; mark anything not checked as "unverified". Do not invent Granite classes, icon names or version numbers: check `components/` and `reference/`.
2. Pantheon is **not** an 8px grid and **not** GNOME: do not import libadwaita-first idioms (`gnome-gui-spec` rules do not apply, see `skills/native-ness`).
3. Counts and index are generated: `scripts/counts.sh`, `scripts/gen-index.sh`. Run `scripts/validate-spec.sh` after editing this repo.
