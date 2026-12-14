---
name: component-overlay-bar
description: Granite.OverlayBar - floating status/progress pill that moves away from the pointer inside a Gtk.Overlay (hovered link text, loading status). Use for transient status text over content.
---

# Granite.OverlayBar

`public class Granite.OverlayBar : Gtk.Widget` (`lib/Widgets/OverlayBar.vala:57`). `OverlayBar (Gtk.Overlay? overlay = null)`; properties `label`, `active` (shows a spinner), `overlay`.
It hops to the opposite corner when the pointer enters it so it never covers content. Typical: hovered link text in a browser, "Loading…" in a viewer.
```vala
var overlaybar = new Granite.OverlayBar (overlay) { label = _("Loading…") };
button.toggled.connect (() => overlaybar.active = button.active);
```
(adapted from the class doc comment and `demo/Views/OverlayBarView.vala`.) The doc comment still mentions `Gdk.EventMask.ENTER_NOTIFY_MASK` (GTK3); ignore that in GTK4.
Do not use for undo/feedback (that is `Granite.Toast`) or for blocking progress.
