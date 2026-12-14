# Core app: Calendar
> App ID `io.elementary.calendar` (meson.build:1, set as `application_id` via EXEC_NAME, core/meson.build:3, src/Application.vala:53) · Repo `elementary/calendar` · Commit `994b86e00191b432f4fe3f0b7b731010445f7621` (2026-12-13) · Toolkit: **GTK4** (meson.build:29 gtk4 >= 4.20, :28 granite-7 >= 7.7.0, :25 libadwaita-1 >= 1.0.0) ·
> Audit: `audits/calendar.md` (not repeated here)

All cites are `path:line` in `calendar` at the commit above. Theme cites: `stylesheet-8.2.2/src/gtk-4.0/...`, `granite-7.9/lib/...`. Every item is [GTK4]; there is no GTK3 variant in this repo. Namespace is still `Maya` in code.

## 1. Window
- [GTK4] `Gtk.ApplicationWindow` with `titlebar = new Gtk.Grid () { visible = false }` (hides the real titlebar; two `Adw.HeaderBar`s live in the content) (src/MainWindow.vala:9, :62).
- Minimum: `width_request: 625`, `height_request: 400` (src/MainWindow.vala:26-28). Agenda sidebar `width_request = 160` (:49).
- Default: saved-state `window-width` 1024 / `window-height` 750 (data/io.elementary.calendar.gschema.xml:15-22), bound to `default-width` / `default-height` (src/Application.vala:152-153); `window-maximized` default false (schema:10-12), restored at src/Application.vala:155-159.
- Split: `Gtk.Paned` HORIZONTAL, start = month grid (`resize_start_child`, `shrink_start_child = false`), end = agenda (`resize_end_child = false`, `shrink_end_child = false`); `hpaned-position` default 650 (schema:40-42; src/MainWindow.vala:52-59, :72). So the agenda is 1024 - 650 = 374 px by default (derived).
- Single window; second launch presents it (src/Application.vala:90-91). Closing sends to background via `request_background` (src/MainWindow.vala:119-128). Event editor is a separate modal `Granite.Dialog`, `deletable = false` (src/EventEdition/EventDialog.vala:28, :44-46).

## 2. Header bar
Two `Adw.HeaderBar`s, both `show_title = false`, both `Granite.STYLE_CLASS_FLAT` ("flat"); window controls are split: month header `show_end_title_buttons = false`, agenda header `show_start_title_buttons = false` (src/Grid/CalendarView.vala:115-118, :125; src/AgendaView.vala:38-41). Both headers are sized by a vertical `Gtk.SizeGroup` (src/MainWindow.vala:64-66).
| Region | Widget | Icon / label | Tooltip | Cite |
|---|---|---|---|---|
| Month header start | `DateSwitcher` (month, `width_chars` 10), then year (`-1`) | `pan-start-symbolic` / label button / `pan-end-symbolic`, `Granite.Box` `child_spacing = LINKED` | none | CalendarView.vala:88-93, :119-120; src/Widgets/DateSwitcher.vala:41-56 |
| Month header start | Button "today" | `calendar-go-today`, `Granite.STYLE_CLASS_LARGE_ICONS` | "Go to today's date" + accel | CalendarView.vala:79-86, :121 |
| Month header end | `DynamicSpinner` | n/a | none | :97, :123 |
| Month header end | `Gtk.MenuButton`, `primary = true`, `has_frame = false`, popover `SourcePopover`, child `open-menu` with `icon_size = LARGE` ("Workaround for stylesheet bug") | `open-menu` | "Manage Calendars" + secondary "F10" (`Granite.TOOLTIP_SECONDARY_TEXT_MARKUP`) | :101-113, :122 |
| Agenda header start | `Granite.HeaderLabel` weekday, `size = H2`, `margin_start = 6` | n/a | none | src/AgendaView.vala:33-36, :42 |
| Agenda header end | Button | `appointment-new`, `STYLE_CLASS_LARGE_ICONS` | "Create a new event" + accel | :24-31, :43 |
- Resolved: `.large-icons` = `-gtk-icon-size: 32px` generally (widgets/_images.scss:16-18) but 24px inside `headerbar` (widgets/_headerbars.scss:52-54), so both buttons render 24 px glyphs. No `suggested-action`, `circular` or `image-button` in the headers.
- Icons not in `reference/icon-names.txt`: `calendar-go-today`, `io.elementary.calendar` (app icon). All others verified present (open-menu, appointment-new, pan-*, office-calendar-symbolic, etc.).

## 3. Navigation / sidebars
- No sidebar widget in the Pantheon sense. Right pane = `Granite.Bin` `AgendaView` with class `view` (`Granite.STYLE_CLASS_VIEW`), an `Adw.ToolbarView` whose top bar is the agenda header and whose content is a `Gtk.ScrolledWindow` (hscroll NEVER) holding: `Granite.HeaderLabel` (H4, margins 12) + selected-day `Gtk.ListBox` + upcoming `Gtk.ListBox` (src/AgendaView.vala:10, :103-120).
- Selected-day list: `height_request = 128`, `selection_mode = SINGLE`, `activate_on_single_click = false` (:60-65). Upcoming list: `margin_top = 24`, same selection (:79-84), range tomorrow to end of next month (:91-98).
- Row headers: `Granite.HeaderLabel` "During the day" and "All day", `margin_start/end = 6` (src/AgendaView.vala:153, :161).
- Row: `AgendaEventRow` has a 16 px category icon (`pixel_size = 16`, default `office-calendar-symbolic`, swapped by keyword category) (src/Widgets/AgendaEventRow.vala:173-177, :305-307). Month navigation is by DateSwitcher, scroll (`GesturesUtils.on_scroll`, CalendarView.vala:199-200) and Page_Up/Page_Down on a day cell (src/Grid/GridDay.vala:177-180).

## 4. Layout metrics
Granite.Box spacing enums: `Granite.Box (VERTICAL, DOUBLE)` as the dialog root (EventDialog.vala:171), `child_spacing = LINKED` (DateSwitcher.vala:53). Everything else is literal px.
- Month grid: `Gtk.Grid` 7 columns, `column_homogeneous`, `row_homogeneous`, `column_spacing = 0`, `row_spacing = 0` (src/Grid/Grid.vala:28-32). Day cell: vertical `Gtk.Box` spacing 3 (src/Grid/GridDay.vala:54), date label `halign = END`. No fixed cell width/height; cells flex.
- CSS px (data/Application.css): `.daylabel` padding 3px, `.weeklabel` padding 3px (:6-8, :33-36); `.cell > box` margin 3px (:68-70); `.event` padding 6px, radius 3px (:72-77); `.cell .event` padding `3px 6px`, margin-bottom 3px (:79-82); `#date` min 24 x 24 px, radius 50% (:102-106); grid lines 1px `@menu_separator` (:8, :25, :34, :41).
- Recurring values: 3, 6, 12 (all margins/paddings are one of these three except 24 `margin_top` on upcoming list, 100/128/160/200/310 sizes). Rows: `AgendaEventRow` grid `column_spacing = 6`, margins top 6 / end 12 / bottom 6 / start 12, location label `margin_top = 6` (src/Widgets/AgendaEventRow.vala:199, :212-216). Source row: box spacing 6, margins 3/12/3/12 (src/Widgets/SourceRow.vala:75-79); `CalendarRow` swatch 12 x 12, spacing 6 (src/Widgets/CalendarRow.vala:50-51, :71); `CalendarChooser` search margins 12/12/6/12 (src/Widgets/CalendarChooser.vala:49-52).
- Popover: calendar list `max_content_height = 300`, separator `margin_top/bottom = 3`, main box `margin_bottom = 3` (src/Widgets/SourcePopover.vala:30-41, :60-62).
- Event dialog: stack switcher margins 12 h, button box spacing 6 + margins 12 h, root spacing `DOUBLE` (EventDialog.vala:124-136, :171). Panels: `margin_start/end = 12` + `column_spacing = 12` (InfoPanel.vala:75-77); date picker `width_request = 200`, time picker `120`, calendar button `310`, comment box `height_request = 100` (InfoPanel.vala:380, :386, :155, :196). Guests/Reminders panels `margin 12`, `spacing 6` (GuestsPanel.vala:94-96, ReminderPanel.vala:63). Source dialog field `margin_bottom = 12` (SourceDialog.vala:71, :99, :203, :209, :367).

## 5. Typography
- `Granite.HeaderLabel` sizes (maps to `title-1..4`, granite-7.9/lib/Widgets/HeaderLabel.vala:18-30): weekday `H2` (AgendaView.vala:35), day label `H4` (:46), all dialog field labels default H4 (HeaderLabel.vala:51).
- `Granite.CssClass.DIM` ("dim-label", Constants.vala:257) on date/time (AgendaEventRow.vala:195), agenda placeholder (AgendaView.vala:58); `Granite.CssClass.SMALL` on the date/time line (:196); deprecated `Granite.STYLE_CLASS_H3_LABEL` ("title-3", Constants.vala:80) + DIM for "No Invitees" / "No Reminders" (GuestsPanel.vala:40-41, ReminderPanel.vala:18-19); `.title` class on event names (AgendaEventRow.vala:186).
- Hard-coded: `.event .title { font-weight: 600 }` (Application.css:89-91); `#today #date { font-weight: 700 }` (:111). No `font-size` anywhere in app CSS. `.dim-label` resolves to opacity 0.75 (gtk-4.0/_typography.scss:120-123).

## 6. Colours
- Application.css (117 lines): `@menu_separator` borders, `@base_color` / `@bg_color` cell backgrounds, `@fg_color`, `@selected_bg_color` / `@selected_fg_color` for events (:38-44, :72-76), `color-mix(in srgb, ...)` used 5 times (:64, :85, :97-98, :109) with 10%, 70%, 20%, 15%, 15% mixes; today = accent: `#today #date` `@accent_color` 15% mix + `@accent_color` text; `#today:selected #date` solid `@accent_color` with literal `#fff` (:108-117).
- Out-of-month cells use `Granite.CssClass.DIM` toggled in code (src/Grid/GridDay.vala:28-30) with `.cell.dim-label { @bg_color }` (Application.css:51-53).
- Calendar colours: 10 `Granite.STYLE_CLASS_COLOR_BUTTON` check buttons named Blueberry/Mint/Lime/Banana/Orange/Strawberry/Bubblegum/Grape/Cocoa/Slate (SourceDialog.vala:114-180); hex per toggle handler (SourceDialog.vala:208-249): Strawberry `#da3d41` (also default, :27), Orange `#f37329`, Banana `#e6a92a`, Lime `#81c837`, Mint `#0e9a83`, Blueberry `#3689e6`, Grape `#a56de2`, Bubblegum `#de3e80`, Cocoa `#8a715e`, Slate `#667885`. Per-calendar CSS is generated at runtime: `checkbutton:checked.$color_class check { background-color: $color; -gtk-icon-shadow: 0 1px 1px shade($color, 0.7) }` (src/Widgets/SourceRow.vala:150-154).
- Radii: events 3px, today/date circle 50%, cells 0 (Application.css:40, :74, :103). Selected agenda row event gets `box-shadow` 0 1px 2px / 0 1px 3px (:96-98).

## 7. Dialogs and menus
- Delete: `Granite.MessageDialog`, `image_icon = dialog-warning`, `buttons = CANCEL`, then action button with `Granite.CssClass.DESTRUCTIVE` (src/Widgets/DeleteDialog.vala:6-14, :51-52). Strings: "Delete event?" / "Delete event “%s”?" + "This event will be permanently deleted." (:43-48); recurring: "This event and all its occurrences will be permanently deleted." with "Delete Event" (:34-39), occurrence: "Delete this occurrence of event?" + "This occurrence will be permanently deleted, but all other occurrences will remain unchanged." with "Delete Occurrence" (:22-27).
- Import: `Granite.MessageDialog`, icon `document-import`, "Select a Calendar to Import Into", "Events from \"%s\" will be merged with this calendar:", CANCEL + "Import" (`Granite.CssClass.SUGGESTED`) (src/ImportDialog.vala:26-28, :44, :62-63).
- Event editor: `Granite.Dialog`, titles "Add Event" / "Edit Event" (EventDialog.vala:59, :62); `Gtk.StackSwitcher` tabs with icons: "General Informations" (`office-calendar-symbolic`), "Location" (`mark-location-symbolic`), "Invitees" (`system-users-symbolic`), "Reminders" (`alarm-symbolic`), "Repeat" (`media-playlist-repeat-symbolic`) (:110-122). Buttons (custom row, not dialog actions): [Delete Event… destructive, start, only when editing] ... "Cancel", "Create Event" / "Save Changes" (suggested), buttons share a width `SizeGroup` (:140-169).
- Source dialog (`Granite.Dialog`): "Cancel", "Create" / "Create Calendar" / "Save", check "Mark as default calendar" (src/SourceDialog/SourceDialog.vala:54-56, :208, :274-279).
- Header menu popover (`SourcePopover`): list of calendars grouped by `Granite.HeaderLabel`, separator, then flat `PopoverMenuitem` buttons with `Granite.AccelLabel`: "Add New Calendar…", "Import iCalendar File…", "Export Calendar…", "Online Accounts Settings…" (src/Widgets/SourcePopover.vala:43-58, :153, :210-216). File dialog "Select ICS File to Import" / accept "Open" (:83-85), export "Export Calendar…" / "Save" / `calendar.ics` (CalendarView.vala:210-213).
- Event context menu (`Gtk.PopoverMenu`, `has_arrow = false`): recurring: "Remove Event", "Remove Occurrence", "Edit…", "Duplicate…"; otherwise "Remove", "Edit…", "Duplicate…" (src/Widgets/EventMenu.vala:34-44). Grid context menu: "Show Week Numbers" on day header and week labels (src/Grid/Header.vala:70, src/Grid/WeekLabels.vala:66). Day cell overflow: "%u more…" (src/Grid/VAutoHider.vala:63).
- Info bars (`Gtk.InfoBar`): WARNING "Network Not Available." + "Connect to the Internet to see additional details and new events from online calendars." + button "Network Settings…"; ERROR bar with close button (CalendarView.vala:55-75). Source row undo strip: "\"%s\" removed" + "Undo" (SourceRow.vala:86-94). No toasts.

## 8. Empty states
- Agenda: plain `Gtk.Label` (not `Granite.Placeholder`) "Your upcoming events will be displayed here when you select a date with events." `wrap`, `justify = CENTER`, margins 12 h, class DIM (src/AgendaView.vala:51-58, :67).
- Calendar chooser: `Granite.Placeholder` title "No Results", description "Try changing search terms." (src/Widgets/CalendarChooser.vala:56-58).
- Event panels: label "No Invitees" (GuestsPanel.vala:39), "No Reminders" (ReminderPanel.vala:17), H3 + DIM, no icon or button.

## 9. Shortcuts
| Accel | Action | Cite |
|---|---|---|
| Ctrl+N | win.action_new_event | src/MainWindow.vala:33 |
| Ctrl+T | win.action_show_today | :34 |
| Ctrl+Q | app.quit | src/Application.vala:73 |
| F10 | opens the "Manage Calendars" menu (`primary = true`) | CalendarView.vala:108 |
| Return | add event on focused day cell | src/Grid/GridDay.vala:174 |
| Page_Up / Page_Down | previous / next month on a day cell | :177-180 |
| Double-click | add event (day) / edit event (EventButton) | src/Grid/EventButton.vala:53 |

## 10. Settings
n/a: no preferences window. Only toggle is "Show Week Numbers" (right-click menu; GSettings `show-weeks`, default true, schema:25-27). Plugin list `plugins-disabled` has no UI (schema:3-6). Account setup is delegated: "Online Accounts Settings…" and `settings://network`.

## 11. Distinctive facts / deviations
- Hides the window titlebar and distributes window controls across two content header bars with `show_*_title_buttons = false` on one side each; check against the written HIG header-bar guidance and `skills/header-bar-menus` ("settings popover/menu last", `open-menu-symbolic`): Calendar uses `open-menu` (non-symbolic) with a "Workaround for stylesheet bug" and `LARGE` icon_size (CalendarView.vala:102-105).
- Header icon buttons use the 24 px glyph (`large-icons` in headerbar), not the default 16 px.
- Uses deprecated `Granite.STYLE_CLASS_FLAT/VIEW/H3_LABEL` next to the newer `Granite.CssClass.DIM/SMALL/SUGGESTED/DESTRUCTIVE` in the same files.
- Event editor has its own dialog button row instead of `add_button` (so no standard response ordering).
- Today highlight is a 24 px circle in accent, not a filled cell.

Unverified: rendered grid cell sizes (flex, no fixed numbers); `Granite.Dialog` content margins and `Granite.MessageDialog` icon size; `Adw.HeaderBar` height under the Granite theme; AgendaEventRow category-to-icon mapping beyond the default.

Resolved after this note was written: `title-1..4`, `dim-label`, `small-label` sizes come from Granite 7.9 `lib/Styles/_label.scss` (24pt/700, 18pt/300, 11pt, bold) and are tabulated in `tokens/theme-metrics.md`; any "unverified" about those classes above is superseded.
