---
name: switchboard-plug
description: Author a Switchboard (System Settings, io.elementary.settings) plug in Vala - meson shared_module install path, get_plug entry point, Switchboard.Plug abstract members, own header bar, settings pages, search/deep-link support, i18n and metainfo addon. Use when adding a settings pane to elementary OS Settings or reviewing a settings-* repo.
---

# Switchboard plug

Everything below is from reading the host (`elementary/switchboard` @ `0381af7`, cited `switchboard:`) and two shipped plugs
(`audits/switchboard-plug-display.md`, `audits/switchboard-plug-keyboard.md`). **There is no maintained developer guide**: the README links a stale
`valadoc.org/switchboard-2.0` page (`switchboard:README.md:37-39`); the `docs.elementary.io` mirrors have no plug page. The sample is `switchboard:sample/SamplePlug.vala`
(built with `-Dexample=true`). **Plugs cannot be published to AppCenter** (`publishing-requirements.md:39`); they ship as distro packages
(e.g. apt `switchboard-plug-display`). Verify against a current checkout before shipping: the host moves (it is now the "Settings" app, id `io.elementary.settings`).

## Toolchain

Host requires `gtk4 >= 4.20`, `granite-7 >= 7.7.0`, `libadwaita-1 >= 1.4`, `gee-0.8`, `gmodule-2.0 >= 2.76` (`switchboard:meson.build:33-40`).
Plugs: `dependency('switchboard-3')`, `granite-7`, `gtk4`, usually `libadwaita-1` (for `Adw.HeaderBar`/`Adw.Clamp`/`Adw.NavigationPage` interplay).

## 1. meson.build

```meson
switchboard_dep = dependency('switchboard-3')
switchboard_plugsdir = switchboard_dep.get_variable('plugsdir', pkgconfig_define: ['libdir', libdir])

shared_module(
    meson.project_name(),                       # e.g. 'display'
    plug_files, plug_resources, config_vala,
    dependencies: [glib_dep, gobject_dep, gio_dep, granite_dep, gtk_dep, adw_dep, switchboard_dep],
    install: true,
    install_dir: switchboard_plugsdir / 'hardware'     # subdir is organisational only
)
```
`plugsdir=${libdir}/switchboard-3` (`switchboard:lib/meson.build:44`); the host scans `/usr` and `/usr/local` lib dirs recursively for `application/x-sharedlib` files
(`switchboard:lib/PlugsManager.vala:40-51,93-97`). It must be a `shared_module`, not a `library`.

## 2. Entry point and class

```vala
public Switchboard.Plug get_plug (Module module) {          // exact name; host does module.symbol ("get_plug")
    return new MyPlug.Plug ();                              // null => "Unknown plugin type", plug skipped
}

public class MyPlug.Plug : Switchboard.Plug {
    public Plug () {
        var settings = new Gee.TreeMap<string, string?> (null, null);
        settings.set ("display", null);                      // settings://display deep link -> search_callback location
        Object (
            category: Category.HARDWARE,                     // PERSONAL | HARDWARE | NETWORK | SYSTEM
            code_name: "io.elementary.settings.display",
            display_name: _("Displays"),
            description: _("Configure resolution and position of monitors and projectors"),
            icon: "preferences-desktop-display",
            supported_settings: settings
        );
    }
    public override Gtk.Widget get_widget () { /* build once, cache */ }
    public override void shown () {}
    public override void hidden () {}
    public override async Gee.TreeMap<string, string> search (string search) { /* "Section → Item" -> location */ }
    public override void search_callback (string location) { /* e.g. stack.visible_child_name = location */ }
}
```
Abstract members (`switchboard:lib/Plug.vala:89-118`): `get_widget`, `shown`, `hidden`, async `search`, `search_callback`. Optional `can_show` (`:74`).
Bind gettext yourself in the constructor (`DisplayPlug.vala:30-31`).

## 3. UI contract

The host wraps your widget in an `Adw.NavigationPage (plug_widget, plug.display_name)` (`switchboard:src/Application.vala:174-178`) and shows **no header bar for it**: supply your own.
Both audited plugs build: `Gtk.Box (VERTICAL) { Adw.HeaderBar{ title_widget = Gtk.StackSwitcher, flat }, Gtk.Stack }`, then pages with
`Granite.HeaderLabel` section headers (+`secondary_text`) inside an `Adw.Clamp`. The host also ships `Switchboard.SettingsPage` / `SettingsSidebar`
(`switchboard:lib/SettingsPage.vala:10`, replacing the Granite classes deprecated in 7.5.0) with header/status/switch/avatar properties; neither audited plug uses them, so
treat them as available-but-unproven and read their doc comments first.
Make optional pages conditional (schema/hardware present) like `DisplayPlug.vala:53-65`. Equal-width switcher buttons via a `Gtk.SizeGroup` (`:71-82`).

## 4. Settings storage and system access

Plugs are thin binders: `new Settings ("org.gnome.settings-daemon.plugins.color")` + `settings.bind (...)` (`NightLightView.vala:78-94`); D-Bus proxies declared as Vala `[DBus (name=...)]` interfaces
(`MutterDisplayConfig.vala:22`). Always-saved semantics apply: no Apply button unless the change is risky (the display plug applies after a revert prompt - see its audit).
Own schema: ship it, name it `io.elementary.settings.<plug>` (display: `data/display.gschema.xml:2`).

## 5. i18n, resources, metainfo

`gettext_name = 'io.elementary.settings.' + meson.project_name()`; `-DGETTEXT_PACKAGE`; `Config.vala.in`; `i18n.gettext (..., preset: 'glib')`.
CSS in a gresource with prefix `/io/elementary/settings/<plug>` loaded with a per-widget `Gtk.CssProvider`.
Metainfo is `type="addon"` with `<extends>io.elementary.settings</extends>`, `<translation type="gettext">`, `<developer>`, `<releases>`; **no** `<launchable>`/`.desktop` (`data/display.metainfo.xml.in:2-4`). A separate `po/extra` catalog covers the metainfo.

## 6. Test loop

Install to `/usr/lib/<multiarch>/switchboard-3/<category>/` (or `/usr/local`), then `io.elementary.settings` (restart it; plugs load at start). `code_name` is also what an "open-plug" command uses to recognise a plug (doc comment, `switchboard:lib/Plug.vala:44`); that command does not exist: `plug_to_open` is read but never assigned (`switchboard:src/Application.vala:106-117`), there is no `OptionEntry`, and a non-`settings://` URI logs "Calling Switchboard directly is unsupported" (`:60-66`; `reference/open-questions.md` row 4). Measured page, header and sidebar layout of the host and three plugs: `reference/core-apps/switchboard.md`. Deep links use the `settings://` scheme via `supported_settings` (`Granite.SettingsUri`, `tokens/style-classes.md`).

## Pitfalls seen in the wild

- Pinning to `Granite.STYLE_CLASS_*` removed in granite-9 (keyboard plug uses ~7; will not build on `main`) - use `Granite.CssClass.*` (`tokens/style-classes.md`).
- `Gtk.ComboBoxText`/`Gtk.ActionBar` inside GTK4 plugs are legacy; prefer `Gtk.DropDown`.
- Version skew between `meson.build` and metainfo releases is common in these repos; keep them equal.
