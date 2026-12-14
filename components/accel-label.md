---
name: component-accel-label
description: Granite.AccelLabel plus Granite.markup_accel_tooltip and accel_to_string - show keyboard shortcuts in menu items and tooltips. Use for every menu item or tool button that has an accelerator.
---

# Granite.AccelLabel and accelerator helpers

`Granite.AccelLabel (string label, string? accel_string = null)` and `AccelLabel.from_action_name (label, action_name)` (`lib/Widgets/AccelLabel.vala:22-59`);
properties `label`, `accel_string`, `action_name`. Renders the label with a keycap-style accelerator; replaces `STYLE_CLASS_KEYCAP`.
Helpers in `lib/Widgets/Utils.vala`: `Granite.accel_to_string (string? accel)` (`:15`), `Granite.markup_accel_tooltip (string[]? accels, string? description = null)` (`:140`), constant `Granite.TOOLTIP_SECONDARY_TEXT_MARKUP`.
```vala
button.tooltip_markup = Granite.markup_accel_tooltip ({"<Control><Shift>f"}, _("Find…"));        // Terminal MainWindow.vala
popover_item.child = new Granite.AccelLabel ("Log Out…", "<Ctrl><Alt>Delete");                  // demo AccelLabelView.vala:21
var quit = new Gtk.Button () { action_name = "app.quit", child = new Granite.AccelLabel.from_action_name (_("Quit"), "app.quit") };
```
HIG `button`: every tool button has a tooltip (sentence case, no period) that includes the shortcut. Menu button tooltip: `Granite.markup_accel_tooltip ({"F10"}, _("Menu"))` with `primary = true`.
In `main` (granite-9) the demo page is renamed `LabelView`; the API was not diffed beyond that (`audits/granite-demo.md`).
