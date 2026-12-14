---
name: component-style-manager
description: Granite.init, Granite.StyleManager and Granite.Settings - the objects that apply the elementary stylesheet, dark style and accent color. Use when initializing an app or overriding the color scheme.
---

# Granite.init / StyleManager / Settings

- `Granite.init ()` (since 7.2.0, `lib/Init.vala`): call in `startup()` after `base.startup ()`; ensures `Granite.Settings`, calls `Gtk.init`, creates a `StyleManager` per display, binds Granite's gettext domain.
- `Granite.StyleManager` (since 7.7.0): `get_default ()`, `get_for_display (Gdk.Display)`, `color_scheme` (7.9: `Granite.Settings.ColorScheme`; main: `Gtk.InterfaceColorScheme`), `display`.
- `Granite.Settings.get_default ()`: `prefers_color_scheme` (removed in main), `accent_color` (7.7.0).
Behavior, sources and overriding recipes: `skills/dark-style-accent/SKILL.md`. Not to be confused with `Gtk.Settings` or `GLib.Settings`.
