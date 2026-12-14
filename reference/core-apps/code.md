# Core app: Code
> App ID `io.elementary.code` (meson.build:2; branch builds append a suffix, src/Application.vala:60-63) · Repo github.com/elementary/code · Commit `31e37e123f569b6ea01a996c1e682adcada3707d` (2026-12-13) · Toolkit: **GTK3** (meson.build:32-35: gtk+-3.0, granite >= 6.0.0, libhandy-1 >= 0.90.0, gtksourceview-4) ·
> Audit: `audits/code.md` (not repeated here)

Paths relative to the repo at that commit. Granite 6 internals unverified; Granite constant values below are the 7.9 ones (`granite-7.9 lib/Constants.vala`).

## 1. Window
- [GTK3] `Hdy.Window` (src/MainWindow.vala:21) with two Hdy.HeaderBars (no `Gtk.Window` titlebar); multi-window (`new MainWindow` in Application.vala:174-176, "Open in New Window" actions, MainWindow.vala:100).
- Minimum: `set_size_request (450, 400)` (MainWindow.vala:268). Default: saved-state `window-size` `(850, 550)` (data/io.elementary.code.gschema.xml:26-27) applied at MainWindow.vala:274-275; `window-state` default Normal (gschema:21-22); `set_hide_titlebar_when_maximized (false)` (:269).
- Panes (restored from saved state, MainWindow.vala:812-813): sidebar/content `hp1-size` default 125 (gschema:31-32), editor/terminal `vp-size` default 125 (:36-37), outline `outline-width` default 160 (:51-52). Content stack `width_request = 200` (:507). Visibility defaults: sidebar true, outline false, terminal false (gschema:41-58).

## 2. Header bar
Two bars joined by `Hdy.HeaderGroup` + vertical `Gtk.SizeGroup` (MainWindow.vala:529-535).
- Editor bar `Scratch.HeaderBar : Hdy.HeaderBar`, `has_subtitle: false`, `show_close_button: true` (Widgets/HeaderBar.vala:22-26); no extra style class. Title slot = `Code.FormatBar` (`set_custom_title`, :242), a `linked` box (FormatBar.vala:39).
- Start (HeaderBar.vala:244-247), all `IconSize.LARGE_TOOLBAR`, no style class: `document-open` "Open a file", `document-save` "Save this file" (hidden when autosave true, :254-258), `document-save-as` "Save this file with a different name", `document-revert` "Restore this file"; each tooltip via `Granite.markup_accel_tooltip` (:35-62).
- End (packed in order, :248-249): menu button (`open-menu`, `LARGE_TOOLBAR`, tooltip "Menu", :232-236) then Share menu button (`document-export`, tooltip "Share", hidden until a plugin adds items, :67-72).
- Menu popover rows (:215-225): font-size row [`zoom-out-symbolic`, label "100%", `zoom-in-symbolic`] tooltips "Zoom Out"/"Zoom 1:1"/"Zoom In" (:74-109); find row [ToggleButton `edit-find-on-page-symbolic` "Find on Page…", Button `edit-find-symbolic` "Find in Project…"] (:111-139); `Granite.SwitchModelButton` "Follow System Style" with 3 style-scheme radio colour buttons (:140-169); panel toggles [`panel-left-symbolic`, `panel-bottom-symbolic`, `panel-right-symbolic`] (:179-208); `Gtk.ModelButton` "Preferences" (:210-213).
- Panel toggle tooltips are swapped on state: "Hide/Show Projects Sidebar", "Hide/Show Terminal", "Hide/Show Symbol Outline" (MainWindow.vala:388-421).
- Sidebar bar: `Hdy.HeaderBar` with `show_close_button`, class `flat`, `custom_title = ChooseProjectButton` (Widgets/Sidebar.vala:59-63).
- Icons not in reference/icon-names.txt (0 matches): `panel-left-symbolic`, `panel-bottom-symbolic`, `panel-right-symbolic`, `edit-find-on-page-symbolic`; the first three and `git-symbolic`, `open-project` ship in the app's own data/icons.

## 3. Navigation / sidebars
- Sidebar: `Code.Sidebar : Gtk.Grid`, class `sidebar` (Sidebar.vala:20,47), contains headerbar, a `Gtk.StackSwitcher` (hidden until >1 pane, :73-77), a `Gtk.Stack` (SLIDE_LEFT_RIGHT, :65-66) holding the folder tree (page title "Folders", icon `folder-symbolic`, FolderManager/FileView.vala:70-72) and an optional symbol-outline pane, and a bottom `Gtk.ActionBar` with class `inline-toolbar` containing a menu button "Manage project folders…" (:79-101).
- Folder tree: in-tree fork of Granite SourceList (`Code.Widgets.SourceList`, Widgets/SourceList/SourceList.vala), classes `sidebar` + `source-list` (:1635-1636); icon `Gtk.IconSize.MENU` (:1474; 16 px in GTK3, not in clone); cell xpad: icon 2, badge 1, activatable 6, secondary expander 10 (:1673-1700). Single-click activation (FileView.vala:70).
- Project chooser: `Gtk.MenuButton` + `Gtk.Popover`; button content `git-symbolic` (`SMALL_TOOLBAR`) + ellipsised label ("No Project Selected" default) + spinner, `Gtk.Box (HORIZONTAL, 3)` (ChooseProjectButton.vala:15-35); popover: filter entry margins 12/12/6/12 placeholder "Filter projects" (:41-45), list `max_content_height = 350` and margins 3 (:62-65), then separator, "Open Folder…" (`folder-open-symbolic`), "Clone Git Repository…" (`git-symbolic`) (:68-76).
- Tabs: `Hdy.TabBar` `autohide=false`, `expand_tabs=false`, `inverted=true`; start `list-add-symbolic` (`relief NONE`, "New Tab"), end `document-open-recent-symbolic` ("Closed Tabs", `use_popover=false`) (Widgets/DocumentView.vala:96-121).
- Format bar popovers: tab (`format-indent-more-symbolic`), language (`application-x-class-file-symbolic`, tooltip "Document language"), line (`view-continuous-symbolic`, tooltip "Line number") (FormatBar.vala:84,143,148,176-182), each `FormatBox` icon at `SMALL_TOOLBAR` (:342).

## 4. Layout metrics (all hard-coded px; no Granite.Box spacing enums, no rem in Vala)
- Recurring: 12 (menu rows, popovers, prefs), 6, 3 (separators, search bar, boxes). Off-grid: 9 (FormatBar infobar margins 9/9/9, FormatBar.vala:44-46), 10 (`.fuzzy-item` margin).
- Header menu: font row margins 12/12/6/12 (HeaderBar.vala:101-104), find row 0/12/12/12 (:132-134), colour box spacing 3 margins 6/6 (:162-165), panels row margins 6/12/6/12 (:200-203), separator 3/3 (:175-176), menu box `margin_bottom = 3` (:216), switch `margin_top = 3` (:141). Linked homogeneous rows.
- FormatBar popovers: tab box spacing 12, margins 6/12/-/12 (:63-66), box `margin_bottom = 12` (:72), language filter margins 12/12/6/12 (:93-96), list `height_request = 350` (:126), scroller margins 3 (:129-130), go-to-line box spacing 12 margins 12 (:157-161).
- Search bar: option box margins 3 (:165-166), button box spacing 6 (:178), search box margins 3/3/3/6 (:189-192), replace grid margins 3/6/3/3 (:219-222), flow column spacing 6 (:277); icons `SMALL_TOOLBAR` (:124,135,180).
- Preferences: all vertical boxes spacing 12, section stacks spacing 24, stack margins 12 on four sides, `SettingSwitch` column_spacing 12 (PreferencesDialog.vala:23,50,71,115,137 spacing 12; :75,142 spacing 24; :147-150 margins; :212).
- App CSS (data/Application.css): `.fuzzy-popover` padding 0.5rem top / 1rem bottom (:23-26); entry margins 1rem (:28-31); `.fuzzy-item` padding 0.5rem, margins 10px, hover/focus radius 0.5rem (:41-51); icon margin-right 0.5rem (:62-64); `.symbol-outline > box.horizontal` margin 1em (:66-68). At 12 px root 1rem = 12 px, 0.5rem = 6 px.
- Editor: `show_line_numbers`, `highlight_current_line`, wrap WORD (SourceView.vala:89,92,113). Defaults: font `Droid Sans Mono 10`, indent width 4, spaces not tabs, right margin 80 off, line wrap on, mini map off (gschema:100-155).

## 5. Typography
- `Granite.STYLE_CLASS_SMALL_LABEL` on the result counter (SearchBar.vala:122) and settings descriptions with `dim-label` (PreferencesDialog.vala:231-232); `Granite.HeaderLabel` for pref sections "General", "Indentation", "Projects", "Editor", "Font" (PreferencesDialog.vala:24,51,72,116,138). No h1-h4 classes, no CSS font sizes. Editor font applied through a CssProvider on the view node (SourceView.vala:105-106,412-413).

## 6. Colours
- Shipped GtkSourceView schemes: `elementary-light`, `elementary-dark`, `elementary-highcontrast-light` (data/styles/*.xml, 55/55/57 `<style>` lines). Light palette (elementary-light.xml:8-25): bg-0..bg-4 `#fbf7f0 #f7efe1 #f3e7d3 #f1e2ca #efdfc4` (LATTE mixes), fg `#555761 #7e8087 #abacae` (SILVER), accents yellow `#d48e15`, orange `#cc3b02`, red `#c6262e`, pink `#bc245d`, purple `#a56de2`, blue `#3689e6`, cyan `#0e9a83`, green `#68b723`. Text = fg-0 on bg-1; current line bg-2 (:28-33). Selection uses the user accent for background (:29 comment).
- App CSS colours: `@theme_unfocused_selected_bg_color` (hover), `@selected_bg_color` / `@selected_fg_color` (focus) for `.fuzzy-item` (Application.css:54,58-59). Granite classes: `Granite.STYLE_CLASS_COLOR_BUTTON` (= `color-button`, HeaderBar.vala:380), `STYLE_CLASS_BADGE` (CellRendererBadge.vala:71). Gtk classes: `flat`, `linked`, `sidebar`, `inline-toolbar`, `frame`, `error`, `destructive-action`, `suggested-action`.
- Embedded Terminal default palette fallback (Widgets/Terminal.vala:301): `#000000 #FF6C60 #A8FF60 #FFFFCC #96CBFE ...` (16 entries, truncated here).

## 7. Dialogs and menus
- All confirmations are `Granite.MessageDialog`; Preferences/Pastebin are `Granite.Dialog` (PreferencesDialog.vala:10). Buttons added in order: dismissive first, affirmative last.
- Unsaved close (Document.vala:516-530): "Save changes to “%s” before closing?" / "If you don't save, changes will be permanently lost."; "Close Without Saving" (destructive), "Cancel", "Save".
- Save duplicate (:1071-1084): "“%s” can't be saved here. Save a duplicate somewhere else?"; badge `dialog-question`; "Ignore", "Save Duplicate…" (suggested).
- File changed on disk (:1123-1140): `dialog-warning`; "Continue", "Reload" (destructive), "Overwrite" (destructive), "Save Document elsewhere" (suggested).
- Restore (RestoreConfirmationDialog.vala:30-38): `dialog-warning`; "Are You Sure You Want to Restore This File?" / "Restoring a file will undo all changes made since opening it"; "Don't Restore", "Restore Anyway" (destructive).
- Checkout (OverwriteUncommitted...vala:38-46): "There are uncommitted changes in the current branch"; "Do not Checkout", "Checkout and Overwrite" (destructive). Close parent (CloseProjectsConfirmationDialog.vala:58-66): "This folder is a child of an open project" / "Opening this folder will close the parent project"; "Don't Open", "Close Parent Project" (destructive).
- Clone (CloneRepositoryDialog.vala:44-52): image `git`, "Create a local clone of a Git repository"; "Cancel", "Clone Repository". Toast: `Granite.Widgets.Toast` "Cloning complete" (Sidebar.vala:54).
- Editor context menu additions (SourceView.vala:216-221): "Sort Lines", "Mark Line", "Previous Mark", "Next Mark", "Toggle Comment", "Goto Matching Bracket". Terminal menu: "Copy", "Paste" (Terminal.vala:142-143). Tab menu: "Open in New Window", "Duplicate Tab" / "Close Tabs to the Right", "Close Other Tabs", "Close Tab" (DocumentView.vala:629-638). Folder items: "Rename", "Move to Trash", "Find in Folder…", "Other Actions", "Open In" (> "Terminal Pane", "Other Application…"), "New" (> "Folder", "Empty File", "Templates") (FolderItem.vala:130-245). Project items: "Set as Active Project", "Open in Terminal Pane", "Branch Actions…", "Close Folder", "Close Other Folders", "Find in Project…" (ProjectFolderItem.vala:135-274). Sidebar menu: "Collapse All", "Keep Sorted" (Sidebar.vala:82-91).
- Search bar: placeholder "Find"/"Replace With", counter "No Results"/"%d of %d", buttons "Replace", "Replace all", tooltips "Search next"/"Search previous"/"Search Options", options "Cyclic Search", "Case Sensitive" (Never/Mixed Case/Always), "Use Regular Expressions", "Match Whole Words" (SearchBar.vala:117-214).

## 8. Empty states
- No documents: `Granite.Widgets.Welcome` subclass (Granite 6, internals unverified), title "No Files Open", subtitle "Open a file to begin editing."; actions: `document-new` "New File"/"Create a new empty file.", `document-open` "Open File"/"Open a saved file.", `open-project` "Open Folder"/"Add a project folder to the sidebar." (Widgets/WelcomeView.vala:20-34; `open-project` is bundled, data/icons/48/open-project.svg).

## 9. Keyboard shortcuts (MainWindow.vala:194-239, win. actions)
| Accel | Action | Accel | Action |
|---|---|---|---|
| Ctrl+F / Ctrl+G / Ctrl+Shift+G | find / next / previous | Ctrl+Shift+F | find in project |
| Ctrl+O / Ctrl+Shift+O | open / open folder | Ctrl+S / Ctrl+Shift+S | save / save as |
| Ctrl+Shift+R | revert (restore) | Ctrl+I | go to line |
| Ctrl+N | new tab | Ctrl+Shift+K | duplicate tab |
| Ctrl+Z / Ctrl+Shift+Z | undo / redo | Ctrl+R | show replace |
| Ctrl+L / Ctrl+U | lower / upper case | Ctrl+D | duplicate line |
| F11 | fullscreen | Ctrl+Q, Ctrl+F4 | quit, close window |
| Ctrl+0 / plus, equal / minus | zoom default / in / out (KP variants too) | F9, Ctrl+backslash | toggle sidebar |
| Ctrl+Alt+Left / Right | focus sidebar / document | Ctrl+Alt+T | toggle terminal |
| Ctrl+Alt+Shift+T | open in terminal | Alt+backslash | toggle outline |
| Ctrl+Tab, Ctrl+Page_Down / Ctrl+Shift+Tab, Ctrl+Page_Up | next / previous tab | Ctrl+W / Shift+Ctrl+W | close tab / other tabs |
| Ctrl+K | clear lines | Ctrl+B | branch actions |
| Ctrl+Shift+H | hide project docs | Ctrl+Alt+N | move tab to new window |
Search bar: Down next, Shift+Return / Up previous (SearchBar.vala:111-112).

## 10. Settings (Preferences, Granite.Dialog, title "Preferences")
- `Gtk.StackSwitcher` (centred) over a Stack: "Behavior" (General: "Save files when changed", "Strip trailing whitespace on save", "Smart cut/copy lines"; Indentation: "Automatic indentation", "Insert spaces instead of tabs", "Indentation width" spin 1-24; Projects: "Default build directory"), "Interface" (Editor: "Highlight matching brackets", "Syntax highlighting", "Mini Map", "Wrap lines", "Line width guide" + spin 1-250, whitespace combo None/Current Line/All; Font: "Use system font (%s)" + font button), "Extensions" when plugins exist (PreferencesDialog.vala:23-170). Single "Close" button (:176). Switches are `SettingSwitch` rows: label + `Gtk.Switch` with optional `dim-label small` description.

## 11. Distinctive facts / deviations
- Header uses non-symbolic `open-menu`, `document-open/save/save-as/revert/export` colour icons at `LARGE_TOOLBAR`; check against `tokens/icons.md:27` (lists `open-menu` as the "colored **gear**").
- Panel toggles use app-bundled `panel-*-symbolic` icons, not in the icon-names.txt list (section 2).
- Dialog button order puts the destructive/affirmative button last; "Reload" and "Overwrite" both destructive in one dialog (Document.vala:1135-1141).
- Off-grid values (9, 10) vs `tokens/spacing.md:17` ("keep other values even numbers").
- [GTK3] only: `Hdy.TabView/TabBar/HeaderGroup`, `Gtk.RadioButton` colour pickers, `Gtk.ModelButton`, `Granite.Widgets.Welcome/Toast`, in-tree SourceList.

Unverified: Granite 6 widget internals (Welcome, Toast, SwitchModelButton, MessageDialog layout); GTK3 pixel size of `LARGE_TOOLBAR`/`SMALL_TOOLBAR`/`MENU`; rendered sidebar row height; plugin UIs (FuzzySearch, pastebin) not measured.
