---
name: component-list-item
description: Granite.ListItem - standard list row (text, description, optional child and context menu) for Gtk.ListBox/ListView, with consistent padding and 44px touch height. Use for sidebar and settings-style lists instead of custom rich-list rows.
---

# Granite.ListItem

`[Version (since = "7.7.0")] public class Granite.ListItem : Gtk.Widget` (`lib/Widgets/ListItem.vala:12`), CSS name `granite-listitem`, min touch target 44.
Properties: `text`, `description` (small dim line), `child` (custom widget; setting a widget that already has a parent is a critical), `menu_model` (`GLib.MenuModel`, since 7.8.0; shown on secondary click, long press or the menu key).
Replaces `STYLE_CLASS_RICH_LIST`.
```vala
var list_box = new Gtk.ListBox () { show_separators = true };
list_box.add_css_class (Granite.CssClass.CARD);
list_box.append (new Granite.ListItem () { text = _("Name"), description = _("Shown in the sidebar") });
list_box.append (new Granite.ListItem () { child = new Granite.SwitchModelButton (_("Show Separators")) });
```
(from `granite-7.9/demo/Views/ListsView.vala`). The demo's context menu uses GTK menu attributes `verb-icon` and `display-hint = circular-buttons` on `GLib.MenuItem`s for a row of circular icon verbs.
Placement rules from HIG `lists`: a list that is the only content goes directly in its view; a list among other scrolling content gets `Granite.CssClass.CARD` and **no** scrolled window of its own;
a list that scrolls on its own sits in a `Gtk.ScrolledWindow` with `has_frame = true`; clamp the card/frame (not the whole `ToolBox`).
