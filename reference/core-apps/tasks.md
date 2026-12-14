# Core app: Tasks
> App ID `io.elementary.tasks` (src/Application.vala:35) · Repo `elementary/tasks` · Commit `66de9fcad9ced705c77a8998fc53e7e7bc23180e` (2026-12-10) · Toolkit: **GTK4** (meson.build:35 gtk4 >= 4.12, :34 granite-7 >= 7.7.0, :37 libadwaita-1 >= 1.4) ·
> Audit: `audits/tasks.md` (not repeated here)

All cites are `path:line` in `tasks` at the commit above. Theme cites: `stylesheet-8.2.2/src/gtk-4.0/...`, `granite-7.9/lib/...`. Every item is [GTK4]; there is no GTK3 variant in this repo.

## 1. Window
- [GTK4] `Gtk.ApplicationWindow`, real titlebar hidden: `titlebar = new Gtk.Grid () { visible = false }` ("hide the title area for the split headerbar"), so each pane draws its own bar (src/MainWindow.vala:6, :120-121).
- Minimum: none set (no `width_request`/`height_request` on the window; the only size requests in src/ are 140 and 260 inside popovers/form, see 4).
- Default: saved-state `window-width` 1024 / `window-height` 750 (data/gschema.xml:9-18) bound to `default-width` / `default-height` (src/Application.vala:95-96); `window-maximized` default false (gschema:4-8), restored at :98-102.
- Split: `Gtk.Paned` HORIZONTAL, start = sidebar (`resize_start_child = false`, `shrink_start_child = false`), end = list stack (`shrink_end_child = false`) (src/MainWindow.vala:110-116); `pane-position` default 256 (gschema:19-23), bound at :139.
- Single window (reuses `active_window`, src/Application.vala:84-105); close hides to background (`request_background`, src/MainWindow.vala:123-127).

## 2. Header bar
Two header regions, neither a `Gtk.HeaderBar`:
- Sidebar: empty `Adw.HeaderBar` (`show_end_title_buttons = false`, `show_title = false`) as a top bar of an `Adw.ToolbarView`, no children packed, so it only carries start window controls (src/MainWindow.vala:48-51, :100-105).
- Content: a plain `Gtk.Box` with CSS class `titlebar` built by hand: [editable list title, `hexpand`] [MenuButton] [`Gtk.WindowControls (END)`, `valign = START`] added as a top bar of an `Adw.ToolbarView` (src/Views/ListView.vala:100-110). Scheduled view: [title label hexpand, `xalign = 0`] [WindowControls END] (src/Views/ScheduledView.vala:66-98).
- Title: `Granite.STYLE_CLASS_H1_LABEL` ("title-1") + `Granite.STYLE_CLASS_ACCENT` ("accent") on both the editable list title and "Scheduled" (src/Views/ListView.vala:31-32; ScheduledView.vala:72-73). Accent colour thus changes per theme accent, not per list colour.
- MenuButton: `view-more-symbolic`, `primary = true` (F10), `halign = END`, `valign = CENTER`, class `dim-label`, popover `ListSettingsPopover`, tooltip "Edit Name and Appearance" + secondary "F10" via `Granite.TOOLTIP_SECONDARY_TEXT_MARKUP` (ListView.vala:36-47). No flat/suggested/circular classes.
- CSS: `box.titlebar { padding: 0.5rem 0.5rem 0.5rem 1.5rem }`, i.e. 6/6/6/18 px nominal (data/Application.css:6-8).
- Icons not in `reference/icon-names.txt`: `location-marker`, `io.elementary.tasks`. All other icons used verified present (appointment, list-add-symbolic, view-more-symbolic, process-stop-symbolic, mark-location-symbolic, office-calendar-symbolic, dialog-password-symbolic, network-offline-symbolic, security-low-symbolic, dialog-question).

## 3. Navigation / sidebars
- [GTK4] `Adw.ToolbarView` with `Granite.STYLE_CLASS_SIDEBAR` ("sidebar"), content = `Gtk.ScrolledWindow` (hscroll NEVER) around a plain `Gtk.ListBox`, bottom bar = `Gtk.ActionBar` with `bottom_bar_style = RAISED` (src/MainWindow.vala:53-64, :97-106). Width: paned position 256 default, not resizable via window resize.
- Rows: first row `ScheduledRow` (icon `appointment`, label "Scheduled", box spacing 6, `margin_end = 6`, label `margin_end = 9`, ellipsize MIDDLE) (src/Widgets/ScheduledRow.vala:9-24); then list rows `SourceRow`: [14 px colour dot `.source-color`] [name, `hexpand`, `margin_end = 9`] [status stack: 16 px image or spinner], box spacing 6, `margin_end = 6` (src/Widgets/SourceRow.vala:18-50). Status icons: `dialog-password-symbolic`, `network-offline-symbolic`, `security-low-symbolic` (:176-185), spinner tooltip "Connecting…" (:37).
- Section headers: `Granite.HeaderLabel` (default H4) with the account/collection display name, `margin_start = 6`, shown when the parent collection changes (`header_update_func`, src/MainWindow.vala:334-348, header label `margin_start = 6`). Sort: by parent then `display_name.collate` (`sort_function`, :355-366).
- Bottom action: flat `Gtk.MenuButton` (`has_frame = false`, `direction = UP`) with `list-add-symbolic` + label "Add Task List…" (mnemonic), popover with class `Granite.STYLE_CLASS_MENU` ("menu") listing one `PopoverMenuitem` per collection plus separator + "Online Accounts Settings…" (src/MainWindow.vala:66-98, :381-392; Granite constant 'menu' at granite-7.9/lib/Constants.vala:159).
- Resolved: `.sidebar row` padding `rem(6px) rem(12px)` = 0.5rem / 1rem nominal 6/12 px (gtk-4.0/widgets/_sidebars.scss:52-55); `.sidebar` background `bg_color(3)` and 1px `@menu_separator` right border unless inside `paned.horizontal` (:18-50). App adds `.sidebar image { color: @text_color }` (Application.css:90-92).

## 4. Layout metrics
No `Granite.Box` spacing enums anywhere in src/ (`grep -rn 'Granite.Box\|SpacingUnit' src` returns nothing); all hard-coded.
- Task row (CSS, data/Application.css): `row.task` padding `0.5rem` (6 px) with `transition: all 250ms ease-in-out` (:35-38); `row.task > revealer > grid` padding `0 1rem` (12 px) (:44-46); `row.task .card` `padding-top: 1rem`, `border-spacing: 0 0.5rem` (:48-52); `.button-box` `margin-bottom: 1rem` (:54-56); vertical box `border-spacing: 1rem` (:58-60); `.button-box button { min-width: 86px }` (:74-76); `editable-label entry`, `row.task entry.flat text` zero padding (:10-16, :62-65).
- Task row (code): grid `column_spacing = 6` (src/Widgets/TaskRow.vala:247-249); detail revealers `margin_end = 6` (:95, :147); description `Gtk.TextView` margins 6 and `height_request = 140` (:203-208); button boxes spacing 6, right box `homogeneous` (:228-236).
- Sidebar/popover: `add_tasklist_buttonbox` spacing 3 (MainWindow.vala:66); colour row spacing 6 with margins 12 (ListSettingsPopover.vala:88-92); `SwitchModelButton` `margin_top = 3`; popover box margins 3/3 (:105-118); calendar margins 6, time picker margins 12, separator margins 3 (EntryPopover/DateTime.vala:19-48); location popover box spacing 12, margins 12, map `140 x 260` (Location.vala:39-40, :84-88), marker `icon_size = LARGE`.
- Colour dot `min-height/min-width: 14px`, radius 50% (Application.css:78-88).
- Recurring (grep over src/, margin/spacing lines): 6 is the dominant literal (15 hits of `= 6` / `, 6)`), then 12 (13 hits), then 3 (7 hits); 9 (label `margin_end`, 2 sites; odd), 14 / 16 (dot / status icon).

## 5. Typography
- `title-1` + accent: list and "Scheduled" titles (H1_LABEL, ListView.vala:31; ScheduledView.vala:72). `title-2` + `dim-label`: "No Tasks" placeholder (ListView.vala:81-83; ScheduledView.vala:75-77). `dim-label` on task description (TaskRow.vala:184) and on summary/detail when the task is completed (:417-448). `Granite.HeaderLabel` (H4) for list-group and due-date section headers (MainWindow.vala:88; ScheduledView.vala:194-195, `margin_start = 12`). `title-1`/`title-2` size values are libadwaita's: not defined in the Granite theme (`grep 'title-1' stylesheet-8.2.2/src/gtk-4.0` finds no rule), so unverified.
- Hard-coded: `entry-popover > box button { font-size: 0.9em; font-weight: 600 }` (Application.css:24-28). No Pango markup sizes.

## 6. Colours
- Application.css: `@SILVER_300` bg + `@SILVER_900` text for the entry-popover chip, radius 3px (:18-22); error state `alpha(@error_color, 0.2)` bg + `@error_color` text (:30-33); `.drop-hover { background-color: @selected_bg_color }` (:94-96); `row.task.drag-active` `@bg_color`, 1px `@borders`, radius 3px (:67-72); `row.task:selected` transparent (:40-42); `.source-color` uses runtime `@define-color colorAccent %s` (Application.css:79, src/Application.vala:147) with `@inset_dark_color` / `@bg_highlight_color` shadows (:82-85).
- List colours (10 `Granite.STYLE_CLASS_COLOR_BUTTON` check buttons, order blue, mint, green, yellow, orange, red, pink, purple, brown, slate; `+ color_button_none` group anchor) with hex from the toggled handlers: red `#c6262e`, orange `#f37329`, yellow `#e6a92a`, mint `#0e9a83`, green `#68b723`, blue `#3689e6`, purple `#a56de2`, pink `#de3e80`, brown `#8a715e`, slate `#667885` (src/Widgets/ListSettingsPopover.vala:27-82, :127-183). New lists default to `#0e9a83` (MainWindow.vala:254). Note: red `#c6262e` and green `#68b723` differ from Calendar's `#da3d41` / `#81c837`.
- Classes: `Granite.STYLE_CLASS_CARD` + custom `collapsed` on the edited row (TaskRow.vala:390-391, `.card` = `bg-color(1)` + `shadow(2)`; `.card.collapsed` = `bg-color(2)` + `shadow(1)`: gtk-4.0/widgets/_cards.scss:6-27), `Granite.STYLE_CLASS_ROUNDED` on rows = `border-radius: rem(3px)` (gtk-4.0/widgets/_cards.scss:29-31), `Granite.STYLE_CLASS_BACKGROUND` on both lists, `Granite.STYLE_CLASS_DESTRUCTIVE_ACTION` / `SUGGESTED_ACTION` (deprecated names, same as Calendar's newer `CssClass`).

## 7. Dialogs and menus
| Dialog | Primary / secondary | Buttons |
|---|---|---|
| Delete list (MainWindow.vala:291-312) | "Delete “%s”?" / "The list and all its tasks will be permanently deleted. If you've shared this list, other people will no longer have access." image `edit-delete`, badge `dialog-question` | CANCEL, "Delete Anyway" (`destructive-action`, response YES) |
| Error dialogs (`Granite.MessageDialog`, `dialog-error`, CLOSE + `show_error_details`) | "Creating a new task list failed", "Deleting the task list failed" / "The task list registry may be unavailable or unable to be written to."; "Adding task failed", "Renaming task list failed", "Could not change the task list color" (/ "...write-protected."), "Moving task failed" / "There was an error while moving the task to the desired list."; "Completing task failed", "Updating task failed", "Removing task failed" / "The task registry may be unavailable or unable to be written to." | CLOSE |
- List settings popover (`ListSettingsPopover`, `autohide = true`): colour row, separator, `Granite.SwitchModelButton` "Show Completed", `PopoverMenuitem` "Delete List…" (`destructive-action`, action `win.action-delete-selected-list`) (ListSettingsPopover.vala:88-122). `PopoverMenuitem` = `Gtk.Button` with CSS node `modelbutton` and `Granite.AccelLabel`, closes popover on click (src/Widgets/PopoverMenuitem.vala:6-30).
- Task row form (inline, not a dialog): [Delete Task (`destructive-action`, start, only for existing)] ... "Cancel", "Save Changes" / "Add Task" (`suggested-action`, homogeneous pair) (TaskRow.vala:221-236, :271-275). Esc cancels (:316-319).
- Entry popovers (`entry-popover` CSS node, label button + revealed "Remove" `process-stop-symbolic` x-button): "Set Due" (`office-calendar-symbolic`), "Set Location" (`mark-location-symbolic`), menu "Today", toggles "Arriving"/"Leaving" (linked), search placeholder "John Smith OR Example St." (EntryPopover/DateTime.vala:13-14, :44; Location.vala:30-31, :65-80; Generic.vala:50-51). Value labels: "Arriving: %s", "Leaving: %s", "%s at %s" (TaskRow.vala:114-163). Error state puts class `error` on the due chip (:101-107).
- Context menus: none found; no toasts.

## 8. Empty states
- No tasks: plain `Gtk.Label` "No Tasks" with `dim-label` + `title-2` as `ListBox.set_placeholder` in both views (src/Views/ListView.vala:81-89; ScheduledView.vala:75-83). No icon, description or button; not `Granite.Placeholder`.
- Add-task entry: `Gtk.Entry` with no `placeholder_text` (grep 'placeholder_text' finds only Location.vala:80); the row shows a `list-add-symbolic` icon in `state_stack` instead of a check (TaskRow.vala:68-77); entry text for the add row: unverified.

## 9. Shortcuts
| Accel | Action | Cite |
|---|---|---|
| Ctrl+BackSpace | win.action-delete-selected-list | src/MainWindow.vala:35 |
| Ctrl+Q | app.quit | src/Application.vala:67 |
| F10 | list settings popover (`primary = true`) | src/Views/ListView.vala:40 |
| Escape | cancel task edit | src/Widgets/TaskRow.vala:316 |
| Enter | save task from summary entry | :297 |
No `Ctrl+N`; new tasks go through the always-present add row.

## 10. Settings
n/a: no preferences window. One persisted toggle in the list popover, `show-completed` (default false, gschema:29-33); `selected-list` stored (gschema:24-28). Accounts via `settings://accounts/online` (MainWindow.vala:133).

## 11. Distinctive facts / deviations
- No window `Gtk.HeaderBar`; header bars are hand-assembled `Gtk.Box.titlebar` + `Gtk.WindowControls` (ListView.vala:100-104). `skills/header-bar-menus` item 3 says Tasks uses `view-more-symbolic` "only for a per-list menu" (confirmed here, ListView.vala:38) and `primary = true` for F10.
- Titles are H1 + accent (not dim, not 12 px body), and the list title is edit-in-place (`editable-label` CSS node, src/Widgets/EditableLabel.vala:34-37).
- Spacing is 100% literal / rem CSS; rem values (0.5rem, 1rem, 1.5rem) coexist with px (3px, 14px, 86px, 140, 256). Odd value 9 appears twice (SourceRow.vala:28, ScheduledRow.vala:15); `tokens/spacing.md` says "keep other values even numbers".
- Uses deprecated `Granite.STYLE_CLASS_*` (H1_LABEL, DIM_LABEL, SUGGESTED_ACTION, DESTRUCTIVE_ACTION) throughout, while Calendar uses `Granite.CssClass.*`.
- List colour hexes differ from Calendar's: red `#c6262e` vs `#da3d41`, green `#68b723` vs `#81c837`.

Unverified: rendered row heights (depend on font and Adw/Granite row padding), `title-1` / `title-2` point sizes under this theme, Granite.MessageDialog internals, `Granite.TimePicker` dimensions, add-row entry hint text.

Resolved after this note was written: `title-1..4`, `dim-label`, `small-label` sizes come from Granite 7.9 `lib/Styles/_label.scss` (24pt/700, 18pt/300, 11pt, bold) and are tabulated in `tokens/theme-metrics.md`; any "unverified" about those classes above is superseded.
