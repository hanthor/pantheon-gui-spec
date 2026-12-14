---
name: always-saved
description: Implement Pantheon's always-saved, restore-state, undo and background-task behavior - GSettings window state, auto-save, saving on close, undo via toast instead of confirmation, closing vs quitting, relaunch state. Use when adding persistence, quit/close handling, preferences, or deletion flows.
---

# Always saved, state, undo, closing

HIG `user-workflow/*`; develop `apis/state-saving`. Real implementations: Terminal (`audits/terminal.md` pattern 7), Code auto-save (`audits/code.md` pattern 6), Videos undo (`audits/videos.md` pattern 3).

## Rules

- **Changes apply instantly**; no Save/Apply for preferences; auto-save documents (Code: default on, 1000 ms debounce, saves on focus loss and tab close, hides the Save button when on: `Document.vala:366-381`, `HeaderBar.vala:254-259`).
- **Closing = hide and restore later**: persist open items, scroll position, undo history, window size (HIG `closing`). There is no minimize button; never minimize on close. Finish background work, then quit.
- **Relaunch returns to where the user left off** (HIG `normal-launch` "State"); first launch has no setup dialog (`first-launch-experience`); a user "reset" returns to the first-launch state.
- **Undo, not confirmation** for delete, send, edit, close (HIG `always-provide-an-undo`): hide the item, show a toast with Undo, perform the action after the buffer time **or** when the window closes/navigates. Ctrl+Z triggers the same undo.
- Background repeat tasks (mail fetch, due-date alerts) belong in a daemon or the background portal, not an open window (HIG `background-tasks`); on reopen show the live state.

## Window state with GSettings (verified to build; template)

```xml
<key name="window-width" type="i"><default>600</default><summary>Window width</summary><description>Last width of the main window.</description></key>
<key name="is-maximized" type="b"><default>false</default><summary>Window maximized</summary><description>Whether the window was maximized.</description></key>
```
```vala
settings.bind ("window-width", this, "default-width", DEFAULT);
settings.bind ("window-height", this, "default-height", DEFAULT);
if (settings.get_boolean ("is-maximized")) { maximize (); }
settings.bind ("is-maximized", this, "maximized", SET);
```
Schema id/path derive from the app id (`io.github.me.app` -> `/io/github/me/app/`); install with `install_data (..., install_dir: get_option('datadir') / 'glib-2.0' / 'schemas')`. Key names kebab-case.
Terminal keeps two schemas (`...saved-state` for window/tabs, `...settings` for preferences) and binds window size after `present()` (`Application.vala:316-429`). Use `GLib.Settings.bind` rather than manual get/set.
Flatpak: add `--metadata=X-DConf=migrate-path=/old/path/` when moving a schema.

## Quit and background

`app.quit` bound to `<Control>q`. If the app should keep working after the window closes, request it through the background portal (`skills/notifications-portals`) and hold the application; otherwise let the last window close end the process.
Calendar/Tasks call `Xdp.Portal.request_background` in `close_request` and destroy the window only after the call returns (`audits/calendar.md` pattern 7) - note they do so unconditionally, so users cannot opt out; prefer asking only when background work is actually pending.
