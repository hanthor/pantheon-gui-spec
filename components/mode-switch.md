---
name: component-mode-switch
description: Granite.ModeSwitch - small two-state switch flanked by two icons (light/dark, photo/video). Use for two opposing icon-describable modes; use linked ToggleButtons for three or more states or text.
---

# Granite.ModeSwitch

`public class Granite.ModeSwitch : Gtk.Box` (`lib/Widgets/ModeSwitch.vala:19`). `ModeSwitch (Icon primary, Icon secondary)` and `ModeSwitch.from_icon_name (a, b)`.
Properties: `active`, `primary_icon_name/gicon/tooltip_text`, `secondary_icon_name/gicon/tooltip_text`.
```vala
var mode_switch = new Granite.ModeSwitch.from_icon_name ("display-brightness-symbolic", "weather-clear-night-symbolic");
mode_switch.primary_icon_tooltip_text = _("Light background");
mode_switch.secondary_icon_tooltip_text = _("Dark background");
```
(Granite demo `ControlsView.vala:83-89`; Camera uses it for photo/video, `audits/camera.md` pattern 1.) HIG `selection-controls`: symbolic icons only, tooltips on the icons.
**Removed widget**: `Granite.ModeButton` (GTK3-era segmented control) does not exist in Granite 7.9 or `main`. Use a `Granite.Box (HORIZONTAL, LINKED)` of grouped `Gtk.ToggleButton`s
(the demo's Light/System/Dark selector, `GraniteDemo.vala:60-98`): one 16px symbolic icon **or** text per button, never mixed, never colored.
The deprecated `STYLE_CLASS_MODE_SWITCH` is replaced by the widget.
