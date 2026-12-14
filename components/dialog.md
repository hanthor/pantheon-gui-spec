---
name: component-dialog
description: Granite.Dialog - styled Gtk.Dialog with empty title area and end-aligned action buttons. Use when you need a custom-content dialog (forms, editors); use Granite.MessageDialog for messages.
---

# Granite.Dialog

`public class Granite.Dialog : Gtk.Dialog` (`granite-7.9/lib/Widgets/Dialog.vala:58`; unchanged in granite-9 `main`).
"A styled Gtk.Dialog that uses an empty title area and action widgets in the bottom/end position." HIG: dialogs show **no window title** (`container-widgets`).
Members: `Dialog ()`, `add_button (string, int)` (since 7.5.0, returns the button widget). Content goes in `get_content_area ()` as for `Gtk.Dialog`.

Real use: Screenshot (`audits/screenshot-tool.md` pattern 2), Calendar event editor (`audits/calendar.md` pattern 3). GTK4 shape:

```vala
var dialog = new Granite.Dialog () { transient_for = window, modal = true };
dialog.get_content_area ().append (form);          // form: Granite.Box (VERTICAL, DOUBLE)
dialog.add_button (_("Cancel"), Gtk.ResponseType.CANCEL);
var save = dialog.add_button (_("Save"), Gtk.ResponseType.ACCEPT);
save.add_css_class (Granite.CssClass.SUGGESTED);
dialog.response.connect ((id) => {
    if (id == Gtk.ResponseType.ACCEPT) { /* apply */ }
    dialog.destroy ();
});
dialog.present ();
```
Gotchas
- The class doc comment in 7.9 still shows GTK3 code (`dialog.show_all ()`, `content_area.add`); do not copy it. There is no `run ()` in GTK4.
- `Gtk.Dialog` is deprecated since GTK 4.10 but is still what Granite and first-party apps use; expect deprecation warnings.
- Button order: alternatives, then Cancel, then the affirmative one at the very end (HIG `providing-feedback`). One suggested **or** destructive action per dialog.
- Preferences dialogs: transient, **not** modal; changes apply immediately (HIG `container-widgets`).
