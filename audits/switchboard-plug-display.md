# Audit: Switchboard Display plug (io.elementary.settings.display)

> **Plug ID**: `io.elementary.settings.display` (code_name) · **Language**: Vala · **Source**: https://github.com/elementary/settings-display (clone dir `switchboard-plug-display`)
> **Audited commit**: `95cd559` (2026-12-13, branch `main`) · **Version in meson.build**: 8.0.3 (`meson.build:4`; metainfo already lists 9.0.0, `data/display.metainfo.xml.in:33`)
> **Toolkit (verified from src/meson.build)**: GTK4 (`gtk4`, `gtk4-x11`) + `granite-7` >=7.7.0 + `libadwaita-1` + `switchboard-3` + `pantheon-wayland-1` (`src/meson.build:30-39`)
> **Flatpak runtime (from manifest, if any)**: none - it is a `shared_module` loaded by the Settings app; no flatpak manifest in the repo
> **UI construction**: code-built (Vala), 0 .ui/.blp files. Host: `elementary/switchboard` @ `0381af7` (2026-12-08), cited below as `switchboard:`

This is a *pattern-harvest* audit (see TEMPLATE.md). Citations are `path:line` at the audited commit; `switchboard:` and `wingpanel:` prefixes point at the host repos cloned shallowly into `clones2/`.

## Toolkit & dependencies

`src/meson.build:30-39` lists glib/gio/gobject, `granite-7 >=7.7.0`, `gtk4`, `gtk4-x11`, `libadwaita-1`, `pantheon-wayland-1` and the vala `posix` lib, plus `switchboard_dep`. The host itself requires `gtk4 >=4.20`, `granite-7 >=7.7.0`, `libadwaita-1 >=1.4`, `gee-0.8`, `glib >=2.32`, `gmodule-2.0 >=2.76` (`switchboard:meson.build:33-40`). Granite is used only for small bits (HeaderLabel, TimePicker, SwitchModelButton, MessageDialog, CssClass); the chrome is `Adw.HeaderBar` + `Gtk.Stack`.

## Plugin architecture (what a NEW Switchboard plug must write)

**1. meson.build.** Build a `shared_module` (not `library`) and install it into the host's plugs dir, which comes from the `switchboard-3` pkg-config variable `plugsdir`:

```meson
switchboard_dep = dependency('switchboard-3')
switchboard_plugsdir = switchboard_dep.get_variable('plugsdir', pkgconfig_define: ['libdir', libdir])
...
    install: true,
    install_dir : switchboard_plugsdir / 'hardware'
```
(`src/meson.build:21-22`, `:41-42`). The host defines the variable as `plugsdir=${libdir}/switchboard-3` (`switchboard:lib/meson.build:44`) and scans `<prefix>/<libdir>/switchboard-3/` under `/usr` and `/usr/local` only (`switchboard:lib/PlugsManager.vala:40-51`), recursing into sub-directories (`:96-97`) and loading every regular file whose content type is `application/x-sharedlib` (`:93`). The sub-directory (`hardware`, the sample uses `system`: `switchboard:sample/meson.build:5`) is only organisational; the visible category comes from the `category` property. Module name is `meson.project_name()` (`src/meson.build:24-25`, project name `display`, `meson.build:2`).

**2. Entry point.** A free function named exactly `get_plug`, looked up with `module.symbol ("get_plug", ...)` (`switchboard:lib/PlugsManager.vala:70`) and called with the `Module`:

```vala
public Switchboard.Plug get_plug (Module module) {
    debug ("Activating Display plug");
    var plug = new Display.Plug ();
    return plug;
}
```
(`src/DisplayPlug.vala:126-130`). Returning null is logged as "Unknown plugin type" and the plug is skipped (`switchboard:lib/PlugsManager.vala:77-81`).

**3. Base class and abstract members.** `public abstract class Switchboard.Plug : GLib.Object` (`switchboard:lib/Plug.vala:21`). Construct-only properties set through `Object (...)`: `category` (enum `PERSONAL/HARDWARE/NETWORK/SYSTEM`, `:22-27,39`), `code_name` (`:47`, also used by the `open-plug` command), `display_name` (`:52`), `description` (`:57`), `icon` (`:62`), `supported_settings` (`Gee.TreeMap<string, string?>` mapping `settings://` endpoints to a location passed to `search_callback`, `:69`). Abstract members that MUST be overridden:

```vala
public abstract Gtk.Widget get_widget ();                              // lib/Plug.vala:89
public abstract void shown ();                                         // :94
public abstract void hidden ();                                        // :101
public abstract async Gee.TreeMap<string, string> search (string search);  // :111
public abstract void search_callback (string location);                // :118
```
This plug implements `get_widget` lazily (`DisplayPlug.vala:46-89`, builds once, cached in `box`), empty `shown`/`hidden` (`:91,93`), `search_callback` = `stack.visible_child_name = location` (`:95-97`), and `search` returning "Displays -> X" strings mapped to page names (`:100-123`, comment at `:99` shows the `"keyboard<sep>behavior"` format). The ctor binds the gettext domain itself (`:30-31`) and fills `supported_settings` (`:33-36`: `display`, `display/night-light`, `display/filters`). `can_show` (`switchboard:lib/Plug.vala:74`) is the optional hook to hide a plug; this plug instead adds Night Light / Filters stack pages only when the GSettings schema or hardware exists (`DisplayPlug.vala:53-65`).

**4. How the host wraps `get_widget()`.** `Adw.NavigationPage (plug_widget, plug.display_name)` with `hidden`/`shown` signals wired to the plug (`switchboard:src/Application.vala:174-178`). The plug therefore must supply its OWN header bar; the host shows none inside the page.

**5. Settings-page composition.** This plug does NOT use `Switchboard.SettingsPage` / `SettingsSidebar` (grep finds neither in `src/`). It builds `Gtk.Box(VERTICAL) { Adw.HeaderBar{title_widget = Gtk.StackSwitcher}, Gtk.Stack }` (`DisplayPlug.vala:67-85`) with the flat style class on the header (`:81`). Inner pages use `Granite.HeaderLabel` (with `secondary_text`) as section headers and an `Adw.Clamp` around the content (`Views/NightLightView.vala:8-10,78-80`; `Views/FiltersView.vala:159`).

**6. i18n and resources.** `gettext_name = 'io.elementary.settings.' + meson.project_name()` (`meson.build:8`), passed as `-DGETTEXT_PACKAGE` (`:16-19`) and written to `Config.vala` from `src/Config.vala.in` (`meson.build:22-29`, `src/Config.vala.in:1-2`); `po/meson.build:1-4` uses `i18n.gettext(... preset: 'glib')`; `po/POTFILES:1-14` lists vala sources. CSS ships in a `.gresource` with prefix `/io/elementary/settings/display` (`data/display.gresource.xml:3-5`) and is loaded per-widget with a `Gtk.CssProvider` + `add_provider_for_display` (`Widgets/DisplaysOverlay.vala:103-109`, `Views/FiltersView.vala:301`). Compiled with `gnome.compile_resources` (`data/meson.build:10-13`).

**7. Declaring/shipping.** There is a metainfo, but it is `type="addon"` with `<extends>io.elementary.settings</extends>` (`data/display.metainfo.xml.in:2-4`), `<translation type="gettext">` (`:5`), stock icon (`:10`), `<developer id="org.elementaryos">` (`:26-28`), `<releases>` (`:32`) and installed by `i18n.merge_file(... po_dir: po/extra ...)` (`data/meson.build:1-8`). No `<launchable>`, no `content_rating`, no `.desktop`. It is distro-packaged metadata, not an AppCenter listing: `develop/appcenter/publishing-requirements.md:39` says "extensions or plugins (eg. to the Panel, System Settings, or other apps) are not currently supported". Packaging = apt package `switchboard-plug-display` (repology badge, `README.md:2`). Build deps: `README.md:11-18`.

**8. Is the dev API documented?** Only: host `switchboard:README.md:37-39` ("Making Settings Plugins" -> a Valadoc link, `https://valadoc.org/switchboard-2.0/Switchboard.Plug.html`, stale: lib is now `switchboard-3`), doc-comments inside `switchboard:lib/Plug.vala`, a 76-line `switchboard:sample/SamplePlug.vala` (built with `-Dexample=true`, `switchboard:meson_options.txt:1`), and the installed `switchboard-3.deps` (`switchboard:lib/meson.build:49-52`). No in-repo vapi (valac generates it from the lib). The mirrored `develop/` and `hig/` docs have no Switchboard/Wingpanel developer page (grep of `web/md` finds only the AppCenter exclusion and an icon alt-text).

## Key patterns

### 1. Conditional stack pages by schema presence
**Widgets**: `Gtk.Stack`, `Gtk.StackSwitcher`, `Adw.HeaderBar`. **Where**: `src/DisplayPlug.vala:53-65`. **Snippet**:
```vala
var interface_settings_schema = SettingsSchemaSource.get_default ().lookup ("org.gnome.settings-daemon.plugins.color", true);
if (interface_settings_schema != null && interface_settings_schema.has_key ("night-light-enabled") &&
    MonitorManager.get_default ().night_light_supported
) {
    var nightlight_view = new NightLightView ();
    stack.add_titled (nightlight_view, "night-light", _("Night Light"));
}
```
**When to copy it**: a plug whose tabs depend on optional daemons/hardware. The stack child names (`displays`, `night-light`, `filters`) double as `search_callback` locations (`:34-36,95-97`).

### 2. Equal-width switcher buttons in the header
**Where**: `src/DisplayPlug.vala:71-82`. The plug walks `stack_switcher.get_first_child ()/get_next_sibling ()` and adds each button to a `Gtk.SizeGroup (HORIZONTAL)`, then `headerbar.add_css_class (Granite.STYLE_CLASS_FLAT)`. Copy for any 2-4 tab plug; the keyboard plug does the identical thing (`switchboard-plug-keyboard/src/Plug.vala:63-73`).

### 3. Settings-form page: HeaderLabel + Switch + GSettings bind
**Widgets**: `Granite.HeaderLabel` (`secondary_text`), `Gtk.Switch`, `Granite.TimePicker`, `Adw.Clamp`. **Where**: `src/Views/NightLightView.vala:8-14,78-94`. **Snippet**:
```vala
var settings = new Settings ("org.gnome.settings-daemon.plugins.color");
settings.bind ("night-light-enabled", nightlight_switch, "active", DEFAULT);
settings.bind ("night-light-enabled", schedule_grid, "sensitive", GET);
settings.bind ("night-light-schedule-automatic", schedule_manual_box, "sensitive", GET | INVERT_BOOLEAN);
settings.bind ("night-light-temperature", temp_adjustment, "value", DEFAULT);
```
**When to copy it**: system settings live in other daemons' schemas (`org.gnome.settings-daemon.*`); the plug is a thin binder. Note the unusual Vala enum shorthand (`DEFAULT`, `GET | INVERT_BOOLEAN`) without `SettingsBindFlags.`.

### 4. D-Bus proxies declared as Vala interfaces
**Where**: `src/Interfaces/MutterDisplayConfig.vala:22` (`[DBus (name = "org.gnome.Mutter.DisplayConfig")]`), `src/Objects/MonitorManager.vala:74-77` (`Bus.get_proxy_sync (BusType.SESSION, "org.gnome.Mutter.DisplayConfig", "/org/gnome/Mutter/DisplayConfig")`), `src/Interfaces/NightLightManager.vala:20-23,53-58,61` (`org.gnome.SettingsDaemon.Color`, property `DisabledUntilTomorrow` watched via `g_properties_changed`), `src/Interfaces/SensorManager.vala:6-8,24` (`net.hadess.SensorProxy`, system bus). No logind/UPower/AccountsService/Pulse here. Apply uses `apply_monitors_config (..., MutterApplyMethod.PERSISTENT, ...)` (`MonitorManager.vala:294`). Copy as the template for session-bus proxies with graceful `warning ()` on failure (`NightLightManager.vala:68-70`).

### 5. GTK4 error dialog with Granite.MessageDialog
**Where**: `src/Views/DisplaysView.vala:155-164`. **Snippet**:
```vala
var error_dialog = new Granite.MessageDialog.with_image_from_icon_name (
    _("Failed to apply display settings"),
    _("This can be caused by an invalid configuration."),
    "dialog-error"
);
error_dialog.show_error_details (details);
error_dialog.response.connect (error_dialog.destroy);
error_dialog.present ();
```
Note: no `transient_for`/`modal` is set here (contrast keyboard plug `switchboard-plug-keyboard/src/Shortcuts/Widgets/CustomShortcutRow.vala:302-319`).

### 6. Plug opening its own Wayland-extended windows
**Where**: `src/Widgets/MonitorLabel.vala:6` (`Gtk.Window, PantheonWayland.ExtendedBehavior`) plus the `pantheon-wayland-1` dependency (`src/meson.build:37`). Used for per-monitor name tags drawn on each output. Copy only for compositor-integrated overlays; this is the only audited plug needing it.

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Plug code_name / category / icon | `io.elementary.settings.display` / HARDWARE / `preferences-desktop-display` | `src/DisplayPlug.vala:37-41` |
| Window minimum size | none (page inside host window; host sets/saves size) | host: `switchboard:src/Application.vala:150-157` |
| State saving | schema `io.elementary.settings.display`, key `preferred-display-layouts` (`a{sv}`) | `data/display.gschema.xml:2,4`; `src/Objects/MonitorLayoutManager.vala:18` |
| Header bar widgets | `Adw.HeaderBar` with `Gtk.StackSwitcher` title, flat; no menu button | `src/DisplayPlug.vala:78-82` |
| Notifications / badge / portals | none | grep |
| i18n | `GETTEXT_PACKAGE = io.elementary.settings.display`, POTFILES 14 vala files, separate `po/extra` for metainfo | `meson.build:8`, `po/POTFILES`, `po/extra/POTFILES:1` |
| Metainfo | `type="addon"`, extends `io.elementary.settings`, developer id `org.elementaryos`, one default screenshot, no OARS, no branding | `data/display.metainfo.xml.in:2-4,14-18,26-28` |

## Deviations & novel findings

- Plug metainfo exists but is an **addon** component without `<launchable>`/OARS; AppCenter docs explicitly exclude plugs (`develop/appcenter/publishing-requirements.md:39`).
- Version skew: `meson.build:4` says 8.0.3 while metainfo's newest release is 9.0.0 (`data/display.metainfo.xml.in:33`); screenshot URL still points at tag 8.0.0 (`:16`).
- Still uses `Granite.STYLE_CLASS_FLAT` (`DisplayPlug.vala:81`, `Views/DisplaysView.vala:69`) next to the newer `Granite.CssClass.SUGGESTED` (`DisplaysView.vala:54`); `STYLE_CLASS_FLAT` survives in Granite main (`granite/lib/Constants.vala:51`), so no migration needed.
- Uses `Gtk.ComboBoxText` (`DisplaysView.vala:37`) and `Gtk.ActionBar` - GTK 4 deprecated/legacy widgets, vs `Gtk.DropDown` in `Widgets/DisplayWidget.vala:119,225`.
- Display plug writes real compositor config via Mutter's D-Bus API even though Pantheon's compositor is Gala (Mutter fork); the interface name is `org.gnome.Mutter.DisplayConfig` (`MonitorManager.vala:76`).

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
