---
name: pantheon-icons
description: Icon naming, sizes and which icon set to use in Pantheon apps - app icon sizes (16/24/32/48/64/128), hicolor install paths, symbolic vs colored rule, the elementary icon theme catalog and how to validate names. Use when adding icons to a UI, shipping an app icon, or fixing "missing icon" bugs.
---

# Icons

## Which icon where (HIG page reference/iconography)

| Use | Style |
|-----|-------|
| application icon, mimetypes, devices, places | full-color |
| buttons, lists, entries, status indicators, media overlays | **symbolic** (`*-symbolic`) |
| linked/mode buttons | 16px symbolic icon **or** text, never mixed, never colored |

Reuse stock action icons instead of drawing new ones. Browse names in the Icon Browser app
(AppCenter id `io.elementary.iconbrowser`, mentioned in the notifications doc) or grep `reference/icon-names.txt`.

## The elementary theme

`elementary/icons` (checked: commit `809bc78`, 2026-12-11) has contexts `actions apps categories devices emblems mimes places status`
and sizes 16/24/32/48 (+64/128 for most non-action contexts) plus `symbolic/`. Its `index.theme.in` says
`Inherits=Granite,Adwaita`, and Granite ships extra icons under `lib/Icons` (window controls, `pan-*-symbolic`, `view-pin-symbolic`...).
`reference/icon-names.txt` = union of both (1121 names; regenerate with `scripts/build-icon-catalog.sh`).
Names absent from it may still resolve through Adwaita, so `scripts/check-icons.sh` reports them as "unverified", not wrong.

`open-menu-symbolic` is a gear glyph; `application-menu-symbolic` is a symlink to it and no hamburger icon exists in `elementary/icons` 9.0.0 (`actions/symbolic/`). Header icon sizes in core apps: 16px symbolic by default, 24px with `.large-icons` inside a header bar or `LARGE_TOOLBAR` in GTK3 apps (`reference/core-app-conventions.md`).

Common names verified present: `open-menu` (colored **gear**), `open-menu-symbolic`, `view-more-symbolic`, `edit-find-symbolic`,
`list-add-symbolic`, `document-save-symbolic`, `go-previous-symbolic`, `pan-down-symbolic`, `preferences-system-symbolic`,
`view-restore-symbolic`, `process-completed`, `dialog-warning`, `edit-delete`, `utilities-terminal`.
Do not assume a GNOME/Adwaita-only name exists in the theme; run `scripts/check-icons.sh`.

## App icon (AppCenter requirement + docs)

- Ship in six sizes, each individually pixel-fitted: **16, 24, 32, 48, 64, 128** (HIG, develop `icons`).
  AppCenter *requires* 32, 48, 64, 128 in `/usr/share/icons/hicolor` (`publishing-requirements`).
- Install path pattern: `hicolor/<n>x<n>/apps/<app-id>.svg` **and** `hicolor/<n>x<n>@2/apps/<app-id>.svg`
  (the docs' Meson loop does both for SVG).
- Where sizes show: 16 dock/menus/multitasking; 24 multitasking/notifications; 32 app menu/dock/menus; 48 AppCenter/dock/multitasking/notifications; 64 AppCenter/app menu/dock; 128 AppCenter only.
- Style: 1px outline 30% darker than main color, subtle 1px inner highlight, 60%-opacity ground shadow, palette colors
  (`tokens/palette.md`). Baseline/x-height/mean-line table is in HIG; template project: `micahilbery/elementary-icon-templates`.
- Action icons (`Icon=` in a `[Desktop Action]`) must not be the app icon (develop `launchers`).

## Rendering

`Gtk.Image.from_icon_name ("name")` / `icon_name = "name"` in GTK4 (no `IconSize` argument). GTK3 code
(`Gtk.IconSize.LARGE_TOOLBAR`) is legacy - see `skills/toolkit-targeting/SKILL.md`.
`Granite.STYLE_CLASS_LARGE_ICONS` (`large-icons`, not deprecated in 7.9) enlarges a header-bar button icon; the docs' menu-button example uses it (`popovers.md:28`).
