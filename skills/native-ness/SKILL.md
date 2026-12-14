---
name: native-ness
description: What makes an app feel native on elementary OS versus a GNOME/KDE/Electron port - HIG philosophy (one thing well, concision, out-of-box defaults, always saved, undo over warnings), no minimize/legacy behaviors, header bar and menu conventions, stylesheet/icons/portals, config storage, AppCenter-first distribution, i18n. Use when reviewing whether an app belongs on Pantheon or deciding how a feature should behave.
---

# Native-ness on Pantheon

Source for every rule: `docs.elementary.io/hig` (`scripts/fetch-docs.sh` caches the `.md` mirrors) unless a code citation is given.

## Philosophy rules (HIG `design-philosophy`)

| Rule | Consequence in code |
|------|---------------------|
| **Concision / one thing well** ("Avoid feature bloat", "Think in modules") | Small apps; expose functions via launcher **Actions** (`.desktop` `[Desktop Action]` + `app.*` GActions) and **portals** instead of embedding other apps' features |
| **Accessible configuration** ("Ask the operating system", "sane defaults") | Few settings; read name/location/accent/dark style from the system (`Granite.Settings`); never ask for data the OS has |
| **Always saved** | No Save buttons for settings/preferences; apply instantly; restore state on relaunch (`skills/always-saved`) |
| **Always provide an undo** | Toast + Undo instead of "Are you sure?" for delete/send/edit |
| **No legacy minimize**: "there is no minimize button" | Close = hide/quit with saved state; never minimize-on-close; finish background work then quit |
| **First launch**: no splash, no configuration dialog; Welcome screen in-window if config is unavoidable | `Granite.Placeholder` (`skills/empty-state`) |
| **Avoid widgets that do nothing** | Insensitive for prerequisites, hidden for irrelevant (Revealer for animation); screen readers still see insensitive ones |

## Chrome & interaction conventions

- Header bar tool buttons: icon-only, flat, tooltip in sentence case with accelerator; most-used first; **settings menu/popover last** (end). The conventional menu button uses `open-menu`/`open-menu-symbolic`, which in the elementary icon theme is a **gear**, not a hamburger (rendered from `icons/actions/16/open-menu.svg`). Real apps: Terminal (`MainWindow.vala:139`), Camera, Calendar; Music has no menu button at all.
  There is no HIG text banning or mandating a hamburger; the convention is the gear + F10 (`primary = true`).
- Title Case for buttons/menus/titles, sentence case for labels/tooltips; real `…` (`tokens/typography.md`).
- Dialogs: no window title; primary text + secondary text; affirmative button last/end; Cancel before it; `.suggested`/`.destructive`; never "OK" (`skills/dialogs-feedback`).
- Preferences windows are **transient, not modal**, changes visible immediately.
- Search = filter a library while typing; Find = Ctrl+F revealer below the header bar (`skills/search-find`).
- Windows: >=12px from edge, 6px between buttons; sidebar at start side (flips in RTL) (`tokens/spacing.md`).

## System integration

| Area | Do | Don't |
|------|----|-------|
| Style | `Granite.init ()` in `startup()`; use style classes/`@define-color`s | ship a GTK theme, hard-code hex, call `gtk_theme_name` (Videos/Music still do; legacy) |
| Dark + accent | follow `Granite.Settings` automatically (`skills/dark-style-accent`) | add an in-app theme picker unless content demands (photo/video apps may force dark) |
| Icons | symbolic in chrome, 6-size colored app icon, names from the theme | bundle GNOME icons |
| Notifications | `GLib.Notification` + `X-GNOME-UsesNotifications=true`; direct users to `settings://notifications` | global in-app notification toggle |
| Dock | `Granite.Services.Application` badge/progress; desktop Actions | tray icons |
| Files / camera / screenshots / location | portals (`libportal`, `Gtk.FileDialog`) | wide `--filesystem=host` |
| Config storage | GSettings with schema under your app id; Flatpak `--metadata=X-DConf=migrate-path=` when migrating | dotfiles in `$HOME` |
| Packaging | Flatpak on `io.elementary.Platform`, Meson, metainfo, AppCenter | AppImage/Snap/Electron front-ends (rejected, `publishing-requirements.md:23`) |
| i18n | every string `_()`, `Intl.bindtextdomain`, `po/` | concatenate sentence fragments |
| Naming | RDNN id `io.github.<org>.<repo>`, no dashes/underscores; no "elementary"/"Pantheon"/leading-`e` in the name | generic names ("Web Browser") |

## Quick native-ness test (fast reviewer checklist)

1. Does it launch to something useful with zero configuration? 2. Close and reopen: same state?
3. Any "Are you sure?" that should be Undo? 4. Gear at the far end, tooltips with shortcuts?
5. Dark style/accent follow the system without code? 6. Strings translatable, `…` real? 7. Flatpak permissions justified?
For a scripted pass run `scripts/lint-app.sh <dir>`; for the rubric use `skills/pantheon-audit`.

## Port smells (heuristics from this repo's audits and HIG text, not HIG rules)

Each item is something to check, not proof of a defect; the HIG gives no ban on any specific widget:
- primary menu icon swapped for `view-more` or a custom three-bar icon (convention in audited apps: `open-menu-symbolic`, see `skills/header-bar-menus`);
- boxed-list / Adw preference rows used where Granite offers `Granite.ListItem` and cards (`skills/lists-sidebars`);
- custom alert dialogs instead of `Granite.MessageDialog`; sentence-case or "OK" buttons (HIG: Title Case, explicit verbs);
- preferences as a modal dialog with Apply, or Save buttons where changes could apply instantly (`skills/always-saved`);
- tray icon or minimize-on-close (HIG `background-tasks`, `closing`); embedded web UI.
