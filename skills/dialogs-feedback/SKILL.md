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

## Asking a synchronous question in GTK4 (no `Gtk.Dialog.run ()`)

`run ()` is gone in GTK4, and a code path that must act on the answer in the same call (a close handler, a "really cancel?" guard) has two patterns. The TunaOS installer's Pantheon frontend uses the first: `frontends/pantheon/tuna_installer_pantheon/gates.py`, `run_dialog ()` (a nested `GLib.MainLoop`, quit from `response` and `close-request`, dialog destroyed by the caller), asked from `app.py` `_confirm_cancel` / `_on_delete` / `request_cancel`.

| Pattern | Use when | Cost |
|---------|----------|------|
| **Async response**: `present ()`, `connect ("response", ...)`, act in the handler, `destroy ()` | Default. Nothing else in the call stack needs the answer | The caller returns at once: a close handler must return `true` (keep the window) and finish the close itself later |
| **Nested main loop**: spin a `MainLoop` until `response`, return the id | A handler must return a value now (`close-request`) or code reads linearly | Everything else keeps running inside the nested loop: timers, IO watches, child-process watches, a second close request |

The nested loop needs a **pending-question guard**, and the audit (finding M3) found two bugs in the app around it:

1. **Reentrancy.** While "Cancel the installation?" was up, a second close request (Alt+F4, the window's close button) ran the handler again: a second nested loop and a second dialog. Keep one flag (`_asking`), refuse a second question while it is set, clear it in `finally`.
2. **Stale state after the answer.** The loop was running while the install process exited, so answering "Cancel installation" then cancelled a finished install. Re-check the facts after the answer returns (is the operation still running, is the window still open and not closing) before acting on it.

Also handle **window-close-during-dialog**: the parent can be destroyed while the nested loop runs; a programmatic `close ()` or a session end can do it even with a modal, `transient_for` dialog (not tested), so the dialog must answer "no" (`DELETE_EVENT` on `close-request`, as `run_dialog` does) and the caller must not touch widgets after the loop returns without checking they are alive. With the async pattern the same guard applies: a `_pending_question` flag, and the response handler re-checks state.

## Notifications

Sentence-case title, no period (questions keep `?`); app icon is automatic, optional badge icon via `notification.set_icon (new ThemedIcon ("process-completed"))`; respect Do Not Disturb (the shell does); **no global in-app on/off toggle**: link to `settings://notifications` (`Granite.SettingsUri.NOTIFICATIONS`). Details: `skills/notifications-portals`.

## Anti-patterns

"Are you sure?" for undoable things; OK/Yes/No buttons; stacking multiple toasts for one burst; toasts for background results while unfocused; badge counting totals; dialogs for validation (disable the button or show inline instead: `Granite.ValidatedEntry`).
