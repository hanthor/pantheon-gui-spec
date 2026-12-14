---
name: component-message-dialog
description: Granite.MessageDialog - elementary-styled alert with primary and secondary text, icon, badge, custom_bin and show_error_details. Use for errors and confirmations that need a decision; for reversible actions use a toast with undo instead.
---

# Granite.MessageDialog

`public class Granite.MessageDialog : Granite.Dialog` (`lib/Widgets/MessageDialog.vala:34`). Constructors: `MessageDialog (primary, secondary, Icon image_icon, ButtonsType = ...)`
and `with_image_from_icon_name (primary, secondary, icon_name, buttons)` (`:195,225`). Members: `primary_label`, `secondary_label`, `custom_bin` (`Gtk.Box`, `:155`),
`badge_icon`, `image_icon`, `show_error_details (string)` (`:307`).

GTK4 pattern used by the first-party apps (verbatim, Music `src/MainWindow.vala:101-128`):

```vala
var dialog = new Granite.MessageDialog (
    _("Couldn't add audio files"),
    e.message,
    new ThemedIcon ("document-open")
) {
    badge_icon = new ThemedIcon ("dialog-error"),
    modal = true,
    transient_for = this
};
dialog.present ();
dialog.response.connect (dialog.destroy);
```
Confirm-with-destructive (Terminal `src/Dialogs/UnsafePasteDialog.vala`): `buttons: Gtk.ButtonsType.NONE` in `Object ()`, add buttons, give the accept button `Granite.CssClass.DESTRUCTIVE`,
set the default response to CANCEL, put a "don't ask again" `Gtk.CheckButton` in `custom_bin` bound to a GSettings key.

HIG text rules (`providing-feedback`): primary = brief, sentence case, no period (questions keep `?`); secondary = detail with side effects, sentence case **with** period;
buttons are verbs/nouns ("Delete 13 Songs"), never "OK"; suggested action focused by default; destructive not focused. No window title.
Gotchas: a few first-party calls omit `transient_for` (Screenshot is windowless, `audits/screenshot-tool.md` pattern 4); set it whenever a window exists. The class doc comment shows GTK3 `run ()`: ignore it.
