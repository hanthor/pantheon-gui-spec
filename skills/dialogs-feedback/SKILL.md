---
name: dialogs-feedback
description: Choose and write the right feedback mechanism in a Pantheon app - Granite.Toast, Gtk.InfoBar, Granite.MessageDialog, system notification, dock badge/progress - with button order, suggested/destructive styling, and wording rules. Use when adding errors, confirmations, undo, progress or any user message.
---

# Dialogs and feedback

HIG `widgets/providing-feedback`. Widgets: `components/message-dialog.md`, `components/toast.md`, `components/dialog.md`, `components/application-service.md`.

| Need | Use |
|------|-----|
| Affirm a user action, offer Undo, "done, view result" | **Toast** (ephemeral, focused window) |
| Persistent contextual info/question/warning/error with optional action, non-blocking | **Info bar** (`Gtk.InfoBar`: information white, question blue, warning yellow, error red; errors only when critical) - Calendar uses it for offline/errors (`audits/calendar.md`) |
| Decision needed, extensive info, multiple actions | **Message dialog** |
| Result of a background task while window unfocused | **System notification** (`GLib.Notification`); toast only if focused |
| Long-running task state on the icon | **Progress bar / badge** in the dock |
| Reversible destructive action | Toast with Undo - **not** a dialog |

## Message dialog rules

- Primary text: short, suggests the action, sentence case, no terminal period (questions keep `?`). Secondary: detail and side effects, sentence case, ends with a period. No window title.
- Buttons: affirmative at the very end; Cancel right before it; alternatives before Cancel; incidental actions (Help) at the start. Labels are explicit actions ("Delete 13 Songs", "Shut Down…"), never OK.
- Suggested action: `Granite.CssClass.SUGGESTED`, focused by default. Destructive (cannot be undone): `Granite.CssClass.DESTRUCTIVE`, **not** focused (set default response to Cancel). Only one suggested-or-destructive action per dialog.
- Errors: `show_error_details (e.message)`; icon `dialog-error`/`dialog-warning`; do not show raw GLib messages as the primary text.
- GTK4: `dialog.present ()` + `response.connect`, `destroy ()` in the handler; set `transient_for` (and `modal`) unless the app has no window. No `run ()`.

## Notifications

Sentence-case title, no period (questions keep `?`); app icon is automatic, optional badge icon via `notification.set_icon (new ThemedIcon ("process-completed"))`; respect Do Not Disturb (the shell does); **no global in-app on/off toggle**: link to `settings://notifications` (`Granite.SettingsUri.NOTIFICATIONS`). Details: `skills/notifications-portals`.

## Anti-patterns

"Are you sure?" for undoable things; OK/Yes/No buttons; stacking multiple toasts for one burst; toasts for background results while unfocused; badge counting totals; dialogs for validation (disable the button or show inline instead: `Granite.ValidatedEntry`).
