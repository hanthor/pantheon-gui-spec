---
name: toolkit-targeting
description: Decide which toolkit a Pantheon (elementary OS) app targets - GTK3 + Granite 6 + libhandy versus GTK4 + Granite 7 (+ optional libadwaita) - with the verified per-app status and a GTK3-to-GTK4 idiom map. READ FIRST for any Pantheon task: building a new app, editing an existing elementary app, or copying code from an elementary repo.
---

# Toolkit targeting (verified 2026-12-14)

**Short answer: new apps are GTK4 + `granite-7` + Flatpak runtime `io.elementary.Platform//9.1`.
The migration is incomplete: four first-party apps (Files, Code, Mail, Photos) are still GTK3 + Granite 6 + libhandy on their main branch.**
Never mix the two idiom sets in one file, and never paste code from a GTK3 app into a GTK4 app.

## What the platform ships (source of truth)

`elementary/flatpak-platform` @ `f8d3251` (2026-12-13), `io.elementary.Sdk.json.in`, built as runtime branch `9.1`
(`.github/workflows/release.yml:12`), based on `org.gnome.Platform` 51 (`:6-8`). Modules inside it:

| Module | Version | Toolkit | Line |
|--------|---------|---------|------|
| `granite` (pkg `granite`, GIR Granite-6.0) | tag 6.3.0 | GTK3 | `:158-164` |
| `granite-7` (pkg `granite-7`) | tag 7.9.0 | GTK4 | `:177-186` |
| `stylesheet` | tag 8.2.2 | has `gtk-3.0` and `gtk-4.0` trees | `:98-104` |
| `icons` | tag 9.0.0 | - | `:62-68` |

So the runtime deliberately carries **both** generations. Granite `main` is `granite-9` (`meson.build:2-5`, needs `gtk4 >= 4.22`,
`meson.build:52`) and is **not** in the runtime; no audited repo depends on it yet. Treat granite-9 as upcoming:
it deletes the deprecated `STYLE_CLASS_*`, `SettingsSidebar`, `SettingsPage`, `Granite.Settings.ColorScheme`
(see `skills/dark-style-accent`, `audits/granite-demo.md`).

### What else the runtime and the platform answer (verified 2026-12-14; `reference/open-questions.md`)

- **GTK3 is in runtime 9.1**: it is inherited from `org.gnome.Platform` 51, whose platform stack lists `sdk/gtk+-3.bst` (GTK 3.24.52) beside GTK 4.24.2 and libadwaita (`gnome-build-meta` branch `gnome-51`, `elements/sdk-platform.bst:28-34`). **libhandy is not in the runtime**: Code, Mail and Photos build `libhandy-1.8.3` in their own manifests.
- **Granite 9** (`main`, `9.0.0`) is used today by `elementary/onboarding`, `shortcut-overlay` and `feedback` only (`gh search code granite-9`); the OS-9 SDK seeds list `libgranite-9-dev`. Every audited app and host above is on `granite-7`. Write to 7.9.
- **Wayland**: Secure Session (Wayland) was opt-in in OS 8.0 and the default in OS 8.1 (blog, 2025-12-22); Gala `main` README: "Support for X11 was dropped in OS9". Dock and Wingpanel are ordinary GTK4 windows promoted by the `io_elementary_pantheon_shell_v1` protocol (`reference/core-apps/dock.md`, `wingpanel.md`), so do not assume X11 features.
- **Theme**: the runtime's widget theme is `stylesheet` 8.2.2, not Granite's own Gtk sheet (`tokens/theme-metrics.md`).

## Per-app status (from each repo's own meson.build, see `audits/<app>.md`)

| Repo | Commit audited | Toolkit | Granite | Adw/Hdy | Manifest runtime |
|------|----------------|---------|---------|---------|------------------|
| Files | `95c465a` main | **GTK3** (`gtk+-3.0`) | `granite` >=6.1.0 | libhandy-1 >=0.83 | none in repo |
| Code | `31e37e1` master | **GTK3** | `granite` >=6.0.0 | libhandy-1 >=0.90 | `io.elementary.Sdk//9.1` (runtime *and* sdk) |
| Mail | `7206303` master | **GTK3** (no gtk line; webkit2gtk-4.1, libportal-gtk3) | `granite` >=6.0.0 | libhandy-1 >=1.1.90 | Platform//9.1 |
| Photos | `3361854` master | **GTK3** | `granite` >=6.0.0 | libhandy-1 | Platform//9.1 |
| Terminal | `637c622` | GTK4 >=4.1 | `granite-7` >=7.7.0 | libadwaita-1 >=1.5 | none in repo |
| Calendar | `994b86e` | GTK4 >=4.20 | `granite-7` >=7.7.0 | libadwaita-1 >=1.0 | Platform//9.1 |
| Music | `3ac3237` | GTK4 | `granite-7` >=7.6.0 | libadwaita-1 >=1.4 | Platform//9.1 |
| Videos | `8621e79` | GTK4 >=4.10 | `granite-7` >=7.3.0 | libadwaita-1 | Platform//9.1 |
| Tasks | `66de9fc` | GTK4 >=4.12 | `granite-7` >=7.7.0 | libadwaita-1 >=1.4 | Platform//9.1 |
| Camera | `fa39b20` | GTK4 | `granite-7` >=7.2.0 | none | Platform//9.1 |
| Screenshot | `7fdb2fb` | GTK4 >=4.10 | `granite-7` >=7.0.0 | none | Platform//9.1 |
| Settings plugs (display, keyboard) | `95cd559`, `151314c` | GTK4 | `granite-7` | libadwaita-1 | n/a (loaded by host) |
| Panel indicators (power, sound) | `a05fcca`, `5f2dc58` | GTK4 (sound >=4.22) | `granite-7` | none | n/a |
| Hosts: Switchboard `0381af7`, Wingpanel `f3db703` | | GTK4 (>=4.20 / see audits) | `granite-7` | Switchboard: libadwaita-1 >=1.4 | n/a |

Upstream Files has GTK4 work in progress on side branches (`gtk4`, `gtk4-port`, `jeremypw/gtk4skeleton/*` exist on
`git ls-remote`) but `main` is GTK3. Do not assume a port has landed; re-run `scripts/probe-toolkit.sh <checkout>` before relying on the table.

**Docs lag the code.** `docs.elementary.io/develop` samples are GTK4 + `granite-7` (e.g. `apis/color-scheme.md:35`), but its manifests
say `runtime-version: '8'` (`our-first-app/packaging.md:31`) and `'7.2'` (`apis/system-settings.md:36`) while real apps use `9.1`; a few HIG pages still link
`valadoc.org/gtk+-3.0`. AppCenter accepts "a native Gtk3 or Gtk4 app" (`publishing-requirements.md:23`). Trust meson.build of current first-party apps over doc prose.

## Decision rule

| Situation | Target |
|-----------|--------|
| New app | GTK4, `dependency('granite-7', version: '>= 7.7.0')`, `dependency('gtk4')`, runtime `io.elementary.Platform//9.1`. Add `libadwaita-1` **only** for a widget Granite lacks (tabs: `Adw.TabView` in Terminal; page navigation: `Adw.NavigationView` in Videos). Granite's own STANDARDS.md: "Granite ... should not have a dependency on Adw" and wants Granite equivalents over time. |
| Edit Files/Code/Mail/Photos | Stay GTK3/Granite 6 idioms (below, left column). Do not introduce GTK4 API. |
| Panel indicator / Settings plug | GTK4 + `granite-7` + host dep (`wingpanel-9`, `switchboard-3`). See `skills/wingpanel-indicator`, `skills/switchboard-plug`. |
| Porting GTK3 -> GTK4 | Granite 6 -> 7 is a breaking API change; use the map below and read `skills/legacy-gtk3`. |
| Targeting Granite 7.x vs 9 | Write to 7.9 (what the runtime ships). Avoid constants deprecated in 7.7 so the code survives granite-9. |

## GTK3 -> GTK4 idiom map (observed in the audits)

| GTK3 / Granite 6 (legacy, in Files, Code, Mail, Photos) | GTK4 / Granite 7 (new code) |
|----------------------------------------------|----------------------------|
| `box.add (w)` / `pack_start` | `box.append (w)` ; header: `pack_start`/`pack_end` still exist on `Gtk.HeaderBar` |
| `window.add (w)`; `show_all ()` | `window.child = w` ; `present ()` (no `show_all`) |
| `Gtk.Image.from_icon_name ("x", Gtk.IconSize.LARGE_TOOLBAR)` | `new Gtk.Image.from_icon_name ("x")` or `icon_name = "x"` |
| `Hdy.HeaderBar` / `Gtk.HeaderBar` with `title`/`show_close_button` | `Gtk.HeaderBar` / `Adw.HeaderBar`; `show_title_buttons`, `title_widget` |
| `Granite.Widgets.*` (Toast, Welcome, ModeButton, SourceList, ...) | `Granite.Toast`, `Granite.Placeholder`, `Granite.ModeSwitch` / linked `Gtk.ToggleButton`s; no SourceList in 7.9 |
| `dialog.run ()` | `dialog.present ()` + `response.connect (...)` + `destroy ()` |
| `Gtk.UIManager`/`Gtk.ActionGroup` (Photos) | `GLib.SimpleActionGroup` + `GLib.Menu` / `add_action_entries` |
| `Gtk.Container`, `draw` signal (Cairo) | `Gtk.Widget` + `snapshot`; `Gtk.Overlay`, `Gtk.Stack` same names |
| `Gtk.FileChooserDialog` | `Gtk.FileDialog` (async `open.begin`) |
| signal `button_press_event` | `Gtk.GestureClick` / `Gtk.EventControllerKey` |
| `Gtk.STYLE_CLASS_*` / `Granite.STYLE_CLASS_*` | `Granite.CssClass.*` (7.7+) |

## Probing a checkout

`scripts/probe-toolkit.sh <dir>` prints which of `gtk+-3.0|gtk4`, `granite|granite-7|granite-9`, `libhandy-1`, `libadwaita-1`,
`switchboard-3`, `wingpanel-9` a project's `meson.build` files declare and warns when both GTK generations appear.
