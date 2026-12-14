---
name: component-back-button
description: Granite.BackButton - labelled back button for returning to a previous view (7.7+). Use in header bars instead of a text button called Back or the deprecated back-button style class.
---

# Granite.BackButton

`[Version (since = "7.7.0")] public class Granite.BackButton : Gtk.Button` (`lib/Widgets/BackButton.vala:13`); `BackButton (string label)`, property `label`. Replaces `STYLE_CLASS_BACK_BUTTON`.
HIG `button`: the label is the **title of the previous view** ("All Settings"), not "Back"; "Home" only when it goes home; pair it with a `Gtk.Stack` so the transition slides; usually in a header bar.
```vala
var back = new Granite.BackButton (_("Library"));
back.clicked.connect (() => stack.visible_child_name = "library");
headerbar.pack_start (back);
```
Hide it (or use a `Gtk.Revealer`) when there is nothing to go back to ("Avoid widgets that do nothing"). Larger apps use `Adw.NavigationView` for page navigation (Videos, `audits/videos.md`).
