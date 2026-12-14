---
name: wingpanel-indicator
description: Author a Wingpanel (top panel) indicator in Vala - wingpanel-9 meson shared_module, get_indicator entry point with ServerType, Wingpanel.Indicator abstract members, panel icon plus popover content, PopoverMenuItem, keybindings and settings. Use when adding or modifying a panel indicator on elementary OS or reviewing a wingpanel-indicator-* repo.
---

# Wingpanel indicator

Source: host `elementary/wingpanel` @ `f3db703` (cited `wingpanel:`), `audits/wingpanel-indicator-power.md`, `audits/wingpanel-indicator-sound.md`.
Measured popover, slot and icon metrics of the host and the two indicators: `reference/core-apps/wingpanel.md`. No developer guide exists in the docs mirrors; the sample is `wingpanel:sample/SampleIndicator.vala` (`-Dexample=true`). **Not publishable on AppCenter** (plugins unsupported).

## Toolchain (note the `-9` suffix)

pkg-config name **`wingpanel-9`** (not `wingpanel`; `wingpanel:lib/meson.build:1,23,39,44`). Host needs GTK4 (README: >=4.22), `granite-7 >=7.6.0`, `libgala >=8.3.0`.
Sound indicator itself requires `gtk4 >=4.22`; power requires plain `gtk4` + `granite-7`.

```meson
wingpanel_dep = dependency('wingpanel-9')
wingpanel_indicatorsdir = wingpanel_dep.get_variable('indicatorsdir', pkgconfig_define: ['libdir', libdir])
shared_module(meson.project_name(), files, indicator_resources, config_in,
    dependencies: dependencies, install: true, install_dir: wingpanel_indicatorsdir)
```
`indicatorsdir=${libdir}/wingpanel-9`; the manager hot-loads from there with a FileMonitor (`wingpanel:src/Services/IndicatorManager.vala:61-85,134-140`).

## Entry point and base class

```vala
public Wingpanel.Indicator get_indicator (Module module, Wingpanel.ServerType server_type) {
    return new Power.Indicator (server_type == Wingpanel.ServerType.SESSION);   // return null to hide on GREETER
}
```
`ServerType`: `SESSION` or `GREETER` (greeter instance shows the same panel on the login screen).

`Wingpanel.Indicator` (`wingpanel:lib/Indicator.vala:20-73`): `construct string code_name` (unique; well-known constants `POWER`, `SOUND`, `NETWORK`, `DATETIME`, `KEYBOARD`, `BLUETOOTH`, `NIGHT_LIGHT`, `QUICKSETTINGS`, ...),
`bool visible` (**you must set it true**; false hides the entry and closes an open popover - flip only on real change),
abstract `Gtk.Widget get_display_widget ()` (the panel icon, in a revealer), abstract `Gtk.Widget? get_widget ()` (popover content; null = no popover; called lazily once),
abstract `opened ()` / `closed ()`, signal `close ()` to ask the host to close the popover.
Handle middle click/scroll on your display widget yourself (`Gtk.GestureClick{button=Gdk.BUTTON_MIDDLE}`, `Gtk.EventControllerScroll`).

## Popover content idiom

Vertical `Gtk.Box`; separators with 3px top/bottom margins; "...Settings…" row is a `Wingpanel.PopoverMenuItem` (a `Gtk.Button` css-name `modelbutton`, `text` builds a `Granite.AccelLabel`,
`wingpanel:lib/PopoverMenuItem.vala:16-33`) launching `AppInfo.launch_default_for_uri ("settings://power", null)`. One shared borderless `Gtk.Popover` (class `indicator`) hosts every indicator's widget.
Granite pieces used: `Granite.Bin`, `Granite.Box`, `Granite.SwitchModelButton`, `Granite.TOOLTIP_SECONDARY_TEXT_MARKUP`, `Granite.CssClass.CARD/CIRCULAR/DIM/SMALL` (sound).

## Settings and shortcuts

Own GSettings schema `io.elementary.panel.<name>` (`power.gschema.xml:3-18`). Global keybindings via the host helper, not raw D-Bus:
```vala
var helper = Wingpanel.KeybindingHelper.get_default ();
helper.add_keybinding ("brightness-up", settings, brightness_up);
```
(`wingpanel:lib/KeybindingHelper.vala:8-34`; talks to `org.gnome.Shell` on the session bus, whose compositor side is not in the audited repos). Sound re-implements grabbing in `Services/ShellKeyGrabber.vala:42` - do not copy that.

## System services used (for orientation)

Power: UPower/logind/GTop/udev; Sound: PulseAudio (`libpulse-mainloop-glib`), `libcanberra`, `libnotify`, MPRIS. Declare D-Bus proxies as Vala interfaces; degrade gracefully when a service is absent.

## i18n and metainfo

`gettext_name` like `io.elementary.wingpanel.power`; metainfo `type="addon"` extending `io.elementary.wingpanel`, no `.desktop`, usually no OARS (`audits/wingpanel-indicator-power.md` "Vitals").

## Pitfalls

- Menu items still using `Granite.STYLE_CLASS_MENUITEM` / `STYLE_CLASS_H4_LABEL` (deprecated 7.7, removed in granite-9): use `Gtk.PopoverMenu`/`Granite.HeaderLabel`.
- `gresource.xml` alias typo in sound (`audio-car-symbolicsvg`): validate aliases when adding icons.
- Reload by restarting the panel; hot-load works for installs into the indicators dir, but keep `get_widget` cheap since it is built lazily on first open.
