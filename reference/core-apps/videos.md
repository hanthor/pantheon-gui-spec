# Core app: Videos
> App ID `io.elementary.videos` (`src/Application.vala:47`) · Repo github.com/elementary/videos (code namespace `Audience`) · Commit `8621e79ae53faa12197cd22c992c4760d3e11739` (2026-12-03) · Toolkit: **GTK4** (`src/meson.build:44` `gtk4 >= 4.10`, `:39` `granite-7 >= 7.3.0`, `:45` `libadwaita-1`) ·
> Audit: `audits/videos.md` (not repeated here)

Paths are relative to the videos repo at that commit. Theme numbers cite `stylesheet-8.2.2/src/gtk-4.0/...` and `granite-7.9/lib/...`. All items are [GTK4].

## 1. Window
- Default size 1000 x 680 via `set_default_size (1000, 680)` (`src/Window.vala:74`). No saved-state size keys: gschema keys are last-played-videos, current-video, current-external-subtitles-uri, last-stopped, last-folder, poster-names, autoqueue-next (`data/*.gschema.xml:14-44`).
- Minimum size: no `set_size_request` on the window (grep: none).
- Titlebar: invisible `Gtk.Grid` set as titlebar (`Window.vala:94-96`); every page draws its own `Gtk.HeaderBar` (below).
- Single window: `activate` only creates `mainwindow` if null, then `present ()` (`Application.vala:84-120`; title `_("Videos")` at `:116`).
- Page stack: `Adw.NavigationView` with `WelcomePage` first (`Window.vala:84-85`); other pages pushed (`:121` episodes, `:315` library, `:378` player).
- Theme forced: icon theme `elementary`; stylesheet `io.elementary.stylesheet.blueberry` only if current theme lacks the `io.elementary` prefix (`Application.vala:71-74`).

## 2. Header bar
One shared widget `Audience.HeaderBar : Gtk.Box` wrapping a `Gtk.HeaderBar` (`src/Widgets/HeaderBar.vala:8-50`); used by Welcome, Library, Episodes and Player pages.
- [GTK4] `show_title_buttons = true`, `hexpand`, class `Granite.STYLE_CLASS_FLAT` = `flat` (`HeaderBar.vala:41-48`; `Constants.vala:178`).
- Start: back button, label = previous page title, class `Granite.STYLE_CLASS_BACK_BUTTON` = `back-button` (`:27-31,:46,:61`). Theme: 16px chevron icon plus left padding `calc(rem(9px) + 16px)` (`gtk-4.0/widgets/_buttons.scss:133-151`). Hidden on the first page (`:59-64`).
- Title: `Gtk.Label` with class `Granite.STYLE_CLASS_TITLE_LABEL` = `title` (`:38-39`; `Constants.vala:139`), text bound to the `Adw.NavigationPage` title (`:56`). Theme: `headerbar .title` bold (`gtk-4.0/widgets/_headerbars.scss:13-17`).
- End: `unfullscreen_button` icon `view-restore-symbolic`, tooltip "Unfullscreen", visible only when fullscreened; decoration layout becomes `"close"` in fullscreen (`:12,33-36`). Icon verified in `icon-names.txt`.
- Library page adds `Gtk.SearchEntry` (placeholder "Search Videos", valign CENTER) via `pack_end` (`Library/LibraryPage.vala:40-46`). Episodes page adds search entry plus a `Granite.ModeSwitch.from_icon_name ("media-playlist-repeat-one-symbolic", "media-playlist-consecutive-symbolic")` with tooltips "Play one video" / "Automatically play next videos" (`Library/EpisodesPage.vala:29-46`); icons verified.
- Player page: `Adw.ToolbarView` with `top_bar_style = RAISED`, `extend_content_to_top_edge/bottom_edge = true` (`Player/PlayerPage.vala:51-56`); bars auto-hide after 2000 ms of no pointer movement and the cursor becomes `none` (`:139,144`). CSS `player-page .raised.top-bar { background-color: alpha(@bg_color, 0.8) }` (`data/Application.css:65-67`).
- Player bottom controls (`Player/BottomBar.vala`, CSS node `mediacontrols`): play/pause button icon `media-playback-start-symbolic` / `media-playback-pause-symbolic`, tooltips "Play"/"Pause" (`:41-44,107-111`); then elapsed label, `Gtk.Scale` (`draw_value=false`, `can_focus=false`), duration label, settings `Gtk.MenuButton` icon `open-menu-symbolic`, `primary = true`, tooltip "Settings" with secondary markup "F10" via `Granite.TOOLTIP_SECONDARY_TEXT_MARKUP` (`:57-65`), playlist `Gtk.MenuButton` icon `view-list-symbolic` tooltip "Playlist" (`:48-53`); popovers open `direction = UP`. All icons verified. No button style classes set.

## 3. Navigation / sidebars
n/a (no sidebar). Navigation is `Adw.NavigationView` with pages Home (`WelcomePage.vala:42`), Library (`LibraryPage.vala:80`), Episodes (`EpisodesPage.vala:99`), plus the player page. The window `NavigationPage` enum is `WELCOME, LIBRARY, EPISODES` (`Window.vala:31`).

## 4. Layout metrics
Hard-coded px (code):
- Library item (both styles): `spacing = 12`, margins 12 on all four sides (`Library/LibraryItem.vala:116-123`); poster tile `width_request = POSTER_WIDTH = 300`, `height_request = POSTER_HEIGHT = 300*9/16 = 168` (int-cast of 168.75) (`Services/LibraryManager.vala:23-24`, used `LibraryItem.vala:91-92`); spinner 32 x 32 (`:86-87`); title label `max_width_chars = 0`, wrap, centered (`:62-65`).
- Episodes page: poster margins top/bottom/start 24, end 0 (`EpisodesPage.vala:51-54`); list margins 24 on all four sides (`:65-68`); poster size 300 x 168 (`:49-50`).
- Player settings popover grid: `column_spacing = 12`, `row_spacing = 6`, margins 6 (`Player/SettingsPopover.vala:56-63`); subtitle button box spacing 3 (`:35`).
- Playlist popover grid: `column_spacing = 12`, `row_spacing = 6`, margins 6 (`Player/PlaylistPopover.vala:54-61`); scrolled `min_content_height = 100`, `min_content_width = 260` (`:48-49`); max height = window default height - `HEIGHT_OFFSET` 300 (`:21,96`). Row box spacing 6 (`PlaylistItem.vala:45`).
- Preview popover: `Adw.Clamp` `maximum_size = 128`, VERTICAL (`PreviewPopover.vala:66-70`).
- `CONTROLS_HEIGHT = 32` constant (`src/Consts.vala:19`); usage not checked.
CSS (em, not rem) in `data/Application.css`: `gridview { padding: 1em }` (`:1-3`), `mediacontrols { padding: 1em; border-spacing: 0.5em }` (`:5-7,:22`), scale slider `min-width: 3px` (`:52`), preview popover margin `0.5em 1em` (`:76`), gradient to `alpha(black,0.1) 1.5em` (`:17-21`).
Recurring: 12 (spacing/margins, 7 occurrences), 6 (popover margins/row spacing, 11 occurrences), 24 (episodes, 7 occurrences).
No Granite.Box spacing enums.

## 5. Typography
- `Granite.STYLE_CLASS_TITLE_LABEL` in the header (above). Bold: `mediacontrols { font-weight: bold }` (`Application.css:23`); time labels `font-variant-numeric: tabular-nums` (`:34-36`).
- Item titles use default size; no `title-N`, `dim-label` or `h1-h4` classes (grep over `src/`: none).

## 6. Colours
All in `data/Application.css` (77 lines):
- Player page `background: black` (`:61-63`); preview popover `contents` `background: black`, shadows `0 0 0 1px alpha(black,0.05)`, `0 3px 4px alpha(black,0.15)`, `0 3px 3px -3px alpha(black,0.35)` (`:69-77`).
- Controls forced `color: white` with text/icon shadow `0 1px 3px alpha(black,0.4), 0 0 1em alpha(black,0.25)` (`:9-14,26-32`); scale trough `alpha(white,0.25)`, highlight `white`, slider transparent, hover `white`; slider transition `200ms cubic-bezier(0.4,0,0.2,1)` (`:38-59`).
- Granite classes: `STYLE_CLASS_VIEW` on Welcome box (`WelcomePage.vala:39`), `STYLE_CLASS_BACKGROUND` on grid/list views (`LibraryPage.vala:57`, `EpisodesPage.vala:72`), `STYLE_CLASS_CARD` + `STYLE_CLASS_ROUNDED` on library poster (`LibraryItem.vala:97-98`; resolves to `.card` shadow(2) and radius `rem(3px)`, `gtk-4.0/widgets/_cards.scss:6,29-31`), `STYLE_CLASS_CARD` on the episodes poster (`EpisodesPage.vala:57`), `STYLE_CLASS_MENU`/`STYLE_CLASS_MENUITEM` on hand-built popover rows (`LibraryItem.vala:45,56,70`; `PlaylistItem.vala:46`), `STYLE_CLASS_DESTRUCTIVE_ACTION` (below).
- No accent colours used directly.

## 7. Dialogs and menus
- `UnsupportedFileDialog : Granite.MessageDialog`: title "", primary "Unrecognized file format", secondary "Videos might not be able to play the file '%s'.", `ButtonsType.CANCEL`, icon `dialog-error`, extra button "Play Anyway" (ACCEPT) with class `destructive-action`, plus `show_error_details` text "Unable to play file at: %s\nThe file is not a video (\"%s\")." (`Widgets/UnsupportedFileDialog.vala:22-43`). Note: `.printf` is applied inside `_()` at `:26` (string is formatted before translation lookup).
- Open: `Gtk.FileDialog` title "Open", accept "_Open", filters "Video files" (`video/*`), "All files" (`Window.vala:318-337`, `run_open_file`).
- Subtitle picker: filter "Subtitle files" then "All files" (`SettingsPopover.vala:110-124`).
- Library context menu: `Gtk.Popover` (class `menu`) with flat-looking `menuitem` buttons "Move to Trash"; THUMBNAIL style also a separator and "Set Artwork"; popover `has_arrow=false`, `halign START`, `position BOTTOM`, opened on secondary-button release (`LibraryItem.vala:42-72,130-141`). Cover chooser filter "Image files" (`:168`).
- Toasts (`Granite.Toast`): "Video '%s' Removed." with default action "Restore" (not in sandbox) (`Window.vala:103-109`); "“%s” added to playlist"; plural "%u item added to playlist" / "%u items added to playlist" (`:140,143`).
- Settings popover labels: "Audio:", "Subtitles:", "External Subtitles:" (right aligned), combos, button label "None" (`SettingsPopover.vala:44-54,103`); defaults "Default", "Track %u", "None".
- Playlist popover buttons: `document-open-symbolic` "Open file"; `edit-delete-symbolic` "Clear Playlist"; repeat button "Repeat None / Repeat All / Repeat One" (`PlaylistPopover.vala:27-33,103-112`). Icons verified.

## 8. Empty states
- Welcome: `Granite.Placeholder` title "No Videos Open", description "Select a source to begin playing.", three action buttons via `append_button`: `document-open` "Open file" / "Open a saved file."; `media-playlist-repeat` "Replay last video" (becomes `media-playback-start` "Resume last video" when `last-stopped` != 0, `:97-104`), description = last video title; `folder-videos` "Browse Library" / "Watch a movie from your library" (hidden when library empty) (`WelcomePage.vala:26-34,51`).
- Library/episodes no results: `Granite.Placeholder`, title "No Results for “%s”", description "Try changing search terms.", icon `edit-find-symbolic` (`LibraryPage.vala:65-68,164`; `EpisodesPage.vala:80-84,160`).

## 9. Keyboard shortcuts
| Accel | Action | Cite |
|---|---|---|
| F, F11 | `win.action-fullscreen` | `Window.vala:56-57` |
| Ctrl+O | `win.action-open-file` | `:58` |
| Ctrl+Q | `win.action-quit` | `:59` |
| Ctrl+F | `win.action-search` (library/episodes only; else beep) | `:60`, `:193-200` |
| Ctrl+Z | `win.action-undo` (restore trashed video) | `:61` |
| Escape | unfullscreen, else destroy window | `Window.vala:229-235` |
| Space / P | play-pause (player page); on Home: resume last video | `:238-240,:272-273` |
| A / S | next audio track / next subtitle track | `:241-246` |
| Left / Right | seek -10 / +10 s (Shift: -1 / +1 s) | `:252-257` |
| Down / Up | seek -60 / +60 s (Shift: -5 / +5 s) | `:249-251,:258-260` |
| PgDn / PgUp | seek -600 / +600 s | `:261-266` |
| Ctrl+B | show library (Home only) | `:274-276` |
| F10 | tooltip text only | `BottomBar.vala:62-63` |
Key handling is on `key_released`, matched by hardware keycode (`:152`, `match_keycode` `:214`).

## 10. Settings
n/a: no preferences UI; persistence via GSettings keys listed in section 1.

## 11. Distinctive facts
- Header bar title is bold via `.title`; back button carries previous page title (Pantheon back-button pattern), unlike `Adw.NavigationView` defaults.
- Player controls are custom-styled white-on-video (`mediacontrols` node) with 1em/0.5em CSS padding: em, not the stylesheet's rem convention.
- Right-click on the player toggles play/pause; double-click toggles fullscreen (`PlayerPage.vala:80-97`).
- Popover context menus are hand-built boxes with `menu`/`menuitem` classes, not `Gio.Menu` (`LibraryItem.vala:42-56`).

- Welcome-screen buttons "Open file", "Replay last video", "Browse Library" are partly sentence case, whereas `tokens/typography.md:15` asks for Title Case on button text ("No Videos Open" matches it).
- `skills/actions-shortcuts/SKILL.md:21` lists `<Control>w` close; Videos binds Escape to destroy the window (`Window.vala:229-235`) and has no Ctrl+W.

Unverified: rendered widths of Granite.Placeholder action buttons; actual minimum window size (`Adw.NavigationView`/ToolbarView natural size); usage of `CONTROLS_HEIGHT`; `.menu`/`.menuitem` theme metrics for these hand-built popovers (not traced).

Resolved after this note was written: `title-1..4`, `dim-label`, `small-label` sizes come from Granite 7.9 `lib/Styles/_label.scss` (24pt/700, 18pt/300, 11pt, bold) and are tabulated in `tokens/theme-metrics.md`; any "unverified" about those classes above is superseded.
