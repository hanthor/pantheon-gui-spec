# Core app: Music
> App ID `io.elementary.music` (`src/Application.vala:26`) · Repo github.com/elementary/music · Commit `3ac3237721272ee305ddd2d61b02684a9ea6127f` (2026-12-13) · Toolkit: **GTK4** (meson.build:27 `gtk4`, :23 `granite-7 >= 7.6.0`) ·
> Audit: `audits/music.md` (not repeated here)

Paths are relative to the music repo at that commit. Theme numbers cite `stylesheet-8.2.2/src/gtk-4.0/...` and `granite-7.9/lib/...`. All items are [GTK4]; no GTK3 code exists.

## 1. Window
- Default size 650 x 475, from GSettings keys `window-width` default 650 and `window-height` default 475 (`data/music.gschema.xml:26-32`; bound to `default-width/height` at `src/Application.vala:100-101`).
- Minimum size: no `set_size_request` on the window (grep of `size_request` finds only `NowPlayingView.vala:11-12`). Paned has `shrink_start_child=false`, `shrink_end_child=false` (`MainWindow.vala:45-46`), so the queue pane and now-playing pane set the floor.
- Cover picture `width_request=128`, `height_request=128` (`Views/NowPlayingView.vala:11-12`).
- Paned position default 370 (`data/music.gschema.xml:42-43`, bound `MainWindow.vala:58`); `resize_end_child=false` (`:44`).
- Titlebar: none; `set_titlebar (new Gtk.Grid () {visible=false})` (`MainWindow.vala:52-55`). Each pane carries its own `Gtk.HeaderBar` (split header bar).
- Single window: `activate` presents `active_window` if present (`Application.vala:69-72`).
- Windows are created with `title = _("Music")` (`Application.vala:88`).

## 2. Header bar
Both bars: `show_title_buttons = false`, window controls added as `Gtk.WindowControls` (`MainWindow.vala:15-23`, `QueueView.vala:22,41,45`).
- [GTK4] Start pane bar (`QueueView.vala:40-47`): start = `WindowControls(START)`; title_widget = search revealer holding `Gtk.SearchEntry` (`:33-43`, `Widgets/SearchBar.vala:35-37`); end = shuffle button then repeat button (pack_end order: repeat is inner, shuffle outer, `:46-47`). Class `Granite.STYLE_CLASS_DEFAULT_DECORATION` = `default-decoration` (`:44`; `granite-7.9/lib/Constants.vala:50`).
- [GTK4] End pane bar (`MainWindow.vala:17-23`): empty `Gtk.Label ("")` title, end = `WindowControls(END)`; classes `flat`, `default-decoration`.
- Search entry placeholder: "Search titles in queue" (`SearchBar.vala:36`); revealed only when queue has items (`QueueView.vala:37-39`).
- Shuffle: icon `media-playlist-shuffle-symbolic`, tooltip "Shuffle", action `app.action-shuffle`, no accel in tooltip (`QueueView.vala:24-27`). Icon exists in `icon-names.txt` (count 1).
- Repeat cycles disabled/all/one (`QueueView.vala:180-187`): `media-playlist-repeat-disabled-symbolic` "Repeat None"; `media-playlist-repeat-symbolic` "Repeat All"; `media-playlist-repeat-song-symbolic` "Repeat One" (`:228-239`). All three verified in `icon-names.txt`.
- Header buttons carry no style class (default, not flat via a class; `flat` is only applied to the end bar itself). No `Granite.markup_accel_tooltip` anywhere in `src/` (grep: 0).
- Bar padding from the theme: `.csd headerbar` 6px as `rem(6px)` (`gtk-4.0/widgets/_headerbars.scss:70`); `default-decoration` 3px as `rem(3px)` (`:88`).

## 3. Navigation / sidebars
n/a: no sidebar. The window is a `Gtk.Paned` (queue | now playing) (`MainWindow.vala:41-47`). Queue is a `Gtk.ListView` with `Gtk.SingleSelection`, `single_click_activate = true` (`QueueView.vala:59-67`). Bottom bar is a `Gtk.ActionBar` in an `Adw.ToolbarView` with `bottom_bar_style = RAISED` (`:108-115`).

## 4. Layout metrics
Hard-coded px (all in code; no `.ui`/`.blp`):
- Now-playing container margins: top 12, end 12, bottom 24, start 12 (`MainWindow.vala:26-29`).
- NowPlayingView: `spacing = 24` (`NowPlayingView.vala:89`); controls grid `column_spacing = 12`, `row_spacing = 24` (`:77-78`); transport icons `pixel_size = 24` x3 (`:42,54,65`).
- Aspect frame: `Gtk.AspectFrame (0.5, 1.0, 1, false)` square art, bottom-aligned (`:16`).
- SeekBar: `spacing = 6` (`Widgets/SeekBar.vala:77`); scale `0..1` step 0.1, `draw_value=false`, class `accent` (`:70-75`).
- TrackRow grid: `column_spacing = 12`, margin top 6 / start 12 / end 12 / bottom 6 (`Widgets/TrackRow.vala:75-80`); cover `pixel_size = 32` (`:52`); play indicator `min-width: 16px` (`data/Application.css:55`).
- ActionBar padding `6px` (`data/Application.css:20`).
- Granite spacing enums: none. Recurring values: 12 (7 occurrences: MainWindow x3, NowPlaying column_spacing, TrackRow x3 incl. column_spacing), 24 (3), 6 (4).

## 5. Typography
- Track title in now-playing: `Granite.STYLE_CLASS_H3_LABEL` = `title-3` (`NowPlayingView.vala:23`; `Constants.vala:80`). The stylesheet defines no `.title-3` (grep of `gtk-4.0/_typography.scss`: no match), so the size comes from libadwaita: unverified.
- Artist in row: `dim-label` + `small-label` (`TrackRow.vala:71-72`); `.small-label` = `font-size: 0.85em` (`gtk-4.0/_typography.scss:8-11`); `.dim-label` = `opacity: 0.75` (`:120-123`).
- Times use Pango markup `<span font-features='tnum'>` (`SeekBar.vala:22,42,97`); placeholder "--:--" (`:61,64`).
- Titles/artist labels `ellipsize = MIDDLE` (`NowPlayingView.vala:21,26`, `TrackRow.vala:61,67`). No hard-coded `font-size`/`weight`.

## 6. Colours
`data/Application.css` (89 lines) uses:
- `@highlight_color` at alpha 0.1/0.15/0 for a 170deg gradient on the `album` node (`:23-39`); `@base_color` fill (`:41-44`); icon `audio-x-generic-symbolic` at `background-size: cover, 50%, cover` (`:40,46`); `color: alpha(@insensitive_fg_color, 0.75)` (`:49`).
- Raised bottom bar: `box-shadow: 0 -1px alpha(@highlight_color, 0.2)`, `alpha(black, 0.01)`, gradient `@borders 1px, alpha(black,0.07) 1px, transparent 3px`, `mix(@text_color, @insensitive_bg_color, 0.15)` (`:6-17`).
- Play indicator `color: @accent_color` (`:54`); animation `1.1s linear infinite` over 18 frames `playback-playing-00..17-symbolic` (`:64-88`), shipped by the app itself via gresource (`data/music.gresource.xml:6-13`), so those names are not in `icon-names.txt` (count 0).
- Granite classes: `STYLE_CLASS_CARD` + `STYLE_CLASS_ROUNDED` on cover art (`Widgets/AlbumImage.vala:18-19`), resolved to `.card` shadow(2) and `.rounded` radius `rem(3px)` (`gtk-4.0/widgets/_cards.scss:6-31`); `STYLE_CLASS_VIEW` on the queue (`QueueView.vala:117`); `STYLE_CLASS_ACCENT` on the scale (`SeekBar.vala:75`); `STYLE_CLASS_FLAT` (`:90,104`); `STYLE_CLASS_DIM_LABEL`, `STYLE_CLASS_SMALL_LABEL`, `STYLE_CLASS_H3_LABEL` (above).
- Theme forced in app: `gtk_theme_name = "io.elementary.stylesheet.orange"`, icon theme `elementary` (`Application.vala:54-55`).

## 7. Dialogs and menus
- Error dialog: `Granite.MessageDialog` primary "Couldn't add audio files", secondary = `e.message`, icon `document-open` with badge `dialog-error`, modal, transient (`MainWindow.vala:117-125`). Second: primary "Could not save playlist", icon `audio-x-playlist` (verified), badge `dialog-error`, modal (`PlaybackManager.vala:453-460`). No custom buttons added; `response` destroys.
- Open: `Gtk.FileDialog`, title "Open audio files", accept "Open", filters "All files", "Music files" (default), "Playlist files" (`MainWindow.vala:73-98`).
- Save: title "Save queue to playlist", accept "Save", initial name "New Playlist.m3u" (`PlaybackManager.vala:430-437`).
- Row context menu: `Gtk.PopoverMenu` with one item "Remove" (`trackrow.remove`), `has_arrow=false`, `halign START`, position BOTTOM; bound to Delete key (`TrackRow.vala:114-124`); right-click and long-press open it (`:126-139`).
- Toast: `Granite.Toast`; strings "%d invalid file was not added to the queue" / plural, "%d file was already in the queue and was not re-added" / plural (`QueueView.vala:121,165-176`).
- Bottom bar buttons (flat): "Open Files…" with `document-open-symbolic` at start; "Clear Queue" with `edit-clear-all-symbolic` at end (`:80-110`). Both icons verified.

## 8. Empty states
- Queue empty: `Granite.Placeholder` title "Queue is Empty", description "Audio files opened from Files will appear here", icon `playlist-queue`, no buttons (`QueueView.vala:49-52`).
- No search results: `Granite.Placeholder` title "No Results for “%s”" (set at `:215`), description "Try changing search terms", icon `edit-find-symbolic` (`:54-57`).
- Idle now-playing: title "Music", artist "Not playing" (`NowPlayingView.vala:20,25`).

## 9. Keyboard shortcuts
| Accel | Action | Cite |
|---|---|---|
| Ctrl+O | `win.action-open` | `MainWindow.vala:65` |
| Ctrl+F | `app.action-find` | `Application.vala:47` |
| Ctrl+Q | `app.action-quit` | `:48` |
| Ctrl+S | `app.action-save-to-playlist` | `:49` |
| Delete | `trackrow.remove` (on row) | `TrackRow.vala:114` |
No accelerators for play/pause/next/previous/shuffle in `Application.vala` (grep `set_accels_for_action`: 4 total).

## 10. Settings
n/a: no preferences UI. GSettings keys: repeat-mode, previous-queue, uri-last-played, window-*, pane-position (`data/music.gschema.xml`).

## 11. Distinctive facts
- Split headerbar with `Gtk.WindowControls` on both panes and an invisible `Gtk.Grid` titlebar (`MainWindow.vala:51-55`); no `Adw.HeaderBar`.
- Transport buttons use class `image-button` with a 24px `Gtk.Image` child (`NowPlayingView.vala:51,62,74`), not `circular` or `flat`; Play has no initial tooltip until action state changes (`:57-62`).
- Header buttons lack accelerator text in tooltips ("Shuffle", "Repeat None"), unlike Granite's `markup_accel_tooltip` pattern.

- Play/pause, next, previous and shuffle have no accelerators (`Application.vala:47-49` sets only find, quit, save-to-playlist), while `skills/actions-shortcuts/SKILL.md:21` lists the conventional set; Ctrl+S saves the queue to a playlist (explicit saving exists).

Unverified: libadwaita `.title-3` size; rendered header bar height; actual minimum window size; whether the app's local `playback-*` icons appear in the 9.1 runtime icon theme; `Granite.Placeholder`/`Granite.Toast`/`Granite.MessageDialog` internal metrics (granite-7.9 `lib/Widgets` not read here).

Resolved after this note was written: `title-1..4`, `dim-label`, `small-label` sizes come from Granite 7.9 `lib/Styles/_label.scss` (24pt/700, 18pt/300, 11pt, bold) and are tabulated in `tokens/theme-metrics.md`; any "unverified" about those classes above is superseded.
