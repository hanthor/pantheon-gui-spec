# Audit: Granite demo (io.elementary.granite-7.demo, main: granite-9.demo)

> **App ID**: `io.elementary.granite-7.demo` (stable) / `io.elementary.granite-9.demo` (main) · **Language**: Vala · **Source**: https://github.com/elementary/granite (`demo/`)
> **Audited commits**: stable `granite-7.9` @ `8dc2b71` (2026-12-13, tag/branch 7.9.0 - `git branch --show-current` is empty, `meson.build:5` = `7.9.0`); main `granite` @ `65e1cad` (2026-12-13, branch `main`, `meson.build:5` = `9.0.0`)
> **Toolkit (verified from meson.build)**: 7.9: GTK4 `>=4.12` (`granite-7.9/meson.build:54`); main: GTK4 `>=4.22` (`granite/meson.build:52`). Granite itself has NO libadwaita dependency (no `adwaita` in either `meson.build` or `lib/meson.build`). Demo adds `shumate-1.0` (`demo/meson.build:31`).
> **Flatpak runtime (from manifest, if any)**: none - installed via `-Ddemo=true` (default, `meson_options.txt:3`) as `NoDisplay=true` app; no flatpak manifest
> **UI construction**: code-built (Vala), 0 .ui files; one gresource of 3 SVGs (`demo/data/demo.gresource.xml:3-8`)

This is a *pattern-harvest* audit (see TEMPLATE.md). It documents the demo itself (what idioms it demonstrates) and the 7.9 -> main API drift visible from the two trees. Citations are `path:line` relative to the repo root of the cited tree (`granite-7.9/` or `granite/`).

## Toolkit & dependencies

`granite-7.9/demo/meson.build:29-32` depends on `libgranite_dep` and `shumate-1.0` only; the executable is `granite-7-demo` (`:4`); main builds `meson.project_name() + '-demo'` = `granite-9-demo` (`granite/demo/meson.build:4`). The desktop entry is `NoDisplay=true`, `StartupWMClass=granite-7-demo`, `Icon=io.elementary.granite-7` (`demo/io.elementary.granite-7.demo.desktop:1-8`; main `granite/demo/demo.desktop:1-8`). No metainfo for the demo, no i18n setup (strings are literals; a few views use `_()`: `demo/Views/ToastView.vala:10`).

## Window architecture

```
Granite.Demo : Gtk.Application                    (GraniteDemo.vala:6)
startup(): Granite.init (); base.startup ()       (:12-15)
└── Gtk.Window (NOT ApplicationWindow)            (:18; add_window :126)
    titlebar = invisible Gtk.Grid                 (:123)  -> no real titlebar
    └── Gtk.Paned (horizontal)                    (:112)
        ├── start: Granite.ToolBox  + class "sidebar"      (:105-110)
        │     ├── top bar: Gtk.HeaderBar (flat, only Gtk.WindowControls START)  (:59-64,108)
        │     ├── content: Gtk.StackSidebar { stack = main_stack }             (:66-69)
        │     └── bottom bar: Granite.Box LINKED of 3 Gtk.ToggleButton (light/system/dark) (:94-103,109)
        └── end: Gtk.Stack (17 DemoPage children)         (:38-57)
              each DemoPage : Granite.ToolBox with its own H2 header + WindowControls END (DemoPage.vala:6-45)
```
Each page is a `DemoPage : Granite.ToolBox` (`demo/DemoPage.vala:6`) that adds a top bar `Granite.Box (HORIZONTAL)` containing a `Granite.HeaderLabel` with `size = H2` and `Gtk.WindowControls (END)` (`:18-35`), and exposes `title` and a `child` setter that wraps a `Gtk.ScrolledWindow` (`:7-15,37-44`). This is a hand-rolled "headerbar-less" layout built from `Granite.ToolBox` (since 7.7.0, `granite-7.9/lib/Widgets/ToolBox.vala:11-12`).

## Views that exist

7.9.0 (`demo/GraniteDemo.vala:20-36,41-57`; files `demo/Views/*.vala`, 17 views): **Placeholder** (`WelcomeView`, `Granite.Placeholder` x4 incl. in `Gtk.ListBox.set_placeholder`, `WelcomeView.vala:8,24,36,57`), **Box** (`Granite.Box` spacings single/double/linked, `BoxView.vala:8-53`), **Lists & Grids** (`Granite.ListItem` in ListBox/ListView/GridView, `ListsView.vala:24-29,79-88`), **AccelLabel** (`Granite.AccelLabel` in a `Gtk.PopoverMenu` with `custom` items, `AccelLabelView.vala:11-47`), **Style Classes** (`CSSView`: `CssClass.ACCENT/SUCCESS/WARNING/ERROR/DIM/NUMERIC/SMALL/MONOSPACE/CARD/CHECKERBOARD`, `CSSView.vala`), **Date & Time** (`Granite.DatePicker/TimePicker`, `Granite.DateTime.get_default_time_format`, `DateTimePickerView.vala:6-36`), **Forms** (`Granite.ValidatedEntry` + `HeaderLabel` with `mnemonic_widget`, `FormView.vala:15-23`), **HyperTextView** (`HyperTextViewGrid.vala:22-24`), **Controls** (`BackButton`, `ModeSwitch`, `SwitchModelButton`, `ControlsView.vala:26,83,95`), **Maps** (`Shumate.SimpleMap` with custom marker CSS, `MapsView.vala:6-27`), **Video** (`Gtk.Video` + `CssClass.CARD`, `VideoView.vala:6-18`), **OverlayBar** (`Granite.OverlayBar (overlay)`, `OverlayBarView.vala:23`), **Settings URIs** (`Granite.SettingsUri.LOCATION/ONLINE_ACCOUNTS/NETWORK/PERMISSIONS` as `Gtk.LinkButton`s, `SettingsUrisView.vala:8-50`), **Toast** (`Granite.Toast` in `Gtk.Overlay`, `ToastView.vala:10-38`), **Utils** (`Granite.markup_accel_tooltip`, `Granite.contrasting_foreground_color`, `UtilsView.vala:21-24,70`), **Dialogs** (`Granite.Dialog`, `Granite.MessageDialog`, `DialogsView.vala:58-108`), **Application** (`Granite.Services.Application.set_progress/set_badge`, `ApplicationView.vala:41-77`).

## Key patterns

### 1. `Granite.init ()` in `startup ()`, BEFORE `base.startup ()`
**Where**: `granite-7.9/demo/GraniteDemo.vala:12-15` (identical in main `:12-15`). **Snippet**:
```vala
public override void startup () {
    Granite.init ();
    base.startup ();
}
```
`Granite.init` (since 7.2.0) ensures the `Granite.Settings` type, calls `Gtk.init ()` (needed since Gtk 4.17 before `Gdk.DisplayManager`), hooks `StyleManager.init_for_display` onto every present and future display, and binds Granite's gettext domain (`granite-7.9/lib/Init.vala:9-40`). The file is byte-identical in main (`diff granite-7.9/lib/Init.vala granite/lib/Init.vala` -> no output). **When to copy it**: every app; without it `Granite.StyleManager` is not set up and dark/accent handling does not apply.

### 2. App-level color-scheme switcher via stateful `app.color-scheme` action
**Widgets**: `Gtk.ToggleButton` x3 grouped, `SimpleAction.stateful`, `Granite.StyleManager`. **Where**: `GraniteDemo.vala:71-92,129-140`. **Snippet** (7.9):
```vala
var dont_button = new Gtk.ToggleButton () {
    action_name = "app.color-scheme",
    action_target = new Variant.uint32 (Granite.Settings.ColorScheme.NO_PREFERENCE),
    icon_name = "preferences-system-symbolic",
    tooltip_text = "Follow system setting"
};
...
var style_manager = Granite.StyleManager.get_default ();

var style_action = new SimpleAction.stateful ("color-scheme", VariantType.UINT32, new Variant.uint32 (style_manager.color_scheme));
style_action.activate.connect ((parameter) => {
    style_manager.color_scheme = (Granite.Settings.ColorScheme) parameter.get_uint32 ();
});
```
Icons: `preferences-system-symbolic` (system), `display-brightness-symbolic` (light), `weather-clear-night-symbolic` (dark) (`:74,82,90`). In main the same code uses `Gtk.InterfaceColorScheme.DEFAULT/LIGHT/DARK` and `(Gtk.InterfaceColorScheme) parameter.get_uint32 ()` (`granite/demo/GraniteDemo.vala:71,78,86,131`); `Granite.StyleManager.color_scheme` is now `Gtk.InterfaceColorScheme` with default `DEFAULT` (`granite/lib/StyleManager.vala:45`) versus `Settings.ColorScheme` default `NO_PREFERENCE` in 7.9 (`granite-7.9/lib/StyleManager.vala:50`). The 7.9 StyleManager already translates to `gtk_interface_color_scheme` internally (`:168-172`). **When to copy it**: an in-app light/dark override; this is the Granite-sanctioned way (not `Adw.StyleManager`, not `gtk-application-prefer-dark-theme`).

### 3. GTK4-style dialogs: `Granite.Dialog` and `Granite.MessageDialog`
**Where**: `demo/Views/DialogsView.vala:42-77,79-109` (unchanged in main). **Snippet**:
```vala
var dialog = new Granite.Dialog () {
    modal = true,
    transient_for = window
};
dialog.get_content_area ().append (layout);
dialog.add_button ("Cancel", Gtk.ResponseType.CANCEL);

var suggested_button = dialog.add_button ("Suggested Action", Gtk.ResponseType.ACCEPT);
suggested_button.add_css_class (Granite.CssClass.SUGGESTED);
```
and
```vala
var message_dialog = new Granite.MessageDialog (
    "Basic information and a suggestion",
    "Further details, including information that explains any unobvious consequences of actions.",
    new ThemedIcon ("phone"),
    Gtk.ButtonsType.CANCEL
) {
    badge_icon = new ThemedIcon ("dialog-information"),
    modal = true,
    transient_for = window
};
```
Handling: `response.connect` then `dialog.destroy ()` and `dialog.show ()` (`:68-76,100-108`); extras `message_dialog.custom_bin.append (...)` and `show_error_details (...)` (`:97-98`); success feedback is a `Granite.Toast` overlaid in the same page (`:20,31-36,70`). Both classes still derive from `Gtk.Dialog` (`granite-7.9/lib/Widgets/Dialog.vala:58`, `granite/lib/Widgets/Dialog.vala:58`); `Granite.Dialog` sets `deletable = false`, `use_header_bar = false` and wraps the child in a `Gtk.WindowHandle` (`granite-7.9/lib/Widgets/Dialog.vala:66-73`). Note the 7.9 doc-comment example still shows the deprecated `Gtk.STYLE_CLASS_SUGGESTED_ACTION` (`:46`), main shows `Gtk.CssClass.SUGGESTED` (`granite/lib/Widgets/Dialog.vala:46`) while the demo itself uses `Granite.CssClass.SUGGESTED`.

### 4. Empty / alert states with `Granite.Placeholder`
**Where**: `demo/Views/WelcomeView.vala:8-60`. **Snippet**:
```vala
var welcome = new Granite.Placeholder ("Granite Demo") {
    description = "This is a demo of the Granite library."
};

var vala_button = welcome.append_button (
    new ThemedIcon ("valadoc"),
    "Visit Valadoc",
    "The canonical source for Vala API references"
);
```
Variants: warning state via `alert.add_css_class (Granite.CssClass.WARNING)` (`:28`), no-results via `listbox.set_placeholder (search_placeholder)` (`:47`) and in a popover with `halign = FILL` (`:57-60`). The only 7.9 -> main change in this file is `alert_action.hide ()` -> `alert_action.visible = false` (diff `WelcomeView.vala:119`).

### 5. Toast, launcher progress/badge
**Toast** (`ToastView.vala:10-38`): `Granite.Toast` goes in a `Gtk.Overlay` with `overlay.set_measure_overlay (toast, true)` (`:27`), `toast.send_notification ()` shows it, `set_default_action (_("Do Things"))` + `default_action` signal adds a button. **Launcher** (`ApplicationView.vala:41-77`): `Granite.Services.Application.set_progress / set_progress_visible / set_badge / set_badge_visible`, all async with `.begin/.end`; implemented over the `com.canonical.Unity.LauncherEntry` D-Bus interface (`granite-7.9/lib/Services/Application.vala:26`), not a portal. Same API in main (`granite/lib/Services/Application.vala:24-26`; `ApplicationView.vala` has 0 diff lines).

### 6. `Granite.Box` spacing enums and `HeaderLabel` sizes
**Where**: `BoxView.vala:8-53`, `GraniteDemo.vala:94`, `DemoPage.vala:18-26`. `new Granite.Box (HORIZONTAL, LINKED)` replaces the `linked` style class (`granite-7.9/lib/Constants.vala:150-154`, `STYLE_CLASS_LINKED` deprecated 7.7.0 -> `Granite.Box.child_spacing`); `Granite.HeaderLabel { size = H2, secondary_text = ... }` replaces `STYLE_CLASS_H1..H4_LABEL` (deprecations at `granite-7.9/lib/Constants.vala:69-87`).

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Application ID | `io.elementary.granite-7.demo` / main `io.elementary.granite-9.demo`; flags `FLAGS_NONE` | `GraniteDemo.vala:8-9` (both) |
| Window minimum size | `set_default_size (900, 600)`; `set_size_request (300, 200)` | `GraniteDemo.vala:121-122` |
| State saving | none (no GSettings) | grep |
| Header bar widgets & menu button icon | sidebar `Gtk.HeaderBar` (title buttons off, empty `Gtk.Label` title) + `Gtk.WindowControls (START)`; no menu button; end side has `Gtk.WindowControls (END)` per page; window `titlebar` is an invisible `Gtk.Grid` | `GraniteDemo.vala:59-64,123`; `DemoPage.vala:33` |
| Notifications / launcher badge / portals | Unity launcher entry (progress, badge); `Granite.Settings` reads `org.freedesktop.appearance` through a portal proxy | `ApplicationView.vala:41-77`; `granite-7.9/lib/Widgets/Settings.vala:160` |
| i18n | `-DGETTEXT_PACKAGE` = project name (`granite-7`) | `granite-7.9/meson.build:12-15` |
| Metainfo | none for the demo (the library has `data/granite.metainfo.xml.in`, `compulsory_for_desktop` Pantheon, line 8) | `granite-7.9/data/granite.metainfo.xml.in:8` |

## 7.9.0 vs main (granite-9, in development) - verified by diff

- **`SettingsSidebar` / `SettingsPage` are removed, not just deprecated.** 7.9 still ships `lib/Widgets/{AbstractSettingsPage,AbstractSimpleSettingsPage,SettingsSidebar,SettingsSidebarRow}.vala` (`granite-7.9/lib/meson.build:17-18,32-33`), marked `[Version (deprecated = true, deprecated_since = "7.5.0", replacement = "Switchboard.SettingsSidebar")]` (`granite-7.9/lib/Widgets/SettingsSidebar.vala:13`) and `replacement = "Switchboard.SettingsPage"` (`AbstractSettingsPage.vala:10`). `diff` of the `lib/` file lists shows those four files absent from main. The real replacements live in the Switchboard host library (`switchboard:lib/SettingsPage.vala:10`, `switchboard:lib/SettingsSidebar.vala:13`). Neither demo has a page for them (grep `Settings(Sidebar|Page)` in `demo/` -> nothing).
- **Stylesheet constants**: main `lib/Constants.vala` drops every `STYLE_CLASS_*` that 7.9 flagged `deprecated_since = "7.7.0"` (ACCENT is gone too; only `STYLE_CLASS_COLOR_BUTTON` is newly `deprecated_since = "9.0.0"`, with `replacement = "Granite.CssClass.ACCENT"`, `granite/lib/Constants.vala:19-20`; BACK_BUTTON, CARD, CHECKERBOARD, CIRCULAR, DESTRUCTIVE_ACTION, DIALOG_CONTENT_AREA, FRAME, H1-H4_LABEL, KEYCAP, MODE_SWITCH, ROUNDED, SMALL_LABEL, SUCCESS, TITLE_LABEL, WARMTH, TEMPERATURE, LINKED, MENU, MENUITEM, DIM_LABEL, ERROR, MESSAGE_DIALOG, RICH_LIST, SUGGESTED_ACTION, WARNING). Kept: `STYLE_CLASS_FLAT` (`granite/lib/Constants.vala:51`), `STYLE_CLASS_VIEW` (`:55`), `STYLE_CLASS_BACKGROUND` (`:11`), `STYLE_CLASS_SIDEBAR` (`:38`). This breaks `switchboard-plug-keyboard` and `wingpanel-indicator-power` (see their audits). New in main: `CssClass.DEVEL` (`granite/lib/Constants.vala:161`), `Granite.AccentColor` enum with `to_name/to_css_class/to_hex` (`:167-302`), `lib/Animation.vala`, `Granite.AnimationDuration` (deprecation messages for the old constants, e.g. `:60,66,72`).
- **Color scheme**: `Granite.Settings.ColorScheme` is gone from main's `Widgets/Settings.vala` (no `ColorScheme` match); `Granite.StyleManager.color_scheme` is `Gtk.InterfaceColorScheme` (`granite/lib/StyleManager.vala:45`); demo diff `GraniteDemo.vala` lines 71/78/86/131.
- **Demo views**: `AccelLabelView` -> `LabelView` ("Labels & Text", `granite/demo/Views/LabelView.vala:6-8`: font style classes, HeaderLabel sizes, AccelLabel, `Granite.AccentColor` swatches `:97`); `DateTimePickerView` removed and DatePicker/TimePicker folded into `FormView` (main `FormView.vala` uses `Granite.DatePicker`/`TimePicker`); `CSSView` shrinks to "Containers" with `Granite.Box { has_frame = true }`; `ControlsView` gains `Gtk.DropDown`, `Gtk.ColorDialogButton`, a menu with `verb-icon` + `display-hint = circular-buttons` + `SwitchModelButton` custom items (diff of `ControlsView.vala` is ~250 lines); `FormView` gains `CssClass.SUCCESS/WARNING/ERROR` entries and `Gtk.PasswordEntry` with `show_peek_icon`; `ListsView` demonstrates `Granite.ListItem.setup_menu` (`granite/lib/Widgets/ListItem.vala:22`, absent in 7.9) and a `Gtk.ActionBar`. Unchanged: Application, Box, Dialogs, HyperTextView, OverlayBar, SettingsUris, Toast, Utils, Video (0 diff lines each).
- **CSS variables**: main's Maps marker CSS uses `var(--base-color)`, `var(--border-color)`, `var(--accent-color)` (`granite/demo/Views/MapsView.vala:9,12,19`) where 7.9 uses `@base_color`, `@borders`, `@accent_color` (`granite-7.9/demo/Views/MapsView.vala:9,12,19`) - the GTK >=4.22 migration away from named colors.
- **Requirements**: GTK `>=4.12` -> `>=4.22`, Meson `>=0.57` -> `>=0.61` (`granite-7.9/meson.build:4,54`; `granite/meson.build:4,52`); `lib/Styles` in main gains `Adw/` and `Assets/` directories and drops `Granite-dark.scss`/`Gtk-dark.scss`/`Index-dark.scss` (directory listing) - how dark is handled there is unverified.

## Deviations & novel findings

- The demo window is a plain `Gtk.Window` with an invisible-grid titlebar and a `Gtk.Paned` rather than an `Adw.NavigationSplitView` or `Gtk.ApplicationWindow`; buttons for window control are placed manually with `Gtk.WindowControls` (`GraniteDemo.vala:64,123`; `DemoPage.vala:33`).
- Dialog classes remain `Gtk.Dialog` subclasses even in main, i.e. the Granite 9 dialogs have not moved to `Gtk.Window`-based dialogs (`granite/lib/Widgets/Dialog.vala:58`).
- The `launcher` APIs speak the Unity LauncherEntry D-Bus protocol (`granite-7.9/lib/Services/Application.vala:26`); no portal.
- The 7.9 doc-comment in `Dialog.vala:46` is stale vs the demo's own use of `Granite.CssClass.SUGGESTED`.

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
