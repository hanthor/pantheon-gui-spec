# Audit: Switchboard Keyboard plug (io.elementary.settings.keyboard)

> **Plug ID**: `io.elementary.settings.keyboard` (code_name) · **Language**: Vala · **Source**: https://github.com/elementary/settings-keyboard (clone dir `switchboard-plug-keyboard`)
> **Audited commit**: `151314c` (2026-12-09, branch `main`) · **Version in meson.build**: 9.0.0 (`meson.build:4`; metainfo newest release 9.0.0, `data/keyboard.metainfo.xml.in:43`)
> **Toolkit (verified from src/meson.build)**: GTK4 (`gtk4`) + `granite-7` (NO minimum version) + `libadwaita-1` + `ibus-1.0` + `libxml-2.0` + `switchboard-3` (`src/meson.build:50,55,60-78`)
> **Flatpak runtime (from manifest, if any)**: none - `shared_module` loaded by the Settings app; no flatpak manifest in the repo
> **UI construction**: code-built (Vala), 0 .ui/.blp files. Host: `elementary/switchboard` @ `0381af7`, cited as `switchboard:`

This is a *pattern-harvest* audit (see TEMPLATE.md). The plugin-contract section is the same contract as in `switchboard-plug-display.md`; only differences are repeated in full here.

## Toolkit & dependencies

`src/meson.build:65-76` declares glib/gio/gobject, `granite-7`, `gtk4`, `libadwaita-1`, `libxml-2.0`, `posix`, `ibus-1.0` and `switchboard_dep`; the IBus version is probed to define `IBUS_1_5_19` (`:55-58`). XKB layout data comes from `dependency('xkeyboard-config')` + `get_pkgconfig_variable('xkb_base')` (`:1-2`) written into `Constants.XKB_BASE` via `src/Config.vala.in:2`. Unlike the display plug, there is no `meson_version:` (`meson.build:1-5`), no Granite minimum and the deprecated `get_pkgconfig_variable` / `join_paths` style is used (`src/meson.build:51`).

## Plugin architecture (what a NEW Switchboard plug must write)

Meson: `shared_module(meson.project_name(), plug_files, config_file, gresources, ...)` installed to `switchboard_plugsdir / 'hardware'` where `switchboard_plugsdir = switchboard_dep.get_pkgconfig_variable('plugsdir', define_variable: ['libdir', libdir])` (`src/meson.build:50-51,60-78`). This is the older spelling of the display plug's `get_variable('plugsdir', pkgconfig_define: ...)`; both work, prefer `get_variable` (`switchboard-plug-display/src/meson.build:22`). Host loads `<libdir>/switchboard-3/**` by `get_plug` symbol (`switchboard:lib/PlugsManager.vala:40-51,70`).

Entry point and class (`src/Plug.vala:20,138-143`):
```vala
public Switchboard.Plug get_plug (Module module) {
    debug ("Activating Keyboard plug");
    IBus.init ();
    var plug = new Keyboard.Plug ();
    return plug;
}
```
`get_plug` is also the right place for one-time library init (`IBus.init ()`). The class `Keyboard.Plug : Switchboard.Plug` (`:20`) calls `Object (category: Category.HARDWARE, code_name: ..., display_name: _("Keyboard"), description: ..., icon: "preferences-desktop-keyboard", supported_settings: settings)` (`:37-42`) and overrides the five abstract members declared in `switchboard:lib/Plug.vala:89,94,101,111,118`: `get_widget` (`:49-82`), `shown` (`:84-86`, empty), `hidden` (`:88-90`, empty), `search_callback` (`:92-112`), `search` (`:115-135`). `supported_settings` here maps **free-text locations** ("Layout", "Custom Shortcuts"...) rather than stack names (`:30-36`), and `search_callback` switches on them (`:93-111`) - the string is opaque to the host (`switchboard:lib/Plug.vala:64-69`).

Page composition: `Gtk.Stack` of four pages (`:53-57`), `Gtk.StackSwitcher` in an `Adw.HeaderBar` (`:59-73`), and `Adw.ToolbarView` instead of the display plug's manual `Gtk.Box` (`:75-78`):
```vala
toolbarview = new Adw.ToolbarView () {
    content = stack
};
toolbarview.add_top_bar (headerbar);
```
Neither `Switchboard.SettingsPage` nor `SettingsSidebar` is used (grep of `src/`). Each page is a `Gtk.Box` subclass whose construct builds `Granite.HeaderLabel` rows, `Gtk.Switch`/`Gtk.Scale`, wraps everything in `Adw.Clamp` + `Gtk.ScrolledWindow` (`src/Behavior/Behavior.vala:231-243`, `src/Layout/Layout.vala:163-176`).

Resources/i18n: `gresources` compiled with `c_name: 'as'` from `data/gresource.xml` (`meson.build:27-31`), prefix `/io/elementary/settings/keyboard` (`data/gresource.xml:3`); the plug adds the resource path to the icon theme so bundled SVGs resolve by name (`src/Plug.vala:51`, files `data/gresource.xml:5-6`) and loads CSS with a `Gtk.CssProvider` (`src/Behavior/Behavior.vala:22-28`). Gettext: `gettext_name = 'io.elementary.settings.' + meson.project_name()` (`meson.build:7`), constants in `src/Config.vala.in:1-5`, bound in the constructor (`src/Plug.vala:27-28`), `po/POTFILES:1-33`. Shipping: addon metainfo (`data/keyboard.metainfo.xml.in:2-4`) installed by `data/meson.build:1-8`, schema installed with rename to `io.elementary.settings.keyboard.gschema.xml` (`data/meson.build:10-14`). No `.desktop`, no AppCenter listing (`develop/appcenter/publishing-requirements.md:39`). API docs: see display audit section 8 (host README Valadoc link is for `switchboard-2.0`, `switchboard:README.md:39`; no vapi in either clone, but this repo vendors an unrelated `vapi/libxklavier.vapi`).

## Key patterns

### 1. System-shortcut capture with `inhibit_system_shortcuts`
**Widgets**: `Gtk.EventControllerKey`, `Gtk.EventControllerFocus`, `Gdk.Toplevel`. **Where**: `src/Shortcuts/Widgets/ShortcutListBox.vala:191-221`. **Snippet**:
```vala
if (start_editing && !is_editing_shortcut) {
    ((Gdk.Toplevel) get_root ().get_surface ()).inhibit_system_shortcuts (null);
    keycap_stack.visible_child = status_label;
    status_label.label = _("Enter new shortcut…");
...
} else if (!start_editing && is_editing_shortcut) {
    ((Gdk.Toplevel) get_root ().get_surface ()).restore_system_shortcuts ();
```
Release is captured on `key_released` and filtered by `Gtk.accelerator_get_default_mod_mask ()` (`:223-231`); focus-leave cancels editing (`:208-213`). **When to copy it**: any "press a key combo" row.

### 2. Conflict dialog as a modal Granite.MessageDialog with badge icon
**Where**: `src/Shortcuts/Widgets/CustomShortcutRow.vala:302-320`, same in `ShortcutListBox.vala:285`. **Snippet**:
```vala
var message_dialog = new Granite.MessageDialog (
    _("Unable to set new shortcut due to conflicts"),
    _("“%s” is already used for “%s → %s”.").printf (
        new_shortcut.to_readable (), group, conflict_name
    ),
    new ThemedIcon ("preferences-desktop-keyboard"),
    Gtk.ButtonsType.CLOSE
) {
    badge_icon = new ThemedIcon ("dialog-error"),
    modal = true,
    transient_for = (Gtk.Window) get_root ()
};
```
followed by `response.connect (() => message_dialog.destroy ())` and `present ()` (`:315-320`). Contrast with the display plug's dialog without `transient_for`. Dialog classes in this plug also subclass `Granite.Dialog` (`src/InputMethod/Widgets/AddEngineDialog.vala:18`, `src/Layout/Widgets/AddLayoutDialog.vala:20`, `src/Shortcuts/Widgets/AppChooser.vala:5`, `ProgressDialog.vala:18`) and `Granite.MessageDialog` (`InstallEngineDialog.vala:18`); size set with `default_height/default_width` (`AddLayoutDialog.vala:34-35`).

### 3. Empty/failed-daemon states with Granite.Placeholder
**Where**: `src/InputMethod/InputMethod.vala:50-70`. **Snippet**:
```vala
var no_daemon_runnning_alert = new Granite.Placeholder (_("IBus Daemon is not running")) {
    description = _("IBus daemon must run in the background to enable or configure input method engines."),
    icon = new ThemedIcon ("dialog-information"),
    halign = Gtk.Align.CENTER,
    valign = Gtk.Align.CENTER
};
no_daemon_runnning_alert.remove_css_class (Granite.STYLE_CLASS_VIEW);

var ibus_button = no_daemon_runnning_alert.append_button (
    new ThemedIcon ("ibus-setup"),
    _("Start IBus Daemon"),
    _("Can be managed in System Settings → Applications → Startup")
);
```
**When to copy it**: a plug that depends on an optional service; show a placeholder with a "start it" action and a second placeholder for spawn failure (`:66-72`). `append_button (icon, label, description)` also appears in the Granite demo (`granite-demo.md`).

### 4. Many GSettings schemas probed at runtime; cross-component schema reuse
**Where**: `src/Shortcuts/Backend/Settings.vala:40-61`. The plug looks up seven schemas with `SettingsSchemaSource.get_default ().lookup (name, true)` and tolerates missing ones, including `io.elementary.desktop.wingpanel.sound` (the sound indicator's schema, `Settings.vala:45`; keys `volume-up/down/mute` in `wingpanel-indicator-sound/data/io.elementary.desktop.wingpanel.sound.gschema.xml:18-29`), `io.elementary.desktop.wm.keybindings` (Gala) and `io.elementary.dock.keybindings`. Plain page bindings use the same shorthand as the display plug: `a11y_settings.bind ("slowkeys-enable", slowkeys_switch, "active", DEFAULT)` (`src/Behavior/Behavior.vala:268,275`). **When to copy it**: a settings plug that edits keys owned by other components - never assume the schema is installed.

### 5. Gala tie-ins by command string
**Where**: `src/Layout/Layout.vala:7,188-211`. The "overlay key" combo reads/writes `io.elementary.desktop.wm.behavior` `overlay-action` and compares against literal command strings (`"io.elementary.wingpanel --toggle-indicator=app-launcher"`, and a `dbus-send ... org.pantheon.gala ... PerformAction int32:1` constant). Fragile contract with Gala/Wingpanel; copy only if you must integrate with the overlay key.

### 6. IBus first-launch workaround stored in plug GSettings
**Where**: `src/InputMethod/InputMethod.vala:40-47`, key in `data/keyboard.gschema.xml:4-8` (`first-launch`, description "Used to work around IBus bug"). A plug may own a tiny schema purely for one-shot state.

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Plug code_name / category / icon | `io.elementary.settings.keyboard` / HARDWARE / `preferences-desktop-keyboard` | `src/Plug.vala:37-41` |
| Window minimum size | none for the page; dialogs 750x450 | `src/Layout/Widgets/AddLayoutDialog.vala:34-35` |
| State saving | schema `io.elementary.settings.keyboard`, key `first-launch` only; real data lives in `org.gnome.desktop.input-sources`, `org.freedesktop.ibus.*` | `data/keyboard.gschema.xml:3-8`, `src/InputSources/SourceSettings.vala:74` |
| Header bar widgets | `Adw.HeaderBar` + `Gtk.StackSwitcher` (4 pages) + flat class; no menu button | `src/Plug.vala:59-73` |
| Notifications / badge / portals | none; apt install through aptd D-Bus client (Ubuntu-specific) | `src/InputMethod/Installer/UbuntuInstaller.vala:19,50-53` |
| i18n | `GETTEXT_PACKAGE = io.elementary.settings.keyboard`, 33 files in POTFILES | `meson.build:7`, `po/POTFILES` |
| Metainfo | `type="addon"`, extends `io.elementary.settings`, 4 screenshots, `content_rating oars-1.1`, developer `org.elementaryos` | `data/keyboard.metainfo.xml.in:2-4,13,28,36` |

## Deviations & novel findings

- **Uses Granite style-class constants that are already removed in Granite main**: `STYLE_CLASS_RICH_LIST` (`src/Shortcuts/Shortcuts.vala:68`, `Layout/Widgets/Display.vala:32`, `Shortcuts/Widgets/AppChooser.vala:23`), `STYLE_CLASS_MENUITEM` (`ShortcutListBox.vala:108,113,119`; `CustomShortcutRow.vala:125,131,137`), `STYLE_CLASS_SUGGESTED_ACTION` (`AddEngineDialog.vala:78`, `AddLayoutDialog.vala:154`, `InstallEngineDialog.vala:101`), `STYLE_CLASS_BACK_BUTTON` (`AddLayoutDialog.vala:80`, `InstallEngineDialog.vala:52`), `STYLE_CLASS_DIM_LABEL` (`ShortcutListBox.vala:92`, `CustomShortcutRow.vala:96`), `STYLE_CLASS_SMALL_LABEL` (`CustomShortcutRow.vala:83`, `AppChooserRow.vala:51`), `STYLE_CLASS_TITLE_LABEL` (`ProgressDialog.vala:42`). All are `deprecated_since = "7.7.0"` in Granite 7.9 (`granite-7.9/lib/Constants.vala:10-60`) and absent from `granite/lib/Constants.vala` (grep count 0 for each). Builds only against granite-7; port to `Granite.CssClass.*` / `Granite.ListItem` / `Granite.BackButton` before any granite-9 move. Other recent plugs (display) already use `Granite.CssClass.SUGGESTED` (`switchboard-plug-display/src/Views/DisplaysView.vala:54`).
- `granite-7` has no version floor, though the code needs `Granite.Placeholder`/`Granite.Dialog`; the display plug floors at `>=7.7.0`.
- `vapi/libxklavier.vapi` + `.deps` are vendored (`vapi/libxklavier.deps:1` is `gdk-x11-3.0`, a GTK3 dep) and CI installs `libxklavier-dev` (`.github/workflows/main.yml:26`), but nothing in `src/` or `meson.build` references Xkl (grep) - dead leftover.
- Still uses `Gtk.ComboBoxText` (`src/InputMethod/InputMethod.vala:153`), not `Gtk.DropDown`.
- IBus input-method installer is hard-wired to Ubuntu's aptd (`InputMethod/Installer/UbuntuInstaller.vala`, `aptd-client.vala`), tying the plug to apt.

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
