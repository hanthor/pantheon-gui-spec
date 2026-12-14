---
name: empty-state
description: Design first-launch, empty-library, no-results and no-device states in a Pantheon app with Granite.Placeholder and a Gtk.Stack, following the HIG Welcome Screen rules. Use when a view can be empty, when onboarding needs configuration, or when reviewing a blank window.
---

# Empty and welcome states

Widget: `components/placeholder.md`. HIG: `widgets/ui-toolkit-elements/welcome-screen`, `user-workflow/first-launch-experience`, `design-philosophy/accessible-configuration`.

1. If the app works without setup, open straight to content; if no content exists, show a **Welcome/Placeholder in the main window** (never a separate configuration dialog or wizard; "Wizard Anti-Pattern" is cited in the HIG).
2. Copy: Title Case title naming the situation ("No Videos Open"), sentence-case one-line description, then 1-3 actions. Each action = icon + verb-first Title Case name + one-line description of what it does ("Change Music Folder" / "Load music from a folder, a network or an external disk").
3. Switch between content and placeholder with a `Gtk.Stack` driven by the model (`items_changed`) so clearing the library returns to the welcome screen, not an empty list.
4. Search with no hits reuses the placeholder with updated `title`/`description` (Videos `LibraryPage.vala:65-68,164`).
5. Required account/config (mail): present it in-window like a welcome screen (Mail's accounts state, `audits/mail.md` pattern 6). Delay "no device" placeholders slightly so they do not flash during detection (Camera `audits/camera.md` pattern 4).
6. Legacy: GTK3 apps use `Granite.Widgets.Welcome` (Code `WelcomeView`); port to `Granite.Placeholder`.
Template: `templates/vala-gtk4/src/MainWindow.vala` (welcome with add action then content).
