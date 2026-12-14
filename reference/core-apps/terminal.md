# Core app: Terminal
> App ID `io.elementary.terminal` (src/Application.vala:20) · Repo github.com/elementary/terminal · Commit `637c62263053ac5b5b19aab5d02a88b1cab05f6b` (2026-12-08) · Toolkit: **GTK4** (meson.build:23-26: gtk4 >= 4.1, granite-7 >= 7.7.0, libadwaita-1 >= 1.5, vte-2.91-gtk4 >= 0.76) ·
> Audit: `audits/terminal.md` (not repeated here)

Paths relative to the repo at that commit. Theme numbers: stylesheet 8.2.2 `src/gtk-4.0`, Granite 7.9 (rem: 1rem = 12 px at 9pt).

## 1. Window
- [GTK4] `Adw.Window` (src/MainWindow.vala:7); multi-window (tabs can be moved to a new window, MainWindow.vala:795; first window only binds saved state, Application.vala:417-430).
- Default size from saved state: `window-width` 1024, `window-height` 700, `is-maximized` false (data/io.elementary.terminal.gschema.xml:19-31), bound to `default-width/height` after `present ()` (Application.vala:418-423). Minimum 600 x 400 (`MINIMUM_WIDTH/HEIGHT`, Application.vala:7-8; `set_size_request`, MainWindow.vala:270; new windows copy it, :795-797).
- Titlebar: client-side `Adw.HeaderBar` inside `Adw.ToolbarView` with `top_bar_style = RAISED_BORDER` (MainWindow.vala:225-227); second top bar is the `Adw.TabBar` (:229-230). Window class `terminal-window` (:233).

## 2. Header bar
`Adw.HeaderBar` with `title_widget = title_stack`, `centering_policy = STRICT` (MainWindow.vala:163-166), extra class `default-decoration` (:173; stylesheet padding `rem(3px)` = 0.25rem, gtk-4.0/widgets/_headerbars.scss:87-89).
- Start: nothing.
- Title: `Gtk.Stack` (SLIDE_UP_DOWN, hhomogeneous false) switching between title label (single line, END ellipsis, class `Granite.STYLE_CLASS_TITLE_LABEL` = `title` per granite-7.9 lib/Constants.vala:139; headerbar `.title` = bold, _headerbars.scss:13-16) and the search toolbar (:149-160). Default title "Terminal" (TerminalWidget.vala:30).
- End, `pack_end` order = right to left (:168-171): [1] fullscreen-exit button `view-restore-symbolic` (`titlebutton` class, `image-button` removed, `margin_start = 12`, hidden unless fullscreen, :106-117; tooltip "Exit FullScreen"); [2] menu `Gtk.MenuButton` `open-menu-symbolic`, tooltip "Settings", `can_focus=false`, popover `SettingsPopover` (:137-143); [3] `Gtk.ToggleButton` `edit-find-symbolic`, tooltip "Find…" with <Ctrl><Shift>f (:119-124); [4] `list-add-symbolic` "New Tab…" <Ctrl><Shift>t in a `Gtk.Revealer` (SLIDE_LEFT) shown only when the tab bar is hidden (:126-135,223). No `flat`/`suggested-action` classes set; all buttons valign CENTER.
- Tab bar (TerminalView.vala:53-74): `Adw.TabBar`, `autohide` bound to setting `tab-bar-behavior` (default "Always Show Tabs", gschema:175-176), `expand_tabs=false`, `inverted=true`; start `list-add-symbolic` (`has_frame=false`, "New Tab" + accel), end `document-open-recent-symbolic` ("Closed Tabs").
- Icons verified present in reference/icon-names.txt (`view-restore-symbolic`, `edit-find-symbolic`, `list-add-symbolic`, `open-menu-symbolic`, `go-up/down-symbolic`, `media-playlist-repeat[-disabled]-symbolic`, `edit-clear-all-symbolic`, `process-completed`, `zoom-in/out-symbolic`); `check-active-symbolic` is absent (0 matches; used only in CSS).

## 3. Navigation / sidebars
n/a (single content area with tabs; no sidebar). Tabs use `Adw.TabView` (TerminalView.vala:46-51) with tab icon from `tab_state.to_icon ()` (:183). Tab context menu (:463-481): section 1 "Open in New Window", "Duplicate Tab"; section 2 "Close Tabs to the Right", "Close Other Tabs", "Close Tab"; section 3 "Reload".

## 4. Layout metrics
- Hard-coded px: `vte-terminal { padding: 0 9px }` (data/Application.css:20-22; 9 is off the 12/6 grid); `.terminal-window.background` transparent, maximized/tiled `#000` (:7-14); `toolbarview revealer.top-bar` background `@bg_color` (:16-18).
- Settings popover (src/Widgets/SettingsPopover.vala): root `Gtk.Box (VERTICAL, 6)`, `margin_top = 12`, `margin_bottom = 6` (:134-137); zoom row `Granite.Box (HORIZONTAL, LINKED)` homogeneous, margins start/end 12, bottom 6 (:49-55); theme swatches row `Gtk.Box (HORIZONTAL, 0)` homogeneous margins 6/6 (:92-96); two separators (:140,142).
- Color Preferences (src/Dialogs/ColorPreferencesDialog.vala): `resizable = false` (:37); palette header margins 12/12 (:52-53); reset button margins 12 top / 6 bottom (:59-60); colour grid column_spacing 12, row_spacing 6, margins 12 on four sides (:118-124); contrast grid row_spacing 3 (:112).
- Search toolbar: `Granite.Box` with `child_spacing = LINKED` (SearchToolbar.vala:6,56): entry (hexpand), next, previous, cycle toggle.
- Granite.Box spacing enums: `LINKED` x2 (SettingsPopover.vala:49; SearchToolbar.vala:56); `HALF/SINGLE/DOUBLE`: none. rem in CSS: none (only px). Recurring: 12 (4 places), 6 (6), 3, 9.

## 5. Typography
- `Granite.STYLE_CLASS_TITLE_LABEL` on the window title (MainWindow.vala:153) and on "Color Palette" header (ColorPreferencesDialog.vala:55). `Granite.SwitchModelButton.description` for secondary text (SettingsPopover.vala:111,116,121,126). Terminal font: setting `font` default "" = system monospace (gschema:165-168); zoom range 0.25-4.0 default 1.0 (gschema:44-48); zoom step 0.1 (TerminalWidget.vala:973-977); Ctrl+scroll zoom with 0.5 delta threshold (:347). No hard-coded font sizes in CSS or markup.

## 6. Colours
- GSettings defaults (Solarized dark): foreground `#93A1A1`, background `#002B36`, cursor `#839496`, palette `#073642:#dc322f:#859900:#b58900:#268bd2:#d33682:#2aa198:#eee8d5:#93a1a1:#dc322f:#586e75:#657b83:#839496:#6c71c4:#93a1a1:#fdf6e3` (gschema:103-146); setting `theme` default "dark" (:149-150), `prefer-dark-style` true (:97-98), `follow-system-style` false (:87-88), cursor shape Block (:139-140).
- Built-in themes (src/Themes.vala:76-95; last three = background, foreground, cursor): High Contrast `#ffffff #333333 #839496`; Light (Solarized Light) `#FDF6E3 #586e75 #839496`; Dark `#2E2E2E #a5a5a5 #839496`; all share palette entries 0-7 and differ in entry 8 (`#002b36`, `#002b36`, `#5e5c64`). Swatch tooltips "High Contrast", "Solarized Light", "Dark", "Custom" (SettingsPopover.vala:64-77).
- Granite classes: `Granite.STYLE_CLASS_COLOR_BUTTON` (`color-button`) + theme name on swatches (SettingsPopover.vala:211-212); `Granite.CssClass.DESTRUCTIVE` (`destructive`, Constants.vala:251) on dialog confirm buttons; no `suggested`. Custom swatch CSS: `-gtk-icon-source` `list-add-symbolic` / `check-active-symbolic` (Application.css:24-34). No accent usage, no custom radii or elevations.

## 7. Dialogs and menus
- `Granite.MessageDialog` everywhere; `Granite.Dialog` for Color Preferences (ColorPreferencesDialog.vala:7). Image `dialog-warning`.
- Unsafe paste (UnsafePasteDialog.vala:6-39): primary = joined warnings ("The pasted text may contain multiple commands", "...may be trying to gain administrative access", "...includes a command to skip warnings and confirmations", Utils.vala:142,146,161); secondary "Copying commands into Terminal can be dangerous. Be sure you understand what each part of the pasted text does before continuing."; pasted text in error-details expander; checkbox "Show paste protection warnings"; buttons "Don't Paste" (CANCEL, default) then "Paste Anyway" (`destructive`).
- Foreground process (ForegroundProcessDialog.vala:6-29): `ButtonsType.CANCEL` + confirm button `destructive`; secondary "There is an active process on this tab. If you continue, the process will end."; primaries "Are you sure you want to close this tab?" / "Close tab" (MainWindow.vala:186-187), "Are you sure you want to close all foreground processes before closing the window?" / "Close window" (:460-461), "Are you sure you want to reset the terminal?" / "Reset", "Are you sure you want to reload this tab?" / "Reload" (TerminalWidget.vala:638-675).
- Context menu (`Gtk.PopoverMenu.from_model`, TerminalWidget.vala:510-585): "Show in %s" (default app display name or "Default application"; accel <Control><Shift>E), separator, "Copy" <Control><Shift>C, "Copy Last Output" <Alt>C, "Paste" <Control><Shift>V, "Select All" <Control><Shift>A, separator, "Clear Screen" <Control><Shift>L, "Reset" <Control><Shift>K (:55-62,516-571).
- Settings popover items (SettingsPopover.vala:25-134): zoom row `zoom-out-symbolic` "Zoom out" / default level / `zoom-in-symbolic` "Zoom in"; `Granite.SwitchModelButton`s "Follow System Style", swatch row, "Natural Copy/Paste" ("Shortcuts don’t require Shift; may interfere with CLI apps"), "Unsafe Paste Alert" ("Warn when pasted text contains multiple or administrative commands"), "Event Alerts" ("Notify for invalid input or multiple possible completions (subject to System Settings → Sound)"), "Auto-hide Tab Bar" ("Hide the tab bar when there is only one tab").
- Zoom feedback: `Granite.OverlayBar` label "Zoom: %.0f%%" shown 1500 ms (ZoomOverlay.vala:6-21). Search tooltips "Previous result", "Next result", "Enable/Disable cyclic search"; placeholder "Find" (SearchToolbar.vala:18-49). Find-toggle tooltip switches between "Hide find bar" (accels Escape, Ctrl+Shift+F) and "Find…" (MainWindow.vala:591,601). No toasts.

## 8. Empty states
n/a (a window always has at least one terminal tab; no placeholder widget).

## 9. Keyboard shortcuts
| Accel | Action | Source |
|---|---|---|
| Ctrl+Shift+T / W | new tab / close tab | MainWindow.vala:75-77 |
| Ctrl+Shift+D / R | duplicate tab / reload tab | :78-79 |
| Ctrl+Tab, Ctrl+Page_Down / Ctrl+Shift+Tab, Ctrl+Page_Up | next / previous tab | :80-83 |
| Ctrl+Alt+Right / Left | move tab right / left | :84-85 |
| F11 | fullscreen | :76 |
| Ctrl+Shift+F | find; Ctrl+G, Ctrl+Down next; Ctrl+Shift+G, Ctrl+Up previous | :86,585-588 |
| Ctrl+Shift+C / V / A | copy / paste / select all | TerminalWidget.vala:56,60,62 |
| Ctrl+Shift+L / K | clear screen / reset | :58-59 |
| Alt+C / Alt+U, Alt+Up | copy last output / scroll to command | :57,201,488 |
| Ctrl+Shift+R, Ctrl+F5 | reload terminal | :61 |
| Ctrl+Shift+E | show in default app | :55 |
| Ctrl+0 / plus, equal, KP_Add / minus, KP_Subtract | zoom default / in / out | :64-66 |
| Ctrl+scroll | zoom | :158-163,337-351 |
Natural copy/paste (default true, gschema:92-93) makes Ctrl+C/V work without Shift when text is selected / clipboard has text (TerminalWidget.vala:458-470).

## 10. Settings
No preferences window; settings are the popover in section 7 plus the "Color Preferences" `Granite.Dialog` (title "Color Preferences", signal `show_theme_editor`, SettingsPopover.vala:86,165; MainWindow.vala:239-244): `Granite.ModeSwitch` "Window style:" (Light/Dark tooltips, ColorPreferencesDialog.vala:40-47), "Color Palette" header, "Reset to default" (`edit-clear-all-symbolic`), 16 `Gtk.ColorDialogButton`s labelled "Black:" ... "Light Gray:" plus "Background:", "Foreground:", "Cursor:" (:64-103), contrast indicator (`process-completed` / `dialog-warning`, :107,295), single "Close" button (:178). Other keys without UI: `scrollback-lines` 1000, `remember-tabs` true, `alt-changes-tab` true, `save-exited-tabs` true, `shell`, `encoding`, `allow-bold` true (gschema:58-185).

## 11. Distinctive facts / deviations
- Tab context menu has a "Reload" section not in Code/Files tab menus (TerminalView.vala:473-474).
- Header bar is not flat and carries `default-decoration` (padding 3px) (not mentioned in `skills/header-bar-menus`; unchecked against its text).
- Terminal text padding `0 9px` (Application.css:21) conflicts with `tokens/spacing.md:17` ("keep other values even numbers"); settings popover separators are plain `Gtk.Separator` with no margins.
- Destructive style via `Granite.CssClass.DESTRUCTIVE` (not `Gtk.STYLE_CLASS_DESTRUCTIVE_ACTION`): [GTK4] vs [GTK3] apps Files/Code, which use the latter.
- Menu button uses `open-menu-symbolic` (GTK4 app), while the GTK3 apps use non-symbolic `open-menu`.
- Default `theme` "dark" with Solarized-dark defaults in `foreground/background` (gschema:103-150): the stored defaults do not match any named theme exactly (dark theme is `#2E2E2E`).

Unverified: rendered header height and tab height (theme-dependent); VTE internal padding/cell size; the `Granite.OverlayBar` position and size (Granite source not opened for it); GNOME-style behaviour of `Adw.ToolbarView` RAISED_BORDER; whether `title` class styling in the stack text matches `.title` in headerbars at runtime.
