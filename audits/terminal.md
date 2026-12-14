# Audit: Terminal

> **App ID**: io.elementary.terminal · **Language**: Vala · **Source**: https://github.com/elementary/terminal
> **Audited commit**: `637c622` (2026-12-08, branch `main`) · **Version in meson.build**: 8.1.0 (`meson.build:4`; metainfo already lists 8.1.1, `data/terminal.metainfo.xml.in:57`)
> **Toolkit (verified from meson.build)**: GTK4 (`gtk4` >=4.1) + `granite-7` >=7.7.0 + `libadwaita-1` >=1.5 + `vte-2.91-gtk4`
> **Flatpak runtime (from manifest, if any)**: none - there is no flatpak manifest in the repo (only `.github/workflows/{ci,release,gettext}.yml`)
> **UI construction**: code-built (Vala), 0 .ui/.blp files

This is a *pattern-harvest* audit (see TEMPLATE.md). Citations are `path:line` at the audited commit.

## Toolkit & dependencies

`meson.build:23-26` declares `gtk4`, `granite-7`, `libadwaita-1`, `vte-2.91-gtk4`. It is a real Adw app: the window, header, toolbar view and tab widgets are all `Adw.*`. Granite supplies dialogs, tooltips, switches, overlay bar, style constants.

## Window architecture

```
Terminal.MainWindow : Adw.Window            (MainWindow.vala:7)
└── Adw.ToolbarView  top_bar_style=RAISED_BORDER   (MainWindow.vala:225)
    ├── top bar: Adw.HeaderBar               (MainWindow.vala:163, +class "default-decoration" :173)
    │     title_widget = Gtk.Stack { title Gtk.Label | SearchToolbar }
    │     pack_end: unfullscreen, Gtk.MenuButton, Gtk.ToggleButton(find), Revealer(new tab)  (:168-171)
    ├── top bar: Adw.TabBar                  (TerminalView.vala:67; added at MainWindow.vala:230)
    └── content: TerminalView : Granite.Bin  (TerminalView.vala:6)
        └── Gtk.Overlay { Adw.TabView (:46) , Granite.OverlayBar ZoomOverlay (ZoomOverlay.vala:6) }
            └── Terminal.Widgets.TerminalWidget (Vte)
```

## Key patterns

### 1. Adw.TabView + Adw.TabBar with the tab bar docked as a second top bar
**Widgets**: `Adw.TabView`, `Adw.TabBar`, `Adw.TabPage`, `Adw.ToolbarView`, `Adw.NavigationDirection`.
**Where**: `src/Widgets/TerminalView.vala:46,67`, `src/MainWindow.vala:225-231`. The comment "We don't add tab_bar because it's in the main window header" is at `TerminalView.vala:82`. The close confirmation uses the async `close_page` / `close_page_finish` pair (`MainWindow.vala:181-196`). Tab state is surfaced through `TabPage.icon` and `needs_attention` (`TerminalView.vala:183-184`).
```vala
tab_bar = new Adw.TabBar () {
    autohide = Application.settings.get_enum ("tab-bar-behavior") == 1,
    expand_tabs = false,
    inverted = true,
    start_action_widget = new_tab_button,
    end_action_widget = tab_history_button,
    view = tab_view,
};
```
**When to copy it**: any elementary app that needs tabs. Note elementary does use `Adw.TabView` (not `Granite` tabs); the tab bar goes into the `Adw.ToolbarView` as `add_top_bar (notebook.tab_bar)` (`MainWindow.vala:230`).

### 2. Header bar: Adw.HeaderBar + Gtk.MenuButton with `open-menu-symbolic` and a popover (not a menu model)
**Widgets**: `Adw.HeaderBar`, `Gtk.MenuButton`, custom `SettingsPopover` (a `Gtk.Popover` with `Granite.SwitchModelButton`s, `Granite.Box`).
**Where**: `src/MainWindow.vala:137-144`. Tooltip is "Settings". The elementary icon theme maps `open-menu-symbolic` to a gear, so this is the "app menu" icon on elementary.
```vala
var menu_button = new Gtk.MenuButton () {
    can_focus = false,
    icon_name = "open-menu-symbolic",
    popover = new SettingsPopover (),
    tooltip_text = _("Settings"),
    valign = CENTER
};
```
Zoom row uses `new Granite.Box (HORIZONTAL, LINKED)` (`SettingsPopover.vala:49`); toggles use `Granite.SwitchModelButton` (`SettingsPopover.vala:60,110,115,120,125`). Tooltips all go through `Granite.markup_accel_tooltip` (e.g. `MainWindow.vala:112,123,129`).
**When to copy it**: settings-heavy apps with in-popover switches and a linked zoom control.

### 3. Granite.MessageDialog subclasses, presented with `present()` + `response` signal
**Widgets**: `Granite.MessageDialog`, `Granite.CssClass.DESTRUCTIVE`, `custom_bin`, `show_error_details`.
**Where**: `src/Dialogs/UnsafePasteDialog.vala:6-39` (paste protection), `src/Dialogs/ForegroundProcessDialog.vala:6-30`; callers `TerminalWidget.vala:609-620` and `:738-746`.
```vala
dialog.response.connect ((res) => {
    dialog.destroy ();
    if (res == Gtk.ResponseType.ACCEPT) {
        paste_text (text);
    }
});

dialog.present ();
```
The dialog itself: `buttons: Gtk.ButtonsType.NONE` in `Object()` (`UnsafePasteDialog.vala:14`), `image_icon = new ThemedIcon ("dialog-warning")` (`:19`), the clipped command shown via `show_error_details (text_to_paste)` (`:23`), a "Show paste protection warnings" `Gtk.CheckButton` appended into `custom_bin` and bound to the `unsafe-paste-alert` GSettings key (`:25-27, 36-38`), default response set to CANCEL (`:34`), destructive style on the accept button via `add_css_class (Granite.CssClass.DESTRUCTIVE)` (`:32`). GTK4 pattern: `dialog.destroy ()` inside the response handler - there is no `run()`.
**When to copy it**: any confirm-before-risky-action flow; the "don't ask again" checkbox in `custom_bin` bound straight to a GSettings key is a nice touch. The unsafe-paste gate is also in `Utils.is_safe_paste` (`TerminalWidget.vala:730`).

### 4. Process-completion notifications driven by shell hooks over D-Bus
**Widgets/API**: `GLib.Notification`, `GLib.Application.send_notification`/`withdraw_notification`, a session-bus object exported in `dbus_register`.
**Where**: shell hooks `data/pantheon_terminal_process_completion_notifications.fish:4-8` and `data/enable-zsh-completion-notifications:13-23` call `dbus-send ... io.elementary.terminal.ProcessFinished`; the D-Bus class is `src/DBus.vala:21-39`; handler `src/Application.vala:151-283`. Notifications are only sent when the window is not active (`Application.vala:176-178`, `:245-248`); the default action targets `app.process-finished` with the terminal id (`:187`, `:253`); the notification is withdrawn when the tab or window regains focus (`:286-306`). The `.desktop` declares `X-GNOME-UsesNotifications=true` (`data/io.elementary.terminal.desktop.in:13`).
```vala
var notification = new Notification (notification_title);
notification.set_body (process);
notification.set_icon (tab_state.to_icon ());
notification.set_default_action_and_target_value ("app.process-finished", new Variant.string (id));
send_notification ("process-finished-%s".printf (id), notification);
```
Tab-state icons: `process-completed-symbolic`, `process-error-symbolic`, `dialog-question-symbolic` (`TerminalWidget.vala:15-25`). The notification uses a plain `GLib.Notification` - no buttons/actions beyond the default, no Granite.Services.Application badge/progress, no portal.
**When to copy it**: notify only when unfocused, withdraw on refocus, one notification id per source.

### 5. Initialisation order and global CSS in `startup()`
**Where**: `src/Application.vala:311-332`.
```vala
protected override void startup () {
    base.startup ();
    Granite.init ();
    Adw.init ();

    saved_state = new GLib.Settings ("io.elementary.terminal.saved-state");
    settings = new GLib.Settings ("io.elementary.terminal.settings");
```
`Granite.init ()` then `Adw.init ()` both sit in `startup()`, after `base.startup ()`. `Application.css` is loaded from the gresource at `APPLICATION + 1` priority because VTE registers its own styles at APPLICATION (`:321-332`). The CSS (`data/Application.css`) makes the window transparent (`.terminal-window.background`), forces black when maximized/tiled, and restyles `.color-button radio` for the theme swatches.
**When to copy it**: when a third-party widget registers CSS at APPLICATION priority.

### 6. Dark style: Granite.Settings follows the system, but app forces `gtk_application_prefer_dark_theme`
**Where**: `src/Widgets/TerminalWidget.vala:141-142` (listener) and `:754-767` (`update_theme`). With "Follow System Style" on, the app reads `Granite.Settings.get_default ().prefers_color_scheme`; otherwise it sets the GTK property from its own `prefer-dark-style` key. `Themes` (`src/Themes.vala:26-39`) keeps `prefer-dark-style` in sync when a theme key changes.
```vala
var system_prefers_dark = Granite.Settings.get_default ().prefers_color_scheme == Granite.Settings.ColorScheme.DARK;
gtk_settings.gtk_application_prefer_dark_theme = system_prefers_dark;
```
Use of `Gtk.Settings.gtk_application_prefer_dark_theme` in an Adw app (rather than `Adw.StyleManager.color_scheme`) is notable - `Adw.StyleManager` is not referenced anywhere in `src/`.
Theme swatches are `Gtk.CheckButton`s with `Granite.STYLE_CLASS_COLOR_BUTTON` plus a per-theme class and a per-button `CssProvider` (`SettingsPopover.vala:189-232`; constant defined `granite-7.9/lib/Constants.vala:46`).

### 7. State saving through two GSettings schemas, window size bound after `present()`
**Where**: schema `data/io.elementary.terminal.gschema.xml:18-56` (`saved-state`: `window-height`, `window-width`, `is-maximized`, `tabs`, `focused-tab`, `zoom`, `tab-zooms`) vs user prefs `:57+` (`settings`). Binding code `src/Application.vala:416-430`; tab restore `src/MainWindow.vala:358-395` (skipped when `Granite.Services.System.history_is_enabled ()` is false - privacy setting - or `remember-tabs` is off); save at `:711-765`.
```vala
saved_state.bind ("window-height", window, "default-height", SettingsBindFlags.DEFAULT);
saved_state.bind ("window-width", window, "default-width", SettingsBindFlags.DEFAULT);

if (saved_state.get_boolean ("is-maximized")) {
    window.maximize ();
}

saved_state.bind ("is-maximized", window, "maximized", SettingsBindFlags.SET);
```
Only the first window is bound (`if (is_first_window)`, `:416`). The in-code comment explains order sensitivity (`:417-421`).

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Application ID | `io.elementary.terminal` (desktop-id; DBus name too) | `data/terminal.metainfo.xml.in:4`, `src/DBus.vala:21` |
| Window minimum size | 600 x 400 via `set_size_request` | `src/Application.vala:7-8`, `src/MainWindow.vala:270` |
| State saving | `io.elementary.terminal.saved-state` (7 keys) + `.settings` | `data/io.elementary.terminal.gschema.xml:18,57` |
| Header bar widgets & menu button icon | `Adw.HeaderBar`; find toggle, new-tab (revealed only when tab bar hidden), `Gtk.MenuButton` icon `open-menu-symbolic` | `src/MainWindow.vala:163-171,137-144`, bind at `:223` |
| Notifications / badge / portals | `GLib.Notification` for process-finished + attention; no badge/progress, no portals | `src/Application.vala:181-188,250-254` |
| i18n | `GETTEXT_PACKAGE` = project name; `po/POTFILES` lists 11 sources | `meson.build:35,53`, `po/POTFILES` |
| Metainfo | `<developer id="org.elementaryos">`, `oars-1.1` (no rating), 6 pantheon screenshots, no `<branding>` color, releases present | `data/terminal.metainfo.xml.in:50,37,16-35,56` |
| .desktop | GenericName, Comment, Keywords, `Actions=NewWindow;NewRootWindow;`, `Icon=utilities-terminal` (theme icon, no icon files installed by this repo) | `data/io.elementary.terminal.desktop.in:2-14` |

## Deviations & novel findings

- Header uses `Adw.HeaderBar` with the extra CSS class `default-decoration` (`MainWindow.vala:173`), the older Granite way of getting elementary-style window controls; deliberate.
- Window is `Adw.Window` + `Adw.ToolbarView` rather than `Gtk.ApplicationWindow` + `set_titlebar` (`MainWindow.vala:7,225`).
- No `Granite.Toast`, no `Granite.Placeholder` - terminal has no empty state.
- No flatpak manifest in repo, so runtime version cannot be read from here.
- Uses `Granite.Dialog` for the colour-preferences dialog (`ColorPreferencesDialog.vala:7`) and `Granite.ModeSwitch` for its window-theme switch (`:42`).
- `Granite.Box` with `LINKED` spacing used instead of `Gtk.Box` + `linked` class (`SettingsPopover.vala:49`, `SearchToolbar.vala:6`).

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
