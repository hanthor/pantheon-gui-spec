---
name: component-bin
description: Granite.Bin - minimal single-child container widget (7.6+), the GTK4 replacement for Gtk.Bin. Use when a custom widget wraps exactly one child.
---

# Granite.Bin

`[Version (since = "7.6.0")] public class Granite.Bin : Gtk.Widget` (`lib/Widgets/Bin.vala:13`); single `child` property, `BinLayout`. Music pins `granite-7 >= 7.6.0` solely for it (`music/meson.build`, comment "Granite.Bin", `audits/music.md`).
Used 8x in Calendar and by both indicators. Prefer it over subclassing `Gtk.Box` for one child; for padding use CSS classes, not extra boxes.
