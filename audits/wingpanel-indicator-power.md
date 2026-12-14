# Audit: Wingpanel Power indicator (io.elementary.wingpanel.power)

> **Component ID**: `io.elementary.wingpanel.power` (metainfo id) · **Language**: Vala · **Source**: https://github.com/elementary/wingpanel-indicator-power
> **Audited commit**: `a05fcca` (2026-12-13, branch `main`) · **Version in meson.build**: 8.0.2 (`meson.build:4`; newest metainfo release is 8.0.2, `data/power.metainfo.xml.in:33`)
> **Toolkit (verified from src/meson.build)**: GTK4 (`gtk4`) + `granite-7` (no version floor) + `wingpanel-9` + `libgtop-2.0` + `libudev` (`src/meson.build:34-43`)
> **Flatpak runtime (from manifest, if any)**: none - loaded in-process by the panel; no flatpak manifest in the repo
> **UI construction**: code-built (Vala), 0 .ui/.blp files. Host: `elementary/wingpanel` @ `f3db703` (2026-12-08), cited as `wingpanel:`

This is a *pattern-harvest* audit (see TEMPLATE.md). Citations are `path:line` at the audited commit; `wingpanel:` points at the shallow host clone in `clones2/`.

## Toolkit & dependencies

GTK4 only; no libadwaita (not in `src/meson.build:34-43`). Granite is used for `Granite.Bin`, `Granite.Box`, `Granite.SwitchModelButton`, `Granite.TOOLTIP_SECONDARY_TEXT_MARKUP` (`src/Widgets/DeviceList.vala:20`, `ScreenBrightnessRow.vala:49,58`, `PopoverWidget.vala:67`, `Indicator.vala:216`). The host library requires `gtk4` (README says >=4.22, `wingpanel:README.md:14`), `granite-7 >=7.6.0` (`wingpanel:meson.build:34`), `libgala >=8.3.0` (`wingpanel:README.md:10`). The CI installs `libwingpanel-9-dev` (`.github/workflows/main.yml:26`).

## Plugin architecture (what a NEW Wingpanel indicator must write)

**1. meson.build.** The pkg-config name is `wingpanel-9` (NOT `wingpanel`; library `wingpanel-9`, `wingpanel:lib/meson.build:23-25,39`), and the install directory comes from the `indicatorsdir` variable:

```meson
wingpanel_dep = dependency('wingpanel-9')
wingpanel_indicatorsdir = wingpanel_dep.get_variable('indicatorsdir', pkgconfig_define: ['libdir', libdir])
...
shared_module(
    meson.project_name(),
    files,
    indicator_resources,
    config_in,
    dependencies: dependencies,
    install: true,
    install_dir : wingpanel_indicatorsdir
)
```
(`src/meson.build:1-2,45-53`). Host side: `variables: ['indicatorsdir=${libdir}/wingpanel-9']` (`wingpanel:lib/meson.build:44`), directory constant `<prefix>/<libdir>/wingpanel-9` (`wingpanel:lib/meson.build:1`). The manager scans that directory for `application/x-sharedlib` files and also installs a `FileMonitor` for hot-load (`wingpanel:src/Services/IndicatorManager.vala:61-85,134-140`). The sample installs to the same dir (`wingpanel:sample/meson.build:1-6`, built only with `-Dexample=true`, `wingpanel:meson_options.txt`).

**2. Entry point.** A free function named exactly `get_indicator`, taking the `Module` and a `Wingpanel.ServerType`:

```vala
public Wingpanel.Indicator get_indicator (Module module, Wingpanel.ServerType server_type) {
    debug ("Activating Power Indicator");

    var indicator = new Power.Indicator (server_type == Wingpanel.ServerType.SESSION);

    return indicator;
}
```
(`src/Indicator.vala:240-246`). Host: `module.symbol ("get_indicator", ...)` (`wingpanel:src/Services/IndicatorManager.vala:107`), delegate `Wingpanel.Indicator? (Module, ServerType)` (`:42`). Returning `null` means "hide on this server" (`:120-124`; sample returns null unless SESSION, `wingpanel:sample/SampleIndicator.vala:118-121`). `ServerType` is `SESSION` or `GREETER` (`wingpanel:lib/ServerType.vala:9-12`); the greeter instance is started with a command-line flag (`wingpanel:src/Application.vala:42-46`). Power hides the "Power Settings..." button and the brightness separator outside a session (`src/Widgets/PopoverWidget.vala:110-113`).

**3. Base class and abstract members.** `public abstract class Wingpanel.Indicator : GLib.Object` (`wingpanel:lib/Indicator.vala:20`):

```vala
public string code_name { get; construct; }      // :36  unique name, also ordering
public bool visible { get; set; default = false; } // :41  MUST be set true by the indicator
public abstract Gtk.Widget get_display_widget ();  // :50  the panel icon
public abstract Gtk.Widget? get_widget ();         // :58  popover content, null = no popover
public abstract void opened ();                    // :63
public abstract void closed ();                    // :68
public signal void close ();                       // :73  ask the host to close the popover
```
Well-known code names are constants (`APP_LAUNCHER`, `DATETIME`, `NETWORK`, `MESSAGES`, `SOUND`, `POWER`, `BLUETOOTH`, `KEYBOARD`, `NIGHT_LIGHT`, `QUICKSETTINGS`; `:21-30`); power passes `Wingpanel.Indicator.POWER` (`src/Indicator.vala:39`). `get_display_widget` result is placed in a `Gtk.Revealer` that animates on `visible` (`wingpanel:src/Widgets/IndicatorEntry.vala:57,65-68,89-93`), and middle-click/scroll are handled by the indicator itself on that widget (power: `Gtk.GestureClick{button=Gdk.BUTTON_MIDDLE}` in `src/Widgets/DisplayWidget.vala:62-66`, `Gtk.EventControllerScroll` in `src/Indicator.vala:221-226`). `get_widget` is called lazily once (`wingpanel:src/Widgets/IndicatorEntry.vala:27-35`) and becomes the `child` of ONE shared borderless `Gtk.Popover` with CSS class `indicator` (`wingpanel:src/Services/PopoverManager.vala:50,60-65`); `opened ()`/`closed ()` are called around it (`:54,27`). Setting `visible` closes any open popover (`src/Indicator.vala:127` comment, `wingpanel:src/Widgets/IndicatorEntry.vala:89-91`), so only flip it when the value really changes (`src/Indicator.vala:126-129`).

**4. Popover content idiom.** Build a vertical `Gtk.Box`, separators with `margin_top = 3, margin_bottom = 3` and a `Wingpanel.PopoverMenuItem` for the "...Settings..." row (`src/Widgets/PopoverWidget.vala:48-51,90-93,133-139`). `Wingpanel.PopoverMenuItem` is a `Gtk.Button` with css name `modelbutton` whose `text` setter builds a `Granite.AccelLabel` (`wingpanel:lib/PopoverMenuItem.vala:16-33`). Opening settings is `AppInfo.launch_default_for_uri ("settings://power", null)` (`src/Widgets/PopoverWidget.vala:135`).

**5. Settings (GSettings) and shortcuts.** Own schema `io.elementary.panel.power` with `show-percentage` and `brightness-up/down` (`data/power.gschema.xml:3-18`), installed renamed to `<gettext_name>.gschema.xml` (`data/meson.build:10-14`). Global keybindings use the host's helper rather than raw D-Bus:

```vala
var helper = Wingpanel.KeybindingHelper.get_default ();
helper.add_keybinding ("brightness-up", settings, brightness_up);
helper.add_keybinding ("brightness-down", settings, brightness_down);
```
(`src/Indicator.vala:54-62`; helper at `wingpanel:lib/KeybindingHelper.vala:8,29,34` talks to the `org.gnome.Shell` session-bus name at `/org/gnome/Shell`, `:23` (the compositor side is not in these clones)). `show_osd` is the OSD route (`src/Indicator.vala:80-84`).

**6. D-Bus/system services.** UPower on the system bus (`src/Services/DeviceManager.vala:21-22,61-66`; interface `src/Services/DBusInterfaces/UPower.vala:21-22`), per-device `org.freedesktop.UPower.Device` (`src/Services/DBusInterfaces/Device.vala:38`, proxy `src/Services/Device.vala:21,177`), power-profiles-daemon `net.hadess.PowerProfiles` on the system bus (`src/Services/DBusInterfaces/PowerProfile.vala:7-11`, used in `src/Widgets/PowerModeList.vala:30-36`), and Gala's `io.elementary.gala.BrightnessManager` on the session bus (`src/Services/DBusInterfaces/GalaBrightnessManager.vala:6-7`, `src/Services/BrightnessManager.vala:9-10,35`). No logind, AccountsService or PipeWire in this indicator (grep `login1`, no hits).

**7. i18n and resources.** `gettext_name = 'io.elementary.panel.' + meson.project_name()` (`meson.build:8`) passed as `-DGETTEXT_PACKAGE` (`:16`) and templated into `Constants` (`src/config.vala.in:1-4`, `src/meson.build:4-12`); the indicator calls `bindtextdomain` and `bind_textdomain_codeset` in its construct (`src/Indicator.vala:45-46`) because the host process owns the default domain. `po/POTFILES:1-12`; metainfo is translated through `po/extra` (`po/meson.build:6`, `po/extra/POTFILES:1`). Icons ship as a `.gresource` under prefix `/io/elementary/panel/power` with explicit `24x24/status/...` and `24x24@2/...` aliases (`data/icons.gresource.xml:3,8-9`), which the indicator registers with `Gtk.IconTheme.get_for_display (...).add_resource_path ("/io/elementary/panel/power")` (`src/Indicator.vala:47`). The 5%-step symbolic battery names `battery-<N>[-charging]-symbolic` are generated in `src/Services/Device.vala:235-247`, mirrored 1:1 by the resource files (`icons.gresource.xml:11-49`); custom power-mode glyphs sit in `scalable/categories/power-mode-*-symbolic.svg` (`:4-6`).

**8. Declaring/shipping.** `data/power.metainfo.xml.in` is a `type="addon"` component with `<extends>io.elementary.wingpanel</extends>` (`:3-7`), a stock icon `preferences-system-power` (`:10`), `<developer id="org.elementaryos">` (`:26-28`), releases; no `<launchable>`, no `content_rating`. Verified: AppCenter does not support Panel/Settings plugins (`develop/appcenter/publishing-requirements.md:39`). It is shipped as the distro package `wingpanel-indicator-power` (README only lists build deps, `README.md:7-14`).

**9. Is the dev API documented?** No prose docs anywhere in the three repos: the wingpanel README only describes building and says indicators live in separate repos (`wingpanel:README.md:2`), `wingpanel:CONTRIBUTING.md:1-7` is just "Preventing Wingpanel from Restarting" (`G_MESSAGES_DEBUG=all io.elementary.wingpanel`), and the contract is the doc-comments in `wingpanel:lib/Indicator.vala` plus `wingpanel:sample/SampleIndicator.vala` (note its `get_style_context ().add_class (Granite.STYLE_CLASS_MENUITEM)` at `:60-61` uses a constant that no longer exists in Granite main). There is no vapi in the host repo for the lib itself (valac emits it from `lib/`; installs `wingpanel-9.deps`, `wingpanel:lib/meson.build:48-51`; `wingpanel:vapi/` holds only mutter/clutter bindings).

## Key patterns

### 1. Panel display widget = icon + revealed percentage
**Widgets**: `Gtk.Box`, `Gtk.Image` (24 px), `Gtk.Revealer`, `Gtk.GestureClick`. **Where**: `src/Widgets/DisplayWidget.vala:41-67`. **Snippet**:
```vala
image = new Gtk.Image () {
    icon_name = "content-loading-symbolic",
    pixel_size = 24
};
...
settings.bind ("show-percentage", percent_revealer, "reveal-child", GLib.SettingsBindFlags.GET);
bind_property ("allow-percent", percent_revealer, "visible", GLib.BindingFlags.SYNC_CREATE);
```
**When to copy it**: any panel item with an optional text label next to the icon; middle-click toggles the setting (`:73-77`).

### 2. Radio list backed by GSettings actions
**Widgets**: `Gtk.CheckButton` (grouped via `action_name`/`action_target`), `SimpleActionGroup`. **Where**: `src/Widgets/PowerModeList.vala:52-59,89-94`. **Snippet**:
```vala
var action_plugged_in = settings.create_action (ACTION_PLUGGED_IN);
var action_on_battery = settings.create_action (ACTION_ON_BATTERY);

var action_group = new SimpleActionGroup ();
action_group.add_action (action_plugged_in);
action_group.add_action (action_on_battery);

insert_action_group (ACTION_GROUP_PREFIX, action_group);
```
The list probes the daemon schema and degrades: `SettingsSchemaSource.get_default ().lookup ("io.elementary.settings-daemon.power", true)` + `has_key` (`:21-27`), then `PowerModeList.successfully_initialized` gates the section (`PopoverWidget.vala:105-108`). Profile availability comes from `pprofile.profiles` (`:71-83`), the chosen profile is written to the elementary settings-daemon schema, NOT to power-profiles-daemon.

### 3. Hide the whole indicator when no hardware
**Where**: `src/Indicator.vala:87-104,122-140`. `get_display_widget` wires `dm.notify["has-battery"]`, `brightness_manager.notify["has-monitors"]` to `update_visibility`, which sets `visible = (dm.has_battery || brightness_manager.has_monitors)` only if changed (`:125-129`). **When to copy it**: indicators for optional hardware.

### 4. Tooltip with secondary line
**Where**: `src/Indicator.vala:214-217`:
```vala
display_widget.tooltip_markup = "%s\n%s".printf (
    primary_text,
    Granite.TOOLTIP_SECONDARY_TEXT_MARKUP.printf (secondary_text)
);
```
with hint text "Middle-click to show percentage" (`:197`). Use for every panel icon; it is how Pantheon surfaces hidden gestures.

### 5. Per-monitor brightness sliders with scroll
**Where**: `src/Widgets/ScreenBrightnessRow.vala:20-73` (`Granite.Bin` + `Granite.Box` + `Gtk.Scale.with_range (HORIZONTAL, 0, 1, 0.1)` with `draw_value = false`, `Gtk.EventControllerScroll` `:23-25`) and the global scroll handler in `src/Utils.vala:7-23` honouring natural-scroll GSettings (`:48-49`). Brightness itself is Gala's job over D-Bus (`BrightnessManager.vala:35`).

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| code_name | `Wingpanel.Indicator.POWER` (= "power") | `src/Indicator.vala:39`, `wingpanel:lib/Indicator.vala:26` |
| Window minimum size | n/a (popover); slider `width_request` not set; row margins 6/12 | `src/Widgets/ScreenBrightnessRow.vala:58-62` |
| State saving | GSettings `io.elementary.panel.power` (`show-percentage`, `brightness-up`, `brightness-down`) | `data/power.gschema.xml:3-18` |
| Panel widget | `Gtk.Box`: 24 px symbolic image + sliding percent label | `src/Widgets/DisplayWidget.vala:20,44-57` |
| Notifications / badge / portals | none (no libnotify); OSD via `KeybindingHelper.show_osd` | `src/Indicator.vala:84` |
| i18n | `GETTEXT_PACKAGE = io.elementary.panel.power`; metainfo `<translation>` says `power-indicator` (mismatch) | `meson.build:8`; `data/power.metainfo.xml.in:6` |
| Metainfo | addon, extends `io.elementary.wingpanel`, developer id `org.elementaryos`, 1 screenshot, no OARS | `data/power.metainfo.xml.in:3-4,11-19,26-28` |

## Deviations & novel findings

- No `Switchboard`-style header: popover content is a bare `Gtk.Box`, styling is inherited from the host `indicator` popover (`wingpanel:src/Services/PopoverManager.vala:65`).
- `Granite.STYLE_CLASS_H4_LABEL` (`src/Widgets/PopoverWidget.vala:68`) is `deprecated_since = "7.7.0"` (replacement `Granite.HeaderLabel.Size.H4`, `granite-7.9/lib/Constants.vala:82-85`) and does not exist in Granite main (grep 0). The Granite demo's replacement idiom is `header_switchmodelbutton.add_css_class (Granite.HeaderLabel.Size.H4.to_string ())` (`granite-7.9/demo/Views/ControlsView.vala:96`).
- `meson.build:4` version 8.0.2 and no `meson_version`/Granite floor on `granite-7` (`src/meson.build:37`), unlike newer repos.
- Metainfo `<translation>` domain ("power-indicator") does not equal the gettext domain used by code (`io.elementary.panel.power`).

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
