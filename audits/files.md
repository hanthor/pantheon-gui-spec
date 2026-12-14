# Audit: Files

> **App ID**: io.elementary.files · **Language**: Vala · **Source**: https://github.com/elementary/files
> **Audited commit**: `95c465a` (2026-12-08, branch `main`) · **Version in meson.build**: 7.3.3 (metainfo already lists 7.3.4)
> **Toolkit (verified from meson.build)**: GTK3 (`gtk+-3.0` >= 3.22.25) + `granite` >= 6.1.0 + `libhandy-1` >= 0.83.0 -- NOT GTK4
> **Flatpak runtime (from manifest, if any)**: none -- no `io.elementary.files.yml/.json` in the repo root (manifest lives outside this repo)
> **UI construction**: code-built (Vala); no .ui files; one GResource for CSS (`data/files.gresource.xml`)

This is a *pattern-harvest* audit. The cloned branch is `main` (only branch in the shallow clone) and it is **GTK3**; any
`gtk4-port` work is on other upstream branches and is NOT what this audit describes. Treat everything below as
"GTK3-era idiom: record, do not copy into a new GTK4 app" unless the Files-specific section says otherwise.

## Toolkit & dependencies

- `gtk_dep = dependency('gtk+-3.0', version: '>=3.22.25')` (`meson.build:48`), `granite_dep = dependency('granite', version: '>=6.1.0')` (`meson.build:49`),
  `handy_dep = dependency('libhandy-1', version: '>=0.83.0')` (`meson.build:50`), `libportal` + `libportal-gtk3` (`meson.build:51-52`).
- Build flag `-DHANDY_USE_UNSTABLE_API` and blanket `-w` (all warnings off, hides deprecations) (`meson.build:21-22`).
- Plugin loading uses plain `GModule` (`gmodule-2.0`, `meson.build:46`), no libpeas.

## Window architecture

```
Files.View.Window : Hdy.ApplicationWindow (src/View/Window.vala:24)
└── Gtk.Grid (Window.vala:284)
    ├── Hdy.HeaderBar (Window.vala:230)  back/forward ButtonWithMenu, ViewSwitcher, LocationBar (breadcrumbs), MenuButton
    └── Gtk.Paned lside_pane (Window.vala:277)
        ├── Sidebar.SidebarWindow (places/devices/network lists)
        └── Gtk.Box [Hdy.TabBar + Hdy.TabView] (Window.vala:261-272)
            └── ViewContainer -> Slot -> Miller | IconView | ListView (src/View/Miller.vala:20)
```

## Key patterns

### 1. GTK3-era idioms in use (what NOT to copy into GTK4)

| Idiom | Evidence |
|-------|----------|
| `Gtk.Box.add()` / `pack_start()` / `pack_end()` / `Gtk.Paned.pack1/pack2` | `Window.vala:234-238,271-272,281-282` |
| `show_all ()` then `add (grid)` as window content | `Window.vala:287-289` |
| `Hdy.HeaderBar` with `show_close_button` and `custom_title` | `Window.vala:230-233` |
| `Gtk.Image.from_icon_name (name, Gtk.IconSize.LARGE_TOOLBAR)` | `Window.vala:225` |
| `Gtk.STYLE_CLASS_*` constants (~42 uses) and `get_style_context ().add_class` | `filechooser-portal/FileChooserDialog.vala:103,128` (`Gtk.STYLE_CLASS_FLAT`, `Gtk.STYLE_CLASS_SUGGESTED_ACTION`) |
| `Gtk.Menu` / `Gtk.MenuItem` context menus, `popup_at_pointer (event)` | `src/View/AbstractDirectoryView.vala:1904`; `src/View/Widgets/BreadcrumbsEntry.vala:388` |
| Granite widgets absent from Granite 7: `Granite.Widgets.Welcome`, `Granite.Widgets.OverlayBar` | `src/View/Widgets/Welcome.vala:24`, `src/View/Widgets/OverlayBar.vala:21` |
| `Hdy.TabView` / `Hdy.TabBar` / `Hdy.TabPage` (GTK4 equivalent is `Adw.TabView`) | `Window.vala:32,240,261` |
| Cairo `draw (Cairo.Context)` override and `Gtk.StyleContext` rendering | `libcore/View/HeaderBar/BasicBreadcrumbsEntry.vala:662` |
| `Gtk.EventControllerKey (this)` / `Gtk.GestureMultiPress (this)` (GTK3 controller ctor takes the widget) | `BasicBreadcrumbsEntry.vala:108,113` |
| `Gtk.Application.prefer_dark_theme` driven manually from Granite | `src/Application.vala:163` |
| Dialogs: `Granite.MessageDialog` + `.response.connect` + `.present ()`; `.run ()` is NOT used for dialogs (only `MainLoop.run`) | `src/View/DirectoryNotFound.vala:44-53`; `libcore/View/Dialogs/ConnectServerDialog.vala:381` |

Granite 7.9 does still provide `Granite.MessageDialog`, `Granite.Placeholder`, `Granite.OverlayBar`, `Granite.Toast`, `Granite.Services.ContractorProxy`
and `Granite.Services.Application.set_progress_visible` (`granite-7.9 lib/Widgets/`, `lib/Services/Application.vala:129`), but NOT `Granite.Widgets.*`.

### 2. Header bar with a single non-symbolic menu icon

- **Widgets**: `Gtk.MenuButton`, `AppMenu` popover (custom `Gtk.Popover` with zoom buttons and action items), `Hdy.HeaderBar`
- **Where**: `src/View/Window.vala:222-238`
- **Snippet**:
```vala
        var app_menu = new AppMenu ();

        var menu_button = new Gtk.MenuButton () {
            image = new Gtk.Image.from_icon_name ("open-menu", Gtk.IconSize.LARGE_TOOLBAR),
            popover = app_menu,
            tooltip_text = _("Menu")
        };
```
- **When to copy**: only the icon name `open-menu` and the popover-with-zoom-row layout (`src/View/Widgets/AppMenu.vala:6,26-60`). Note this is `open-menu`, not `open-menu-symbolic`.

### 3. Breadcrumbs (custom-drawn Gtk.Entry)

- **Widgets**: `BasicBreadcrumbsEntry : Gtk.Entry` (`libcore/View/HeaderBar/BasicBreadcrumbsEntry.vala:22`), `BreadcrumbElement : Object` (one per path segment, `BreadcrumbElement.vala:21`), `BasicLocationBar`/`LocationBar` wrapping it.
- **How**: the entry overrides `draw (Cairo.Context)` and paints each `BreadcrumbElement` by hand with `button_context.render_background/render_frame/render_layout` (`BasicBreadcrumbsEntry.vala:662,719`; `BreadcrumbElement.vala:89,178-179`). Click-vs-edit is decided in `on_button_pressed_event` (`:240`), which calls `grab_focus ()` to "behave as Gtk.Entry" (`:270`). Style class `pathbar` (`:86`); secondary icon doubles as bookmark/"go" button (`:29-33`).
- **When to copy**: the *behaviour* (path segments that turn into an editable entry, icon list for protocols via `BreadcrumbIconList`). Do NOT copy the Cairo `draw` override; in GTK4 build it from `Gtk.Box` of buttons + `Gtk.Stack`/entry swap.

### 4. Miller columns

- **Widgets**: `Miller : AbstractSlot` holds `Gtk.Box colpane` inside `Gtk.Viewport` inside `Gtk.ScrolledWindow` (hscroll automatic, vscroll NEVER) (`src/View/Miller.vala:79-92`). Each column is a `View.Slot` hosted in a `Gtk.Paned` (`pack1` = column list, `pack2` = next `colpane`) (`Miller.vala:117-129`).
- **Snippet** (`Miller.vala:117-129`):
```vala
        public void add_location (GLib.File loc, View.Slot? host = null) {
            var guest = new View.Slot (loc, ctab, ViewMode.MILLER_COLUMNS);
            /* Notify view container of path change - will set tab to working and change pathbar */
            path_changed ();
            guest.slot_number = (host != null) ? host.slot_number + 1 : 0;
            guest.colpane = new Gtk.Box (Gtk.Orientation.HORIZONTAL, 0);
            guest.colpane.width_request = 2 * guest.width;
            guest.hpane = new Gtk.Paned (Gtk.Orientation.HORIZONTAL) {
                hexpand = true
            };

            guest.hpane.pack1 (guest.get_directory_view (), false, false);
            guest.hpane.pack2 (guest.colpane, true, true);
```
- **When to copy**: the nested-pane recursion model and `truncate_list_after_slot` (called `:135`, defined `:177`) when the user selects an earlier column. Re-implement panes as `Gtk.Paned` `start_child/end_child` in GTK4.

### 5. Plugin system (GModule `.plug` files, not libpeas)

- **Where**: `libcore/Plugin.vala:19-31` (base class), `libcore/PluginManager.vala:24-153`, plugins under `plugins/*` (contractor, git, cloud providers, ctags, trash, send-by-email).
- **Contract**: subclass `Files.Plugins.Base` and override any of `directory_loaded`, `context_menu`, `sidebar_loaded`, `update_sidebar`, `update_file_info` (`Plugin.vala:20-24`). The `.so` exports a C symbol `module_init` returning the instance (`plugins/contractor/plugin.vala:140-141`; looked up with `module.symbol ("module_init", ...)` at `PluginManager.vala:139`).
- **Discovery**: manager enumerates `<libdir>/io.elementary.files/plugins/{core,.}` for `*.plug` key files (`PluginManager.vala:45-46`; `.plug` suffix test `:110`), monitors the directories and reloads on change (`:50-52,64-86`), and calls `module.make_resident ()` so modules never unload (`:150-151`). `.plug` contents are `[Plugin] Name=... File=lib....so` (`plugins/contractor/pantheon-files-contractor.plug`).
- **Hosts call plugins at**: `plugins.directory_loaded` (`src/View/ViewContainer.vala:438`, `Miller.vala:386`), `plugins.sidebar_loaded` (`src/View/Sidebar/SidebarWindow.vala:106`), `plugins.hook_context_menu` (`src/View/AbstractDirectoryView.vala:2311`, defined `libcore/PluginManager.vala:177`).
- **When to copy**: only as a design reference. The plugin API hands out raw `Gtk.Menu` / `Gtk.Widget` and is GTK3-bound; a GTK4 port needs `GMenuModel`-based hooks.

### 6. Contractor integration (context menu "send to / open with" contracts)

- **Where**: `plugins/contractor/plugin.vala:31-100`. Uses `Granite.Services.ContractorProxy.get_contracts_by_mime` / `get_contracts_by_mimelist` (`:52,57`), builds a `SimpleActionGroup` under the prefix `contractor` and one `Gtk.MenuItem` per contract with `action_name = "contractor.contract-%i"`, then `contract.execute_with_files (files)`.
- **Snippet** (`plugins/contractor/plugin.vala:77-88`):
```vala
                var action = new SimpleAction ("contract-%i".printf (i), null);
                action.activate.connect (() => {
                    try {
                        contract.execute_with_files (files);
                    } catch (Error err) {
                        warning (err.message);
                    }
                });

                action_group.add_action (action);

                var menu_item = new Gtk.MenuItem.with_label (contract.get_display_name ()) {
```
- **When to copy**: the ContractorProxy calls (still in Granite 7.9, `lib/Services/ContractorProxy.vala`) for any app that wants "Share/Open with" entries; rebuild the menu with `GMenu` in GTK4.

### 7. File chooser portal backend

- **Where**: `filechooser-portal/` -- `FileChooserDialog : Hdy.Window, Xdp.Request` (`FileChooserDialog.vala:11`) embedding a stock `Gtk.FileChooserWidget` (`:119`) with Files' own `BasicLocationBar` as `Hdy.HeaderBar.custom_title`; `FileChooserPortal` exports `org.freedesktop.impl.portal.FileChooser` on the session bus (`Main.vala:22`; `register_object` at `:484`; `Bus.own_name` at `:520`).
- **Registration**: `filechooser-portal/io.elementary.files.portal` sets `DBusName=org.freedesktop.impl.portal.desktop.elementary.files`, `Interfaces=org.freedesktop.impl.portal.FileChooser`, `UseIn=pantheon`; installed to `share/xdg-desktop-portal/portals` (`filechooser-portal/meson.build:42-43`).
- **Overwrite confirm** is a `Granite.MessageDialog.with_image_from_icon_name` (`filechooser-portal/Main.vala:449,466`).
- **When to copy**: the `.portal` file + `UseIn=pantheon` pattern for any elementary portal backend.

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Application ID | `io.elementary.files` (set via `APP_ID`; `ApplicationFlags.HANDLES_COMMAND_LINE`) | `src/Application.vala:61-62`; `data/files.metainfo.xml.in.in:4` |
| Window minimum size | `height_request = 300; width_request = 500` | `src/View/Window.vala:108-109` |
| State saving | `io.elementary.files.preferences`: `window-size (ii)`, `window-state` enum, `sidebar-width` (bound), `tab-info-list a(uss)`, `restore-tabs`; per-view `zoom-level` schemas | `data/schemas/io.elementary.files.gschema.xml:32,95,100,125`; `Window.vala:178-191,1110-1127` |
| Header bar widgets & menu icon | back/forward `ButtonWithMenu` (`go-previous-symbolic`/`go-next-symbolic`), view switcher, breadcrumbs, `open-menu` MenuButton; tab bar: `list-add-symbolic` + `document-open-recent-symbolic` | `Window.vala:199-202,225,246,256` |
| Dark style | `Granite.Settings.get_default ()` -> `gtk_application_prefer_dark_theme` + notify | `src/Application.vala:160-167` |
| Notifications / launcher / portals | `GLib.Notification` "File Operations" via `send_notification`; launcher progress via `Granite.Services.Application.set_progress_visible`; also exports FileManager1 D-Bus (`pantheon-files-daemon/`) and the FileChooser portal | `src/ProgressUIHandler.vala:187-190,201-205`; `filechooser-portal/` |
| Empty states | `Welcome` (subclass of `Granite.Widgets.Welcome`) with primary/secondary strings, 6 call sites | `src/View/ViewContainer.vala:376-411`; `src/View/Widgets/Welcome.vala:24` |
| i18n | `-DGETTEXT_PACKAGE=meson.project_name()`, `po/POTFILES` + `LINGUAS`, `i18n.gettext` | `meson.build:20`; `po/meson.build:1` |
| Metainfo | `<developer id="org.elementaryos">elementary, Inc.`, `<content_rating type="oars-1.1" />` (empty), 3 screenshots (grid/list/column), `<branding><color type="primary">#3689e6`, `launchable desktop-id` | `data/files.metainfo.xml.in.in:4-6,16-35,58-60` |
| .desktop | `Name=Files`, `Comment=Browse your files`, `Keywords=folder;manager;explore;disk;filesystem;`, `Icon=system-file-manager`, `SingleMainWindow=false`, `Actions=new-window;root;`, `X-GNOME-UsesNotifications=true`; no `GenericName` | `data/io.elementary.files.desktop.in.in:5-21` |
| CSS | one `Application.css` loaded with `add_provider_for_screen` (GTK3 API); defines `list.rich-list`, `list.boxed-list` | `src/Application.vala:155-158`; `data/styles/Application.css:2-30` |

## Deviations & novel findings

- Still entirely GTK3 on `main`: Cairo-drawn breadcrumbs and `Gtk.Menu` context menus are the biggest blockers for a GTK4 port (deliberate legacy; the app is large).
- Defines its own `list.boxed-list` / `list.rich-list` CSS (`data/styles/Application.css:2,20`) because libhandy 1 / Granite 6 did not ship them; GTK4 apps get these from Granite 7 / libadwaita.
- Tab context menu is a `GMenuModel` (`Window.vala:450-464`) while the file context menu is a hand-built `Gtk.Menu` (`AbstractDirectoryView.vala:1904`): two generations of menu code side by side.
- Menu icon is `open-menu` (non-symbolic name, `Window.vala:225`); newer elementary apps should use `open-menu-symbolic`.
- No in-repo Flatpak manifest; the desktop file points `Exec` at `@exec_name@` (`io.elementary.files.desktop.in.in:11`), and the app needs host access (portal backend, pkexec helper `data/io.elementary.files-pkexec.in`), so it is a system component, not an AppCenter flatpak app.
- Metainfo has an *empty* OARS element `<content_rating type="oars-1.1" />` (`metainfo:35`).
- meson.build says 7.3.3 while metainfo already lists release 7.3.4 dated 2026-12-07 (`metainfo:65`): version bump happens in release PRs.

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
