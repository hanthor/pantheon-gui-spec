---
name: actions-shortcuts
description: Define GLib actions, accelerators and the standard Pantheon shortcut set (Ctrl+Q, Ctrl+Z, F10, Ctrl+F, Ctrl+N ...) with set_accels_for_action, add_action_entries and tooltip accelerators. Use when adding commands, keyboard shortcuts, menu items or launcher actions.
---

# Actions and shortcuts

Source: develop `apis/actions`; code in `templates/vala-gtk4/src/Application.vala`, `audits/terminal.md` (action table at `MainWindow.vala:38-62,70-87`).

- Every command is a `GLib.Action` (`SimpleAction`), registered on the app (`app.` prefix) or window (`win.`); buttons, menu items, notifications and launcher actions point at it by name (`action_name = "app.quit"`).
```vala
var quit_action = new SimpleAction ("quit", null);
quit_action.activate.connect (quit);
add_action (quit_action);
set_accels_for_action ("app.quit", {"<Control>q"});
```
- Bulk registration: a `const ActionEntry[]` + `add_action_entries (ENTRIES, this)` on a `SimpleActionGroup` inserted as `win` (Terminal). Accelerators in a map applied with `app.set_accels_for_action ("win." + name, accels)`.
- Tooltips and menu items show the accelerator: `Granite.markup_accel_tooltip`, `Granite.AccelLabel` (`components/accel-label.md`).
- Enable/disable actions via `enabled` to avoid "widgets that do nothing".

Conventional shortcuts to honor (HIG `always-provide-an-undo` for Ctrl+Z; docs/example apps for the rest): `<Control>q` quit, `<Control>z` undo, `F10` primary menu (`MenuButton.primary = true`), `<Control>f` find (Terminal uses `<Control><Shift>f` because terminals pass Ctrl+F to programs; that rationale is an inference), `<Control>n` new, `<Control>o` open, `<Control>s` save (only where explicit saving exists), `<Control>w` close, `F11` fullscreen (Terminal).
Check for conflicts with system shortcuts before choosing global ones; user-editable custom shortcuts live in Settings (`Granite.SettingsUri.SHORTCUTS`).
Launcher actions reuse `app.` actions (`skills/notifications-portals`). Always set `Gtk.Window.title` and tooltips in sentence case.
