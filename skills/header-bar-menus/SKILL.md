---
name: header-bar-menus
description: Build the Pantheon header bar and menus - tool buttons, search entry placement, gear menu button at the end with F10, popover versus menu model, title rules, window controls. Use when designing a window's top bar, adding a menu, or deciding between a popover and a dialog.
---

# Header bar and menus

Shapes and code: `components/header-bar.md`. Rules (HIG `creating-layouts`, `button`, `container-widgets`):

1. Order tool items by use: most common at the start, least at the end; group with spacing; **settings popover/menu last**. Layout flips in RTL, so use `pack_start`/`pack_end`, never left/right assumptions.
2. Tool buttons: icon-only, flat, symbolic icon (`tokens/icons.md`), tooltip = sentence-case action, no period, plus shortcut: `Granite.markup_accel_tooltip ({"<Control>n"}, _("Add Item"))`.
3. Menu button: `open-menu-symbolic` (gear in this theme), `primary = true` so F10 opens it, tooltip "Menu" with F10 (docs example `popovers.md:23-27`). The HIG says nothing about hamburger or gear (checked all 36 pages), but the theme draws `open-menu-symbolic` as a gear and `application-menu-symbolic` is an alias of it (`elementary/icons` 9.0.0 `actions/symbolic/`), so the name never gives a hamburger; GTK3 apps use the colour `open-menu` at `LARGE_TOOLBAR`, GTK4 apps `open-menu-symbolic` (`reference/core-app-conventions.md` section 2). Do not substitute a three-bar hamburger or `view-more` for the app menu
   (Tasks uses `view-more-symbolic` only for a per-list menu). Music shows that a menu button is optional when the app needs no settings.
4. Popover vs menu vs dialog (HIG `container-widgets`): a simple list of commands = **menu** (`GLib.Menu` + `Gtk.PopoverMenu`/`menu_model`); contextual mini-form used for a few seconds = **popover**
   (Camera's settings popover with sliders); more than a few seconds = **dialog**. Menu items name an action or location, never a state; `…` only when more input/dialog follows; Title Case; show accelerators with `Granite.AccelLabel` or action accels.
5. Search entry at the right end of the toolbar (`skills/search-find`). Do not put the app name or version in titles; windows that show content use the content name (HIG).
6. Titles: even with a header bar, set `title` (window switcher shows it); join parts with an em dash; no paths.
7. Preferences: reachable from the menu (`Preferences…`), a transient non-modal window whose changes apply immediately. Prefer in-context settings near the objects they affect (HIG accessible-configuration).

Minimal code: `templates/vala-gtk4/src/MainWindow.vala:31-55`. For popovers, `Granite.SwitchModelButton` rows (`components/switch-model-button.md`); separators between groups.
Dock actions (not header): `skills/notifications-portals`.
