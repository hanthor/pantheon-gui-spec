---
name: component-placeholder
description: Granite.Placeholder - welcome and empty-state widget with title, description, icon and action buttons. Use for first-launch, empty library, no-results and no-device states.
---

# Granite.Placeholder

`public class Granite.Placeholder : Gtk.Widget` (`lib/Widgets/Placeholder.vala:23`). `Placeholder (string title)`; properties `title`, `description` (markup allowed per its doc comment), `icon` (`GLib.Icon`);
`append_button (Icon icon, string label, string description) -> Gtk.Button` (`:125`). Replaces the removed GTK3 `Granite.Widgets.Welcome`.

```vala
var placeholder = new Granite.Placeholder (_("No Videos Open")) {
    description = _("Select a source to begin playing."),
    hexpand = true, vexpand = true
};
var open_button = placeholder.append_button (new ThemedIcon ("document-open"), _("Open file"), _("Open a saved file."));
```
(verbatim, Videos `WelcomePage.vala:26-34`.) Search and no-result states reuse it by updating `title`/`description`.
HIG `welcome-screen`: two label sets (the situation, then the actions); Title Case title, verb-first action names with a one-line description; Action icons (Places icons for locations);
when the user clears the library return to this screen, not an empty list. Make it a page in a `Gtk.Stack` and switch on model emptiness (`skills/empty-state`).
Not universal: Tasks and Calendar use dim labels instead (`audits/tasks.md` pattern 5); prefer Placeholder in new apps.
Do not edit a button's label by reaching into its child grid (Videos does, commented "hacky").
