---
name: legacy-gtk3
description: Work inside the GTK3 + Granite 6 + libhandy Pantheon apps (Files, Code, Mail, Photos) without importing GTK4 idioms, and plan incremental ports - idiom table, what Granite 6 widgets exist only there, plugin systems, and Flatpak facts. Use when editing or auditing an app whose meson.build depends on gtk+-3.0 and granite (not granite-7).
---

# Legacy GTK3 / Granite 6 apps

Confirm with `scripts/probe-toolkit.sh <checkout>` first. At the audited commits Files (`95c465a`), Code (`31e37e1`), Mail (`7206303`) and Photos (`3361854`) are GTK3 (`skills/toolkit-targeting`).
In these repos use Granite **6.x** API (`pkg granite`, GIR Granite-6.0, shipped in the runtime as tag 6.3.0) and libhandy (`Hdy.*`), and follow the local code style.

## Idioms that are correct here and wrong in GTK4

`box.add`/`pack_start`; `show_all ()`; `Hdy.HeaderBar` (`show_close_button`, `custom_title`); `Gtk.Image.from_icon_name (n, Gtk.IconSize.LARGE_TOOLBAR)`; `Gtk.STYLE_CLASS_*`; `get_style_context ().add_class`;
`Gtk.Menu`/`popup_at_pointer`; `Gtk.UIManager` (Photos); Cairo `draw` overrides; `Gtk.GestureMultiPress (widget)`; `Hdy.TabView`; `Granite.Widgets.Welcome`/`Toast`/`OverlayBar`/`SourceList`.
Full evidence tables with file:line: `audits/files.md`, `audits/code.md`, `audits/mail.md`, `audits/photos.md` ("GTK3-era idioms" pattern). Dialogs there already use `present ()` + `response`, not `run ()`, except Photos (23 `run ()` calls).

## Per-app notes

- **Files**: custom plugin system with GModule `.plug` files; Miller columns as nested `Gtk.Paned`; Cairo-drawn breadcrumbs; FileChooser portal backend (`filechooser-portal/`); Contractor integration; builds with `-w` (hides deprecations); no manifest in repo. Upstream `gtk4*` branches exist on the remote - they are not `main`.
- **Code**: libpeas-2 plugins, GtkSourceView 4, VTE, auto-save default on; runtime `io.elementary.Sdk//9.1` (needs libvala for the Outline plugin).
- **Mail**: Camel/EDS, WebKit2GTK 4.1, background portal with autostart, bottom `Gtk.ActionBar` menu button; vendored `Mail.SourceList` and `VirtualizingListBox`.
- **Photos**: Shotwell fork, `Gtk.UIManager`, always dark, plugin "SPIT" modules, leftover Glade `data/shotwell.ui`.

## Porting checklist (Granite 6 -> 7, GTK3 -> GTK4)

1. Replace `Granite.Widgets.*` with `Granite.Placeholder/Toast/OverlayBar/ModeSwitch`; no SourceList (see `skills/lists-sidebars`).
2. Swap deprecated constants for `Granite.CssClass.*` (`tokens/style-classes.md`) and `Granite.HeaderLabel` sizes.
3. Rewrite container API per the map in `skills/toolkit-targeting`; replace `Hdy.*` with `Gtk`/`Adw` (`Hdy.TabView` -> `Adw.TabView`).
4. Move menus to `GLib.Menu` + `Gtk.PopoverMenu`; controllers instead of `*_event` signals; `Gtk.FileDialog`.
5. Dependencies: `gtk4`, `granite-7 >= 7.7.0`, drop libhandy; libportal GTK3 backend -> `libportal-gtk4`; manifests stay on Platform//9.1 (both generations are in the runtime).
6. Do it per-file behind a branch; the real Files effort shows a multi-branch skeleton approach (`gtk4skeleton/*`). Do not mix GTK3 and GTK4 in one process.
