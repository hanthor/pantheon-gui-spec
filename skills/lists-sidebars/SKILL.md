---
name: lists-sidebars
description: Build lists, sidebars and settings-style rows on Pantheon - Granite.ListItem, card lists, scrolled-window framing, sidebar placement and sectioning, action bars, and what replaced Granite SourceList. Use when adding a list, sidebar, library or navigation column.
---

# Lists and sidebars

HIG `widgets/lists`, `widgets/creating-layouts`; `components/list-item.md`, `components/tool-box.md`.

- Rows: `Granite.ListItem` (`text`, `description`, `child`, `menu_model`) for consistent padding/height. Custom content goes in `child`.
- Placement: the only content of a view -> directly in the view (sidebar/window); a list among other scrolling content -> `Granite.CssClass.CARD` on the list, **no own** `Gtk.ScrolledWindow`;
  the only scrollable content -> `Gtk.ScrolledWindow { has_frame = true }`. Whole view scrolls with no/card frame; the list scrolls itself with an inset frame.
- Actions on a list (add/remove): `Granite.ToolBox` with a `Gtk.ActionBar` of flat buttons (labels or symbolic icons) at the bottom; clamp the list and bars separately, not the whole ToolBox.
- Sidebar goes at the start side (flips in RTL); sections sorted most to least important, collapsible with headings, avoid nested expanders; sidebar uses `Granite.STYLE_CLASS_SIDEBAR` (not deprecated).
- Window split: `Gtk.Paned` (Granite demo `GraniteDemo.vala:107-113`; Calendar saves `hpaned-position`) or `Adw.OverlaySplitView` in libadwaita apps - none of the audited apps was verified to use the latter; check before relying on it.
- Large collections: `Gtk.ListView`/`GridView` with `GLib.ListStore` (Music, Videos); GTK3 apps hand-roll virtualized lists (`Mail.VirtualizingListBox`, Photos Cairo grid) - not to be copied.
- **Removed**: `Granite.Widgets.SourceList` (GTK3). Code and Mail vendored their own copies (`Code.Widgets.SourceList`, `Mail.SourceList`, `audits/code.md`, `audits/mail.md`). New apps: `Gtk.ListView` + sectioned model or `Gtk.ListBox` with `Granite.ListItem`.
- Selection controls: checkbox for choosing items, switch for independent features, radio/linked toggle buttons for single choice (HIG `selection-controls`).
- Tabs: `components/adw-tab-view.md`.
