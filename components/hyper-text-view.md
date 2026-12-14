---
name: component-hyper-text-view
description: Granite.HyperTextView - Gtk.TextView subclass that detects and opens URLs in text. Use for read-only or editable notes that should make links clickable.
---

# Granite.HyperTextView

`public class Granite.HyperTextView : Gtk.TextView` (`lib/Widgets/HyperTextView.vala:24`). Links in the buffer become clickable; the Granite demo page is `HyperTextViewGrid.vala`.
Use for descriptions/notes (e.g. an event or task description). It does not render markup; for rich text build your own `Gtk.TextBuffer` tags.
