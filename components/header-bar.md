---
name: component-header-bar
description: How Pantheon apps build header bars - Gtk.HeaderBar or Adw.HeaderBar with flat and default-decoration classes, split bars with Gtk.WindowControls, and a gear menu button at the end. Use when building the top bar of a window.
---

# Header bars

Three shapes occur in first-party GTK4 apps (details and line cites in `audits/`):
1. **Single bar** - `Adw.HeaderBar` (Terminal, Calendar, plug pages) or `Gtk.HeaderBar` (Camera, Videos, the template) with `add_css_class (Granite.STYLE_CLASS_DEFAULT_DECORATION)`.
2. **Split bars** (sidebar apps: Music, Tasks, Calendar): two bars with `show_title_buttons = false`, `Gtk.WindowControls (START)`/`(END)` at the outer ends,
   `title_widget = new Gtk.Label ("")`, `Granite.STYLE_CLASS_FLAT`, and a `Gtk.WindowHandle` to keep the content draggable (`audits/music.md` pattern 1).
3. **Per-page bars** inside `Adw.NavigationPage`s (Videos).
Contents (HIG `creating-layouts`, `button`): most-used tools first, rarely used last, **menu/popover button last**; tool buttons icon-only, flat, with tooltips that include the accelerator;
search entry on the right of the toolbar; text buttons in Title Case.
Menu button: `Gtk.MenuButton { icon_name = "open-menu-symbolic", primary = true, tooltip_markup = Granite.markup_accel_tooltip ({"F10"}, _("Menu")) }` (Camera `src/MainWindow.vala:225-233`). In the elementary theme this icon is a gear.
Calendar uses the non-symbolic `open-menu` with a "stylesheet bug" workaround comment (`CalendarView.vala:101-104`); Tasks uses `view-more-symbolic` for per-list menus. Skill: `skills/header-bar-menus`.
