# Audit: Music

> **App ID**: io.elementary.music · **Language**: Vala · **Source**: https://github.com/elementary/music
> **Audited commit**: `3ac3237` (2026-12-13, branch `main`) · **Version in meson.build**: 9.0.0 (`meson.build:4`)
> **Toolkit (verified from meson.build)**: GTK4 (`gtk4`, no version) + `granite-7` >= 7.6.0 (comment "Granite.Bin") + `libadwaita-1` >= 1.4.0 (`meson.build:22-27`)
> **Flatpak runtime (from manifest, if any)**: `io.elementary.Platform//9.1` (`io.elementary.music.yml:2-3`)
> **UI construction**: code-built (Vala), 0 .ui/.blp files

This is a *pattern-harvest* audit (see TEMPLATE.md). Citations are `path:line` at the audited commit.

## Toolkit & dependencies

`meson.build:22` `libadwaita-1 >= 1.4.0`, `:23` `granite-7 >= 7.6.0`, `:27` `gtk4`. The libadwaita dependency is used for exactly one widget: `Adw.ToolbarView` at `src/Views/QueueView.vala:112` (grep of `Adw\.` in `src/`). No `Adw.HeaderBar`, no `Adw.Application`, no `Adw.init`. `Granite.Bin` is the base of `QueueView`, `SearchBar` and `TrackRow` (`QueueView.vala:6`, `SearchBar.vala:6`, `TrackRow.vala:6`).

## Window architecture

A two-pane window with a *split header bar*: the window titlebar is replaced by an invisible grid (`MainWindow.vala:51-55`) and each pane draws its own `Gtk.HeaderBar` with one window-control group.

```
Music.MainWindow : Gtk.ApplicationWindow                (MainWindow.vala:6)
└── Gtk.Paned (horizontal)                               (:41)
    ├── start: QueueView : Granite.Bin                   (QueueView.vala:6)
    │   └── Gtk.WindowHandle > Gtk.Overlay { Adw.ToolbarView, Granite.Toast }   (:123-130)
    │       Adw.ToolbarView: top Gtk.HeaderBar (start Gtk.WindowControls, search revealer, shuffle/repeat) ;
    │                        content Gtk.Stack{ Placeholder | search Placeholder | ScrolledWindow(ListView) } ;
    │                        bottom Gtk.ActionBar (Open Files... / Clear Queue)   (:112-119)
    └── end: Gtk.WindowHandle > Gtk.Box { Gtk.HeaderBar (end Gtk.WindowControls), NowPlayingView }  (:33-39)
```

## Key patterns

### 1. Split header bar with `Gtk.WindowControls` + hidden titlebar
**Widgets**: `Gtk.HeaderBar` x2 (`show_title_buttons = false`), `Gtk.WindowControls (START/END)`, `Gtk.WindowHandle`, `Granite.STYLE_CLASS_DEFAULT_DECORATION`.
**Where**: `src/MainWindow.vala:15-23,51-55`, `src/Views/QueueView.vala:22,40-47`.
```vala
var end_header = new Gtk.HeaderBar () {
    show_title_buttons = false,
    title_widget = new Gtk.Label ("")
};
end_header.add_css_class (Granite.STYLE_CLASS_FLAT);
end_header.add_css_class (Granite.STYLE_CLASS_DEFAULT_DECORATION);
end_header.pack_end (end_window_controls);
```
Window-drag in the content area is restored with `Gtk.WindowHandle` (`MainWindow.vala:37`, `QueueView.vala:128`). The headerbar on the content side is deliberately empty/flat.
**When to copy it**: sidebar-style apps (Mail, Files-like) where the divider runs through the title bar.

### 2. Granite.Placeholder in a `Gtk.Stack` for empty queue and empty search
**Widgets**: two `Granite.Placeholder`s sharing a `Gtk.Stack` with the scrolled list.
**Where**: `src/Views/QueueView.vala:49-57,73-76`; reset on empty at `:157-162`.
```vala
queue_placeholder = new Granite.Placeholder (_("Queue is Empty")) {
    description = _("Audio files opened from Files will appear here"),
    icon = new ThemedIcon ("playlist-queue")
};

search_placeholder = new Granite.Placeholder ("") {
    description = _("Try changing search terms"),
    icon = new ThemedIcon ("edit-find-symbolic")
};
```
No action buttons on the empty state; the primary action ("Open Files...") is permanently available in the bottom `Gtk.ActionBar` (`:86-110`) and the whole pane is a `Gtk.DropTarget` for `Gdk.FileList` (`:78,116,139`).

### 3. Granite.Toast for non-fatal queue feedback (no undo)
**Where**: `src/Views/QueueView.vala:121-126` (toast overlaid on the pane), `:164-170` (invalid files), `:172-` (duplicates).
```vala
error_toast.title = ngettext (
    "%d invalid file was not added to the queue",
    "%d invalid files were not added to the queue",
    count).printf (count);
error_toast.send_notification ();
```
Plural-aware strings via `ngettext`; no `set_default_action`.

### 4. Granite.MessageDialog for async error paths, with `badge_icon`
**Widgets**: `Granite.MessageDialog (primary, secondary, ThemedIcon)` constructor + `badge_icon`, opened after a `Gtk.FileDialog` failure.
**Where**: `src/MainWindow.vala:101-128` (open), `src/PlaybackManager.vala:453-463` (save playlist). Dismissals are filtered first (`MainWindow.vala:113`).
```vala
var dialog = new Granite.MessageDialog (
    _("Couldn't add audio files"),
    e.message,
    new ThemedIcon ("document-open")
) {
    badge_icon = new ThemedIcon ("dialog-error"),
    modal = true,
    transient_for = this
};
dialog.present ();
dialog.response.connect (dialog.destroy);
```
Also shows the GTK4 file-chooser pattern: `Gtk.FileDialog` with `filters` as a `ListStore` of `Gtk.FileFilter` and `open_multiple.begin (...)` (`MainWindow.vala:73-101`). Note: the playlist-save dialog sets no `transient_for` (`PlaybackManager.vala:453-458`).
**When to copy it**: any error from a portal/file dialog; the `dialog.response.connect (dialog.destroy)` one-liner for single-button dialogs.

### 5. Animated "now playing" row indicator via icon-theme resource + CSS keyframes
**Widgets**: `Gtk.Spinner` used as an icon with class `play-indicator`, 19 SVGs registered in the gresource under `16x16/status/`.
**Where**: `src/Widgets/TrackRow.vala:40,48-49,89,152-156`; `data/music.gresource.xml:7-25`; `data/Application.css:52-89`.
```css
spinner.play-indicator:checked.playing {
    animation: playing 1.1s linear infinite;
    -gtk-icon-source: -gtk-icontheme("playback-playing-00-symbolic");
}
```
`spinning` = "this row is the current track"; the `playing` class toggles animated vs paused (`TrackRow.vala:151-156`).
**When to copy it**: media lists; the paused state uses `playback-paused-symbolic` (`Application.css:59-62`).

### 6. Dark style + theme forcing in `startup()`, window state via four GSettings keys
**Where**: `src/Application.vala:38-66`, `:94-107`.
```vala
gtk_settings.gtk_icon_theme_name = "elementary";
gtk_settings.gtk_theme_name = "io.elementary.stylesheet.orange";

gtk_settings.gtk_application_prefer_dark_theme = (
    granite_settings.prefers_color_scheme == DARK
);
```
The stylesheet name pins the orange accent; dark mode follows `Granite.Settings.prefers_color_scheme` (`Application.vala:51,57-65`). `Granite.init ()` is at `:41` right after `base.startup ()`. Window size/maximize are bound after `present ()` with the identical "very finicky" comment block as terminal (`:94-107`); `pane-position` is bound in `MainWindow.vala:57-58`. Queue contents persist in GSettings (`previous-queue`, `uri-last-played`) - `PlaybackManager.vala:368-379`, schema `data/music.gschema.xml:15,20`. `Application.css` is not loaded by app code - it is auto-loaded by Granite from the gresource base path (`granite-7.9/lib/StyleManager.vala:84-95`; resource listed `data/music.gresource.xml:4`).

### 7. Notification only when unfocused; MPRIS for media keys
**Where**: `src/PlaybackManager.vala:146-165`, `src/Application.vala:74-92,185-192`, `src/DBus/MprisPlayer.vala:7`.
```vala
if (
    !application.get_active_window ().is_active &&
    added_tracks > 0
) {
```
A plain `GLib.Notification` with `playlist-queue` icon and the fixed id `queue-files` replaces older notifications (`PlaybackManager.vala:153-162`); `X-GNOME-UsesNotifications=true` (`data/music.desktop.in`). Play/pause/next/previous/shuffle/clear/save are `app.` `SimpleAction`s with enabled state tracking the queue (`PlaybackManager.vala:65-94,334-340`), so the MPRIS object just forwards them.

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Application ID | `io.elementary.music`, flags `HANDLES_OPEN` | `src/Application.vala:26-27` |
| Window minimum size | none set (no `set_size_request`/`default_*` in `src/`) | grep |
| State saving | GSettings `io.elementary.music`: `repeat-mode`, `previous-queue`, `uri-last-played`, `window-height/width/maximized`, `pane-position` | `data/music.gschema.xml:10-42` |
| Header bar widgets & menu button icon | Two `Gtk.HeaderBar`s; shuffle (`media-playlist-shuffle-symbolic`), repeat, search revealer. **No menu button at all** (no `Gtk.MenuButton` in `src/`) | `QueueView.vala:24,40-47` |
| Notifications / badge / portals | `GLib.Notification` (`queue-files`); no badge; file access via `Gtk.FileDialog` (portal-capable) with `--filesystem=xdg-music:ro` | `PlaybackManager.vala:153-162`, `io.elementary.music.yml:12` |
| i18n | `GETTEXT_PACKAGE` = project name; `Intl.bindtextdomain` in `construct` | `meson.build:11,15`, `src/Application.vala:31-36` |
| Metainfo | `<developer id="org.elementaryos">`, `oars-1.1`, `<branding>` primary `#f37329` + light `#ffa154` + dark `#cc3b02`, screenshots with `environment="pantheon"` and `pantheon:dark`, `display_length >= 380` | `data/music.metainfo.xml.in:54,33,27-31,17-24` |
| .desktop | Name, Comment, Keywords, `SingleMainWindow=true`, `X-GNOME-UsesNotifications=true`, no `GenericName`/`Actions` | `data/music.desktop.in` |
| Icons | SVG 16/24/32/48/64/128 | `data/icons/` |

## Deviations & novel findings

- **No header-bar menu / hamburger**: every command is a visible button or accelerator (`Ctrl+F`, `Ctrl+Q`, `Ctrl+S`, `Ctrl+O`: `Application.vala:47-49`, `MainWindow.vala:65`). Row context menu is a `Gtk.PopoverMenu.from_model` with a single "Remove" item (`TrackRow.vala:116-124`) plus `Delete` binding (`:114`).
- `libadwaita-1 >= 1.4` is a dependency solely for `Adw.ToolbarView` (with `bottom_bar_style = RAISED`); `Application.css` restyles `toolbarview revealer.bottom-bar.raised` (`data/Application.css:6-19`) to match elementary look.
- Uses legacy `gtk_theme_name`/`gtk_application_prefer_dark_theme` rather than `Granite.StyleManager.color_scheme`.
- Uses `Gtk.Spinner` as a generic animated-icon holder - unusual but cheap.
- Not present: toast with undo, launcher badge/progress, `Granite.Settings` beyond color scheme, window min size.

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
