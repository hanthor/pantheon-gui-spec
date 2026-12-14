---
name: component-adw-navigation-view
description: Adw.NavigationView and Adw.NavigationPage as used by elementary Videos and the Switchboard host for page-to-page navigation with a back button. Use when an app has a drill-down page stack; otherwise a Gtk.Stack with Granite.BackButton is enough.
---

# Adw.NavigationView / NavigationPage

Videos: `Adw.NavigationView` with `Adw.NavigationPage`s, each page carrying a hand-built `Gtk.HeaderBar` (no `Adw.HeaderBar`, no `Adw.init`)
(`audits/videos.md` pattern 1; `videos/src/Widgets/HeaderBar.vala:41`, `src/Window.vala:84`).
The Switchboard host wraps every plug in `Adw.NavigationPage (plug_widget, plug.display_name)` (`switchboard:src/Application.vala:174-178`), which is why plugs supply their own header bar.
HIG `button`/`creating-layouts`: the back button names the previous view (`components/back-button.md`); a `Gtk.Stack` gives the slide animation if you do not need page history.
Adds a libadwaita dependency; see `skills/toolkit-targeting`.
