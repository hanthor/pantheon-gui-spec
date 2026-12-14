# Audit: Screenshot (screenshot-tool)

> **App ID**: io.elementary.screenshot · **Language**: Vala · **Source**: https://github.com/elementary/screenshot (clone dir `screenshot-tool`)
> **Audited commit**: `7fdb2fb` (2026-11-21, branch `main`) · **Version in meson.build**: 9.0.0 (`meson.build:4`)
> **Toolkit (verified from meson.build)**: GTK4 (`gtk4` >= 4.10) + `granite-7` >= 7.0.0 + `libportal`; **no libadwaita, no libportal-gtk4** (`meson.build:41-47`)
> **Flatpak runtime (from manifest, if any)**: `io.elementary.Platform//9.1` (`io.elementary.screenshot.yml:2-3`)
> **UI construction**: code-built (Vala), 0 .ui/.blp files. No main window at all.

This is a *pattern-harvest* audit (see TEMPLATE.md). Citations are `path:line` at the audited commit.

## Toolkit & dependencies

`meson.build:41-48`: `gdk-pixbuf-2.0`, `glib-2.0`, `gobject-2.0`, `gtk4 >= 4.10`, `granite-7 >= 7.0.0`, `libportal`, `posix`. Only five source files (`meson.build:32-36`): `Application`, `CaptureType`, `SaveDialog`, `ScreenshotBackend`, `ScreenshotProxy`. There is no `Adw.` identifier in `src/`, and `Xdp.parent_new_gtk` is not used (only `libportal`, not `libportal-gtk4`), so portal requests have no parent window (`Application.vala:111` passes `null`).

## Window architecture

A windowless `Gtk.Application`; the only toplevels are dialogs attached with `set_application`:

```
Screenshot.Application : Gtk.Application                 (Application.vala:20)
├── activate ()  -> CLI flags choose path               (:92-103)
│   ├── no flag  : Xdp.Portal.take_screenshot (INTERACTIVE)   (:105-121)
│   └── --screen/--window/--area : ScreenshotBackend (org.gnome.Shell.Screenshot D-Bus)  (:123-141)
├── SaveDialog : Granite.Dialog  (modal, not deletable)  (SaveDialog.vala:23)
│     content area: HeaderLabel, Gtk.Picture preview (card+checkerboard+rounded), Name ValidatedEntry,
│                   file type ComboBoxText, folder Button -> Gtk.FileDialog           (:166-175)
│     action area: Copy to Clipboard / Cancel / Save (suggested)                       (:177-183)
└── Granite.MessageDialog for errors                     (:206-217)
```

## Key patterns

### 1. Portal-first capture with a graceful backend fallback chosen by CLI flags
**Widgets/API**: `Xdp.Portal.take_screenshot`, `Xdp.ScreenshotFlags.INTERACTIVE`, `GLib.Application` with `hold ()`/`release ()` around async work.
**Where**: `src/Application.vala:105-121` (portal), `:92-103` (dispatch), `:42-51` (options `--window/--area/--screen/--delay/--grab-pointer/--redact/--clipboard`).
```vala
var portal = new Xdp.Portal ();

try {
    var file_uri = yield portal.take_screenshot (null, INTERACTIVE, null);

    var pixbuf = new Gdk.Pixbuf.from_file (Filename.from_uri (file_uri, null));

    show_save_dialog (pixbuf);
```
The interactive portal path is the default (no flags). The `--screen`/`--window`/`--area` path bypasses the portal and talks to `org.gnome.Shell.Screenshot` directly (`ScreenshotBackend.vala:51-53`, proxy interface `ScreenshotProxy.vala:26-33`) and introspects for optional methods like `ConcealText`/`ScreenshotAreaWithCursor` (`ScreenshotBackend.vala:61-76`). That is why the manifest has `--talk-name=org.gnome.Shell.Screenshot` and `--filesystem=home` (`io.elementary.screenshot.yml:12-13`). Desktop actions expose the three backend modes (`data/screenshot.desktop.in:10-22`).
**When to copy it**: any app that should use the portal by default but keep compositor-specific fast paths; always `hold ()` in async activation of a windowless app (`:106,124`).

### 2. Granite.Dialog with custom content, suggested action, ValidatedEntry
**Widgets**: `Granite.Dialog`, `Granite.HeaderLabel`, `Granite.ValidatedEntry` (`is_valid`), `Granite.STYLE_CLASS_CARD/CHECKERBOARD/ROUNDED`, `Granite.STYLE_CLASS_SUGGESTED_ACTION`.
**Where**: `src/SaveDialog.vala:23-40` (construct props), `:69-77` (preview), `:90-97,185-198` (validation), `:177-183` (buttons).
```vala
var preview = new Gtk.Picture.for_paintable (Gdk.Texture.for_pixbuf (pixbuf)) {
    height_request = 128,
    margin_top = 18,
    margin_bottom = 18
};
preview.add_css_class (Granite.STYLE_CLASS_CARD);
preview.add_css_class (Granite.STYLE_CLASS_CHECKERBOARD);
preview.add_css_class (Granite.STYLE_CLASS_ROUNDED);
preview.add_controller (drag_source);
```
Validation: blank or `/`-containing names set `name_entry.is_valid = false`, reveal an error label (`STYLE_CLASS_SMALL_LABEL` + `STYLE_CLASS_ERROR`, `:106-107`) in a crossfade `Gtk.Revealer`, and disable Save (`:185-198`). The preview doubles as a drag source (`Gtk.DragSource` with the pixbuf, `:54-67,77`). Dialog is `deletable: false, modal: true` (`:34-35`) and `default_width/height = 500` stops huge screenshots enlarging the dialog (`:162-164`).
**When to copy it**: simple forms in a Granite dialog; checkerboard preview for image content.

### 3. Custom result signal instead of `response` + Gtk.FileDialog for folder choice
**Where**: `src/SaveDialog.vala:27` (`signal void save_response (bool response, ...)`), buttons emit it (`:200-212`); consumer `src/Application.vala:147-166`. Folder picker `src/SaveDialog.vala:218-235`.
```vala
save_dialog.save_response.connect ((dialog, response, folder_dir, output_name, format) => {
    dialog.destroy ();

    if (response) {
```
Cancel is labelled `retry_btn` and re-runs `take_screenshot.begin ()` (`Application.vala:163-165`, `SaveDialog.vala:179,210-212`), i.e. "Cancel" retakes the shot via portal rather than quitting. Folder selection uses the GTK4 async `Gtk.FileDialog.select_folder` with `initial_folder` and persists to GSettings key `folder-dir` (`SaveDialog.vala:218-233`; `data/gschema.xml:6`); the file-type combo persists `format` (`SaveDialog.vala:214-216`).
**When to copy it**: when a dialog has more than one terminal outcome; but prefer standard `response` where possible.

### 4. Granite.MessageDialog without a parent window
**Where**: `src/Application.vala:206-217`.
```vala
var dialog = new Granite.MessageDialog.with_image_from_icon_name (
     _("Could not capture screenshot"),
     _("Image not saved"),
     "dialog-error",
     Gtk.ButtonsType.CLOSE
);
dialog.set_application (this);
dialog.show_error_details (error_message);
dialog.response.connect (dialog.destroy);
dialog.present ();
```
Because there is no main window, `set_application (this)` is the substitute for `transient_for` (also used for `SaveDialog`, `:145`). This keeps the app alive while the dialog is up.

### 5. Clipboard copy then auto-close
**Where**: `src/SaveDialog.vala:204-208` (set texture), `:254-263` (`on_clipboard_changed` reads back and compares size), `:265-273` (`hide ()` then close after `Timeout.add_once (500, ...)`).
```vala
clipboard_btn.clicked.connect (() => {
    Gdk.Clipboard clipboard = Gdk.Display.get_default ().get_clipboard ();
    clipboard.changed.connect (on_clipboard_changed);
    clipboard.set_texture (Gdk.Texture.for_pixbuf (pixbuf));
});
```
Uses GTK4 `Gdk.Clipboard.set_texture`; the 500 ms delay "ensures the clipboard is synced" (comment at `:268-269`). A CLI `--clipboard` flag is declared (`Application.vala:24,40,49`) but the variable `clipboard` is never read elsewhere in `src/` (grep) - dead option.

### 6. Startup: Granite.init, prefer-dark, quit on Escape
**Where**: `src/Application.vala:69-90`.
```vala
gtk_settings.gtk_application_prefer_dark_theme = granite_settings.prefers_color_scheme == DARK;

granite_settings.notify["prefers-color-scheme"].connect (() => {
    gtk_settings.gtk_application_prefer_dark_theme = granite_settings.prefers_color_scheme == DARK;
});
```
`Granite.init ()` at `:72` right after `base.startup ()`; `app.quit` is bound to `<Control>q` and `Escape` (`:89`). A dark variant of the screen-grab icon ships as `grab-screen-symbolic-dark.svg` (`data/gresource.xml:8-9`).

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Application ID | `io.elementary.screenshot`, `FLAGS_NONE` | `src/Application.vala:55-56` |
| Window minimum size | n/a (no main window); SaveDialog default 500x500 | `src/SaveDialog.vala:163-164` |
| State saving | GSettings `io.elementary.screenshot`: `format`, `folder-dir` only | `data/gschema.xml:3-8` |
| Header bar widgets & menu button icon | none - no header bar, no menu button; Granite.Dialog action area only. Folder button uses `view-more-horizontal-symbolic` as a trailing glyph | `src/SaveDialog.vala:151` |
| Notifications / badge / portals | Screenshot portal via `Xdp.Portal`; no GNotification, no badge | `src/Application.vala:108-111` |
| Flatpak finish-args | ipc, fallback-x11, wayland, dri, `--filesystem=home`, `--talk-name=org.gnome.Shell.Screenshot`, dconf migrate | `io.elementary.screenshot.yml:7-15` |
| i18n | `GETTEXT_PACKAGE` global arg + config; `Intl.bindtextdomain` in `construct`; CLI help strings via `N_()` | `meson.build:11,24`, `src/Application.vala:60-64,33-40` |
| Metainfo | `<developer id="org.elementaryos">`, `oars-1.1`, 2 screenshots (URLs pinned at tag 8.0.1), `display_length >= 500`, **no `<branding>`**, releases | `data/screenshot.metainfo.xml.in:48,27,20,23,33-35,55` |
| .desktop | Name, Comment, Keywords=`Snapshot;Screenshot;`, `Actions=ScreenShot;WindowShot;AreaShot;`, Categories `GTK;GNOME;Utility;` (no GenericName) | `data/screenshot.desktop.in:2-10` |
| CSS | no `Application.css` | (none in `data/`) |

## Deviations & novel findings

- Windowless app: dialogs are the whole UI, parented via `set_application` instead of `transient_for`.
- The manifest keeps `--filesystem=home` plus a GNOME Shell D-Bus talk-name, undermining the portal path; the portal path itself is the default and most sandbox-correct.
- Dead `--clipboard` option (`Application.vala:24,49`); "Cancel" button is internally named `retry_btn` and re-triggers capture (`SaveDialog.vala:179`).
- Uses `Gtk.ComboBoxText` (`SaveDialog.vala:117`; a combo that GTK 4.10 deprecates - unverified against the installed GTK docs) for the file-type choice, and `Gtk.Dialog`-derived `Granite.Dialog` rather than a `Gtk.Window` - consistent with Granite 7.
- No libadwaita and no Granite.Placeholder/Toast; the only accent styling is `STYLE_CLASS_SUGGESTED_ACTION` on Save.

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
