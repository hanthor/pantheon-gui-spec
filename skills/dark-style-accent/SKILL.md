---
name: dark-style-accent
description: Handle dark/light style and the user accent color in Pantheon apps - Granite.init and Granite.StyleManager (7.7+), Granite.Settings portal/AccountsService sources, forcing dark for media apps, app CSS with @accent_color, and the granite-9 changes. Use when an app must follow or override the system color scheme, tint UI with the accent color, or fix dark-mode bugs.
---

# Dark style & accent color

Sources: Granite 7.9.0 `lib/StyleManager.vala`, `lib/Widgets/Settings.vala`, develop `apis/color-scheme.md` (**outdated for >=7.7**), audits.

## Default: do nothing beyond `Granite.init ()`

Since Granite **7.7.0**, `Granite.init ()` (call it in `startup()` after `base.startup ()`, as every first-party GTK4 app does) creates a per-display
`Granite.StyleManager` (`StyleManager.vala:37-41`) that
- loads the Granite stylesheet (light or dark) and re-selects it when `gtk-application-prefer-dark-theme` changes (`:60-67,80-160`),
- follows `Granite.Settings.prefers_color_scheme` when `StyleManager.color_scheme == NO_PREFERENCE` (`update_color_scheme`, `:162-182`),
- injects the user accent as `@define-color accent_color <rgba>` at priority `THEME + 2` and updates it live (`:186-195`),
- auto-loads `<GResource base path>/Application.css` (`:84-95`).
Calendar and Tasks contain **no** dark-mode code at all and are correct (`audits/calendar.md` pattern 7, `audits/tasks.md`).
The docs' recipe (`gtk_application_prefer_dark_theme = granite_settings.prefers_color_scheme == DARK` plus a notify handler) is still copied by Camera, Screenshot, Files
and Terminal (`TerminalWidget.vala:759`) - redundant on 7.7+, required only on Granite < 7.7.

## Where values come from (`Widgets/Settings.vala`, 7.9)

| Value | Primary source | Fallback |
|-------|----------------|----------|
| `prefers_color_scheme` (`NO_PREFERENCE`/`DARK`/`LIGHT`) | XDG settings portal `org.freedesktop.appearance` `color-scheme` (`:154-170`) | `io.elementary.pantheon.AccountsService` `PrefersColorScheme` over the system bus (needs `--system-talk-name=org.freedesktop.Accounts` in Flatpak, per the property doc comment); finally `NO_PREFERENCE` |
| `accent_color` (`Gdk.RGBA`) | portal `org.freedesktop.appearance` `accent-color` `(ddd)` (`:118-135`) | `#3689e6` (Blueberry 500) (`:141`) |

Headless/portal-less runs log CRITICAL/WARNING from `Settings.vala` (observed when running the template under Xvfb) and continue with defaults.

## Overriding

```vala
// Force dark for a content-centric app (photos, video, camera) - Granite 7.7+:
Granite.StyleManager.get_default ().color_scheme = Granite.Settings.ColorScheme.DARK;
// Follow system again:
Granite.StyleManager.get_default ().color_scheme = Granite.Settings.ColorScheme.NO_PREFERENCE;
```
(`granite-7.9/demo/GraniteDemo.vala:127-141` wires exactly this to a stateful `app.color-scheme` action with Light/System/Dark toggle buttons.)
Older idiom (Granite 6 / GTK3): `Gtk.Settings.get_default ().gtk_application_prefer_dark_theme = true` (Photos is always dark: `photos/src/Application.vala:91`; Code/Terminal expose a `prefer-dark-style` GSettings key and fall back to system, `terminal/src/Widgets/TerminalWidget.vala:758-767`, `code/src/MainWindow.vala:339-343`).
Only force a scheme when content demands it; HIG's accessible-configuration rule says ask the OS.

## Using the accent in your own CSS

```css
.my-highlight { border-bottom: 2px solid @accent_color; }
.my-label.accent { }              /* or add Granite.CssClass.ACCENT: color mixes accent with fg */
```
`@define-color accent_color` is current for 7.9. **Granite `main` (granite-9) switches to a CSS custom property**: `:root { --accent-color: <rgba>; }` (`granite/lib/StyleManager.vala:117`), so write `var(--accent-color)` when targeting granite-9 only.
Per-object colors (calendar/list colors) are a different thing: use `Granite.STYLE_CLASS_COLOR_BUTTON` swatches and a per-color `Gtk.CssProvider` (`audits/calendar.md` pattern 4, `audits/tasks.md` pattern 3).
Never hard-code hex for chrome. Palette: `tokens/palette.md`.

## granite-9 (main) differences, for forward compatibility

- `Granite.Settings.ColorScheme` enum and `prefers_color_scheme` are **gone**; `Granite.Settings` keeps `accent_color` only (`granite/lib/Widgets/Settings.vala`).
- `StyleManager.color_scheme` is `Gtk.InterfaceColorScheme` (`DEFAULT/LIGHT/DARK`; GTK >= 4.22) (`granite/lib/StyleManager.vala:45`); `Gtk.Settings.gtk_interface_color_scheme` is the system value.
- Practical rule: if you only call `Granite.init ()` and never touch these APIs, your app works on both.

## Checklist

- [ ] `Granite.init ()` in `startup()`; no custom `Gtk.CssProvider` for dark.
- [ ] No hex colors in CSS except per-object user colors.
- [ ] If forcing dark: justified (media/content app) and uses `StyleManager`, not a theme name.
- [ ] No `gtk_theme_name`/`gtk_icon_theme_name` assignments (Videos/Music still do; legacy, `audits/videos.md` pattern 5).
- [ ] Flatpak: `--system-talk-name=org.freedesktop.Accounts` only if you rely on the AccountsService fallback.
