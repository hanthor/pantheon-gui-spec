---
name: quick-start
description: Scaffold a new Pantheon (elementary OS) GUI app in Vala + Meson + GTK4 + Granite 7 that builds, installs, passes appstream/desktop validation and has welcome state, header bar, toast-undo, saved window state, i18n and a Flatpak manifest. Use when asked to create, bootstrap or start a new elementary OS app.
---

# Quick start: new Vala/GTK4/Granite app

Prereq decision already made in `skills/toolkit-targeting`: GTK4 + `granite-7` >= 7.7.0, runtime `io.elementary.Platform//9.1`.

```bash
scripts/new-app.sh io.github.yourname.myapp "My App" ~/dev/myapp     # copies templates/vala-gtk4, renames ids/namespace
cd ~/dev/myapp && meson setup build --prefix=/usr && ninja -C build && ./build/io.github.yourname.myapp
```

Dependencies (elementary OS / Ubuntu-family): `meson valac libgranite-7-dev libgtk-4-dev libgee-0.8-dev`
(package names used by the first-party CI: `calendar/.github/workflows/ci.yml` installs `libgranite-7-dev libgtk-4-dev meson valac`).
Add `libadwaita-1-dev` only if you use an `Adw.*` widget.
The Flatpak route needs no host libs: `flatpak install appcenter io.elementary.Platform//9.1 io.elementary.Sdk//9.1`
(remote `appcenter` = `https://flatpak.elementary.io/repo.flatpakrepo`, from develop `the-basic-setup`), then
`flatpak-builder --user --install --force-clean build-flatpak io.github.yourname.myapp.yml`.

## What the template contains (all verified by building against Granite 7.9.0)

| File | Teaches |
|------|---------|
| `meson.build` | project id = app id (RDNN), `granite-7 >= 7.7.0` + `gtk4`, `Config.vala.in` for gettext constants, gresource, `gnome.post_install` |
| `src/Application.vala` | `base.startup (); Granite.init ();` order used by all first-party GTK4 apps; gettext binding in `construct`; `app.quit` + `<Control>q` |
| `src/MainWindow.vala` | `Gtk.HeaderBar` + `default-decoration`; gear menu button at the **end** with F10 tooltip; `Granite.Placeholder` welcome; `Granite.Toast` with Undo; saved size via `Settings.bind` |
| `data/*.desktop.in`, `*.metainfo.xml.in` | translatable via `i18n.merge_file`; developer, OARS, branding, screenshot, releases (see `skills/appcenter-metainfo`) |
| `data/*.gschema.xml` | window-width/height/is-maximized (always-saved, `skills/always-saved`) |
| `data/Application.css` + gresource | CSS auto-loaded by Granite from `<base path>/Application.css` |
| `data/icons/{16..128}.svg` | **placeholders** - replace with hand-drawn, pixel-fitted icons (`tokens/icons.md`) |
| `po/` | `POTFILES`, empty `LINGUAS`; regenerate with `ninja <id>-pot` / `-update-po` (`skills/i18n-meson`) |
| `io.github.example.helloapp.yml` | Flatpak manifest on `io.elementary.Platform//9.1`, minimal finish-args |

## Next steps, in order

1. Replace icons, screenshot URL, developer, license headers, `Categories`.
2. Run `scripts/lint-app.sh .` and `appstreamcli validate --no-net data/*.metainfo.xml.in` (needs the `.in` merged: validate the installed file instead).
3. Add features by pattern: `skills/header-bar-menus`, `skills/dialogs-feedback`, `skills/lists-sidebars`, `skills/notifications-portals`.
4. Package: `skills/flatpak-packaging`; publish: `skills/appcenter-metainfo`.

## Known limits of the template

- Compiled and run headless (Xvfb) against locally built Granite 7.9.0; rendered with the host GTK theme, so the **elementary look is unverified** here.
- It uses `Gtk.HeaderBar` directly. Terminal/Calendar use `Adw.HeaderBar` (libadwaita) - both are in production; no Adw dependency is the Granite-preferred route.
- `Granite.Dialog`/`MessageDialog` subclass `Gtk.Dialog`, deprecated since GTK 4.10 yet used by every first-party app; the template avoids dialogs.
