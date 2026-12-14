---
name: component-toast
description: Granite.Toast - in-app ephemeral notification overlay with optional action such as Undo. Use to affirm a user action and offer Undo, or for non-fatal feedback; add it through a Gtk.Overlay.
---

# Granite.Toast

`public class Granite.Toast : Gtk.Widget` (`lib/Widgets/Toast.vala:18`), CSS class `app-notification`. `Toast (string title)`; `title` property;
`set_default_action (string? label)` (null removes the button, `:170`); signals `default_action ()` and `dismissed (DismissReason)` (since 7.5.0; the old `closed ()` is deprecated);
`send_notification ()` (show, `:182`); `withdraw ()` (7.4.0). Put it in a `Gtk.Overlay` (`overlay.add_overlay (toast)`; the demo also calls `set_measure_overlay (toast, true)`).

Demo pattern (adapted from `granite-7.9/demo/Views/ToastView.vala`):
```vala
var toast = new Granite.Toast (_("Button was pressed!"));
toast.set_default_action (_("Do Things"));
overlay.add_overlay (toast);
button.clicked.connect (() => toast.send_notification ());
toast.default_action.connect (() => {
    toast.title = _("Already did the thing");
    toast.set_default_action (null);
});
```
Undo recipe (Videos `src/Window.vala:102-116`): title phrased as an affirmation ("Video removed"), `set_default_action (_("Restore"))`, **disconnect then connect** the handler so handlers do not stack,
bind Ctrl+Z to the same action, reset with `set_default_action (null)` for toasts without undo. The real deletion must still happen if the user closes the window or navigates away (HIG `always-provide-an-undo`).
HIG: toasts are for in-window feedback right after an action; if the window might be unfocused use a system notification (`skills/notifications-portals`).
