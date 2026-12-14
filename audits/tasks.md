# Audit: Tasks

> **App ID**: io.elementary.tasks · **Language**: Vala · **Source**: https://github.com/elementary/tasks
> **Audited commit**: `66de9fc` (2026-12-10, branch `main`) · **Version in meson.build**: 8.0.0 (`meson.build:4`; metainfo release 8.0.0 dated 2026-12-08, `data/tasks.metainfo.xml.in:57`)
> **Toolkit (verified from meson.build)**: GTK4 (`gtk4` >= 4.12) + `granite-7` >= 7.7.0 + `libadwaita-1` >= 1.4 + libecal-2.0 / libedataserver-1.2 + `libportal`/`libportal-gtk4` + `shumate-1.0` + geoclue-2 (`meson.build:28-43`)
> **Flatpak runtime (from manifest, if any)**: `io.elementary.Platform//9.1` (`io.elementary.tasks.json:3-4`)
> **UI construction**: code-built (Vala), 0 .ui/.blp files

This is a *pattern-harvest* audit (see TEMPLATE.md). Citations are `path:line` at the audited commit.

## Toolkit & dependencies

GTK4 throughout. Adw is used for layout only:

| Adw widget | Where |
|------------|-------|
| `Adw.HeaderBar` (sidebar, `show_title = false`, `show_end_title_buttons = false`) | `src/MainWindow.vala:48-51` |
| `Adw.ToolbarView` (sidebar, bottom bar RAISED) | `src/MainWindow.vala:100-105` |
| `Adw.ToolbarView` (list pane / scheduled pane) | `src/Views/ListView.vala:106`, `src/Views/ScheduledView.vala:100` |

No `Adw.init`, no `Adw.Application`, no `Adw.StyleManager`; there is no dark-mode code at all in `src/` (no `prefer_dark`, no `Granite.Settings` use) - the app relies on `Granite.init ()` (`src/Application.vala:57`), which in Granite 7.9 installs the stylesheet and follows the system scheme (`granite-7.9/lib/StyleManager.vala:61-78`).

## Window architecture

```
Tasks.MainWindow : Gtk.ApplicationWindow           (MainWindow.vala:6)  titlebar = hidden Gtk.Grid (:121)
└── Gtk.Paned (horizontal)                          (:110)
    ├── start: Adw.ToolbarView.sidebar              (:100, css Granite.STYLE_CLASS_SIDEBAR :106)
    │     top: Adw.HeaderBar (empty, window-controls start only) ; content: ScrolledWindow > Gtk.ListBox (ScheduledRow + SourceRows)
    │     bottom: Gtk.ActionBar { Gtk.MenuButton "Add Task List..." }   (:88-98)
    └── end: Gtk.Stack of  Tasks.ListView : Granite.Bin (ListView.vala:6) | Tasks.ScheduledView
          Adw.ToolbarView { top: Gtk.Box.titlebar {EditableLabel, MenuButton, Gtk.WindowControls(END)} + add-task ListBox ; content: task ListBox }
```

## Key patterns

### 1. Split header bar built from `Gtk.Box.titlebar` + `Gtk.WindowControls`
**Widgets**: `Adw.HeaderBar` for the sidebar; a plain `Gtk.Box` with CSS class `titlebar` and `Gtk.WindowControls (END)` for the content side.
**Where**: `src/Views/ListView.vala:100-109`, `src/Views/ScheduledView.vala:97-98`, `src/MainWindow.vala:120-121`; padding rule `data/Application.css:6-8` (`box.titlebar`).
```vala
var header_box = new Gtk.Box (HORIZONTAL, 0);
header_box.append (editable_title);
header_box.append (settings_button);
header_box.append (new Gtk.WindowControls (END) { valign = START });
header_box.add_css_class ("titlebar");
```
The "header" is an inline-editable list title (`Widgets.EditableLabel`, CSS name `editable-label`, `EditableLabel.vala:36`) styled `Granite.STYLE_CLASS_H1_LABEL` + `STYLE_CLASS_ACCENT` (`ListView.vala:31-32`).
**When to copy it**: when the title area is content (document/list name) rather than a title string.

### 2. Per-list menu button with `view-more-symbolic` (not `open-menu`)
**Widgets**: `Gtk.MenuButton`, popover with 10 radio `Gtk.CheckButton`s styled `Granite.STYLE_CLASS_COLOR_BUTTON`, `Granite.SwitchModelButton`, custom `PopoverMenuitem`.
**Where**: `src/Views/ListView.vala:36-47` (button), `src/Widgets/ListSettingsPopover.vala:26-100` (color swatches), `:105` (switch).
```vala
var settings_button = new Gtk.MenuButton () {
    halign = END,
    icon_name = "view-more-symbolic",
    popover = list_settings_popover,
    primary = true,
    tooltip_markup = ("%s\n" + Granite.TOOLTIP_SECONDARY_TEXT_MARKUP).printf (
        _("Edit Name and Appearance"),
        "F10"
    ),
    valign = CENTER
};
```
`primary = true` makes F10 open it; the tooltip advertises F10 via `Granite.TOOLTIP_SECONDARY_TEXT_MARKUP`. Swatches share a radio group (`group = color_button_blue`) and each adds the colour class name (`"blue"`, `"mint"`, ... `"slate"`) beside `STYLE_CLASS_COLOR_BUTTON`; the final "none" button has no colour class (`ListSettingsPopover.vala:84-86`). Toggle handlers write literal hex values e.g. `#c6262e`, `#f37329` (`:127-141`). `Granite.STYLE_CLASS_COLOR_BUTTON` = `"color-button"` (`granite-7.9/lib/Constants.vala:46`).
**When to copy it**: per-item colour pickers (also see calendar's equivalent).

### 3. Applying a per-list accent colour to a widget subtree
**Where**: `src/Application.vala:137-158`; callers `TaskRow.vala:404`, `ListView.vala:224`, `SourceRow.vala:165`.
```vala
string style = """
    @define-color colorAccent %s;
    @define-color accent_color %s;
""".printf (color, color);

var style_provider = new Gtk.CssProvider ();
style_provider.load_from_string (style);
```
One cached `CssProvider` per colour (`HashMap`), attached with `widget.get_style_context ().add_provider (...)` at APPLICATION priority (`:157`). Overriding both `colorAccent` and `accent_color` makes the check button, title and sidebar dot pick up the list colour.
**When to copy it**: calendar/list colouring without per-widget CSS.

### 4. `Granite.MessageDialog` - many error dialogs, one destructive confirm; present() then response
**Where**: shared helper `src/MainWindow.vala:271-289`; destructive confirm `:291-335`; five more in `src/Views/ListView.vala:64,159,294,316,338`. All follow `present ()` then `response.connect (destroy)`.
```vala
var error_dialog = new Granite.MessageDialog (
    primary_text,
    secondary_text,
    new ThemedIcon ("dialog-error"),
    Gtk.ButtonsType.CLOSE
) {
    transient_for = this
};
error_dialog.show_error_details (error_message);
error_dialog.present ();
error_dialog.response.connect (error_dialog.destroy);
```
The confirmation (`MainWindow.vala:296-324`) uses `MessageDialog.with_image_from_icon_name (title, body, "edit-delete", Gtk.ButtonsType.CANCEL)` + `badge_icon = new ThemedIcon ("dialog-question")`, then `add_button (_("Delete Anyway"), Gtk.ResponseType.YES)` with `Granite.STYLE_CLASS_DESTRUCTIVE_ACTION`, and only acts on `Gtk.ResponseType.YES` inside the `response` handler before `destroy ()`. Error dialogs are wrapped in `GLib.Idle.add` after async failures (`MainWindow.vala:274`, `ListView.vala:59`). Dialogs in `ListView` omit `transient_for` (e.g. `ListView.vala:64-69`).
**When to copy it**: async data failures; "Delete Anyway" wording for irreversible deletes. Per-item delete in a row (`TaskRow.vala:270-274`) is a plain button with `STYLE_CLASS_DESTRUCTIVE_ACTION`, no confirm and no undo toast.

### 5. Empty state is NOT Granite.Placeholder - a dim label via `ListBox.set_placeholder`
**Where**: `src/Views/ListView.vala:81-89`, `src/Views/ScheduledView.vala:75-83`.
```vala
var placeholder = new Gtk.Label (_("No Tasks"));
placeholder.add_css_class (Granite.STYLE_CLASS_DIM_LABEL);
placeholder.add_css_class (Granite.STYLE_CLASS_H2_LABEL);
```
No `Granite.Placeholder` and no `Granite.Toast` anywhere in `src/` (grep). Deletion has no undo.

### 6. Due-date notifications scheduled by timer, background portal with autostart
**Where**: `src/TodayTaskMonitor.vala:24-30,120-157,176-188`, `src/Application.vala:78-82,108-135`, `src/MainWindow.vala:123-127`.
```vala
if (!yield portal.request_background (
    parent,
    _("Tasks will automatically start when this device turns on and run when its window is closed so that it can send notifications for due tasks."),
    (owned) command,
    Xdp.BackgroundFlags.AUTOSTART,
    null
)) {
    release ();
}
```
Closing the window is intercepted: `close_request` runs `request_background` then destroys (`MainWindow.vala:123-127`); the app `hold ()`s on first activation (`Application.vala:73-76`) and a `--background` option starts it with no window (`:22-25,78-82`). Notifications are plain `GLib.Notification` (summary + description body, `TodayTaskMonitor.vala:120-123`) sent through `GLib.Application.send_notification` with id `"<uid>-<rid>-<random>"` (`:178-181`), so each is distinct; no default action target, no buttons, no launcher badge/progress (`Granite.Services.Application` not referenced). `X-GNOME-UsesNotifications=true` in the desktop file.
**When to copy it**: reminder-style apps needing autostart; `libportal` (`Xdp.Portal`) rather than raw D-Bus.

### 7. Due-date editor: `Gtk.Calendar` + `Granite.TimePicker` inside a custom popover
**Where**: `src/Widgets/EntryPopover/DateTime.vala:8-65`; relative formatting `src/Util.vala:270-281` via `Granite.DateTime.is_same_day`/`get_default_date_format`, and `src/Widgets/TaskRow.vala:122,128` (`Granite.DateTime.get_default_time_format`).
```vala
timepicker = new Granite.TimePicker () {
    margin_top = 12,
    margin_bottom = 12,
    margin_start = 12,
    margin_end = 12
};
```
`Granite.DatePicker` is not used (plain `Gtk.Calendar`, `DateTime.vala:7,16`). Description editing uses `Granite.HyperTextView` (`TaskRow.vala:203`).

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Application ID | `io.elementary.tasks`, `FLAGS_NONE`, `--background` option | `src/Application.vala:35-36,22-25` |
| Window minimum size | none set (no `set_size_request` in `src/`) | grep |
| State saving | GSettings `io.elementary.tasks`: `window-maximized/width/height`, `pane-position`, `selected-list`, `show-completed`; bound after `add_window` | `data/gschema.xml:4-29`, `src/Application.vala:84-103`, `MainWindow.vala:139` |
| Header bar widgets & menu button icon | `Adw.HeaderBar` (sidebar, empty); content header `Gtk.Box.titlebar` with `view-more-symbolic` `MenuButton`; sidebar bottom `ActionBar` "Add Task List..." (`list-add-symbolic`) | `MainWindow.vala:48,85-98`, `ListView.vala:38` |
| Notifications / badge / portals | `GLib.Notification` for due tasks; `Xdp.Portal.request_background` (AUTOSTART); no badge | `TodayTaskMonitor.vala:120`, `Application.vala:109-124` |
| Flatpak finish-args | dri, ipc, network, wayland/fallback-x11, `GeoClue2` system bus, EDS `Calendar8` + `Sources5` talk-names, dconf migrate-path | `io.elementary.tasks.json:8-17` |
| i18n | `GETTEXT_PACKAGE` / `Intl.bindtextdomain` in `construct`; `po/meson.build` `i18n.gettext` | `src/Application.vala:45-49`, `po/meson.build:1` |
| Metainfo | `<developer id="org.elementaryos">`, `oars-1.1`, `<branding>` `#de3e80`, 1 screenshot, releases | `data/tasks.metainfo.xml.in:50,29,22-24,57` |
| .desktop | Name, Comment, Keywords=`Todo;Reminders;`, Categories `Office;ProjectManagement;`, no GenericName/Actions | `data/tasks.desktop.in:1-11` |
| CSS | `Application.css` (gresource base path; not loaded in code) with `row.task`, `entry-popover`, `editable-label` rules | `data/Application.css` |

## Deviations & novel findings

- Header "bar" is a styled `Gtk.Box` with class `titlebar` + `Gtk.WindowControls`, not a header bar widget, on the content pane.
- Menu-button icon is `view-more-symbolic` (per-view options) rather than `open-menu-symbolic`; there is no app-level menu button at all.
- No dark-style code; relies entirely on `Granite.init ()`.
- Custom CSS node names (`set_css_name ("modelbutton")`, `"editable-label"`, `"entry-popover"`) are used to style custom widgets (`PopoverMenuitem.vala:18`, `EditableLabel.vala:36`, `EntryPopover/Generic.vala:25`).
- Empty state is a label, not Granite.Placeholder; no toast/undo despite destructive row delete.
- Closing the window requests a background-run permission rather than quitting (`MainWindow.vala:123-127`) - unusual for elementary apps.

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
