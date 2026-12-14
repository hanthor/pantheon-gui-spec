# Audit: Camera

> **App ID**: io.elementary.camera · **Language**: Vala · **Source**: https://github.com/elementary/camera
> **Audited commit**: `fa39b20` (2026-12-03, branch `main`) · **Version in meson.build**: 9.0.0 (`meson.build:4`)
> **Toolkit (verified from meson.build)**: GTK4 (`gtk4`, no version) + `granite-7` >= 7.2.0 + GStreamer + `libcanberra`; **no libadwaita** (`meson.build:36-46`)
> **Flatpak runtime (from manifest, if any)**: `io.elementary.Platform//9.1` (`io.elementary.camera.yml:2-3`)
> **UI construction**: code-built (Vala), 0 .ui/.blp files

This is a *pattern-harvest* audit (see TEMPLATE.md). Citations are `path:line` at the audited commit.

## Toolkit & dependencies

Pure GTK4 + Granite. `meson.build:37-45` lists `gstreamer-1.0`, `gstreamer-pbutils-1.0`, `gee-0.8`, `gio-2.0`, `glib-2.0`, `granite-7 >= 7.2.0`, `gtk4`, `libcanberra`. There is no `libadwaita-1` and no `Adw.` identifier anywhere in `src/` (grep). No `libportal`/`Xdp` either, and no portal D-Bus code: camera access is direct V4L2 through GStreamer (`CameraView.vala:24` `v4l2src`; `:297`), so the manifest needs `--device=all` (`io.elementary.camera.yml:21`). The preview sink is `gtk4paintablesink` (`CameraView.vala:248`), built from `gst-plugins-rs` in the flatpak (cargo-c + `rust-stable` extension, `io.elementary.camera.yml:7,11`).

## Window architecture

```
Camera.MainWindow : Gtk.ApplicationWindow          (MainWindow.vala:22)
├── titlebar = construct_headerbar ()               (MainWindow.vala:98, :113-281)
│   Gtk.HeaderBar  title_widget = linked_box { take_button , camera-menu Revealer>MenuButton }  (:254-260)
│       pack_start: TimerButton ; pack_end: menu_button, Gtk.Separator, Granite.ModeSwitch      (:262-265)
└── child: Gtk.WindowHandle > Gtk.Overlay            (:93-97)
    ├── child: Widgets.CameraView : Gtk.Box          (CameraView.vala:23)
    │   └── Gtk.Stack { status_box(spinner+label) | Granite.Placeholder | Gtk.Picture(gtk4paintablesink) }  (:101-103)
    └── overlays: Granite.Toast "Saved to Videos" (+View File), Granite.Toast "Recording failed"  (:70,85,90-91)
```

## Key patterns

### 1. Photo/video header: destructive-styled round take button, ModeSwitch, F10 settings popover
**Widgets**: `Gtk.HeaderBar`, `Granite.ModeSwitch.from_icon_name`, `Granite.STYLE_CLASS_DESTRUCTIVE_ACTION`, `Gtk.MenuButton` + `Gtk.Popover`, `Granite.SwitchModelButton`, `Gtk.Scale`.
**Where**: `src/MainWindow.vala:131-142` (take button + mode switch), `:162-165` (mirror switch), `:225-233` (menu button), `:258-265` (header assembly). Pill shape from `data/Application.css:1-17` (`.take-button`, `.camera-menu`).
```vala
menu_button = new Gtk.MenuButton () {
    icon_name = "open-menu-symbolic",
    popover = popover,
    primary = true,
    tooltip_markup = ("%s\n" + Granite.TOOLTIP_SECONDARY_TEXT_MARKUP).printf (
        _("Settings"),
        "F10"
    )
};
```
`open-menu-symbolic` is the (gear, in the elementary icon theme) settings button; the popover is a hand-built `Gtk.Grid` (`MainWindow.vala:214-223`), not a `Menu` model, containing brightness/contrast `Gtk.Scale`s with a centre `add_mark` (`:172-190`). The take button gets action `win.take_photo` or `win.record` depending on the mode switch (`:143-155`).
**When to copy it**: capture-style apps; note `primary = true` + F10 tooltip convention (also in videos/tasks).

### 2. Multi-camera menu fused to the take button
**Widgets**: second `Gtk.MenuButton` with a `GLib.Menu`, `Gtk.Revealer` (SLIDE_RIGHT), CSS classes `camera-menu` / `multiple`.
**Where**: `src/MainWindow.vala:235-257` (build), `:328-340` (`add_camera_option` appends `win.change_camera('<name>')` items), `:361-367` (reveal + toggle `multiple` class on the take button); CSS `data/Application.css:5-17`.
```vala
camera_options = new Menu ();
var camera_menu_button = new Gtk.MenuButton () {
    menu_model = camera_options
};
camera_menu_button.popover.has_arrow = false;

var menubutton_child = camera_menu_button.get_first_child ();
menubutton_child.add_css_class (Granite.STYLE_CLASS_DESTRUCTIVE_ACTION);
```
It reaches into the MenuButton's first child to restyle the internal toggle button (`:242-245`) - a GTK4 workaround, fragile across GTK versions. The stale comment at `:112` still refers to "Camera.Widgets.HeaderBar".

### 3. Granite.Toast with a real action ("View File") driven by `set_data`
**Where**: `src/MainWindow.vala:70-91,100-107`.
```vala
var recording_finished_toast = new Granite.Toast (_("Saved to Videos"));
recording_finished_toast.set_default_action (_("View File"));
recording_finished_toast.set_data ("location", "");
recording_finished_toast.default_action.connect (() => {
```
The action opens the parent folder in the file manager using `get_display ().get_app_launch_context ()` + `AppInfo.launch_default_for_uri` (`:77-79`). Two toasts are overlaid: success and failure (`:85`), each triggered by `send_notification ()` (`:102,105`). Photos are written to `~/Pictures/Webcam` and videos to `~/Videos/Webcam` (`src/Utils.vala:53-57`), hence the manifest `xdg-pictures`/`xdg-videos` (`io.elementary.camera.yml:13-14`) - no file-chooser portal.
**When to copy it**: "saved -> reveal in Files" feedback; for a different pattern with Undo see videos (`videos/src/Window.vala:102-116`).

### 4. Granite.Placeholder as the "no device" empty state, shown after a delay
**Where**: `src/Widgets/CameraView.vala:29,90-92,101-103`; timer `:113-119` (`init_device_timeout_id`, 2 s).
```vala
no_device_view = new Granite.Placeholder (_("No Supported Camera Found")) {
    description = _("Connect a webcam or other supported video device to take photos and video.")
};
```
No icon and no action button on the placeholder. A header disabled-state accompanies it: `enable_header (false)` makes the take button, mode switch, menu and timer insensitive (`MainWindow.vala:279,321-326`).

### 5. Granite.MessageDialog for a pipeline error (present + response.connect destroy)
**Where**: `src/Widgets/CameraView.vala:263-270`.
```vala
var dialog = new Granite.MessageDialog.with_image_from_icon_name (
    _("Unable To View Camera"),
    e.message,
    "dialog-error"
);
dialog.present ();
dialog.response.connect (dialog.destroy);
```
No `transient_for`, no explicit buttons (relies on the dialog default). The comment above it (`:261-262`) explains it deliberately avoids `no_device_view` because another camera may be selectable.

### 6. Timer button as a cycling toggle persisted in GSettings
**Where**: `src/Widgets/TimerButton.vala:12-73`; schema `data/io.elementary.camera.gschema.xml:13` (`delay` enum).
```vala
clicked.connect (() => {
    delay = delay.next ();
    Camera.Application.settings.set_enum ("delay", delay);
    label_widget.label = delay.to_string ();
});
```
Flat `Gtk.Button` (`has_frame = false`) with `timer-symbolic` + label; a countdown is shown in the take button's label (`MainWindow.vala:371-385`); recording time via `Granite.DateTime.seconds_to_time` (`:393,397`). Custom symbolic icons ship in the gresource (`data/io.elementary.camera.gresource.xml:5-9`), including `color-contrast-symbolic` aliased from `object-inverse-symbolic.svg`.

### 7. Startup: Granite.init + prefer-dark; window state with the same bind recipe
**Where**: `src/Application.vala:29-49,51-71`.
```vala
gtk_settings.gtk_application_prefer_dark_theme =
    granite_settings.prefers_color_scheme == DARK;

granite_settings.notify["prefers-color-scheme"].connect (() => {
    gtk_settings.gtk_application_prefer_dark_theme =
        granite_settings.prefers_color_scheme == DARK;
});
```
`Granite.init ()` is the first call after `base.startup ()` (`:31`); `Application.css` is the gresource-base-path file picked up by Granite (`data/io.elementary.camera.gresource.xml:3-4`, `granite-7.9/lib/StyleManager.vala:84-95`). Shutter sound is played with libcanberra event `camera-shutter` (`CameraView.vala:427-440`, triggered at `:313`).

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Application ID | `io.elementary.camera`, `FLAGS_NONE` | `src/Application.vala:13-14` |
| Window minimum size | none set (only `width_request` on take button = 54 and popover = 250) | `src/MainWindow.vala:134,215` |
| State saving | GSettings `io.elementary.camera.settings`: `delay`, `mode`, `window-height/width/maximized` | `data/io.elementary.camera.gschema.xml:13-33`, `src/Application.vala:60-67` |
| Header bar widgets & menu button icon | `Gtk.HeaderBar`; `open-menu-symbolic` primary MenuButton, tooltip "Settings" + F10 | `src/MainWindow.vala:225-233` |
| Notifications / badge / portals | none of GNotification / badge / portals; in-app `Granite.Toast`s; sound via libcanberra | `src/MainWindow.vala:70,85`, `CameraView.vala:427` |
| Flatpak finish-args | `xdg-pictures`, `xdg-videos`, ipc, wayland/fallback-x11, pulseaudio, dri, `--device=all`, `GST_PLUGIN_PATH_1_0` | `io.elementary.camera.yml:13-23` |
| i18n | `GETTEXT_PACKAGE` via global args; `Intl.bindtextdomain` in `construct` | `meson.build:10`, `src/Application.vala:21-24` |
| Metainfo | `<developer id="org.elementaryos">`, `oars-1.1`, one screenshot (tag 9.0.0 URL), **no `<branding>`**, releases | `data/camera.metainfo.xml.in:34,22,18,41` |
| .desktop | Name, GenericName=Photo Booth, Comment, Keywords, Categories `GNOME;AudioVideo;`; no Actions | `data/io.elementary.camera.desktop.in:1-11` |

## Deviations & novel findings

- Smallest dependency set of the family: no libadwaita, no libportal. Direct `/dev` access instead of the Camera portal (`--device=all`) is a notable deviation from sandbox best practice.
- No metainfo `<branding>` colour despite being a GTK4/granite-7 app.
- Uses `Granite.Placeholder` without an icon (contrast videos/music which set `icon`).
- Take button uses `STYLE_CLASS_DESTRUCTIVE_ACTION` (red) as a record/capture affordance, not for destruction (`MainWindow.vala:137`).
- `Gtk.HeaderBar` assigned via `titlebar =` (`MainWindow.vala:98`) - the classic GTK header, as opposed to `Adw.ToolbarView`.

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
