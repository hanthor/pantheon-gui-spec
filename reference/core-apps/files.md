# Core app: Files
> App ID `io.elementary.files` (libcore/Resources.vala:20) · Repo github.com/elementary/files · Commit `95c465a20d7b100421ffb6516d75b663a14b1033` (2026-12-08) · Toolkit: **GTK3** (meson.build:48-50: gtk+-3.0, granite >= 6.1.0, libhandy-1) ·
> Audit: `audits/files.md` (not repeated here)

Paths are relative to the repo at that commit. Granite 6 widget internals are unverified (not cloned). Where a Granite constant
is resolved I use Granite 7.9 (`granite-7.9 lib/Constants.vala`), which may differ from Granite 6.

## 1. Window
- [GTK3] `Hdy.ApplicationWindow` (src/View/Window.vala:5); multi-window (`win.new-window`, :130; `window_id++` static).
- Min size: `width_request = 500`, `height_request = 300` (Window.vala:108-109). Default: GSettings `window-size` `(1000, 680)` (data/schemas:95-97) applied to `default_width/height` (Window.vala:180-182). `window-state` default `normal` (schemas:100).
- Sidebar: default 191 px (`sidebar-width`, schemas:105-107), bound to `Gtk.Paned.position` (Window.vala:277-282); minimum 96 px (`minimum-sidebar-width`, schemas:110; `width_request` at Sidebar/SidebarWindow.vala:97).
- Titlebar: client-side `Hdy.HeaderBar`, `show_close_button = true` (Window.vala:231); window icon `system-file-manager` (:110, verified in icon-names.txt).

## 2. Header bar
`Hdy.HeaderBar`, no style class added. `custom_title = new Gtk.Label (null)` (empty title, Window.vala:232).
- Start, in order (Window.vala:234-237): back, forward, view switcher, location bar (breadcrumbs). End (:238): menu button.
- Back/forward: `Chrome.ButtonWithMenu` `go-previous-symbolic` / `go-next-symbolic`, class `flat` (Window.vala:158-162); tooltips `Granite.markup_accel_tooltip ({"<Alt>Left"}, _("Previous"))` / `_("Next")` (:166-167; swapped for RTL :164-165).
- View switcher: `Gtk.Box` with class `linked` (ViewSwitcher.vala:15) of 3 `Gtk.RadioButton` (`set_mode (false)`): `view-grid-symbolic` "View as Grid", `view-list-symbolic` "View as List", `view-column-symbolic` "View in Columns" (ViewSwitcher.vala:20-42), all `IconSize.BUTTON`, tooltips carry <Ctrl>1/2/3. `margin_end = 20` (Window.vala:214).
- Menu: `Gtk.MenuButton`, icon `open-menu` (non-symbolic, `LARGE_TOOLBAR`), `tooltip_text = _("Menu")`, popover = `AppMenu` (Window.vala:222-228).
- Location bar: `margin_start = 3`, valign center (libcore/View/HeaderBar/BasicLocationBar.vala:61-62); minimum entry width 100 px (BasicBreadcrumbsEntry.vala:123), natural 3000 (BasicLocationBar.vala:55).
- Tab bar (below header): `Hdy.TabBar` `autohide = false`, `expand_tabs = false`, `inverted = true` (Window.vala:261-267); start `list-add-symbolic` ("New Tab" + accel, :246-253), end `document-open-recent-symbolic` ("Closed Tabs", :255-259; `IconSize.MENU`).

## 3. Navigation / sidebar
- `Sidebar.SidebarWindow : Gtk.Box` (SidebarWindow.vala:9), class `Gtk.STYLE_CLASS_SIDEBAR` = `sidebar` (:98). Three `Gtk.ListBox` (selection SINGLE, BookmarkListBox.vala:35-38) each in a `Gtk.Revealer`, in a vertical `Gtk.Box (VERTICAL, 0)`, inside `Gtk.ScrolledWindow` (hscroll NEVER, :67-70).
- Section headers (custom `SidebarExpander`, :235-258): label (`xalign 0`), class `Granite.STYLE_CLASS_H4_LABEL` (= `title-4` in Granite 7.9, Constants.vala:85) + `expander`; arrow is a `Gtk.Spinner` restyled by data/styles/SidebarExpander.css. Titles: "Bookmarks", "Storage", "Network" (:36,45,53) with tooltips (:37,46,54).
- Rows: `Gtk.Grid` with `column_spacing = 6` (BookmarkRow.vala:158-160), icon `IconSize.MENU` (:157; 16 px in GTK3, not in clone), ellipsised label `xalign 0` (:127-132). Theme row padding `rem(6px) rem(12px)` = 0.5rem / 1rem (stylesheet-8.2.2 src/gtk-3.0/widgets/_sidebars.scss:36).
- Fixed rows: Home (`user-home`), Recent (`document-open-recent`), Trash (`user-trash`/`user-trash-full`), "File System" (`drive-harddisk-system`), "Entire Network" (`network-workgroup`) (libcore/Resources.vala:40,48-51,27,45; BookmarkListBox.vala:118,142,160; DeviceListBox.vala:127; NetworkListBox.vala:126).
- Device rows: eject button `media-eject-symbolic` (`IconSize.MENU`, AbstractMountableRow.vala:112), 3 px `Gtk.LevelBar` (data/styles/DiskRenderer.css:5-7), `margin_start = 6` on the button stack (:128).
- Footer: flat `Gtk.ActionBar` with "Connect Server…" button (`network-server-symbolic`, :78-79,92). `network-server-symbolic` is NOT in reference/icon-names.txt (0 matches; `network-workgroup-symbolic` is).

## 4. Layout metrics (hard-coded px; Files uses no Granite.Box spacing enums and no rem in code)
- Recurring: 6 and 12 (most frequent, every dialog below), then 24 and 3.
- AppMenu popover (Widgets/AppMenu.vala): zoom row margins 12/12/6/12 (top/end/bottom/start, :59-62), undo row 0/12/12/12 (:70-73), box `margin_bottom = 6` (:143), separators `margin_bottom = 3` / `margin_top = 3, margin_bottom = 3` (:147,151,157). Zoom and undo rows are `linked` homogeneous boxes (:64,75).
- Details column (Miller preview): `PREVIEW_SIZE = 512`, `PREVIEW_H_MARGIN = 24` (DetailsColumn.vala:18-19), grid spacing 6/6 (:36-37), margins 12 (:52-55,223-226), small image 48 px (:64).
- Icon zoom sizes (Enums.vala:102-113): SMALLEST 16, SMALLER 24, SMALL 32, NORMAL 48, LARGE 64, LARGER 96, HUGE 128, HUGER 192, LARGEST 256. Defaults: icon view `large` (64), list view `small` (32), column view `small` (32) (schemas:133-135,156-158,179-181). Icon-view gap = `icon_size * (0.4 - zoom_level * 0.03)` (IconView.vala:81-82).
- Dialogs: Properties grid spacing 6/6 and 12/6, margins 12 (AbstractPropertiesDialog.vala:47-60), `default_width = 220` (:42), header margin_top 6 (:80); conflict dialog icons 64 px (FileConflictDialog.vala:74,108), grid 6/0 (:172-173); Connect Server margins 12, bottom 2, top 24 (ConnectServerDialog.vala:226,284-285); Renamer margins 6/12/24/10 (RenamerDialog.vala:155,199,220,232-234; RenamerModifier.vala:35-37); progress window VBox spacing 12, side margins 10 (ProgressUIHandler.vala:123-125); trash action bar buttons `margin_top = 4, margin_bottom = 3` (plugins/pantheon-files-trash/plugin.vala:61-67).
- CSS (data/styles/Application.css): `list.rich-list > row` padding 6px, min-height 32px (:2-5); boxed-list radius 6px (:20-28); expander padding `0 0.58333333rem` (= 7 px at 12 px root; comment says 6px) (SidebarExpander.css:5).
- Off-grid values: 20 (view switcher margin), 10 (progress window, Renamer), 3 and 4 (trash bar, popover separators), 2 (ConnectServer).

## 5. Typography
- `Granite.STYLE_CLASS_H2_LABEL` on empty-folder label and on Properties title (AbstractDirectoryView.vala:309,317; AbstractPropertiesDialog.vala:78); `Granite.STYLE_CLASS_H4_LABEL` on sidebar headers. Granite 7.9 value: `title-2`/`title-4` (Constants.vala:75,85); Granite 6 value unverified. Stylesheet GTK3 `.h2` = 18pt, weight 300 (_typography.scss:7-11); `.h4 label` = weight 700, opacity 0.8, padding 0.5em top/bottom (:17-23).
- `Granite.HeaderLabel` for section headers in AppMenu ("Show in View", "Date & Time Format", AppMenu.vala:104,131) and conflict dialog ("Original file", "Replace with", FileConflictDialog.vala:77,111). Hard-coded Pango markup: `weight="600" size="smaller" alpha="75%"` for device storage text (AbstractMountableRow.vala:337), `size='small' font-features='tnum'` for progress details (ProgressInfoWidget.vala:98), `weight='bold'` for search headers (SearchResults.vala:276); no CSS `font-size`.

## 6. Colours
- App CSS uses theme variables only: `@menu_separator` (Application.css:17), `@base_color` / `@text_color` mixes (ColorButton.css:2-3), `alpha(@text_color, 0.6/0.2)` for the storage bar (DiskRenderer.css:11,15). No literal hex colours. Levelbar `low` overrides the success colour (DiskRenderer.css:9).
- Granite classes: `Granite.STYLE_CLASS_CARD` + `CHECKERBOARD` (= `card`, `checkerboard`, Constants.vala:32,37) on preview thumbnails (DetailsColumn.vala:46-47; IconRenderer.vala:182-183); `Granite.STYLE_CLASS_COLOR_BUTTON` for tag colours (plugins/pantheon-files-ctags/plugin.vala:110).
- Gtk classes: `flat`, `linked`, `suggested-action`, `destructive-action`, `sidebar`, `frame`, `highlight`, `menuitem`.

## 7. Dialogs and menus
- Dialog classes: `Granite.MessageDialog` for confirmations (EmptyTrashJob.vala:93; FileUtils.vala:187; StockDialogs.vala:38), `Granite.Dialog` for Properties, Connect Server, Renamer and the progress window (AbstractPropertiesDialog.vala:23; ConnectServerDialog.vala:8; RenamerDialog.vala:9; ProgressUIHandler.vala:129). Message dialogs are shown with `.present ()` + `response` signal, never `.run ()`.
- Empty Trash: `dialog-warning`, primary "Permanently delete all items from Trash?" secondary "All items in all trash directories, including those on any mounted external drives, will be permanently deleted." buttons Cancel (`ButtonsType.CANCEL`) + "Empty _Trash" `destructive-action` (EmptyTrashJob.vala:85-103; StockDialogs.vala:31).
- Missing original folder: `dialog-question`, "The original folder %s no longer exists", buttons "Ignore" (CANCEL) then "Recreate" (ACCEPT, default; no suggested class) (FileUtils.vala:187-195).
- Replace in file chooser: `dialog-warning`, "Replace “%s”?" / "Replacing this file will overwrite its current contents", Cancel + "Replace" `destructive-action` (filechooser-portal/Main.vala:460-477).
- File conflict (FileConflictDialog.vala:101-110): title "File conflict"; buttons in order "_Skip", "Re_name", "Keep Newest", "Cancel", "Replace" (destructive); check "Apply this action to all files".
- Properties: single "Close" button (AbstractPropertiesDialog.vala:67); stack page titled "General" (:53).
- AppMenu popover (AppMenu.vala:22-157): zoom row (`zoom-out-symbolic` / "100%" / `zoom-in-symbolic`; tooltips "Zoom Out", "Zoom 1:1", "Zoom In"), undo/redo row (`edit-undo-symbolic`, `edit-redo-symbolic`; tooltips from UndoManager or "No operation to undo/redo"), then `Granite.SwitchModelButton`s "Double-click to Navigate" (description "Double-click on a folder opens it, single-click selects it"), "Sort Folders before Files", "Restore Tabs from Last Time"; `HeaderLabel` "Show in View" with check items "Hidden Files" (<Ctrl>h), "Local Thumbnails", "Remote Thumbnails", "File Preview (Column View)"; `HeaderLabel` "Date & Time Format" with 4 radio items. Separators between groups.
- Context menu (`Gtk.Menu`, AbstractDirectoryView.vala:1900-2320; items use `Granite.AccelLabel`): on a file: Open / Open in (New Tab <Shift>Return, New Window <Shift><Ctrl>Return, :1912-1932) / Open with / "Other Application…"; "Rename…" F2; Cut <Ctrl>x; Copy <Ctrl>c; "Copy as Link" <Shift><Ctrl>c; Paste (<Ctrl>v) / "Paste into Folder"; "Move to Trash" Delete; "Delete Permanently"; "Add to Bookmarks" <Ctrl>d; "Properties" <Alt>Return; "Set as Wallpaper". Trash: "Restore from Trash". Recent: "Open Parent Folder", "Remove from History". Background menu: "New" > Folder (<Ctrl><Shift>n), "Empty File", "Template" (:2391-2419); "Sort by" > Name, Size, Type, Date, then Reversed Order, Folders Before Files (:2337-2382); "Select All", "Invert Selection", "Deselect All". Separators between groups (:2107-2303).
- Tab context menu: "Open in New Window", "Duplicate Tab" / "Close Tabs to the Right", "Close Other Tabs", "Close Tab" (Window.vala:452-462).
- Trash action bar (flat `Gtk.ActionBar`): "Restore All", "Empty the Trash" (destructive) (plugins/pantheon-files-trash/plugin.vala:19-20,60-76). No toasts found (`Granite.Toast` grep: none).

## 8. Empty states
- Empty folder: plain `Gtk.Label` class H2, wrap, in an overlay (AbstractDirectoryView.vala:305-309), no icon/button. Strings: "This Folder does not contain any files", "Trash does not contain any files", "There Are No Recent Files", "Access Denied" (Slot.vala:31-34). Hidden-only: "This folder only contains hidden files" + button "Show"/"Hide" (AbstractDirectoryView.vala:313-326, Box spacing 24 at :312).
- Errors: `Granite.Widgets.Welcome` subclass (View/Widgets/Welcome.vala:23; Granite 6, internals unverified): "This Folder Does Not Exist"/"The folder \"%s\" can't be found." + action "Create" (`folder-new`, "Create the folder \"%s\"", DirectoryNotFound.vala:25-30); "Privacy mode is on"/"No recent files are remembered" + action `preferences-system-privacy` "Change security settings" (PrivacyModeOn.vala:28-31); "The network is unavailable", "This Folder Does Not Belong to You"/"You don't have permission to view this folder.", "Unable to Mount Folder", "Unable to Display Folder Contents", "Unable to Show Folder" (ViewContainer.vala:376-417).

## 9. Keyboard shortcuts (Window.vala:130-164 unless noted)
| Accel | Action | Accel | Action |
|---|---|---|---|
| Ctrl+N | win.new-window | Ctrl+Alt+N | tab::WINDOW |
| Ctrl+Z / Ctrl+Shift+Z | undo / redo | Ctrl+D | bookmark |
| Ctrl+F | find | Ctrl+L | edit-path |
| Ctrl+T / Ctrl+W | tab NEW / CLOSE | Shift+Ctrl+K | tab TAB (duplicate) |
| Ctrl+Page_Down, Ctrl+Tab | next tab | Ctrl+Page_Up, Shift+Ctrl+Tab | previous tab |
| Ctrl+1 / 2 / 3 | view-mode 0 / 1 / 2 | Ctrl+plus, Ctrl+equal / Ctrl+minus / Ctrl+0 | zoom in / out / normal |
| Ctrl+H | show-hiddenfiles | Ctrl+R, F5 | refresh |
| Alt+Home / R / T / slash / N / C / Up | go-to HOME / RECENT / TRASH / ROOT / NETWORK / SERVER / UP | Alt+Left, Alt+Right (+XF86Back/Forward) | back / forward (swapped in RTL) |
| Ctrl+Alt+Left / Right | focus sidebar / content (swapped in RTL) | Ctrl+A, Shift+Ctrl+A | select all, invert (AbstractDirectoryView.vala:357-358) |
View keys handled in code: F2 rename, Delete / KP_Delete trash, space, Return, Escape, F10 and Menu (context menu), Home/End, Ctrl+C/V/X (AbstractDirectoryView.vala:2983-3203). Accels are shown with `Granite.markup_accel_tooltip` (tooltips) and `Granite.AccelLabel` (menu items).

## 10. Settings
No preferences window; settings live in the AppMenu popover (section 7). Schema `io.elementary.files.preferences` (data/schemas, `window.add_action (app_settings.create_action (...))`, Window.vala:111-118).

## 11. Distinctive facts / deviations
- Header uses non-symbolic `open-menu`; `tokens/icons.md:27` says `open-menu` is the "colored **gear**" and lists `open-menu-symbolic` too (verify which tokens/icons.md recommends).
- Empty title: `custom_title = new Gtk.Label (null)` hides the window title entirely (Window.vala:232).
- Layout values 20, 10, 4, 3, 2 are off the "12 / 6, even numbers" rule of `tokens/spacing.md:17`.
- Sidebar headers are expanders with a hover-only arrow (SidebarExpander.css:8-23); `skills/lists-sidebars` allows collapsible headings.
- [GTK3] differences: `Hdy.TabBar`/`TabView`, `Gtk.RadioButton` toggle groups, `Gtk.Menu` context menus, `Granite.Widgets.Welcome`/`OverlayBar`, `Gtk.STYLE_CLASS_*`.

Unverified: Granite 6 internals (Welcome layout, AccelLabel, SwitchModelButton, OverlayBar, constant string values); pixel size of `IconSize.MENU/BUTTON/LARGE_TOOLBAR` in GTK3; rendered sidebar row height; the `bg_color(3)` sidebar fill; whether `open-menu` renders as a gear or glyph; status/overlay-bar strings (OverlayBar.vala not read in full).
