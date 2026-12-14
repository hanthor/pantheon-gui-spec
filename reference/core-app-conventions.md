# Core-app conventions (the house style, measured)

Synthesis of `reference/core-apps/*.md` (13 notes: Files, Code, Terminal, Mail, Calendar, Tasks, Music, Videos, Photos, Screenshot, Switchboard + plugs, Wingpanel + indicators, Dock), each pinned to a commit and cited line by line there. Theme numbers (what a class resolves to) live in `tokens/theme-metrics.md`. Everything is read from source; **nothing was rendered** under the elementary theme.
Confidence: **A** = at least 3 apps agree or the HIG states it; **B** = 2 apps or one app plus the theme; **C** = one app. Toolkit tags: [3] = GTK3 + Granite 6 + libhandy (Files, Code, Mail, Photos), [4] = GTK4 + Granite 7.

## 1. Numbers that recur

| Fact | Value | Evidence | Conf. |
|------|-------|----------|-------|
| Literal margin/spacing values in Vala, 18 first-party repos (10 apps, 2 hosts, 3 plugs, 2 indicators, dock), 735 named-property occurrences | **12: 305** (15 repos), **6: 252** (15), **3: 102** (16), 24: 17 (6), 0: 17, 9: 10 (5), 2: 10, 10: 9, 18: 5; **8: 0, 16: 0, 32: 0**. Positional `Gtk.Box (ORIENTATION, N)` spacing: 6: 57, 12: 30, 3: 11, 24: 5, 18: 2, 10: 1, **32: 1** (About plug `HardwareView.vala:136`), 8 and 16: 0 | `grep -rhoE "(margin_(top\|bottom\|start\|end)\|[a-z_]*spacing\|border_width) *[:=] *[0-9]+" <repo> --include=*.vala` over the repos in each note's header | A |
| `Granite.Box` spacing enums used | Calendar (`DOUBLE` dialog root), Switchboard (`DOUBLE`, `HALF`), Terminal and Calendar (`LINKED`), Power indicator (`HALF`, `NONE`); none in the other 14 repos | `calendar.md` 4, `switchboard.md` 4, `terminal.md` 4, `wingpanel.md` 4 | A (they are rare) |
| Default window size | 1024 x 750: Mail, Calendar, Tasks; 1000 x 680: Files, Videos, Photos; 1024 x 700: Terminal; 850 x 550: Code; 830 x 520: Settings; 650 x 475: Music; dialog 500 x 500: Screenshot | each note section 1 | A |
| Minimum size | set in 5 of 10 windowed apps: Files 500x300, Code 450x400, Terminal 600x400, Mail 800x600, Calendar 625x400 (Settings: height 500 only); none in Tasks, Music, Videos, Photos | section 1 | A |
| Side pane default width | Code 125, Photos 180, Files 191, Mail 190 (folders) + 210 (conversations, derived), Tasks 256, Music 370, Calendar agenda 374 (derived from 1024 - 650); Settings sidebar min 200 | section 3 / 1 | B |
| Saved window state | GSettings width/height/maximized in 9 of 10 windowed apps (Videos sets a fixed default 1000 x 680 and saves none) | section 1 | A |
| Header icon size | GTK4: 16px symbolic default (Terminal, Videos, Music), 24px via `.large-icons` inside a header bar (Calendar); GTK3: `IconSize.LARGE_TOOLBAR` (Files, Code, Mail, Photos) | `calendar.md` 2, `files.md` 2 | B |
| Panel icon / transport icon / row icons | 24 (both panel indicators, Music transport); 32 list-row app or cover icons; 48 device/art icons and the Granite placeholder icon | `wingpanel.md` 3-4, `music.md` 4 | B |
| Dialog metrics (theme, not app) | content margin 12 (18 top), action area margin 12 (16 top), buttons `min-width` 60, 6 between | `tokens/theme-metrics.md` | A (theme) |
| Popover and menu | item padding 6 x 12, group gap = separator margin 3; popover rows start/end margins 12 and 6; wingpanel popover radius 9, min width 20rem | `files.md` 4, `terminal.md` 4, `wingpanel.md` 4 | A |
| Fonts | `font-size` in app CSS: 2 hits in 18 repos, both `em` (Tasks 0.9em, Keyboard plug 0.85em); `px`/`pt`: none. Weights hard-coded: 500, 600, 700 | `grep font-size` over app CSS | A |
| Hex colours in app CSS | 0 in Files, Code, Terminal, Mail, Calendar, Tasks, Music, Videos, Switchboard, Dock; Photos 3, Wingpanel 4 (marked FIXME for Granite 9) | grep | A |

Rule of thumb, from the table: **margins and spacing are 12 or 6; group gaps 3; section gaps 24; 9 and 18 appear but are never needed.** `tokens/spacing.md` previously said "keep other values even numbers"; the evidence contradicts it (3 is the third most common value), so it was changed.

## 2. Window and header bar

| Pattern | Apps | Conf. |
|---------|------|-------|
| Hidden fake titlebar (`titlebar = new Gtk.Grid () { visible = false }`) with one header bar per pane ("split header bar"), window controls split across the outer panes | [4] Calendar, Tasks, Music, Videos, Switchboard; [3] Mail uses 3 `Hdy.HeaderBar`s in a `Hdy.HeaderGroup` | A |
| Header bars carry `flat` when they sit on a pane | Calendar (both), Mail (all three), Music end pane, Videos, Switchboard plug pages | A |
| One ordinary header bar | [3] Files, Photos (`Hdy.HeaderBar`), Code (two bars); [4] Terminal (`Adw.HeaderBar` in `Adw.ToolbarView`, class `default-decoration`) | A |
| Title area empty or custom | Files (empty label), Code (`FormatBar`), Photos (`TopDisplay`), Terminal (title stack with search), Calendar/Tasks/Music (none or content title) | A |
| App menu button | [3] `open-menu` (colour icon) at `LARGE_TOOLBAR`; [4] Terminal and Videos `open-menu-symbolic`, Calendar `open-menu` + `icon_size LARGE` ("Workaround for stylesheet bug"); Tasks `view-more-symbolic` for a per-list menu; Mail puts the app menu in the sidebar action bar; Music has none | A |
| `primary = true` (F10) with tooltip secondary line "F10" via `Granite.TOOLTIP_SECONDARY_TEXT_MARKUP` | Calendar, Tasks, Videos (Terminal's menu button sets neither) | B (3 apps; HIG gives no F10 rule, the docs' popover example does) |
| Tooltips built with `Granite.markup_accel_tooltip` | Files 18 calls, Code 22, Mail 16, Terminal 11, Photos 3, Calendar 2, Dock 2; **0** in Music, Videos, Tasks, Screenshot, Switchboard, indicators | A |
| Actions at header start, menu at the end, search entry in the title or at the end | Terminal (find toggle before menu), Music (search in title), Videos/Photos (search at end), Mail (search in the conversation header) | A |
| Back button labelled with the previous page's title | Videos (`back-button` class, `Adw.NavigationView`) | C (the HIG also says it, `widgets/ui-toolkit-elements/button`) |
| Window controls: close left, maximize right | OS default `button-layout='close:maximize'` (`tokens/theme-metrics.md`) | A |

## 3. Lists, sidebars, tabs

- Sidebars use class `sidebar` (+ `Granite.STYLE_CLASS_SIDEBAR` in Settings), `bg_color(3)` background, 6 x 12 row padding (theme); section headers are `Granite.HeaderLabel` (title-4) or a custom expander (Files, Code).
- [3] Files uses `Gtk.ListBox` rows in its sidebar; Code, Mail and Photos use source-list/tree widgets (row heights unverified); [4] uses `Gtk.ListBox` + `Gtk.Stack` (`Switchboard.SettingsSidebar`, row = icon 32 + `HeaderLabel` H3, padding 6).
- Row padding in lists: `rich-list` rows 6 padding with `min-height` 32 (Files, Switchboard search, Granite list item).
- Tabs: `Hdy.TabBar` [3] / `Adw.TabBar` [4]; Files and Terminal use `inverted = true`, `expand_tabs = false`, start `list-add-symbolic` and end `document-open-recent-symbolic`; Code also uses `Hdy.TabBar` (menu strings in `code.md` 7).

## 4. Typography

- Text roles use classes, not sizes: `title-1..4` (24pt/700, 18pt/300, 11pt, bold) from Granite `_label.scss`; `dim-label` (opacity 0.75) + `small-label` (0.85rem) is the secondary-text pair (Calendar, Music, Switchboard, Mail, Dock, Sound indicator: 6 apps); `Granite.HeaderLabel` with a `size` for section headers (Switchboard, Calendar, Files, Code, Terminal prefs, Photos prefs).
- Page titles: Tasks `title-1` + `accent`; Calendar weekday `HeaderLabel` H2; Switchboard page title H2 (600). Placeholder titles use `title-1`/`title-2` (Granite sheet).
- Hard-coded Pango sizes exist only for tiny captions (Files: `size="smaller"`, `size='small'`).
- Deprecated `Granite.STYLE_CLASS_*` constants are still used in the [4] apps Calendar (mixed), Tasks, Videos and the Switchboard plugs; `Granite.CssClass.*` in Calendar, Terminal, Switchboard, Dock. Write new code with `Granite.CssClass`.

## 5. Dialogs, feedback, empty states

| Pattern | Apps | Conf. |
|---------|------|-------|
| Confirmations and errors are `Granite.MessageDialog` with an icon (+ badge icon): source lines mentioning it: Files 15, Code 15, Photos 16, Tasks 12, Mail 11 | all but Switchboard/indicators | A |
| `Granite.Dialog` for forms/prefs (hides its titlebar, `deletable = false`) | Files, Code, Mail, Photos, Calendar, Terminal, Screenshot | A |
| Button order: dismissive first (Cancel, Don't Send, Ignore), affirmative last; the destructive one is styled `destructive-action` [3] / `Granite.CssClass.DESTRUCTIVE` [4]; the safe one is `suggested` | all dialog notes, section 7 | A |
| Button labels are verbs: "Empty Trash", "Delete Anyway", "Close Without Saving", "Send Anyway", "Replace", "Save Duplicate…"; "OK" never appears | all | A |
| Undo as toast with an action: Mail ("Undo"), Videos ("Restore"); Calendar uses an in-list undo strip ("Undo"); Files has undo/redo buttons in its menu and no toast | Mail, Videos, Calendar | B |
| Empty state widget: [4] `Granite.Placeholder` (Calendar chooser, Music, Videos, Switchboard); [3] `Granite.Widgets.Welcome` (Files errors, Code, Photos); plain `Gtk.Label` with `title-2`/H2 + `dim-label` in Tasks ("No Tasks"), Mail ("No Message Selected"), Calendar agenda | A |
| Placeholder text: title Title Case ("Queue is Empty", "No Videos Open", "No Files Open", "No Results for “%s”"), description a short sentence ("Try changing search terms.", "Open a file to begin editing.") | Music, Videos, Switchboard, Code, Calendar | A |
| Quit accelerator `Ctrl+Q`: Code, Mail, Calendar, Tasks, Music, Videos, Photos, Screenshot, Switchboard (9 of 13 notes); `Ctrl+F` find: Files, Code, Terminal, Mail, Music, Videos, Photos; `Ctrl+N` new: Files, Code, Mail, Calendar, Tasks, Photos | | A |

## 6. Where practice disagrees with the written HIG (or with this repo's earlier text)

| # | HIG / earlier spec says | Practice | Notes |
|---|--------------------------|----------|-------|
| 1 | `tokens/spacing.md` (earlier): "keep other values even numbers" | 3 is the 3rd most common margin (102 uses, 16 repos), 9 in 5 repos | Fixed in `tokens/spacing.md`. HIG itself only gives 12px / 12px / 6px minimums (`widgets/creating-layouts`), consistent with practice |
| 2 | HIG `button`: a tool button with a keyboard shortcut "should include the shortcut" in its tooltip | Music, Videos, Tasks, Screenshot, Switchboard: none; GTK3 apps and Terminal do | Newer GTK4 apps drift; lint cannot catch it |
| 3 | HIG Reference > Text: Title Case for buttons and menu items | Mail "Mark As Unread" vs "Mark as Read"; Videos welcome buttons "Open file", "Replay last video"; Photos and Files menus mixed case | Apps are inconsistent; follow the HIG |
| 4 | HIG: "Dialogs and alerts should not display a window title" | `Granite.Dialog` hides its titlebar; Screenshot still sets `title` ("Screenshot") that is not drawn | Compatible; the HIG also says to set the window title for the window switcher |
| 5 | HIG `container-widgets`: popover for contextual content, menu for lists | Hand-built `modelbutton` popovers instead of `Gio.Menu` (Videos, Calendar `SourcePopover`, Tasks, Sound/Power indicators) | [4] apps rarely use `Gtk.PopoverMenu`; Terminal, Music, Calendar's event menu do |
| 6 | Docs show `Granite.Placeholder`; HIG "Welcome Screen" | plain labels for empty lists in Tasks and Calendar's agenda [4] and Mail [3] | Placeholder is for whole-view empty states; plain label is accepted for list placeholders |
| 7 | HIG hamburger: no text. Earlier lint warned on `application-menu` | `application-menu-symbolic` is an alias (symlink) of the gear `open-menu-symbolic` in icons 9.0.0 | Lint fixed |
| 8 | `skills/header-bar-menus`: menu is `open-menu-symbolic` and last | [3] apps use the colour `open-menu`; Calendar uses `open-menu` + `icon_size LARGE`; Mail puts it in the sidebar bar; Terminal's menu is second to last | Both icon variants render the same gear; symbolic is the [4] default |
| 9 | `skills/actions-shortcuts`: `Ctrl+W` closes | Videos binds Escape to close the window; Screenshot: Escape quits the app | Dialog-like apps differ |
| 10 | Granite `STANDARDS.md`: radius nests 4px in 8px | stylesheet 8.2.2 (the runtime theme) uses 3px in 6px; Granite 7.9 sheet 9px/4.5px; Granite main `1em`/`0.5em` | Three numbers; use classes, not literals |
| 11 | tokens: window radius 9px (Granite) | the CSD window radius applied in runtime 9.1 is 6px (stylesheet), 9px only in Granite-widget sheet; Wingpanel popover 9px, Dock 9px | `tokens/theme-metrics.md` |

## 7. How sure am I

Most sure: spacing histogram; defaults of window sizes; dialog button order and verb labels; class usage for secondary text; no px/pt fonts, no hex in CSS.
Least sure: any rendered height (header bar 38, button 26, panel 30, dock 63 are all derived, not seen); GTK3 pixel sizes of `IconSize.*` and Granite 6 widget internals (not cloned); icon-size claims for [3] apps; whether newer apps (Music, Tasks) drop accel tooltips on purpose.
