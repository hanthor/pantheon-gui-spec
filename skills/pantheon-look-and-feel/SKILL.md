---
name: pantheon-look-and-feel
description: Make a new Pantheon app indistinguishable in style from the first-party core apps (Files, Code, Terminal, Mail, Calendar, Tasks, Music, Videos, Photos, Screenshot, Settings, Wingpanel, Dock) - measured spacing, window, header bar, sidebar, dialog, empty-state and shortcut conventions, with a review checklist. Use after the app builds and before calling a UI done, or when reviewing a UI for "does not look like elementary".
---

# Look and feel: match the core apps

Numbers here are measured from source, not rendered (`reference/core-app-conventions.md` has the evidence and the confidence per row; per-app notes in `reference/core-apps/<app>.md`; theme sizes in `tokens/theme-metrics.md`). Confirm the toolkit first (`skills/toolkit-targeting`): [3] = GTK3 apps, [4] = GTK4 apps; the two generations differ in idiom, not in layout.
Pick the nearest core app for your app type and open its note: file browser Files; editor Code; terminal-like Terminal; list + detail Mail or Tasks; month/grid Calendar; media Music/Videos/Photos; one-shot tool Screenshot (a `Granite.Dialog`, no main window); settings pane `skills/switchboard-plug`; panel popover `skills/wingpanel-indicator`.

## The recipe

1. **Spacing.** Outer margins 12, between related controls 6, tight gaps 3, between sections 24; no literal 8/16/32. Prefer `Granite.Box` (HALF 6, SINGLE 12, DOUBLE 24) or `rem` CSS so spacing follows text size. Never hard-code a font size: use `title-1..4`, `dim-label` + `small-label` for secondary text, `Granite.HeaderLabel` for section headers (`tokens/typography.md`).
2. **Window.** Default about 1000 x 700 (core apps: 1000-1024 x 680-750), save size and maximized state in GSettings, set a minimum (450-800 wide, 300-600 tall) only if the layout breaks below it. One main window for app-style apps; hide to background on close if the app has background work (`skills/always-saved`).
3. **Header bar.** Flat header bars per pane (split header bar, `titlebar` = hidden `Gtk.Grid`) for multi-pane apps (Calendar, Tasks, Music, Videos, Mail); one ordinary bar otherwise (Files, Terminal). Window controls on the outer panes only. Actions at the start, search and menu at the end, menu last: gear `open-menu-symbolic`, `primary = true`, tooltip "Menu" with F10. Tool buttons are icon-only with a sentence-case tooltip and the accelerator (`Granite.markup_accel_tooltip`); do not copy Music/Videos here, they omit it and the HIG asks for it.
4. **Sidebar.** Class `sidebar`, symbolic 16px icons, rows 6 x 12 padding (theme), section headers `Granite.HeaderLabel` (title-4), default width 180-256, minimum about 96-200, resizable by `Gtk.Paned` and saved.
5. **Dialogs.** `Granite.MessageDialog` with an icon (plus badge icon for errors), primary text one sentence without period, secondary text with period; buttons verbs, dismissive first, affirmative last; destructive = `Granite.CssClass.DESTRUCTIVE`, safe default = `SUGGESTED`; never "OK". Forms and preferences are `Granite.Dialog` (hidden titlebar). Undoable actions get a `Granite.Toast` with "Undo", not a confirmation (`skills/dialogs-feedback`).
6. **Empty and first-launch state.** `Granite.Placeholder` with Title Case title ("No Videos Open"), one short sentence, icon, at most a few action buttons; list-level emptiness may be a plain `title-2` + `dim-label` label (Tasks). No wizard (`skills/empty-state`).
7. **Colour.** Theme tokens only (`@accent_color`, `@fg_color`, `@borders`, palette `@define-color`); app CSS has no hex and no px font sizes (the lint warns). Accent only via `.accent` or `@accent_color`.
8. **Shortcuts.** `Ctrl+Q` quit (9 of 13 core notes), `Ctrl+F` find (7), `Ctrl+N` new (6), `Ctrl+O` open (Code, Music, Videos, Photos), `F10` menu (with `primary = true`). Tab apps differ: Files and Code use `Ctrl+T`/`Ctrl+W`, Terminal `Ctrl+Shift+T`, Calendar uses `Ctrl+T` for Today. Register with `set_accels_for_action` (`skills/actions-shortcuts`); tables per app in `reference/core-apps/<app>.md` section 9.

## Checklist (all must be yes)

- [ ] Toolkit confirmed; idioms match it ([3] `pack_start`, `show_all`; [4] `append`, `present`).
- [ ] Margins/spacings are 12, 6, 3 or 24; `scripts/lint-app.sh` has no 8/16/32 warning.
- [ ] No px/pt `font-size`, no hex colours in CSS, no `Gtk.STYLE_CLASS_*` / `Granite.STYLE_CLASS_*` in new GTK4 code.
- [ ] Header bar: flat per pane or one bar; menu button last, `open-menu-symbolic`; every icon-only button has a tooltip with its accelerator.
- [ ] Dialog buttons are verbs in the right order; destructive styled; no window title text in dialogs.
- [ ] Empty state exists for every list and for first launch.
- [ ] Window size and state persist; closing and reopening restores where the user was.
- [ ] Title Case for buttons, menu items, placeholder titles; sentence case for labels, tooltips, secondary text; real ellipsis `…` only where more input follows.
- [ ] Dark style and accent follow the system without app code (`skills/dark-style-accent`).
- [ ] Screenshot checked at default elementary settings by a human (nothing here renders the theme).

Where practice and HIG disagree (tooltip accelerators, casing, popover vs menu): `reference/core-app-conventions.md` section 6; follow the HIG when it speaks, otherwise the core apps.
