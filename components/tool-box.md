---
name: component-tool-box
description: Granite.ToolBox - container with draggable top and bottom bars around content (header bar on top, action bar below), the Granite replacement for stacking bars manually. Use for sidebars and lists that need header and action bars.
---

# Granite.ToolBox

`[Version (since = "7.7.0")] public class Granite.ToolBox : Gtk.Widget, Gtk.Accessible` (`lib/Widgets/ToolBox.vala:12`), CSS name `toolbox`. Property `content` (set once, parent must be null);
`add_top_bar (Gtk.Widget)`, `add_bottom_bar (Gtk.Widget)`, `remove (Gtk.Widget)`. Bars sit in `Gtk.WindowHandle`s, so dragging them moves the window.
```vala
var sidebar = new Granite.ToolBox () { content = stack_sidebar };
sidebar.add_top_bar (start_header);                 // Gtk.HeaderBar with flat class
sidebar.add_bottom_bar (style_box);
sidebar.add_css_class (Granite.STYLE_CLASS_SIDEBAR);
```
(verbatim from `granite-7.9/demo/GraniteDemo.vala:101-105`.) HIG `lists` "Actions": for a list with add/remove actions put the list in a ToolBox with a `Gtk.ActionBar` of flat buttons at the bottom
(`ToolbarStyle.RAISED` wording is GTK3-era). `Adw.ToolbarView` does the same job in libadwaita apps (Terminal, Tasks).
