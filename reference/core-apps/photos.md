# Core app: Photos
> App ID `io.elementary.photos` and viewer mode `io.elementary.photos-direct` (`src/Application.vala:66,59`) · Repo github.com/elementary/photos (Shotwell fork) · Commit `3361854b254d365ed3f4ab826d4c1a61cbd574ee` (2026-12-13) · Toolkit: **GTK3** (`meson.build:57` `gtk+-3.0 >= 3.6.0`, `:56` `granite >= 6.0.0`, `:59` `libhandy-1`) ·
> Audit: `audits/photos.md` (not repeated here)

Paths are relative to the photos repo at that commit. Theme numbers cite `stylesheet-8.2.2/src/gtk-3.0/...`. Granite 6 is not in the clones: Granite-6 widget internals are "unverified". All items are [GTK3] unless marked.

## 1. Window
- Library window default size 1000 x 680 from GSettings `library-width` / `library-height` (`data/io.elementary.photos.gschema.xml:154-161`), applied at `src/library/LibraryWindow.vala:149-152`; `library-maximize` default false (`:148`, `:154-156`). Viewer window: `direct-width/height` 1000 x 680 (`gschema.xml:172-179`, `src/direct/DirectWindow.vala:65-68`).
- Minimum size: no window `set_size_request`. Floors come from children: sidebar `SIDEBAR_MIN_WIDTH = 96` (`LibraryWindow.vala:22`, set at `:221`), `SIDEBAR_MAX_WIDTH = 320` (`:23`), `METADATA_SIDEBAR_MIN_WIDTH = 150` (`:24`, `:241,246`), page notebook `PAGE_MIN_WIDTH = Thumbnail.MAX_SCALE + 2 * COLUMN_GUTTER_PADDING` = 360 + 48 = 408 (`:25-29`, `Thumbnail.vala:34-37`, `ThumbnailCache.vala:49`, `CheckerboardLayout.vala:26`).
- Titlebar: client-side `Hdy.HeaderBar` with `show_close_button = true` (`src/AppWindow.vala:84-85`) in a `Gtk.Grid` layout; base class `Hdy.ApplicationWindow` (audit). Title `_("Photos")` (`Resources.vala:23`).
- Single library window per process (`AppWindow.vala:68-70` assert); sidebar pane position default 180, metadata pane -1 (`gschema.xml:102-109`).

## 2. Header bar
[GTK3] `Hdy.HeaderBar` (not `Gtk.HeaderBar`; libhandy-1).
- Library (`LibraryWindow.vala:214-218`): custom title `TopDisplay` (label class `Gtk.STYLE_CLASS_TITLE` = `title`, ellipsize MIDDLE; swaps via crossfade `Gtk.Stack` to a progress grid `row_spacing = 6`, `width_request = 200`) (`src/library/TopDisplay.vala:52-54,62-70`). `pack_end` order (rightmost first): settings MenuButton, redo, undo, search entry (`:214-217`); custom title at `:218`.
- Undo/Redo: `Gtk.Button.from_icon_name ("edit-undo"/"edit-redo", Gtk.IconSize.LARGE_TOOLBAR)`, actions `win.action_undo/redo` (`AppWindow.vala:78-83`). No tooltips set on the buttons (grep of `undo_btn`: none).
- Settings: `Gtk.MenuButton`, icon `open-menu` LARGE_TOOLBAR, tooltip "Settings", `Gtk.Popover` (`LibraryWindow.vala:202-206`).
- Search: `SearchFilterEntry : Gtk.SearchEntry`, placeholder "Search Photos", valign CENTER (`src/SearchFilter.vala:240`; `LibraryWindow.vala:210-212`). Escape clears (`SearchFilter.vala:244-248`).
- Viewer (`DirectWindow.vala:44-58`): start = Save (`document-save`, "Save photo"), Save As (`document-save-as`, "Save photo with a different name"); end = redo, undo; `has_subtitle = false`; title "%s%s (%s) - %s" (`:83-86`).
- All icons verified in `icon-names.txt` (edit-undo, edit-redo, open-menu, document-save, document-save-as). No flat/suggested style classes on header buttons.
- Page toolbar is a separate bottom `Gtk.ActionBar` with class `bottom-toolbar`, `valign END`, `halign FILL` (`src/Views/Page.vala:230-234`). Theme: padding `rem(3px) rem(6px)` (`gtk-3.0/widgets/_toolbars.scss:40-50`).

## 3. Navigation / sidebars
- Sidebar: `Sidebar.Tree : Gtk.TreeView` in a `Gtk.ScrolledWindow` (`hscrollbar_policy NEVER`), classes `Gtk.STYLE_CLASS_SIDEBAR` on the scrolled window (`LibraryWindow.vala:228-230`) and `Granite.STYLE_CLASS_SOURCE_LIST` on the tree (`src/sidebar/Tree.vala:166`). Headers hidden, expanders shown, text ellipsized END (`Tree.vala:137-143,126`).
- Theme: `.sidebar list row` padding `rem(6px) rem(12px)` (`gtk-3.0/widgets/_sidebars.scss:32-38`) applies to GtkListBox; a TreeView `source-list` uses `bg_color(3)` (`:18-30`); row height of the TreeView: unverified.
- Rows (icons via `Gtk.CellRendererPixbuf` gicon, size by theme default): Library "Library"/"All Photos"; Events icon `x-office-calendar`, folders `folder` / `folder-open`; Tags `folder-tag`; Cameras `camera-photo`; Smart Albums `playlist-automatic`; Trash `user-trash` / `user-trash-full`; Last Import `document-open-recent`; Missing files `process-stop`; Import queue `go-down`; Flagged `edit-flag`; Photos page `folder-pictures`, Videos `folder-videos`, RAW `camera-web` (`src/Resources.vala:61-77`; `searches/Branch.vala:80`). All verified in `icon-names.txt` except app-bundled `edit-flag` (also present, count 1).
- Pages are switched with a header-less `Gtk.Notebook` (`show_tabs false`, `show_border false`) (`LibraryWindow.vala:233-238`). Right frame has class `flat` (`:257-258`). Metadata (Photo Info) sidebar on the right: `Gtk.Paned` pack2, resize false (`:240-250`).

## 4. Layout metrics
Hard-coded px:
- Checkerboard grid (Cairo-drawn): `TOP_PADDING = 16`, `BOTTOM_PADDING = 16`, `ROW_GUTTER_PADDING = 24`, `COLUMN_GUTTER_PADDING = 24` (min) (`Checkerboard/CheckerboardLayout.vala:22-26`); item `FRAME_WIDTH = 8`, `LABEL_PADDING = 4`, `BORDER_WIDTH = 0`, `SELECTION_ICON_SIZE = 24` (`Checkerboard/CheckerboardItem.vala:29-33`). Thumbnail scale: min 92, medium (default) 128, max 360 (`Thumbnail.vala:29-43`, `ThumbnailCache.vala:48-52`); zoom step `MANUAL_STEPPING = 16` (`Views/MediaPage.vala:23`).
- Toolbar icons `Gtk.IconSize.LARGE_TOOLBAR` on all action buttons (`CollectionPage.vala:66-86`, `EditingHostPage.vala:124-154,187-191`); zoom buttons `IconSize.MENU` + class `flat` (`EditingHostPage.vala:158-170`); zoom group `column_spacing = 6` (`:179`); slider `set_size_request (150, -1)`, assembly margins top/bottom 5 (`Widgets/SliderAssembly.vala:51-52,82`).
- Menu popover grid: margin top/bottom 3; separator margins 3 (`LibraryWindow.vala:165-168,187-191`). `DEFAULT_ICON_SCALE = 24` (`Resources.vala:37`).
- Preferences dialog: `width_request = 450`, `resizable false`, grid `column_spacing 12`, `row_spacing 6`, stack margin 6, switcher margin_bottom 6, content margin 6 / top 0 (`Dialogs/PreferencesDialog.vala:43-44,91-92,110,118,122-123`).
- Recurring: 6 (spacing/margins, 6 occurrences), 3 (4), 24 (4). No `Granite.Box` enums (GTK3).
- `data/shotwell.ui` (169 lines, Glade 3.18.3) contains leftover boxes (padding 4, margins 7/2/6, spacing 6) but `grep` finds no loader in `src/` (no `Gtk.Builder`, no resource path use): treat as dead.

## 5. Typography
- `Gtk.STYLE_CLASS_TITLE` on the header title (`TopDisplay.vala:54`); theme `.title` bold (`gtk-3.0/widgets/_headerbars.scss:27-31`). `Granite.HeaderLabel` section headers in Preferences ("Library", "RAW Developer") (`PreferencesDialog.vala:50,78`; internals unverified for Granite 6).
- No `title-N`/`dim-label`/`h1-h4`, no hard-coded font size or weight in `data/application.css` (68 lines) or Pango markup of note (grep `size=`: not traced; unverified).

## 6. Colours
`data/application.css`, 4 rule groups:
- `.event { border: 3px solid #f4f4f4; border-radius: 6px }`, `.event:checked` border `@selected_bg_color` (`:1-8`).
- `.overlay-toolbar`: `alpha(@base_color, 0.9)`, radius 3px, shadows with `alpha(#000,0.2)` and `@bg_highlight_color` 0.2/0.3 (`:10-23`).
- Adjust sliders: `scale.temperature trough` gradient `@BLUEBERRY_500` to `@BANANA_500`; `scale.tint trough` `#e41b79` to `@LIME_500`; trough shadows `alpha(#000,0.7)`, `alpha(#fff,0.15)` (`:25-68`); RTL variants reverse the gradient.
- `Granite.STYLE_CLASS_CHECKERBOARD` on the single-photo canvas (`Views/SinglePhotoPage.vala:64`). `Gtk.STYLE_CLASS_DESTRUCTIVE_ACTION` on destructive dialog buttons (below). CSS loaded at `AppWindow.vala:101-103`.

## 7. Dialogs and menus
- Alerts are `Granite.MessageDialog.with_image_from_icon_name` run modally with `dialog.run ()`: delete confirm primary/secondary passed in, icon `dialog-question`, buttons "_Cancel" (NO) then "_Delete" (YES, `destructive-action`) (`Dialogs/Dialogs.vala:25-36`); remove offline: "Remove Photo From Library" / "Remove Photos From Library", "This will remove the photo from the library. Continue?", icon `dialog-warning`, CANCEL plus "_Remove" (OK, destructive) (`:817-837`); import: "Import to Library", "Photos can copy the photos into your library folder or it can import them without copying.", `dialog-question`, buttons CANCEL, "Co_py Photos", "_Import in Place" (`:881-890`); switch developer: "Are You Sure You Want to Switch Developers?" with "_Switch Developer" destructive (`:71-80`). Button labels use mnemonic underscores.
- Preferences: `Granite.Dialog` with `Gtk.StackSwitcher` pages "Library" and "Plugins", close button "_Close" (`PreferencesDialog.vala:42-47,111-112,127`).
- Settings popover (`Gtk.ModelButton`s, order): "_Import From Folder…" (Ctrl+I), separator, "Toggle Sidebar" (`Granite.AccelLabel` F9), "Toggle Photo Info" (F10), "_Preferences" (`LibraryWindow.vala:160-185,384`; F9/F10 at `:417,422`).
- Item context menu (`Gtk.Menu`, `CollectionPage.vala:227-247`): Copy; Adjust Date and Time…; Duplicate | Show in Files; Other Actions (submenu: Print…, Export…, Set as Wallpaper) | Copy Color Adjustments; Paste Color Adjustments; Revert to Original | Flag; Developer (RAW, submenu) | New Event; View Event for Photo | Edit Photo Info (check) | Remove From Library; Move to Trash. Labels from `Resources.vala:120-168,286-288` (mnemonics `_`) and `CollectionPage.vala:175,209,219`.
- Page context menu: check items "_Titles", "_Comments", "Ta_gs", then "Sort _Photos" submenu "By _Title", "By Exposure _Date" (`MediaPage.vala:58-86`). Toolbar tooltips (full sentences, e.g. "Rotate the photos right (press Ctrl to rotate left)", "Crop the photo's size") from `Resources.vala:80-118`.
- Sidebar entry menu: "New Smart Album…" (`searches/Branch.vala:87`). No toasts.

## 8. Empty states
- `Granite.Widgets.Welcome` (Granite 6, deprecated widget) built in `toggle_welcome_page` and shown inside `right_frame` (`LibraryWindow.vala:1205-1235`). Photos/RAW page: title "Add Some Photos", subtitle "No Photos were found in your library.", two buttons: `document-import` "Import Photos" / "Copy photos from a folder or external device."; `folder-pictures` "Change Library Folder" / "Choose where to keep your photos." (`LibraryWindow.vala:1210-1211`; `PhotosPage.vala:64`; `RawsPage.vala:63`). Other pages: no title, subtitle "No photos/videos" (`CollectionPage.vala:869`) or "Trash is empty" (`TrashPage.vala:268`). Welcome internals: unverified.

## 9. Keyboard shortcuts
Common (`AppWindow.vala:93-99`, `LibraryWindow.vala:384,393,413-423`): F11 fullscreen; Ctrl+Shift+M jump to file; Ctrl+Q quit; Ctrl+Z undo; Ctrl+Shift+Z redo; Ctrl+A select all; Ctrl+Shift+A select none; Ctrl+I import; Ctrl+S new smart album; Ctrl+F focus search; F9 sidebar; F10 photo info.
Library pages (`MediaPage.vala:195-201,228-240`; `CollectionPage.vala:256-270`; `LibraryPhotoPage.vala:99-123`): Delete move to trash; Shift+Delete remove from library; Ctrl+Shift+E export; Ctrl+N new event; Ctrl+G flag; Ctrl++ / Ctrl+- zoom; Ctrl+P print; Ctrl+R rotate right; Ctrl+Shift+R rotate left; Ctrl+E enhance; Ctrl+D duplicate (grid) / adjust (photo page); Ctrl+Shift+C copy adjustments; Ctrl+Shift+V paste adjustments; Ctrl+C copy image; Ctrl+O crop; Ctrl+A straighten (photo page, overrides select all); Ctrl+Y red-eye; Ctrl+0/1/2 zoom fit/100%/200%; Ctrl+Shift+T/C/G toggle Titles/Comments/Tags.
Viewer (`DirectPhotoPage.vala:53-71`): Ctrl+S save, Ctrl+Shift+S save as, plus the editing set above. Zoom tooltips use `Granite.markup_accel_tooltip` (`SliderAssembly.vala:55,87`).

## 10. Settings
Dialog above: Library group: "_Import photos to:" `Gtk.FileChooserButton`; "Watch library for new files:", "R_ename imported files to lowercase:", "Write _metadata to files:" as `Gtk.Switch` (halign START); RAW Developer group: "De_fault:" `Gtk.ComboBoxText` (`PreferencesDialog.vala:50-92`). Labels right aligned, `Granite.HeaderLabel` spans 2 columns.

## 11. Distinctive facts
- Uses `Gtk.UIManager`, `Gtk.ActionGroup`, `Gtk.Menu`, `Dialog.run ()` and `Granite.Widgets.Welcome` (GTK3 stack); `components/placeholder.md:9` says Placeholder "Replaces the removed GTK3 `Granite.Widgets.Welcome`", so this app is the GTK3 counterpart of the empty-state pattern.
- `skills/actions-shortcuts/SKILL.md:21` lists `<Control>s` as save "only where explicit saving exists"; Photos binds Ctrl+S to "New Smart Album…" in the library (`LibraryWindow.vala:393`) and to Save only in the viewer (`DirectPhotoPage.vala:53`).
- Ctrl+A is bound twice: select all (`AppWindow.vala:97`) and straighten on photo pages (`LibraryPhotoPage.vala:113`); Ctrl+D means duplicate in the grid (`CollectionPage.vala:264`) and adjust in the photo page (`LibraryPhotoPage.vala:115`).
- Undo/redo header buttons carry no tooltip and no style class; tooltips elsewhere are full sentences, not `Granite.markup_accel_tooltip` (used only for the zoom icons).
- Menu item labels are mixed case ("Show in Files", "Copy Color Adjustments") versus the Title Case rule in `tokens/typography.md:15`.

Unverified: rendered row/thumbnail heights, sidebar TreeView row height, Granite 6 `Welcome`/`HeaderLabel`/`MessageDialog` metrics, Pango markup font sizes in captions (not traced), whether `shotwell.ui` is loaded by a plugin, header bar padding when Hdy.HeaderBar replaces the stylesheet `headerbar` rule.
