---
name: component-validated-entry
description: Granite.ValidatedEntry - Gtk.Entry with is_valid, min_length and regex validation and an error/success indicator. Use for input that must match a pattern before an action is enabled.
---

# Granite.ValidatedEntry

`public class Granite.ValidatedEntry : Gtk.Entry` (`lib/Widgets/ValidatedEntry.vala:37`). Properties `is_valid`, `min_length`, `regex`; constructor `ValidatedEntry.from_regex (Regex)`.
Screenshot's save dialog sets `is_valid` from name checks and shows an error revealer when invalid (`screenshot-tool/src/SaveDialog.vala:92,188-196`); HIG: disable (not hide) the dialog's confirming button while input is invalid
(bind `is_valid` to the button's `sensitive`; that binding itself was not found in the audited code). Date/time entry widgets: `components/date-time-pickers.md`.
