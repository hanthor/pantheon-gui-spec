# Audit: Code

> **App ID**: io.elementary.code · **Language**: Vala · **Source**: https://github.com/elementary/code
> **Audited commit**: `31e37e1` (2026-12-13, branch `master`) · **Version in meson.build**: 8.4.0
> **Toolkit (verified from meson.build)**: GTK3 (`gtk+-3.0` >= 3.6.0) + `granite` >= 6.0.0 + `libhandy-1` >= 0.90.0 + `gtksourceview-4` + `libpeas-2` + `vte-2.91` -- NOT GTK4
> **Flatpak runtime (from manifest, if any)**: `io.elementary.Sdk//9.1` used as BOTH runtime and sdk (`io.elementary.code.yml:2-4`; comment says the outline plugin needs libvala, which is only in the SDK)
> **UI construction**: code-built (Vala); no .ui files; GResource for `Application.css` + icons

This is a *pattern-harvest* audit. Code is the plugin-hosting, project-aware editor of the family and is still a GTK3 app.
GTK3-era idioms are listed explicitly so they are not copied into new GTK4 apps.

## Toolkit & dependencies

- `gtk_dep = dependency('gtk+-3.0', version: '>=3.6.0')` (`meson.build:32`), `granite_dep ... '>=6.0.0'` (`:33`), `handy_dep = libhandy-1 '>=0.90.0'` (`:34`), `gtksourceview-4` (`:35`), `libpeas-2` (`:36`), `libgit2-glib-1.0` (`:37`), `vte-2.91` (`:41`), `libvala-@0@` (`:50`).
- Flatpak builds gtksourceview 4.8.4 and libpeas as extra modules (`io.elementary.code.yml:32,41`); finish-args include `--filesystem=host`, `--talk-name=io.elementary.Contractor` and `--metadata=X-DConf=migrate-path=/io/elementary/code/` (`:7-17`).
- `Hdy.init ()` in `startup` (`src/Application.vala:158`).

## Window architecture

```
Scratch.MainWindow : Hdy.Window (src/MainWindow.vala:21)        // note: Hdy.Window, not Hdy.ApplicationWindow
└── Gtk.Paned hp1 [HORIZONTAL] (MainWindow.vala:523)
    ├── Sidebar : Gtk.Box (src/Widgets/Sidebar.vala) with its own Hdy.HeaderBar (project chooser as custom_title)
    │     └── Gtk.Stack: FolderManager.FileView (SourceList) | SymbolOutline
    └── Gtk.Box (MainWindow.vala:519)
        ├── Scratch.HeaderBar : Hdy.HeaderBar (src/Widgets/HeaderBar.vala:7)
        └── Gtk.Paned vp [VERTICAL] (MainWindow.vala:515)
            ├── Gtk.Stack content_stack (:504): Gtk.Grid{SearchBar, DocumentView(Hdy.TabView)} | WelcomeView
            └── Code.Terminal (Vte.Terminal)
```
Two header bars (sidebar + editor) are kept aligned with `Hdy.HeaderGroup` + a vertical `Gtk.SizeGroup` (`MainWindow.vala:529-535`).

## Key patterns

### 1. GTK3-era idioms in use (what NOT to copy into GTK4)

| Idiom | Evidence |
|-------|----------|
| `Gtk.Box.add()` / `Gtk.Grid.add()` (~256 `.add (` calls), `pack_start/pack_end`, `Gtk.Paned.pack1/pack2` | `MainWindow.vala:501-502,516-517,520-521,524-527` |
| `show_all ()` and `no_show_all = true` (32 `show_all` calls) | `Widgets/HeaderBar.vala:226` (`menu_box.show_all ()`), `MainWindow.vala:490` and `HeaderBar.vala:69,239` (`no_show_all = true`) |
| `Hdy.HeaderBar` with `has_subtitle`, `show_close_button`, `set_custom_title` | `HeaderBar.vala:7,24-25,242` |
| `Gtk.Image.from_icon_name (name, Gtk.IconSize.LARGE_TOOLBAR/MENU)` | `HeaderBar.vala:68,233` |
| `Gtk.STYLE_CLASS_*` (36 uses) + `get_style_context ().add_class` | `HeaderBar.vala:106` (`Gtk.STYLE_CLASS_LINKED`), `Sidebar.vala:47,63,80` (`_SIDEBAR`, `_FLAT`, `_INLINE_TOOLBAR`) |
| `Gtk.RadioButton.from_widget` for the style-scheme picker; `Gtk.ModelButton` for menu rows | `HeaderBar.vala:147,210` |
| `Gtk.Popover (null) { child = menu_box }` hand-built menu popover | `HeaderBar.vala:228-230` |
| Removed Granite widgets: `Granite.Widgets.Welcome`, `Granite.Widgets.Toast`, `Granite.Widgets.AlertView`, `Granite.STYLE_CLASS_CATEGORY_EXPANDER`, `Granite.STYLE_CLASS_BADGE` | `Widgets/WelcomeView.vala:20`, `Widgets/Sidebar.vala:43,54`, `Widgets/SourceList/CellRendererExpander.vala:97` |
| `Hdy.TabView/TabBar/TabPage` | `Widgets/DocumentView.vala:63-65,81,114` |
| `Gtk.Settings.gtk_application_prefer_dark_theme` | `MainWindow.vala:339,343` |
| `Gtk.StyleContext.add_provider_for_screen` + `Gtk.IconTheme.get_default ()` | `Application.vala:161-166` |
| `Granite.Dialog` as base class (`Scratch.Dialogs.Preferences`) with `Gtk.Stack`+`Gtk.StackSwitcher` | `Dialogs/PreferencesDialog.vala:10,146,156` |

Positive GTK4-portable habits in the same code: dialogs are shown with `show ()` + `response.connect` and the async code resumes via `yield` (no `Gtk.Dialog.run ()` in `src/` -- `grep "\.run ()"` finds only a non-dialog hit); all context menus are `GLib.Menu` models (see pattern 3).

### 2. Header bar: file actions left, format bar centre, share + one popover menu right

- **Widgets**: `Hdy.HeaderBar` (`HeaderBar.vala:7`), open/save/save-as/revert buttons with `Granite.markup_accel_tooltip` (`:32-63`), `Code.FormatBar` as custom title (`:238-242`), share `Gtk.MenuButton` backed by a `GLib.Menu` filled by plugins (`:65-70`), main menu `Gtk.MenuButton` with popover (`:228-236`).
- **Snippet** (`HeaderBar.vala:232-236,244-249`):
```vala
        var app_menu = new Gtk.MenuButton () {
            image = new Gtk.Image.from_icon_name ("open-menu", Gtk.IconSize.LARGE_TOOLBAR),
            popover = menu,
            tooltip_text = _("Menu")
        };
...
        pack_start (open_button);
        pack_start (save_button);
        pack_start (save_as_button);
        pack_start (revert_button);
        pack_end (app_menu);
        pack_end (share_menu_button);
```
- **Menu content** (the "popover menu with settings rows" pattern): font-size `linked` row (zoom-out / `100%` / zoom-in), find / find-in-project toggles, `Granite.SwitchModelButton` "Follow System Style", a `Gtk.Revealer` containing three colour radio buttons (high-contrast / light / dark) using `Granite.STYLE_CLASS_COLOR_BUTTON` (`:380`), panel toggles (`panel-left-symbolic`, `panel-bottom-symbolic`, `:181,186`), and Preferences (`HeaderBar.vala:74-226`).
- **When to copy**: the *content* idea (zoom row + style picker inside the menu popover). Use `open-menu-symbolic`; rebuild with `Gtk.Box.append`, `Gtk.ToggleButton.group`, `Granite.SwitchModelButton` (exists in Granite 7.9 `lib/Widgets/SwitchModelButton.vala`).

### 3. Folder Manager (project tree)

- **Widgets**: `FolderManager.FileView : Code.Widgets.SourceList` (`src/FolderManager/FileView.vala:24`); items `Item` -> `FolderItem` -> `ProjectFolderItem`, `FileItem` (`src/FolderManager/*.vala`). `Code.Widgets.SourceList` is a **vendored copy of Granite's SourceList** (`src/Widgets/SourceList/SourceList.vala:220`, header credits the original Granite authors `:1-3`), kept in-tree because it is gone from Granite 7 (not present in `granite-7.9/lib/Widgets/`).
- **Behaviour**: each `FolderItem` owns a `GLib.FileMonitor` (`FolderItem.vala:14,47-48`); `ProjectFolderItem` wraps a `MonitoredRepository` and uses `Ggit.Repository` + emblem icons `emblem-git-new-symbolic` / `emblem-git-modified-symbolic` (`ProjectFolderItem.vala:34-56`); open folders persist in GSettings `io.elementary.code.folder-manager` `opened-folders` (`data/io.elementary.code.gschema.xml:246-247`).
- **Context menus are `GLib.Menu` models returned by `get_context_menu ()`** (`FolderItem.vala:117`, `FileItem.vala:34`) with `Open In`, `New` (templates submenu) and rename/delete sections (`FolderItem.vala:175-245`) -- this part IS reusable in GTK4 (`Gtk.PopoverMenu.from_model`).
- **When to copy**: the `GLib.Menu`-from-item pattern and the `MonitoredRepository` git-status plumbing. Do not copy the `Gtk.TreeView`/`CellRenderer` SourceList; use `Gtk.ListView` + `Gtk.TreeListModel`.

### 4. Plugin architecture (libpeas-2, extension set)

- **Interface**: plugins implement `Scratch.Services.ActivatablePlugin` (`activate`, `deactivate`, `update_state`, `object`) (`src/Services/PluginManager.vala:8-13`). The host passes a `Scratch.Services.Interface` object whose signals are the extension points: `hook_window`, `hook_share_menu`, `hook_toolbar`, `hook_document`, `hook_preferences_dialog`, `hook_folder_item_change` (`:16-23`).
- **Engine**: `Peas.Engine.get_default ()`, `add_search_path (Constants.PLUGINDIR)`, and enabled plugins bound to GSettings key `plugins-enabled` (`:55-58`); a `Peas.ExtensionSet.with_properties` hands each plugin `{"object"}` (`:61-66`). Installed under `<libdir>/io.elementary.code/plugins` (`meson.build:24`).
- **A plugin** is a `.plugin` keyfile (`Module=`, `Loader=C`, `IAge=2`, `Name=`, `Description=`; e.g. `plugins/spell/spell.plugin`) plus a shared module registering its type (`plugins/markdown-actions/markdown-actions.vala:328-332`).
- **Snippet** (`plugins/markdown-actions/markdown-actions.vala:328-332`):
```vala
[ModuleInit]
public void peas_register_types (TypeModule module) {
    var objmodule = module as Peas.ObjectModule;
    objmodule.register_extension_type (typeof (Scratch.Services.ActivatablePlugin),
```
- **Bundled plugins** (`plugins/meson.build:3-13`): brackets-completion, detect-indent, editorconfig, FuzzySearch (a `Gtk.Popover` finder, `plugins/FuzzySearch/FuzzySearchPopover.vala:9`), highlight-word-selection, markdown-actions, pastebin, preserve-indent, spell, vim-emulation, word-completion. Plugin-contributed UI goes through hooks (e.g. `plugins.hook_share_menu (toolbar.share_menu)`, `MainWindow.vala:540-542`).
- **When to copy**: the "signals on a shared Interface object" design for any extensible app; the libpeas API itself is GTK-version independent.

### 5. SourceView + style scheme tied to Granite dark mode

- **Widgets**: `Scratch.Widgets.SourceView : Gtk.SourceView` (GtkSourceView 4) (`src/Widgets/SourceView.vala:23`), `Gtk.SourceStyleSchemeManager` (`:25,103`), custom `GitGutterRenderer` / `NavMarkGutterRenderer` gutters.
- **Scheme selection** (`SourceView.vala:388-399`): when "Follow System Style" is on, uses `Granite.Settings.get_default ().prefers_color_scheme` to choose `"elementary-dark"` or `"elementary-light"`; otherwise the saved `style-scheme` key, falling back to `"classic"`.
- **Three-way UI scheme** is stored as `style-scheme` (`elementary-highcontrast-light` / `elementary-light` / `elementary-dark`), `prefer-dark-style`, `follow-system-style` (`HeaderBar.vala:18-20,285-313`; schema `:161,191,196`) and mirrored into `gtk_application_prefer_dark_theme` (`MainWindow.vala:335-344`).
- **When to copy**: the pairing of an app-level "Follow System Style" switch with `Granite.Settings` (Granite 7: `Granite.Settings` still exists, `granite-7.9 lib/Widgets/Settings.vala:20`; prefer `Adw.StyleManager`/`Granite.StyleManager` in GTK4).

### 6. Auto-save (default ON, debounced, no unsaved UI when on)

- **GSettings**: `autosave` (b), default `true` (`data/io.elementary.code.gschema.xml:84-87`), plus `strip-trailing-on-save` (`:221`).
- **Debounce**: on every buffer change while the view has focus, any pending timeout is removed and a 1000 ms `Timeout.add` runs `save_with_hold` (`src/Services/Document.vala:366-381`). Losing focus saves immediately (`:305-307`). Closing a tab saves if `!locked && autosave && !saved` (`:583-584`). Locked (read-only/changed-on-disk) documents never autosave (`:138,318-321`).
- **UI consequence**: the Save button is hidden whenever autosave is on (`HeaderBar.vala:254-259`); the tab shows the "unsaved" marker only when autosave is off or the doc is locked (`Document.vala:144,318-321`).
- **Preferences**: `SettingSwitch (_("Save files when changed"), "autosave")` (`src/Dialogs/PreferencesDialog.vala:25`).
- **When to copy**: for editors/notes apps, "autosave on + hide Save button" is the elementary default.

### 7. Welcome (empty) state and toast

- `Code.WelcomeView : Granite.Widgets.Welcome` with `title` "No Files Open" and three `append (icon, title, subtitle)` actions wired to window actions (`src/Widgets/WelcomeView.vala:20-45`); shown by swapping `content_stack` children (`MainWindow.vala:510-511`). Granite 7 replacement is `Granite.Placeholder` (`granite-7.9 lib/Widgets/Placeholder.vala`).
- Toast: `Granite.Widgets.Toast` ("Cloning complete") added via `Gtk.Overlay.add_overlay` (`Widgets/Sidebar.vala:54,71`); GTK4 replacement is `Granite.Toast` (`granite-7.9 lib/Widgets/Toast.vala:18`) or `Adw.ToastOverlay`.

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Application ID | `io.elementary.code` (+ branch suffix for non-release builds); `HANDLES_OPEN`, `HANDLES_COMMAND_LINE` | `src/Application.vala:57-62` |
| Window minimum size | `set_size_request (450, 400)` | `src/MainWindow.vala:268` |
| State saving | schema `io.elementary.code.saved-state`: `window-state`, `window-size (ii)`, `hp1-size`, `vp-size`, `sidebar-visible`, `outline-visible`, `outline-width`, `terminal-visible`, `order-folders`, `last-opened-path`; separate `...settings`, `...services`, `...folder-manager`; opened docs restored from `opened-files a(si)` | `data/io.elementary.code.gschema.xml:20-66,79`; `MainWindow.vala:272-294,812-813,843-847`; `Application.vala:69-71` |
| Header bar widgets & menu icon | see pattern 2; menu icon `open-menu` + `LARGE_TOOLBAR`; share icon `document-export` | `HeaderBar.vala:68,233` |
| Dark style | `follow-system-style` + `Granite.Settings` listener, else `prefer-dark-style` | `MainWindow.vala:335-358` |
| Dialogs | `Granite.MessageDialog.with_image_from_icon_name` shown async (`show (); yield;`) with extra "Retry" button | `MainWindow.vala:1105-1121` |
| Notifications / portals | none found (`GLib.Notification` not used in `src/`); host filesystem + Contractor via flatpak finish-args; `is_running_in_flatpak` checks `/.flatpak-info` | `Application.vala:32,65`; `io.elementary.code.yml:7-19` |
| i18n | `-DGETTEXT_PACKAGE`, `i18n.gettext` | `meson.build:9`; `po/meson.build:1` |
| Metainfo | `<developer id="org.elementaryos">elementary, Inc.`, `<content_rating type="oars-1.1" />` (empty), 2 screenshots (light + dark), `<branding><color type="primary">#cfa25e`, summary "The editor that works for you" | `data/code.metainfo.xml.in:9-10,30-43,64-66` |
| .desktop | `Name=@NAME@`, `GenericName=Code Editor`, `Comment=Edit code files`, `Keywords=text;IDE;scratch;code;`, `MimeType=text/plain;inode/directory;`, `Actions=NewWindow;NewFile;` | `data/io.elementary.code.desktop.in.in:3-13` |
| CSS | one `Application.css` (scrubber, `.fuzzy-popover`) from GResource | `data/Application.css:19-30`; `data/io.elementary.code.gresource.xml:3-4` |

## Deviations & novel findings

- Vendors Granite's removed `SourceList` into the app tree (`src/Widgets/SourceList/`): evidence that GTK3-era Granite widgets were removed and apps copied rather than ported.
- Uses `Hdy.Window` (not `Hdy.ApplicationWindow`) with a manual two-`HeaderBar` + `HeaderGroup` layout (`MainWindow.vala:21,529-531`), unlike Files and Mail which use `Hdy.ApplicationWindow` (`files/src/View/Window.vala:24`).
- Runtime is `io.elementary.Sdk` instead of `io.elementary.Platform` (`io.elementary.code.yml:2-4`), a deliberate exception for libvala.
- Plugin keyfiles still carry `Loader=C` / `IAge=2` (`plugins/spell/spell.plugin`) while the app depends on `libpeas-2` (`meson.build:36`); `PluginManager.vala:7` notes the interface was "Migrated from Peas.Activatable".
- Source comment `//TODO In Gtk4 use a BinLayout Widget` shows the maintainers expect a GTK4 port (`src/Widgets/SearchBar.vala:14`).
- Menu icon is `open-menu` (non-symbolic) like Files.

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
