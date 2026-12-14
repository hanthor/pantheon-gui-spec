# Audit: Wingpanel Sound indicator (io.elementary.wingpanel.sound)

> **Component ID**: `io.elementary.wingpanel.sound` (metainfo id) · **Language**: Vala · **Source**: https://github.com/elementary/wingpanel-indicator-sound
> **Audited commit**: `5f2dc58` (2026-12-11, branch `main`) · **Version in meson.build**: 8.0.3 (`meson.build:4`; metainfo already lists 9.0.0, `data/sound.metainfo.xml.in:34`)
> **Toolkit (verified from meson.build)**: GTK4 (`gtk4 >=4.22`, `gtk4-wayland`) + `granite-7 >=7.7.0` + `wingpanel-9` + `libpulse`, `libpulse-mainloop-glib`, `libnotify`, `libcanberra` (`meson.build:64-77`)
> **Flatpak runtime (from manifest, if any)**: none - in-process panel module; no flatpak manifest in the repo
> **UI construction**: code-built (Vala), 0 .ui/.blp files. Host: `elementary/wingpanel` @ `f3db703`, cited as `wingpanel:`

This is a *pattern-harvest* audit (see TEMPLATE.md). The generic indicator contract (pkg-config name, install dir, `get_indicator`, abstract members, host popover) is documented in full in `wingpanel-indicator-power.md`; this file records the same contract as seen here plus what is unique to Sound.

## Toolkit & dependencies

`meson.build:64-77`: glib/gio/gobject, `granite-7 >=7.7.0` (`:68`), `gtk4 >=4.22` (`:69`, matching the host README `wingpanel:README.md:14`), `gtk4-wayland`, PulseAudio client libs, libnotify, libcanberra, a vendored `libpulse-ext` vapi (`:75`, `vapi/libpulse-ext.vapi`) and the `wingpanel-9` dep. No libadwaita. It uses the new GTK `Gtk.Svg` state API for the panel glyph (`src/Widgets/Symbol.vala:60,71`), which is why the floor is 4.22.

## Plugin architecture (what a NEW Wingpanel indicator must write)

**meson.build.** Same as Power but with the older accessor:
```meson
wingpanel_dep = dependency('wingpanel-9')
wingpanel_indicatorsdir = wingpanel_dep.get_pkgconfig_variable('indicatorsdir', define_variable: ['libdir', libdir])
```
(`meson.build:31-32`), `shared_module(meson.project_name(), ..., install: true, install_dir : wingpanel_indicatorsdir)` (`:43-80`). Sources are listed inline in the root `meson.build` (no `src/meson.build`; this repo has none, `ls` confirms). The host publishes `indicatorsdir=${libdir}/wingpanel-9` (`wingpanel:lib/meson.build:44`).

**Entry point and class.** `public Wingpanel.Indicator? get_indicator (Module module, Wingpanel.ServerType server_type)` (`src/Indicator.vala:700-705`) creates `new Sound.Indicator (server_type == SESSION)`. `Sound.Indicator : Wingpanel.Indicator` (`:18`) calls `Object (code_name: Wingpanel.Indicator.SOUND, is_in_session: ...)` (`:54-59`), sets `visible = true` in its construct (`:76`; the base default is `false`, `wingpanel:lib/Indicator.vala:41`) and overrides the four abstract members from `wingpanel:lib/Indicator.vala:50,58,63,68`: `get_display_widget ()` returns the `DisplayWidget` (`:386-388`), `get_widget ()` lazily builds the popover `Gtk.Box` once (`:391-484`), `opened ()` records state, refreshes the MPRIS default player and dismisses a pending notification (`:581-595`), `closed ()` (`:597-600`). It uses the inherited `close ()` signal to dismiss the popover when launching Settings (`:602-604`) and when an MPRIS player is raised (`:444-446`). The host sets `popover.child = indicator_widget` on one shared `Gtk.Popover` (`wingpanel:src/Services/PopoverManager.vala:50`).

**Session vs greeter.** `is_in_session` removes the media-player list, the microphone block and the "Sound Settings..." button from the popover when running in the greeter (`:418-428`). Sound is `compulsory_for_desktop` Pantheon (`data/sound.metainfo.xml.in:9`) and its schema is also consumed by Keyboard's shortcut list (`switchboard-plug-keyboard/src/Shortcuts/Backend/Settings.vala:45`).

**Popover composition.** `Gtk.Box (VERTICAL, 0)` with `Widgets.PlayerList` (MPRIS), `Gtk.Separator`, volume `Widgets.Scale`, output `DeviceManagerWidget`, mic section in a `Gtk.Revealer` bound to `is-listening` (`:413-415,480`) and a `Wingpanel.PopoverMenuItem { text = _("Sound Settings…"), margin_top = 3 }` (`:403-406`) that launches `settings://sound` via `AppInfo.launch_default_for_uri` (`:606`). Custom widget CSS names (`device-scale`, `player-row`, `modelbutton`, `symbol`) are set with `class construct { set_css_name (...) }` (`src/Widgets/Scale.vala:22-24`, `PlayerRow.vala:159`, `DeviceItem.vala:21-23`, `Symbol.vala:66-68`) and styled from `data/indicator.css` (selectors at `:6-37`), loaded as a global provider at startup (`src/Indicator.vala:82-89`).

**Services (D-Bus / Pulse).**
- PulseAudio native client via `PulseAudio.GLibMainLoop` and `PulseAudio.Context` with reconnect timer (`src/Services/PulseAudioManager.vala:44,59,226-241,243-262`); works against PipeWire only through its pulse compatibility layer - there is no `libpipewire` dependency (`meson.build:71-72`).
- MPRIS players discovered by listing session-bus names with prefix `org.mpris.MediaPlayer2.` (`src/Widgets/PlayerList.vala:160-167`, proxies `:231,237`), plus Bluetooth `org.bluez.MediaPlayer1` / `org.bluez.Device1` interfaces (`src/Services/MediaPlayer.vala:21`, `src/Services/Device.vala:19`).
- Global media-key grab via its **own** copy of the `org.gnome.Shell` key-grabber interface (`src/Services/ShellKeyGrabber.vala:42-52`, proxy `src/Indicator.vala:138-149`), not the shared `Wingpanel.KeybindingHelper` that Power uses (grep `KeybindingHelper` in `src/` -> no hits; helper at `wingpanel:lib/KeybindingHelper.vala:8`).
- No logind, UPower or AccountsService.

**i18n & resources.** `gettext_name = 'io.elementary.panel.' + meson.project_name()` (`meson.build:8`), `add_global_arguments(... GETTEXT_PACKAGE ...)` (`:16`), constants template `src/Config.vala.in:1-2` (top-level `GETTEXT_PACKAGE`, `LOCALEDIR`), `bindtextdomain` in the indicator construct (`src/Indicator.vala:66-67`), `po/POTFILES:1-10`. `.gresource` has two prefixes: `/io/elementary/wingpanel/sound` (CSS + 24 px SVG glyphs, `data/gresource.xml:3-7`) and `/org/elementary/wingpanel/icons` for 16 px stock-named icons (`:8-20`), registered with `add_resource_path ("/org/elementary/wingpanel/icons")` and a comment about a race that skips automatic loading (`src/Indicator.vala:78-80`).

**Declaring/shipping.** Addon metainfo extending `io.elementary.wingpanel` (`data/sound.metainfo.xml.in:3-6`), `compulsory_for_desktop` (`:9`), `<developer id="org.elementaryos">` (`:27-29`), stock icon (`:13`), installed by `i18n.merge_file` (`data/meson.build:1-8`; output name `io.elementary.wingpanel.sound.metainfo.xml`); no `.desktop`, no OARS. The gschema file is installed under its own id-named filename without `rename:` (`data/meson.build:11-14`). Not an AppCenter app: `develop/appcenter/publishing-requirements.md:39` excludes Panel plugins. There is no flatpak manifest. API docs: none beyond host doc-comments and sample (see power audit item 9).

## Key patterns

### 1. Animated SVG panel glyph with named states
**Widgets**: `Granite.Bin` subclass wrapping `Gtk.Image.from_paintable (Gtk.Svg)`. **Where**: `src/Widgets/Symbol.vala:15-75`, used at `src/Widgets/DisplayWidget.vala:33-39`, driven by `volume_state` strings (`disabled`, `low`, `normal`, `high`, `disabled-blocking`, `src/Indicator.vala:358-368`). **Snippet**:
```vala
svg = new Gtk.Svg.from_resource (resource_path);

image = new Gtk.Image.from_paintable (svg);
```
**When to copy it**: a panel icon with multiple states in one SVG instead of 4 icon names. Warning strings still say "Granite.Symbol" (`:30,55`) - this class is apparently a stop-gap copy named `SoundIndicator.Symbol`.

### 2. Slider row with toggle button + CSS name
**Widgets**: `Gtk.ToggleButton` (icon), `Gtk.Scale (HORIZONTAL, adjustment)` `draw_value = false`, `Gtk.EventControllerLegacy` for scroll. **Where**: `src/Widgets/Scale.vala:22-70`. Scroll events are forwarded as `GLib.Value` because of a valac bug, documented in a comment (`:7-10`, same in `DisplayWidget.vala:26-28`; upstream link `https://gitlab.gnome.org/GNOME/vala/-/work_items/1671`).

### 3. Volume-change feedback: notification when closed, sound when open
**Where**: `src/Indicator.vala:613-634,645-687`. Uses `libnotify` with the synchronous-hint trick and a `value` hint so the shell draws a progress OSD:
```vala
notification = new Notify.Notification ("indicator-sound", "", "audio-volume-high-symbolic");
notification.set_hint ("x-canonical-private-synchronous", new Variant.string ("indicator-sound"));
...
notification.set_hint ("value", new Variant.int32 (volume));
```
`Notify.init ("wingpanel-indicator-sound")` is at `:111`; the sound is played with libcanberra through a vendored GTK4 context helper (`src/CanberraGtk4.vala:8-30`, `canberra.play_full` at `src/Indicator.vala:641`). Updates are debounced with `Timeout.add (50, ...)` (`:618`). **When to copy it**: any panel control that must also react to hardware keys while the popover is closed.

### 4. Smooth-scroll accumulator honouring natural scrolling
**Where**: `src/Indicator.vala:69-74,494-551`. Binds `org.gnome.desktop.peripherals.touchpad|mouse natural-scroll` and `org.gnome.settings-daemon.plugins.media-keys volume-step` to properties, accumulates `dx/dy` with a 2:1 dominance test and a 0.5 threshold. Same algorithm duplicated in Power (`wingpanel-indicator-power/src/Utils.vala:43-50`).

### 5. User-tunable range in GSettings
**Where**: `data/io.elementary.desktop.wingpanel.sound.gschema.xml:4-9` (`max-volume`, `<range min="1" max="160"/>`) read at `src/Indicator.vala:255-265` with a hard cap of +11 dB (`:257-261`); also `preferred-devices` (`a{si}`, `:14-17`) and shortcut arrays `volume-up/down/mute` (`:18-29`), re-grabbed on `settings.changed` (`src/Indicator.vala:151-161`).

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| code_name | `Wingpanel.Indicator.SOUND` | `src/Indicator.vala:56` |
| Window minimum size | n/a (popover); scales `width_request = 175` | `src/Widgets/Scale.vala:32` |
| State saving | GSettings `io.elementary.desktop.wingpanel.sound` (`max-volume`, `last-title-info`, `preferred-devices`, `volume-*`) | `src/Indicator.vala:62`, schema `:3-30` |
| Panel widget | `Gtk.Box` of mic `Symbol` in a SLIDE_LEFT revealer + volume `Symbol`, 24 px | `src/Widgets/DisplayWidget.vala:33-47` |
| Notifications / badge / portals | libnotify OSD notification; no badge; no portals | `src/Indicator.vala:111,645-687` |
| i18n | `GETTEXT_PACKAGE = io.elementary.panel.sound`; metainfo `<translation>` = `io.elementary.wingpanel.sound` (differs) | `meson.build:8`, `data/sound.metainfo.xml.in:5` |
| Metainfo | addon, extends `io.elementary.wingpanel`, compulsory for Pantheon, developer `org.elementaryos`, no OARS | `data/sound.metainfo.xml.in:3-9,27-29` |

## Deviations & novel findings

- **Does not use the shared `Wingpanel.KeybindingHelper`**: it re-declares `org.gnome.Shell` key-grabbing (`src/Services/ShellKeyGrabber.vala:42-52`), while Power uses the host helper (`wingpanel-indicator-power/src/Indicator.vala:54-62`).
- `gtk4 >=4.22` and `Gtk.Svg` with states make this indicator the most bleeding-edge GTK4 user in the audited set; Power declares no floor.
- Resource typo: `16x16@2/devices/audio-car-symbolicsvg` alias is missing the dot (`data/gresource.xml:13`), so the `@2` car icon is not resolvable under its intended name.
- `get_pkgconfig_variable` and `meson.source_root()` (`meson.build:32,75`) are deprecated Meson APIs; Power/Display use `get_variable`/`project_source_root()`.
- `Gtk.EventControllerLegacy` + `Gdk.ScrollEvent` wrapped in `GLib.Value` is a deliberate workaround (`DisplayWidget.vala:26-28`).
- Uses libpulse directly (no PipeWire/WirePlumber API) and a vendored `libpulse-ext.vapi` (`vapi/`).
- `Wingpanel.Indicator.visible` must be set explicitly by the indicator; forgetting it yields an invisible panel item (`wingpanel:lib/Indicator.vala:41`).

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
