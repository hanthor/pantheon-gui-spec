# Audit: Mail

> **App ID**: io.elementary.mail · **Language**: Vala · **Source**: https://github.com/elementary/mail
> **Audited commit**: `7206303` (2026-12-08, branch `master`) · **Version in meson.build**: 8.0.2
> **Toolkit (verified from meson.build)**: GTK3 (implied, no direct `gtk+-3.0` line: `granite` >= 6.0.0, `libhandy-1` >= 1.1.90, `webkit2gtk-4.1`, `libportal-gtk3`) + libedataserver/Camel -- NOT GTK4
> **Flatpak runtime (from manifest, if any)**: `io.elementary.Platform//9.1`, sdk `io.elementary.Sdk` (`io.elementary.mail.json:3-5`)
> **UI construction**: code-built (Vala); no .ui files; GResource for CSS/HTML templates/icons

This is a *pattern-harvest* audit. Mail is GTK3 + Granite 6 API + libhandy 1. Note that `meson.build` never names GTK: the GTK major version
is fixed by `webkit2gtk-4.1` (GTK3 WebKit, `meson.build:26`), `libportal-gtk3` (`:29`) and by every `Gtk.Bin`/`Gtk.Container` subclass in `src/`.

## Toolkit & dependencies

- `granite_dep = dependency('granite', version: '>= 6.0.0')` (`meson.build:15`), `handy_dep = libhandy-1 '>=1.1.90'` (`:17`), `camel-1.2 >= 3.58`, `libedataserver-1.2`, `libedataserverui-1.2` (`:18-25`), `webkit2gtk-4.1` + `webkit2gtk-web-extension-4.1` (`:26-27`), `libportal` + `libportal-gtk3` (`:28-29`), `folks` (`:30`).
- A separate WebKit web-extension is built (`webkit-extension/`, `meson.build:84`) and located via `-DWEBKIT_EXTENSION_PATH` (`src/meson.build:48`).
- Flatpak builds evolution-data-server 3.62.1 from source (`io.elementary.mail.json:27-47`); finish-args are minimal and have **no `--filesystem=host`**: only a private `/tmp/io.elementary.mail`, EDS D-Bus names `AddressBook10` and `Sources5`, network, ipc, x11/wayland (`:7-17`).
- `Hdy.init ()` in `startup` (`src/Application.vala:101`).

## Window architecture

```
Mail.MainWindow : Hdy.ApplicationWindow (src/MainWindow.vala:21)  minimum 800x600 (MainWindow.vala:77-79)
└── Gtk.Stack placeholder_stack (MainWindow.vala:159)
    ├── "welcome": Mail.WelcomeView (Gtk.Box + Hdy.HeaderBar, "Connect an Account", src/WelcomeView.vala:21)
    └── "mail": Gtk.Paned paned_end (MainWindow.vala:153)
        ├── Gtk.Paned paned_start (:149)
        │   ├── FolderList : Gtk.Box  (Hdy.HeaderBar + Mail.SourceList + Gtk.ActionBar with menu)
        │   └── ConversationList (Hdy.HeaderBar search_header + VirtualizingListBox)
        └── Gtk.Overlay view_overlay (:116) = MessageList (Hdy.HeaderBar + Gtk.ListBox of MessageListItem/WebView)
                                              + 2x Granite.Widgets.Toast + Granite.Widgets.OverlayBar
Mail.Composer : Hdy.ApplicationWindow (src/Composer.vala:8)  -- separate top-level window per draft
```
Three header bars (folders / search / message actions) are aligned with `Hdy.HeaderGroup` + a vertical `Gtk.SizeGroup` (`MainWindow.vala:165-173`), the same trick Code uses.

## Key patterns

### 1. GTK3-era idioms in use (what NOT to copy into GTK4)

| Idiom | Evidence |
|-------|----------|
| `Gtk.Paned.pack1/pack2`, `Gtk.Container.add ()` (126 `.add (`, 12 `pack_start`, 14 `pack_end`, 27 `show_all`) | `MainWindow.vala:150-155,160-161,163`; `MessageList/MessageList.vala:93-99` |
| `Hdy.HeaderBar` everywhere (10 references), `show_close_button`, `custom_title`, `has_subtitle` | `FolderList.vala:37`, `ConversationList.vala:110-112`, `MessageList.vala:89`, `Composer.vala:83-86` |
| `Gtk.Image.from_icon_name (name, Gtk.IconSize.*)` | `MessageList.vala:23-81`; `FolderList.vala:64` |
| `Gtk.STYLE_CLASS_*` (56 uses) and `Granite.STYLE_CLASS_*` (H1/H2/H3, SMALL_LABEL, BADGE, ACCENT, CARD) via `get_style_context ().add_class` | `WelcomeView.vala:50,57`; `MessageList.vala:105-106` |
| `Granite.Widgets.Toast` (8 uses) and `Granite.Widgets.OverlayBar` | `MainWindow.vala:26-27,122-135`; `Dialogs/AliasDialog/AliasDialog.vala:26,99` |
| Hand-written GTK3 container: `VirtualizingListBox : Gtk.Container, Gtk.Scrollable` using a `Gdk.Window bin_window` | `src/VirtualizingListBox/VirtualizingListBox.vala:23,115,141-146` (cannot be ported as-is; use `Gtk.ListView`) |
| `Gtk.Bin` subclasses | `VirtualizingListBoxRow.vala:23`; `src/SourceList/SourceList.vala:102` |
| `Gtk.Menu`, `Gtk.Menu.from_model`, `Gtk.MenuItem` context menus | `FolderList/FolderItemModel.vala:45-46`; `FolderList/AccountItemModel.vala:152-159`; `MessageList/AttachmentButton.vala:60` |
| `Gtk.show_uri_on_window` | `Application.vala:142`; `WelcomeView.vala:87` |
| `configure_event` override to persist window size | `MainWindow.vala:366-387` |
| `Gtk.GestureMultiPress (this)` controller ctor (GTK3 form) | `ConversationList/ConversationListItem.vala:106` |
| `Hdy.Carousel` for swipe-to-archive/trash rows | `ConversationListItem.vala:93-98` |
| `gtk_application_prefer_dark_theme` + forced stylesheet | `Application.vala:110-113,105-108,234-238` |
| `Gtk.StyleContext.add_provider_for_screen`, `Gdk.Screen.get_default ()` | `Application.vala:116-118` |
| `Gtk.Dialog.run ()` is NOT used; `Granite.MessageDialog` + `response.connect (dialog.destroy)` + `present ()` | `Application.vala:143-156` |

Granite 7.9 still has `Granite.Toast`, `Granite.OverlayBar`, `Granite.MessageDialog`, `Granite.Dialog`, `Granite.HeaderLabel`, `Granite.ValidatedEntry`, `Granite.Placeholder`; it does NOT have `Granite.Widgets.*` (`granite-7.9 lib/Widgets/` listing).

### 2. Three header bars with a GMenu-backed menu button

- **Folders pane** (`src/FolderList/FolderList.vala:37-40,63-69`): `Hdy.HeaderBar` holding only the compose button (`mail-message-new`), and the app menu sits in a **bottom `Gtk.ActionBar`**, not in the header.
- **Snippet** (`FolderList.vala:63-72`):
```vala
        var app_menu = new Gtk.MenuButton () {
            image = new Gtk.Image.from_icon_name ("open-menu-symbolic", Gtk.IconSize.SMALL_TOOLBAR),
            menu_model = menu_model,
            tooltip_text = _("Menu"),
            use_popover = false
        };

        var action_bar = new Gtk.ActionBar ();
        action_bar.get_style_context ().add_class (Gtk.STYLE_CLASS_FLAT);
        action_bar.pack_end (app_menu);
```
- **Conversation pane** (`ConversationList.vala:103-115`): search entry as `custom_title`, filter `MenuButton` (`mail-filter-symbolic`, a popover) packed at the end.
- **Message pane** (`MessageList.vala:89-99`): reply / reply-all / forward at start; trash / archive / move / mark at end -- all `Gtk.IconSize.LARGE_TOOLBAR` non-symbolic action icons (`mail-reply-sender`, `mail-reply-all`, `mail-forward`, `mail-archive`, `edit-delete`, `mail-move`, `edit-mark`; `:23-81`).
- **When to copy**: the GMenu model for the app menu (`FolderList.vala:59-61`) and per-pane header bars for 3-column apps. Uses `open-menu-symbolic` (unlike Files/Code, which use `open-menu`).

### 3. Notifications and background portal (new mail while the window is closed)

- **`GLib.Notification`** per new message or summary ("%u new messages", "%s from %u senders") using the message UID as notification id so updates replace rather than stack (`src/InboxMonitor.vala:158-180`).
- **Background portal**: `Xdp.Portal.request_background` with `Xdp.BackgroundFlags.AUTOSTART` and the command `io.elementary.mail --background`, called on first run and when launched with `--background` (`Application.vala:173-175,205-231`; option entry `:8`). Window close calls `request_background` then destroys the window instead of quitting (`MainWindow.vala:212-213`).
- `hold ()` on first activation keeps the process alive (`Application.vala:167-170`).
- Desktop file sets `X-GNOME-UsesNotifications=true` and `MimeType=x-scheme-handler/mailto;` (`data/io.elementary.mail.desktop.in:9,12`).
- No launcher badge / unread count API is used in `src/` (verified: no `Unity`/`set_badge`/`Granite.Services.Application` hits).
- **When to copy**: both halves for any app that must notify while closed (portal request text is user-facing, `Application.vala:217`).

### 4. Swipe actions: `Hdy.Carousel` row

- `ConversationListItem` wraps its content grid between an `archive_affordance` (prepended) and `trash_affordance` (appended) in an `Hdy.Carousel` with scroll-wheel disabled and scrolls back to the content grid (`ConversationList/ConversationListItem.vala:93-98`). CSS classes `affordance`, `.trash` and `.conversation-list-item` live in `data/Application.css`.
- **When to copy**: the interaction (swipe row to archive/delete). `Hdy.Carousel` becomes `Adw.Carousel` in libadwaita but libadwaita 1.4+ rows should use swipe gestures or `Adw.SwipeTracker` instead.

### 5. Undo toast with action; error details via MessageDialog

- `Granite.Widgets.Toast` with `set_default_action (_("Undo"))`; the `default_action` signal calls `MoveOperation.undo_last_move ()`; titles use `ngettext` ("Message Archived/Moved/Deleted"), shown with `send_notification ()` (`MainWindow.vala:122-129,281-282,298-299,315-316`). The toast is added with `Gtk.Overlay.add_overlay` (`:125,133`).
- Errors: `MainWindow.send_error_message` builds a `Granite.MessageDialog` with `image_icon`/`badge_icon` and `show_error_details (error_details)` (`MainWindow.vala:343-363`).
- **When to copy**: the Undo-toast contract; port to `Granite.Toast` (`granite-7.9 lib/Widgets/Toast.vala:18`) in GTK4.

### 6. Welcome (accounts) state

- `Mail.WelcomeView : Gtk.Box` is hand-built instead of using `Granite.Widgets.Welcome`: 64px app icon with a `preferences-desktop-online-accounts` badge overlay, `Granite.STYLE_CLASS_H1_LABEL` title "Connect an Account", `STYLE_CLASS_H3_LABEL` description, a button opening `settings://accounts/online`, wrapped in an `Hdy.WindowHandle` (`src/WelcomeView.vala:21-90`, `Hdy.WindowHandle` at `:78`). Swapped in via `placeholder_stack.visible_child = welcome_view` when no accounts exist (`MainWindow.vala:200-206`).
- "No Message Selected" is a dim `Gtk.Label` with `STYLE_CLASS_H2_LABEL` + `DIM_LABEL` passed to `list_box.set_placeholder (placeholder)` (`MessageList.vala:101-107,117`).
- **When to copy**: the account-onboarding layout and `settings://accounts/online` handoff; use `Granite.Placeholder` / `Adw.StatusPage` in GTK4.

### 7. Web content and sandboxing

- `Mail.WebView : WebKit.WebView` (`src/WebView.vala:23`) calls `context.set_sandbox_enabled (true)`, sets a custom web-extension dir, and registers a `cid:` URI scheme for inline attachments (`:45-54`; sandbox at `:47`, `cid` scheme at `:49`). Remote images blocked unless `always-load-remote-images` or a per-sender entry in `remote-images-whitelist` (`data/io.elementary.mail.gschema.xml:30,45`). The menu item "Always Show Remote Images" is a stateful action created from GSettings (`Application.vala:158`, `FolderList.vala:60`).

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Application ID | `io.elementary.mail`, `ApplicationFlags.HANDLES_COMMAND_LINE` | `src/Application.vala:26-27` |
| Window minimum size | `width_request: 800`, `height_request: 600` | `src/MainWindow.vala:70-75` |
| State saving | `io.elementary.mail`: `window-maximized`, `window-size (ii)`, `paned-start-position` (190), `paned-end-position` (400), `selected-folder`, `hide-read-conversations`, `hide-unstarred-conversations`; per-account `io.elementary.mail.accounts` `expanded-folders`/`expanded`; restore in `activate`, write in `configure_event` (100 ms debounce); panes bound with `settings.bind` | `data/io.elementary.mail.gschema.xml:5-24,51-57`; `Application.vala:189-197`; `MainWindow.vala:174-177,366-387` |
| Header bar widgets & menu icon | see pattern 2; `open-menu-symbolic` `SMALL_TOOLBAR` in a bottom ActionBar | `FolderList.vala:63-72` |
| Dark style | `Granite.Settings` -> `gtk_application_prefer_dark_theme`; also forces `gtk_icon_theme_name = "elementary"` and the Blueberry stylesheet when the theme is not `io.elementary*` | `Application.vala:103-114,105-108,234-238` |
| Notifications / launcher / portals | `GLib.Notification`; `Xdp.Portal.request_background` (AUTOSTART); no badge | pattern 3 |
| i18n | `-DGETTEXT_PACKAGE`, `i18n.gettext`, `po/POTFILES` | `meson.build:65,74`; `po/meson.build:1` |
| Metainfo | `<developer id="org.elementaryos">elementary, Inc.`; `<branding>` primary `#ffe16b`; 2 screenshots; **non-empty OARS** | `data/mail.metainfo.xml.in:33-35,24-32,40-44,65-67` |
| .desktop | `Name=Mail`, `Comment=Send and receive mail`, `Keywords=Email;E-mail;Mail;`, `Categories=GNOME;GTK;Network;Email;`, `Actions=Compose;`; no `GenericName` | `data/io.elementary.mail.desktop.in:2-15` |
| CSS | `Application.css`: `.conversation-list-item`, `affordance` (+ `.start/.end`), `.card.collapsed`, titlebar undershoot gradient using `@borders` | `data/Application.css`; loaded at `Application.vala:116-118` |
| AppArmor | ships `io.elementary.mail.apparmor` into `/etc/apparmor.d` | `data/meson.build:22-23` |

## Deviations & novel findings

- The only app of the four with a **non-empty OARS block**: `social-chat=intense`, `social-info=mild`, `social-contacts=intense` (`mail.metainfo.xml.in:40-44`).
- `meson.build` lists no GTK dependency at all; GTK3-ness is only visible through WebKit/libportal pkg names and the code.
- Vendors its own `Mail.SourceList : Gtk.Bin` (a fork of Granite's removed SourceList) and a `VirtualizingListBox` (`src/SourceList/SourceList.vala:102`, `src/VirtualizingListBox/VirtualizingListBox.vala:23`); the many `Granite.Widgets.SourceList` hits in `src/` are doc comments inside the vendored file (e.g. `SourceList/SourceList.vala:37`), not real uses.
- App menu lives in a bottom `Gtk.ActionBar` of the sidebar, not in a header bar (`FolderList.vala:70-72`).
- Hard-forces `gtk_icon_theme_name = "elementary"` and swaps GTK theme to `io.elementary.stylesheet.blueberry` if the user theme is foreign (`Application.vala:105-108,234-238`): a GTK3 theming workaround with no GTK4 equivalent.
- Composer is its own `Hdy.ApplicationWindow` with `default-decoration` class on a flat `Hdy.HeaderBar` (`Composer.vala:8,87-88`).
- Version in meson (8.0.2) matches the newest metainfo release (`data/mail.metainfo.xml.in:72`, 2026-12-07), but screenshot URLs still point at tag 8.0.0 (`:26,29`).

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
