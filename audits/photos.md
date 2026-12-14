# Audit: Photos

> **App ID**: io.elementary.photos (viewer mode: io.elementary.photos-direct) · **Language**: Vala (fork of Shotwell) · **Source**: https://github.com/elementary/photos
> **Audited commit**: `3361854` (2026-12-13, branch `master`) · **Version in meson.build**: 8.0.2
> **Toolkit (verified from meson.build)**: GTK3 (`gtk+-3.0` >= 3.6.0) + `granite` >= 6.0.0 + `libhandy-1` -- NOT GTK4
> **Flatpak runtime (from manifest, if any)**: `io.elementary.Platform//9.1`, sdk `io.elementary.Sdk` (`io.elementary.photos.json:3-5`)
> **UI construction**: code-built (Vala); one leftover Glade file `data/shotwell.ui` (GTK 3.0, bundled as a resource)

This is a *pattern-harvest* audit. Photos is the **most legacy** of the family: it still uses `Gtk.UIManager` and `Gtk.ActionGroup`
(deprecated since GTK 3.10), `Dialog.run ()`, `Gtk.Menu`, `Gtk.Notebook` page hosting and Cairo-drawn thumbnails. Use this file mainly as a
list of idioms NOT to reproduce.

## Toolkit & dependencies

- `granite_dep = dependency('granite', version: '>=6.0.0')` (`meson.build:56`), `gtk_dep = dependency('gtk+-3.0', version: '>=3.6.0')` (`:57`), `handy = dependency('libhandy-1')` (`:59`), `libportal` + `libportal-gtk3` (`:64-65`), GStreamer, GExiv2, libgphoto2, libraw, libwebp, gudev, sqlite3, geocode-glib (`:45-66`).
- Plugin install dir `<libdir>/io.elementary.photos/plugins` (`meson.build:27`).
- Flatpak finish-args: `--filesystem=home`, `/media`, `/run/media`, `/mnt`, `--device=dri`, `--talk-name=io.elementary.Contractor`, **no `--share=network`** (`io.elementary.photos.json:7-17`); builds libexif and geocode-glib as extra modules (`:35,48`).

## Window architecture

```
LibraryWindow : AppWindow : PageWindow : Hdy.ApplicationWindow   (src/library/LibraryWindow.vala:21; AppWindow.vala:27; PageWindow.vala:28)
└── Gtk.Grid layout (LibraryWindow.vala:267)
    ├── Hdy.HeaderBar header (AppWindow.vala:84): undo/redo + search entry + settings MenuButton, custom_title = TopDisplay
    └── Gtk.Paned client_paned (LibraryWindow.vala:261)
        ├── Gtk.ScrolledWindow(.sidebar) > Sidebar.Tree : Gtk.TreeView (src/sidebar/Tree.vala:21)
        └── Gtk.Frame(.flat) > Gtk.Box > Gtk.Paned right_client_paned
            ├── Gtk.Notebook (tabs hidden) holding one `Page : Gtk.ScrolledWindow` per sidebar entry (LibraryWindow.vala:233-237,245-250; Views/Page.vala:20)
            └── MetadataView (right info sidebar)
```
Other top levels: `DirectWindow : AppWindow` (single-photo viewer, `src/direct/DirectWindow.vala:21`), `FullscreenWindow : PageWindow` (`src/FullScreenWindow.vala:21`), editing tool floating windows `EditingToolWindow : Hdy.Window` (`src/editing_tools/EditingToolWindow.vala:21`).

## Key patterns

### 1. GTK3-era idioms in use (what NOT to copy into GTK4)

| Idiom | Evidence |
|-------|----------|
| `Gtk.UIManager` + `Gtk.ActionGroup` + `Gtk.ToggleActionEntry` (accelerators claimed by a dummy UI string) | `src/PageWindow.vala:29,47`; `AppWindow.vala:112-123`; `LibraryWindow.vala:108,407-421,447` |
| `Dialog.run ()` modal loops (23 `.run ()` calls) | `src/Dialogs/Dialogs.vala:38,82`; `src/main.vala:86`; `AppWindow.vala:144,157`; `Views/ImportPage.vala:1097` |
| `Gtk.Menu` / `Gtk.MenuItem` (160 hits) with `popup_at_rect` | `Views/Page.vala:103,127,254,950-963` |
| `Gtk.Container.add ()` (576 `.add (`), `pack_start/pack_end` with 4 args, `Gtk.Paned.pack1/pack2`, `show_all ()` (67) | `LibraryWindow.vala:214-217,249-253,264-265,271-273` |
| `Gtk.Notebook` with hidden tabs as page host | `LibraryWindow.vala:139,233-237`; `:1043` (`notebook.append_page`) |
| `Hdy.HeaderBar` with `show_close_button`, `set_custom_title` | `AppWindow.vala:84-85`; `LibraryWindow.vala:218` |
| `Gtk.Image.from_icon_name (name, Gtk.IconSize.LARGE_TOOLBAR)`, non-symbolic icons `edit-undo`, `edit-redo`, `open-menu` | `AppWindow.vala:78-81`; `LibraryWindow.vala:203` |
| `Gtk.STYLE_CLASS_*` (18 uses), `Granite.STYLE_CLASS_SOURCE_LIST/OVERLAY_BAR/PRIMARY_LABEL` (not in Granite 7.9) | `LibraryWindow.vala:229,258`; `src/sidebar/Tree.vala:166`; `Dialogs/ProgressDialog.vala:47`; `Thumbnail.vala:417` |
| `Granite.Widgets.Welcome`, `Granite.Widgets.DatePicker` (removed; Granite 7 has `Granite.Placeholder`, `Granite.DatePicker`) | `LibraryWindow.vala:114,1208`; `Widgets/SearchRowDate.vala:24` |
| `Gtk.TreeView` sidebar (`Sidebar.Tree : Gtk.TreeView`) | `src/sidebar/Tree.vala:21,115` |
| Cairo `draw (Cairo.Context)` override on a `Gtk.DrawingArea` for the thumbnail grid | `src/Checkerboard/CheckerboardLayout.vala:20,1010` |
| `button_press_event` on a `Gtk.EventBox`-style event source | `Views/Page.vala:187-198` |
| Forces dark theme and elementary stylesheet via `Gtk.Settings` | `src/Application.vala:85-91` |
| `Gtk.StyleContext.add_provider_for_screen` | `AppWindow.vala:101-103` |

Good habit in the same code: file pickers use `Gtk.FileChooserNative` (portal-capable), `Dialogs.vala:97,127`.

### 2. Header bar: undo/redo + search + settings popover

- **Widgets**: `Hdy.HeaderBar` (`AppWindow.vala:84`) with `undo_btn` / `redo_btn` (action-bound buttons, `AppWindow.vala:78-81`), `SearchFilterEntry` and a settings `Gtk.MenuButton` with a hand-built `Gtk.Popover` of `Gtk.ModelButton` rows (Import, Toggle Sidebar F9, Toggle Photo Info F10, Preferences) (`LibraryWindow.vala:160-217`). Accelerator hints use `Granite.AccelLabel` inside `ModelButton`s (`:174,180`).
- **Snippet** (`LibraryWindow.vala:202-217`):
```vala
        var settings = new Gtk.MenuButton () {
            image = new Gtk.Image.from_icon_name ("open-menu", Gtk.IconSize.LARGE_TOOLBAR),
            tooltip_text = _("Settings"),
            popover = menu_popover
        };

        settings.show_all ();

        search_entry = new SearchFilterEntry () {
            valign = Gtk.Align.CENTER
        };

        header.pack_end (settings);
        header.pack_end (redo_btn);
        header.pack_end (undo_btn);
        header.pack_end (search_entry);
```
- **When to copy**: the *content* decisions only: tooltip "Settings", undo/redo placed before the menu, a search entry in the header, `Granite.AccelLabel` for shortcut hints (`granite-7.9 lib/Widgets/AccelLabel.vala` exists). Icon is `open-menu` (non-symbolic).

### 3. Page/sidebar architecture (Shotwell heritage)

- Every sidebar entry owns a `Page : Gtk.ScrolledWindow` (`Views/Page.vala:20`); `Sidebar.Tree` emits `page_created`, `entry_selected` (`LibraryWindow.vala:284-286`); branches (library, tags, events, cameras, saved searches) are grafted at fixed root positions (`:289-293`). `LibraryWindow` swaps pages in a tab-less `Gtk.Notebook` (`:1043`).
- Window layout is persisted by binding GSettings to pane positions: `ui_settings.bind ("sidebar-position", client_paned, "position", DEFAULT)` (`LibraryWindow.vala:275-276`).
- Empty state: `toggle_welcome_page (show, title, subtitle, show_import)` builds a `Granite.Widgets.Welcome` with "Import Photos" and "Change Library Folder" actions (`LibraryWindow.vala:1205-1219`) and swaps it into `right_frame` (`:1225` onward).
- **When to copy**: only the *UX* (sidebar of collections + page area + optional right info pane); implement with `Gtk.ListView`/`Gtk.Stack` + `Granite.Placeholder`.

### 4. Plugin system ("SPIT" modules, `.so` + entry point)

- **Host**: `src/plugins/Plugins.vala` -- `ExtensionPoint` per pluggable type (`:27-46`), `Plugins.register_extension_point (typeof (Spit.Transitions.Descriptor), ...)` (`src/slideshow/Slideshow.vala:35`), modules opened with `GLib.Module.open (path, ModuleFlags.LAZY)` (`Plugins.vala:63`), entry symbol `spit_entry_point` (`src/plugins/SpitInterfaces.vala:113`; called `Plugins.vala:416-425`), enable/disable stored in GSettings schema `io.elementary.photos.plugins` (`Plugins.vala:106`; `data/io.elementary.photos.gschema.xml:7`).
- **Plugin**: single bundled plugin `pantheon-photos-transitions` (slideshow transitions: Blinds, Chess, Circle(s), Clock, Crumble, Fade, Slide, Squares, Stripes) built with `shared_module` into `pluginsdir` (`plugins/pantheon-photos-transitions/meson.build:1-19`).
- **Snippet** (`plugins/pantheon-photos-transitions/shotwell-transitions.vala:57-62`):
```vala
public Spit.Module? spit_entry_point (Spit.EntryPointParams *params) {
    params->module_spit_interface = Spit.negotiate_interfaces (params->host_min_spit_interface,
                                    params->host_max_spit_interface, Spit.CURRENT_INTERFACE);

    return (params->module_spit_interface != Spit.UNSUPPORTED_INTERFACE)
           ? new ShotwellTransitions (params->module_file) : null;
}
```
- **When to copy**: negotiated interface versions are a good idea; the rest is Shotwell-era. Prefer libpeas (Code) or a plain GModule contract (Files) for new apps.

### 5. Contractor integration in context menus

- `Page.populate_contractor_menu (Gtk.Menu menu)` queries `Granite.Services.ContractorProxy.get_contracts_for_files (files)` for the selected media and appends a `ContractMenuItem : Gtk.MenuItem` per contract (`Views/Page.vala:103-135`; `Widgets/ContractMenuItem.vala:20-24`). Flatpak grants `--talk-name=io.elementary.Contractor` (`io.elementary.photos.json:16`).
- **When to copy**: the ContractorProxy call (valid in Granite 7.9, `lib/Services/ContractorProxy.vala`); rebuild as a `GMenu` section for GTK4.

### 6. Launcher progress + Granite dialogs

- Long operations (import/export) drive the dock progress bar through `Granite.Services.Application.set_progress` / `set_progress_visible` (`src/Dialogs/ProgressDialog.vala:99,106,134-135,167`), still present in Granite 7.9 (`lib/Services/Application.vala:129`).
- Dialog base classes: `Granite.Dialog` for custom forms (`ProgressDialog.vala:21`, `AdjustDateTimeDialog.vala:21`, `TextEntryDialog.vala:21`, `ExportDialog.vala:21`) and `Granite.MessageDialog.with_image_from_icon_name` for confirmations with a destructive button (`Dialogs/Dialogs.vala:25-38`) -- but run synchronously with `dialog.run ()`.
- **Snippet** (`Dialogs.vala:36-40`):
```vala
    delete_button.get_style_context ().add_class (Gtk.STYLE_CLASS_DESTRUCTIVE_ACTION);

    bool response = (dialog.run () == Gtk.ResponseType.YES);

    dialog.destroy ();
```
- **When to copy**: the destructive-confirmation *wording and button roles* (Cancel + red Delete); do not copy `.run ()`.

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Application ID | `io.elementary.photos` (library, `HANDLES_COMMAND_LINE`) and `io.elementary.photos-direct` (viewer, `NON_UNIQUE`) | `src/Application.vala:59-60,66-67` |
| Window minimum size | no explicit window min size; only pane child minimums (sidebar 96, metadata 150) | `LibraryWindow.vala:22,24,221,241,246` |
| State saving | `io.elementary.photos.preferences.window`: `library-maximize/width/height`, `direct-maximize/width/height`; `...ui`: `sidebar-position`, `metadata-sidebar-position`, `display-sidebar`, sort keys; saved in `on_quit` | `data/io.elementary.photos.gschema.xml:147-183,17-125`; `LibraryWindow.vala:149-156,559-563` |
| Header bar widgets & menu icon | see pattern 2 | `LibraryWindow.vala:202-217` |
| Dark style | **always dark**: `gtk_application_prefer_dark_theme = true` (no `Granite.Settings`), forces icon theme `elementary` and stylesheet `io.elementary.stylesheet.blueberry` | `src/Application.vala:85-91` |
| Notifications / launcher / portals | no `GLib.Notification`; `.desktop` says `X-GNOME-UsesNotifications=false`; launcher progress via Granite; `Gtk.FileChooserNative` | `data/photos.desktop.in:18`; `ProgressDialog.vala:99`; `Dialogs.vala:97` |
| i18n | `-DGETTEXT_PACKAGE`, `i18n.gettext` | `meson.build:15,31`; `po/meson.build:1` |
| Metainfo | `<developer id="org.elementaryos">`; branding `#e2ebf3`; 2 screenshots (tag 8.0.1); **no `<content_rating>` at all**; last release 8.0.2 dated 2024-08-04 listed *before* 8.0.1 dated 2024-09-17 | `data/photos.metainfo.xml.in:25-36,51-53,58,71` |
| .desktop | `Name=Photos`, `Comment=Organize your photos`, long `Keywords=`, `SingleMainWindow=true`, `MimeType=x-content/image-dcf;`; second entry `viewer.desktop.in` (`Name=Photo Viewer`, `NoDisplay=true`, image MIME list) | `data/photos.desktop.in:5-16`; `data/viewer.desktop.in:5-15` |
| Icons | sizes 16/24/32/48/64/128, installed as `hicolor/NxN/apps` and `NxN@2/apps`, plus `-viewer` variants renamed to `io.elementary.photos.viewer` | `data/meson.build:1-23` |
| CSS | `application.css` (`.event`, `.overlay-toolbar`, `scale.temperature` gradients using `@BLUEBERRY_500`/`@BANANA_500`) | `data/application.css:1-30`; loaded `AppWindow.vala:101-103` |

## Deviations & novel findings

- **Always dark**: unlike Files/Code/Mail, Photos never follows `Granite.Settings.prefers_color_scheme` (`Application.vala:91`); deliberate for a photo-viewing UI but contradicts HIG dark-style guidance for the library.
- Two desktop entries and two app IDs (`io.elementary.photos` and `-direct`) in one binary: a "viewer mode" opened from file managers (`Application.vala:59-67`, `viewer.desktop.in`).
- Mixed action models: app/window actions use `GLib.ActionEntry` + `set_accels_for_action` (`AppWindow.vala:90-99`) while page menus still use `Gtk.ActionGroup` + `UIManager` (`AppWindow.vala:112-123`).
- Missing `<content_rating>` is surprising for AppCenter (every other audited app has one, `mail.metainfo.xml.in:40`).
- `shotwell.ui` is a Glade 3.18 leftover, bundled as a resource (`data/io.elementary.photos.gresource.xml:5`; `data/shotwell.ui:2`).
- Flatpak has no network permission (`io.elementary.photos.json:7-17`), so geocoding/online publishing paths are effectively disabled.

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
