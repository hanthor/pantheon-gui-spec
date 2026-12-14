# Audit: Calendar

> **App ID**: io.elementary.calendar · **Language**: Vala (namespaces `Maya`, `Calendar`) · **Source**: https://github.com/elementary/calendar
> **Audited commit**: `994b86e` (2026-12-13, branch `main`) · **Version in meson.build**: 8.0.2 (`meson.build:3`; metainfo already lists 9.0.0, `data/calendar.metainfo.xml.in:58`)
> **Toolkit (verified from meson.build)**: GTK4 (`gtk4` >= 4.20) + `granite-7` >= 7.7.0 + `libadwaita-1` >= 1.0.0 + EDS (`libedataserver-1.2`, `libedataserverui4-1.0`, `libecal-2.0`) + `libportal`/`libportal-gtk4` + `shumate-1.0`, folks, geoclue (`meson.build:25-39`)
> **Flatpak runtime (from manifest, if any)**: `io.elementary.Platform//9.1` (`io.elementary.calendar.yml:2-3`)
> **UI construction**: code-built (Vala), 0 .ui/.blp files; core library + plugins (`core/`, `plugins/{CalDAV,Google,Web}`)

This is a *pattern-harvest* audit (see TEMPLATE.md). Citations are `path:line` at the audited commit.

## Toolkit & dependencies

GTK4 throughout. Adw widgets in use:

| Adw widget | Where |
|------------|-------|
| `Adw.init ()` (next to `Granite.init ()`) | `src/Application.vala:66-67` |
| `Adw.HeaderBar` (month view, `show_title = false`, `show_end_title_buttons = false`) | `src/Grid/CalendarView.vala:24,115-118` |
| `Adw.HeaderBar` (agenda sidebar, `show_start_title_buttons = false`) | `src/AgendaView.vala:13,38-41` |
| `Adw.ToolbarView` | `src/AgendaView.vala:114-117` |
| `Adw.Avatar` | `src/EventEdition/GuestGrid.vala:17,47` |

EDS is the data layer: `Calendar.EventStore` owns an `E.SourceRegistry` (`core/Services/Calendar/EventStore.vala:29,93`), wires `source_added/removed/changed` (`:96-98`), connects an `ECal.Client` per source (`:432`) and subscribes through `ECal.ClientView` (`:56,409`); an `E.CredentialsPrompter` handles online-account auth (`:94-95`). Backends for the "Add Calendar" dialog are plugins (`core/Backends/*`, `plugins/*`). `libedataserverui4` provides the EDS UI side. The manifest grants the EDS bus names `AddressBook10`, `Calendar8`, `Sources5`, `Subprocess.Backend.*` plus `org.freedesktop.Notifications` and GeoClue (`io.elementary.calendar.yml:14-20`).

## Window architecture

```
Maya.MainWindow : Gtk.ApplicationWindow   (MainWindow.vala:9)   width_request 625 / height_request 400 (:26-28); titlebar = hidden Gtk.Grid (:62)
└── Gtk.Paned (horizontal)                (:52-59)   position saved: "hpaned-position" (:72)
    ├── start: View.CalendarView : Gtk.Box (Grid/CalendarView.vala)
    │     Adw.HeaderBar{ month/year DateSwitchers, today button | spinner, MenuButton "open-menu" }; Gtk.InfoBar x2; Gtk.Stack of month grids
    └── end: View.AgendaView : Granite.Bin  (AgendaView.vala:10)
          Adw.ToolbarView{ top: Adw.HeaderBar{weekday Granite.HeaderLabel, add-event button}; content: ScrolledWindow > two Gtk.ListBox }
```
The two `Adw.HeaderBar`s share a height via `Gtk.SizeGroup (VERTICAL)` so the split titlebar lines up (`MainWindow.vala:64-66`).

## Key patterns

### 1. Split header bars + non-symbolic `open-menu` icon with a "stylesheet bug" workaround
**Widgets**: `Adw.HeaderBar` x2, `Gtk.MenuButton` (popover = `SourcePopover`), `Granite.STYLE_CLASS_LARGE_ICONS`, `Granite.markup_accel_tooltip`.
**Where**: `src/Grid/CalendarView.vala:79-86` (today button), `:101-125` (menu button + header assembly), `src/AgendaView.vala:24-43`.
```vala
var menu_button = new Gtk.MenuButton () {
    // FIXME: Workaround for stylesheet bug
    child = new Gtk.Image.from_icon_name ("open-menu") {
        icon_size = LARGE
    },
    has_frame = false,
    popover = source_popover,
    primary = true,
```
This is the only audited app using the non-symbolic `open-menu` name as a large icon in a flat `MenuButton`, and it says why (comment at `:102`). The menu is a calendar manager ("Manage Calendars" tooltip + F10, `:109-112`), not a hamburger. `Adw.HeaderBar` is used with its own title and one side's window controls off (`show_end_title_buttons = false`, `:116`) so that the two halves compose one titlebar.
**When to copy it**: split-view apps; but prefer `open-menu-symbolic` unless you hit the same bug.

### 2. Granite.MessageDialog subclasses: destructive "Delete" confirm and import chooser
**Where**: `src/Widgets/DeleteDialog.vala:1-63`, `src/ImportDialog.vala:20-70`, callers `EventMenu.vala:66-85`, `EventDialog.vala:211-222`, `Application.vala:135-137`.
```vala
unowned var trash_button = add_button (delete_text, Gtk.ResponseType.YES);
trash_button.add_css_class (Granite.CssClass.DESTRUCTIVE);

response.connect ((response) => {
    if (response == Gtk.ResponseType.YES) {
        var calmodel = Calendar.EventStore.get_default ();
        calmodel.remove_event (source, ecal_event, mod_type_prop);
    }

    close ();
});
```
The dialog owns its side effect (removal happens inside its own `response` handler) and picks its copy depending on single vs recurring events and `ECal.ObjModType` (`DeleteDialog.vala:17-49`). `ImportDialog` embeds a custom widget via `custom_bin.append (frame)` and a suggested button `Granite.CssClass.SUGGESTED` (`ImportDialog.vala:60-63`). Callers set `transient_for` and call `present ()` (`EventMenu.vala:72-85`). Uses the newer `Granite.CssClass.*` rather than `STYLE_CLASS_*` constants.
**When to copy it**: delete confirmations that need variants; dialogs whose action is a self-contained model call.

### 3. Event editor as a `Granite.Dialog` with Granite.DatePicker / TimePicker
**Widgets**: `Granite.Dialog` (`EventDialog`, `SourceDialog`), `Granite.DatePicker.with_format`, `Granite.TimePicker`.
**Where**: `src/EventEdition/EventDialog.vala:28-50` (modal, `deletable = false`, `transient_for`), `src/EventEdition/InfoPanel.vala:377-388` (factory helpers), `RepeatPanel.vala:94-96,785-788` (end date), `src/SourceDialog/SourceDialog.vala:22`.
```vala
Granite.DatePicker make_date_picker () {
    var format = Granite.DateTime.get_default_date_format (false, true, true);
    var date_picker = new Granite.DatePicker.with_format (format);
    date_picker.width_request = 200;
    return date_picker;
}
```
`Granite.DatePicker.with_format` verified at `granite-7.9/lib/Widgets/DatePicker.vala:27`; `Granite.TimePicker` is used without format (`InfoPanel.vala:385`). A wrapper `Maya.View.Widgets.DateTimePicker` (`src/Widgets/DateTimePicker.vala:23-45`) is compiled in (`src/meson.build:33`) but has no users in `src/` (grep) - dead code. Edit dialog sections are separate panels (`InfoPanel`, `GuestsPanel`, `LocationPanel`, `ReminderPanel`, `RepeatPanel`, `EventDialog.vala:38-42`) plus a natural-language parser per locale (`EventDialog.vala:72-76`).
**When to copy it**: any date/time entry; use the same `Granite.DateTime.get_default_date_format` so locale ordering matches the shell.

### 4. Calendar colour: Granite color-button swatches + per-colour CSS providers
**Widgets**: `Gtk.CheckButton` radio group with `Granite.STYLE_CLASS_COLOR_BUTTON` + named class, `Gtk.CssProvider` per colour.
**Where**: swatches `src/SourceDialog/SourceDialog.vala:113-185` (same ten names as tasks: blue, mint, green, yellow, orange, red, pink, purple, brown, slate; each with `tooltip_text` e.g. "Blueberry", `:113-114`); handlers `:212-232`; the list-row checkbox that wears the calendar colour `src/Widgets/SourceRow.vala:134-165`; event pills `src/Grid/EventButton.vala:114-118` (`EVENT_CSS.printf (background_color.slice (0, 7))`); sidebar rows `src/Widgets/CalendarRow.vala:80-89`.
```vala
string style = @"
    checkbutton:checked.$color_class check {
        background-color: $color;
        -gtk-icon-shadow: 0 1px 1px shade($color, 0.7);
    }
";
```
Two strategies coexist: global provider keyed by colour + class on the widget (`SourceRow`, `add_provider_for_display`, `:160-165`) and per-widget `StyleContext.add_provider` (`EventButton`, `CalendarRow`, `AgendaEventRow:398-399`). Note a FIXME that it should use `css_classes` (`SourceRow.vala:141`). Tasks reuses the swatch approach with `@define-color` instead (`tasks/src/Application.vala:146-149`).

### 5. Inline "Undo" row instead of a Toast
**Where**: `src/Widgets/SourceRow.vala:86-125`.
```vala
var undo_button = new Gtk.Button.with_label (_("Undo")) {
    margin_end = 6
};
...
message_label = new Gtk.Label (_("\"%s\" removed").printf (source.display_name)) {
```
Removing a calendar flips a `Gtk.Stack` (`OVER_RIGHT_LEFT`) in the popover row from the calendar line to an info line with a close button, a `"%s" removed` label and Undo, which calls `Calendar.EventStore.get_default ().restore_calendar ()` (`:122-125`). The actual deletion is deferred: `MainWindow.close_request` calls `delete_trashed_calendars ()` (`MainWindow.vala:120`) and the store keeps a `calendar_trash` queue (`EventStore.vala:59,85,199`; `restore_calendar` at `:204`). No `Granite.Toast` anywhere in `src/`.
**When to copy it**: undo inside a popover where an overlay toast would be hidden.

### 6. Placeholders: `Granite.Placeholder` only in the calendar chooser; dim labels elsewhere
**Where**: `src/Widgets/CalendarChooser.vala:56-61`; sidebar uses a `Gtk.Label` with `Granite.CssClass.DIM` as the `ListBox` placeholder (`src/AgendaView.vala:51-58,67`).
```vala
var placeholder = new Granite.Placeholder (_("No Results")) {
    description = _("Try changing search terms.")
};
```

### 7. Background-run portal, notifications, and startup
**Where**: `src/Application.vala:162-189` (`Xdp.Portal.request_background`, `AUTOSTART`), `src/MainWindow.vala:119-128` (close_request defers destroy until the portal call returns, with a comment about libportal still having the window exported), notification `src/TodayEventMonitor.vala:148-151`; startup `Application.vala:63-74`.
```vala
var notification = new GLib.Notification (primary_text);
notification.set_body (secondary_text);

GLib.Application.get_default ().send_notification (uid, notification);
```
The notification id is the event UID (`:151`), time text via `Granite.DateTime.get_relative_datetime` / `get_default_time_format` (`:137-146`); `X-GNOME-UsesNotifications=true`. Same background pattern as tasks (`tasks/src/Application.vala:108-135`). `Granite.init ()` + `Adw.init ()` sit together after `base.startup ()` (`Application.vala:66-67`). Dark mode: no `prefer_dark`, `Granite.Settings` or `StyleManager` calls in `src/` - the app relies on `Granite.init ()`. `Application.css` is in the gresource (`data/io.elementary.calendar.gresource.xml:3-4`) and loaded by Granite; it styles `.daylabel`, `.weeks`, `.cell` using `@menu_separator`, `@base_color` (`data/Application.css:6-40`).

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Application ID | `Build.EXEC_NAME` (= `io.elementary.calendar`), `HANDLES_OPEN`, options `--add-event`, `--show-day`, `--background` | `src/Application.vala:51-53,33-38` |
| Window minimum size | 625 x 400 (`width_request`/`height_request`); agenda sidebar 160 wide | `src/MainWindow.vala:26-28,49` |
| State saving | GSettings `io.elementary.calendar.savedstate`: `window-maximized/height/width`, `show-weeks`, `month-page`, `selected-day`, `hpaned-position`; optional `io.elementary.desktop.wingpanel.datetime` shared with the panel clock | `data/io.elementary.calendar.gschema.xml:10-40`, `src/Application.vala:40-47` |
| Header bar widgets & menu button icon | 2x `Adw.HeaderBar`; MenuButton child `open-menu` (non-symbolic, LARGE, `has_frame=false`); agenda add button `appointment-new`; today `calendar-go-today` | `CalendarView.vala:79,101-125`, `AgendaView.vala:24` |
| Notifications / badge / portals | `GLib.Notification` per event (id = UID); `Xdp.Portal.request_background`; no badge | `TodayEventMonitor.vala:148-151`, `Application.vala:163-176` |
| Flatpak finish-args | ipc, network, wayland/x11, dri, EDS talk-names, Notifications, GeoClue2, login1 | `io.elementary.calendar.yml:7-22` |
| i18n | `GETTEXT_PACKAGE`/`LOCALEDIR` in `construct`; `N_()` for CLI help | `src/Application.vala:55-58,34-35` |
| Metainfo | `<developer id="org.elementaryos">`, `oars-1.1`, `<branding>` `#68b723`, 1 screenshot (URL pinned to 8.0.0), releases | `data/calendar.metainfo.xml.in:51,29,22-24,18,58` |
| .desktop | Name, GenericName=Calendar, Comment, Keywords (`Maya;Planner;...;caldav;evolution`), `MimeType=text/calendar`, `Actions=AddEvent`, `X-GNOME-UsesNotifications` | `data/io.elementary.calendar.desktop.in` |

## Deviations & novel findings

- GTK4 version floor is the highest of the family (`>= 4.20`, `meson.build:29`) while libadwaita floor is the lowest (`>= 1.0.0`, `meson.build:25`) - the version bound is stale relative to `Adw.ToolbarView` (needs 1.4).
- `Gtk.InfoBar` (`CalendarView.vala:55,70`) is used for error/offline notices rather than `Granite.Toast`; `Gtk.InfoBar.add_child`/`revealed` are GTK4 API.
- Uses `get_style_context ().add_class` and `StyleContext.add_provider` (deprecated GTK4 APIs) in `SourceRow.vala:142` and elsewhere.
- Compiled-but-unused `DateTimePicker` widget (`src/Widgets/DateTimePicker.vala`).
- `close_request` always requests background permission and then destroys (`MainWindow.vala:119-128`) - same as tasks, so closing the window may leave the process running.

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
