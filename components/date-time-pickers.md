---
name: component-date-time-pickers
description: Granite.DatePicker, Granite.TimePicker and Granite.DateTime helpers for locale-aware date and time entry and formatting. Use in editors that take dates or times; format display strings with Granite.DateTime, never by hand.
---

# DatePicker / TimePicker / DateTime

- `Granite.DatePicker : Gtk.Entry, Gtk.Buildable` (`lib/Widgets/DatePicker.vala:11`): `format` (construct), `date` (`GLib.DateTime`), `DatePicker.with_format (string)`; popup calendar.
- `Granite.TimePicker : Gtk.Entry` (`lib/Widgets/TimePicker.vala:11`): signal `time_changed ()`, `format_12`, `format_24`, `TimePicker.with_format (f12, f24)`.
- `Granite.DateTime` (`lib/DateTime.vala`): relative and locale formats, e.g. `get_relative_datetime`, `get_default_time_format` (Calendar, `TodayEventMonitor.vala:137-142`).
Calendar and Tasks use both pickers (`audits/calendar.md` pattern 3, `audits/tasks.md` pattern 7). In `granite-9` main the **demo** page for the pickers was removed (`audits/granite-demo.md`); verify the classes still exist in `main` before depending on them.
HIG `text`: respect locale date formats and RTL; use these helpers rather than `strftime`.
