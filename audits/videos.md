# Audit: Videos

> **App ID**: io.elementary.videos · **Language**: Vala (namespace `Audience`) · **Source**: https://github.com/elementary/videos
> **Audited commit**: `8621e79` (2026-12-03, branch `main`) · **Version in meson.build**: 9.0.0 (`meson.build:4`)
> **Toolkit (verified from meson.build)**: GTK4 (`gtk4` >= 4.10) + `granite-7` >= 7.3.0 + `libadwaita-1` (no version) (`src/meson.build:39,44,45`)
> **Flatpak runtime (from manifest, if any)**: `io.elementary.Platform//9.1` (`io.elementary.videos.yml:2-3`)
> **UI construction**: code-built (Vala), 0 .ui/.blp files

This is a *pattern-harvest* audit (see TEMPLATE.md). Citations are `path:line` at the audited commit.

## Toolkit & dependencies

`src/meson.build:39` `granite-7`, `:44` `gtk4 >= 4.10`, `:45` `libadwaita-1`, plus GStreamer (`gstreamer-video-1.0` etc, `:40-43`). Adw is used only for navigation/layout; the window and header bars are plain GTK:

| Adw widget | Where |
|------------|-------|
| `Adw.NavigationView` | `src/Window.vala:24,84`; `push` at `:121`, `pop` at `:174` |
| `Adw.NavigationPage` (base class of every page) | `Widgets/WelcomePage.vala:18`, `Library/LibraryPage.vala:21`, `Library/EpisodesPage.vala:21`, `Player/PlayerPage.vala:28` |
| `Adw.ToolbarView` | `LibraryPage.vala:74`, `PlayerPage.vala:30,51` |
| `Adw.Clamp` | `Widgets/Player/PreviewPopover.vala:66` |

Not used: `Adw.HeaderBar`, `Adw.Application`, `Adw.init ()`, `Adw.StyleManager` (grep of `src/`). Granite 7.9 `Granite.init ()` does not call `Adw.init` either (`granite-7.9/lib/Init.vala:16-40`), yet the app works with Adw widgets.

## Window architecture

```
Audience.Window : Gtk.ApplicationWindow             (Window.vala:23)   titlebar = hidden Gtk.Grid (:94-96)
└── Gtk.Overlay                                      (:89)
    ├── child: Adw.NavigationView                    (:84)
    │   ├── WelcomePage : Adw.NavigationPage         (placeholder, WelcomePage.vala:26)
    │   ├── LibraryPage : Adw.NavigationPage  -> Adw.ToolbarView { top: Audience.HeaderBar, content: Gtk.Stack{grid | Placeholder} }
    │   ├── EpisodesPage: Adw.NavigationPage
    │   └── PlayerPage  : Adw.NavigationPage  -> Adw.ToolbarView { top: HeaderBar (RAISED, content extends under bars), bottom: BottomBar }
    └── overlay: Granite.Toast app_notification      (:87, :92)
```

## Key patterns

### 1. Per-page header: a `Gtk.Box` wrapper around `Gtk.HeaderBar` that binds to the Adw page
**Widgets**: `Gtk.HeaderBar`, `Granite.STYLE_CLASS_BACK_BUTTON`, `Granite.STYLE_CLASS_FLAT`, `Adw.NavigationPage`/`Adw.NavigationView` ancestors.
**Where**: `src/Widgets/HeaderBar.vala:8-73`. The window hides its own titlebar (`Window.vala:94-96`) so each page owns a header bar. The back button is a labelled `Gtk.Button` whose label is the previous page's title (`HeaderBar.vala:58-61`), the title label is bound to the page title (`:56`).
```vala
header_bar = new Gtk.HeaderBar () {
    show_title_buttons = true,
    title_widget = title_label,
    hexpand = true
};
header_bar.pack_start (navigation_button);
header_bar.pack_end (unfullscreen_button);
header_bar.add_css_class (Granite.STYLE_CLASS_FLAT);
```
**When to copy it**: multi-page Adw.NavigationView apps that want the elementary "back button with previous page name". Note it uses the deprecated `get_style_context ().add_class (...)` for the back button (`HeaderBar.vala:31`).

### 2. Granite.Placeholder as welcome page, with `append_button`
**Widgets**: `Granite.Placeholder`, `append_button (Icon, label, description)`.
**Where**: `src/Widgets/WelcomePage.vala:26-34`. Search-empty states use the same widget with `icon`/`description` set (`LibraryPage.vala:65-68`, `EpisodesPage.vala:80-83`) and the title is updated per query (`LibraryPage.vala:164`).
```vala
var placeholder = new Granite.Placeholder (_("No Videos Open")) {
    description = _("Select a source to begin playing."),
    hexpand = true,
    vexpand = true
};

var open_button = placeholder.append_button (new ThemedIcon ("document-open"), _("Open file"), _("Open a saved file."));
```
Placeholder members verified at `granite-7.9/lib/Widgets/Placeholder.vala:27,32,37,125`. The "replay" button's labels are updated by reaching into `replay_button.child` as a `Gtk.Grid` (`WelcomePage.vala:44-48`, commented "A hacky way") - fragile, do not copy that part.
**When to copy it**: first-run / no-content / no-results.

### 3. Granite.Toast with an Undo-style action, wired to an app action
**Widgets**: `Granite.Toast` in a `Gtk.Overlay`, `set_default_action`, `send_notification`.
**Where**: `src/Window.vala:87-92` (setup), `:102-116` (trash toast with "Restore"), `:136-145` (plain toast, `set_default_action (null)`), `:203-209` (`action_undo`, bound to `<Control>Z` at `:61`).
```vala
app_notification.title = _("Video '%s' Removed.").printf (item.title);
if (!is_sandboxed ()) {
    app_notification.set_default_action (_("Restore"));

    app_notification.default_action.disconnect (action_undo);
    app_notification.default_action.connect (action_undo);
}
app_notification.send_notification ();
```
The undo is omitted entirely in a flatpak sandbox because the trash is not reachable (comment `Window.vala:105-107`; `is_sandboxed` at `Utils.vala:75`). Disconnect-then-connect avoids stacking handlers across toasts.
**When to copy it**: any reversible destructive action; always reset the action (`null`) for non-undo toasts.

### 4. Granite.MessageDialog subclass with response handler (GTK4: present + response + destroy)
**Where**: `src/Widgets/UnsupportedFileDialog.vala:18-44`; use `src/Services/PlaybackManager.vala:187-203`.
```vala
unsupported_file_dialog.present ();

unsupported_file_dialog.response.connect (type => {
    if (type == Gtk.ResponseType.CANCEL) {
        // Play next video if available or else go to welcome page
        if (!next ()) {
            ended ();
        }
    }

    unsupported_file_dialog.destroy ();
});
```
Construction passes `buttons: Gtk.ButtonsType.CANCEL`, `image_icon: new ThemedIcon ("dialog-error")`, `transient_for` = active window and `title: ""` via `Object (...)` (`:23-32`); the risky action gets `Granite.STYLE_CLASS_DESTRUCTIVE_ACTION` (`:37`) and details go into `show_error_details` (`:43`). Note terminal uses the newer `Granite.CssClass.DESTRUCTIVE` for the same purpose.

### 5. Styling: Application.css auto-loaded by Granite, plus forced stylesheet name
**Where**: `data/videos.gresource.xml:3-4` (prefix `/io/elementary/videos`, file `Application.css`). There is no `CssProvider` in `src/`; Granite 7.9 loads `<resource_base_path>/Application.css` itself (`granite-7.9/lib/StyleManager.vala:84-95`). The CSS styles `mediacontrols` and `gridview` (`data/Application.css:1-12`). Dark mode:
```vala
if (!gtk_settings.gtk_theme_name.has_prefix ("io.elementary")) {
    gtk_settings.gtk_theme_name = "io.elementary.stylesheet.blueberry";
}

granite_settings.notify["prefers-color-scheme"].connect (() =>
    gtk_settings.gtk_application_prefer_dark_theme = granite_settings.prefers_color_scheme == DARK
);
```
(`Application.vala:73-81`, preceded by `gtk_icon_theme_name = "elementary"` at `:71`; `Granite.init ()` at `:66` inside `startup ()`). This is the pre-`Granite.StyleManager` idiom - still present at this commit.

### 6. MPRIS + inhibit instead of media-key code
**Where**: `src/Application.vala:101-108` (`Bus.own_name` for `org.mpris.MediaPlayer2.io.elementary.videos`), `:149-156` (registers `MprisRoot` + `MprisPlayer` on `/org/mpris/MediaPlayer2`), `src/DBus/MprisPlayer.vala:6`. Play/next/previous are `app.` actions (`Application.vala:33-37`). While playing, `Gtk.Application.inhibit` blocks idle+suspend (`PlaybackManager.vala:149-153`). No `Granite.Services.Application`, notification, or portal is used.
```vala
inhibit_token = default_application.inhibit (
    default_application.active_window,
    Gtk.ApplicationInhibitFlags.IDLE | Gtk.ApplicationInhibitFlags.SUSPEND,
    _("A video is playing")
);
```
**When to copy it**: any media app; Granite.Settings is read only for color scheme (`Application.vala:68`), not for any media-key feature.

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Application ID | `io.elementary.videos` | `src/Application.vala:47` |
| Window minimum size | none set; default 1000x680 | `src/Window.vala:74` |
| State saving | GSettings `io.elementary.videos` (repeat-mode, last-played-videos, current-video, last-stopped, last-folder, autoqueue-next ...) - no window size/maximized keys | `data/io.elementary.videos.gschema.xml:9-44` |
| Header bar widgets & menu button icon | `Gtk.HeaderBar` (back, title, unfullscreen); settings `Gtk.MenuButton` `open-menu-symbolic` lives in the bottom bar (primary, tooltip F10), playlist button `view-list-symbolic` | `Widgets/HeaderBar.vala:41-48`, `Widgets/Player/BottomBar.vala:57-66,48-53` |
| Notifications / badge / portals | Granite.Toast only; no GNotification, no badge, no portals; thumbnailer over D-Bus | `Window.vala:87`, `io.elementary.videos.yml:22` |
| Flatpak finish-args | wayland, fallback-x11, pulseaudio, dri, ipc, `xdg-videos`, `xdg-cache/thumbnails`; bundles `gst-plugin-gtk4` via cargo | `io.elementary.videos.yml:12-22,55` |
| i18n | `GETTEXT_PACKAGE` = project name; also manual `Intl.bindtextdomain` in `construct` | `meson.build:11,15`, `src/Application.vala:43-46` |
| Metainfo | `<developer id="org.elementaryos">`, `oars-1.1` (empty), `<branding>` primary `#2b63a0` + legacy `x-appcenter-color-primary`, 2 screenshots (URLs still pinned to tag 8.0.0), releases | `data/videos.metainfo.xml.in:50,38,31-36,22-29,57` |
| .desktop | Name, GenericName=Video Player, Comment, long MimeType list; no Keywords, no Actions | `data/io.elementary.videos.desktop.in:3-12` |
| Icons | scalable SVG at 16/24/32/48/64/128 | `data/icons/` |

## Deviations & novel findings

- Uses `Adw.NavigationView` but not `Adw.HeaderBar`: a hand-built `Gtk.HeaderBar` wrapper per page (`HeaderBar.vala`), with the window titlebar replaced by an invisible `Gtk.Grid` (`Window.vala:94-96`).
- `Adw` is never initialised in code (no `Adw.init`, no `Adw.Application`), unlike terminal (`terminal/src/Application.vala:314`).
- Legacy theme forcing (`gtk_theme_name = "io.elementary.stylesheet.blueberry"`, `Application.vala:73-75`) and `gtk_application_prefer_dark_theme` instead of `Granite.StyleManager.color_scheme`.
- The settings menu button is in the auto-hiding bottom bar, not in the header (video player overlay design).
- No window-size state saving; the library page starts a scan on construct (`LibraryPage.vala:96`, `manager.begin_scan ()`).
- `save_playlist` respects `org.gnome.desktop.privacy` `remember-recent-files`/`remember-app-usage` (`PlaybackManager.vala:266-268`) - a privacy gate pattern also used by terminal via `Granite.Services.System.history_is_enabled ()`.

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
