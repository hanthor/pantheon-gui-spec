---
name: component-adw-tab-view
description: Adw.TabView and Adw.TabBar as used by elementary Terminal for dynamic tabs (reorder, close, new window). Use only when you need a dynamic tabbed notebook in a GTK4 Pantheon app; there is no Granite tab widget.
---

# Adw.TabView / Adw.TabBar (libadwaita)

Granite 7.9 has no tab widget; the HIG's "Dynamic Notebook" (reorderable, closable tabs, a new-tab button at the start) is implemented by Terminal with libadwaita
(`audits/terminal.md` pattern 1; `terminal/src/Widgets/TerminalView.vala:46,67`, `MainWindow.vala:7,163,225`): `Adw.TabView` + `Adw.TabBar` docked as a second top bar,
signals `page_attached/detached/reordered`, `create_window`, `close_page` (confirm, then `close_page_finish`).
Costs: adds `libadwaita-1 >= 1.5` to `meson.build` and requires `Adw.init ()` after `Granite.init ()` (Terminal `Application.vala:313-314`).
HIG `notebook`: static notebooks (preferences) are 2-5 linked tabs; dynamic ones belong to browsers, terminals and editors.
Granite's own STANDARDS.md prefers Granite widgets over Adw ones; style Adw widgets in your own `Application.css`.
