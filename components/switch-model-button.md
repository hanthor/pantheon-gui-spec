---
name: component-switch-model-button
description: Granite.SwitchModelButton - a labelled switch row with optional description, designed for popovers and menus. Use for on/off settings inside popovers; use Gtk.Switch with a label in forms.
---

# Granite.SwitchModelButton

`public class Granite.SwitchModelButton : Gtk.ToggleButton` (`lib/Widgets/SwitchModelButton.vala:19`). `SwitchModelButton (string text)`; properties `text`, `description`, `active`.
```vala
var sw = new Granite.SwitchModelButton (_("Mirror")) { description = _("Flip the preview horizontally") };
settings.bind ("mirror", sw, "active", DEFAULT);
```
Used by Terminal (`SettingsPopover.vala`), Camera (`MainWindow.vala`), the Display plug (`DisplayWidget.vala`) and the power indicator (`PopoverWidget.vala`). HIG `selection-controls`: name the feature (noun), never the state ("Multitouch", not "Enable Multitouch");
a single option is a switch, not a checkbox. Header style: `sw.add_css_class (Granite.HeaderLabel.Size.H4.to_string ())` (demo `ControlsView.vala:97`).
