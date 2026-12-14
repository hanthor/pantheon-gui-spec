---
name: component-box
description: Granite.Box - Gtk.Box with semantic child spacing (NONE, HALF, SINGLE, DOUBLE, LINKED) instead of magic numbers. Use for any layout box in a Pantheon GTK4 app on Granite 7.7+.
---

# Granite.Box

`[Version (since = "7.7.0")] public class Granite.Box : Gtk.Box` (`lib/Widgets/Box.vala:12`). `Box (Gtk.Orientation, Spacing child_spacing = SINGLE)`; property `child_spacing`.
Spacing classes `border-spacing-half|single|double` (`0.5rem|1rem|2rem`) and `linked`; values and when to use each: `tokens/spacing.md`.
```vala
var form = new Granite.Box (VERTICAL, DOUBLE);                 // sections
var row  = new Granite.Box (HORIZONTAL, HALF);                 // checkbox group
var seg  = new Granite.Box (HORIZONTAL, LINKED);               // linked toggle buttons (demo GraniteDemo.vala:91)
```
Used by apps and plugs in `audits/` (verify with grep before citing counts). Granite 6 / GTK3 has no equivalent; there set `spacing`/`margin_*` by hand using HIG minimums (12 / 6).
