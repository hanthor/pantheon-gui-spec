# Core app: Mail
> App ID `io.elementary.mail` (src/Application.vala:26) · Repo `elementary/mail` · Commit `7206303f3863c0a1085b2b8c85ed59c3e3728db6` (2026-12-08) · Toolkit: **GTK3** (meson.build:15 granite >= 6.0.0, :17 libhandy-1, :26 webkit2gtk-4.1, :29 libportal-gtk3) ·
> Audit: `audits/mail.md` (not repeated here)

All cites are `path:line` in `mail` at the commit above. Theme cites: `stylesheet-8.2.2/src/gtk-3.0/...`. Granite 6 widget internals are unverified. Every item is [GTK3]; there is no GTK4 variant in this repo.

## 1. Window
- [GTK3] `Hdy.ApplicationWindow`, no `Gtk.HeaderBar` on the window: three `Hdy.HeaderBar`s, one per pane, linked by `Hdy.HeaderGroup` + vertical `Gtk.SizeGroup` (src/MainWindow.vala:21, :165-173).
- Minimum: `width_request: 800`, `height_request: 600` (src/MainWindow.vala:75-79).
- Default: schema `window-size` `(1024, 750)` (data/io.elementary.mail.gschema.xml:10-11), applied via `set_allocation` (src/Application.vala:192-193); `window-maximized` default false (schema:5-6) restored at src/Application.vala:195-196. No `set_default_size`.
- Paned positions persisted: `paned-start-position` 190, `paned-end-position` 400 (schema:15-21; bound at src/MainWindow.vala:176-177). `paned_end` position includes the folder pane, so the conversation list is 400 - 190 = 210 px wide by default (derived from :149-155).
- Single main window: reuses an existing `MainWindow` (src/Application.vala:180-190). Close button hides to background (`request_background`, src/MainWindow.vala:212-216). Composers are separate `Gtk.Window`s (below).
- Composer: `default_width = 680`, `default_height = 500`, title "New Message" (src/Composer.vala:297-299). Signature editor: 500 x 300 (src/Dialogs/SignatureDialog/SignatureDialog.vala:187-188); Alias dialog 500 x 300 (src/Dialogs/AliasDialog/AliasDialog.vala:109-110).

## 2. Header bar
All `Hdy.HeaderBar`, all `Gtk.STYLE_CLASS_FLAT` ("flat"): folder pane (src/FolderList/FolderList.vala:37-41), conversation pane (src/ConversationList/ConversationList.vala:110-114), message pane (src/MessageList/MessageList.vala:89-92). Composer header is flat + `default-decoration`, `has_subtitle = false` (src/Composer.vala:83-88).
| Pane | Position | Widget (icon, size) | Tooltip |
|---|---|---|---|
| Folders | end | Button `mail-message-new`, `LARGE_TOOLBAR`, action `win.compose_message` | "Compose new message" + accel (FolderList.vala:28-35, :40) |
| Conversations | title | `Gtk.SearchEntry`, placeholder "Search Mail", hexpand (ConversationList.vala:82-86, :111) | none |
| Conversations | end | MenuButton `mail-filter-symbolic`, `SMALL_TOOLBAR`, popover (:103-108, :113) | "Filter Conversations" |
| Messages | start | Buttons `mail-reply-sender`, `mail-reply-all`, `mail-forward`, all `LARGE_TOOLBAR` (MessageList.vala:23,32,41, :93-95) | "Reply" / "Reply All" / "Forward" + accel |
| Messages | end (right to left) | `edit-delete`, `mail-archive`, `mail-move` (MenuButton, popover), `edit-mark` (MenuButton, menu model), all `LARGE_TOOLBAR` (:56-99) | "Move conversations to Trash" + accel / "Move conversations to archive" + accel / "Move Conversation to…" / "Mark Conversation" |
- No suggested-action, circular or image-button class in any header; every button is an icon-only default button inside a flat bar. Icons not in `reference/icon-names.txt`: `mail-filter-symbolic`, `mail-move`, `mail-archive`, `mail-archive-symbolic` (the app ships its own, data/io.elementary.mail.gresource.xml:9, :22, :25), also `mail-drafts`, `mail-sent`, `preferences-desktop-online-accounts`, `process-error-symbolic`, `io.elementary.mail` (unverified source).
- Composer bottom `Gtk.ActionBar` (flat, `margin_top = 1` "Workaround styling issue"): start `edit-delete-symbolic` ("Delete draft"), `mail-attachment-symbolic` ("Attach file"), `document-edit-symbolic` MenuButton ("Insert Signature…", direction UP); end "Send" button (`mail-send-symbolic` + label) with `suggested-action`, `margin_top/bottom/start = 6`, initially insensitive (src/Composer.vala:228-275). Format toolbar: `.linked` ToggleButtons bold/italic/underline/strikethrough `MENU` size + `format-text-clear-formatting-symbolic`, `insert-link-symbolic` (src/EditorToolbar.vala:54-108).

## 3. Navigation / sidebars
- [GTK3] Folder pane: `Gtk.Box` with class `sidebar`, `width_request = 100`, containing header bar, a `ScrolledWindow` (hscroll NEVER) around the app's own `Mail.SourceList` (a `Gtk.TreeView` fork with cell renderers, src/SourceList/SourceList.vala:1043-1046 `sidebar` class, `headers_visible = false`), and a flat `ActionBar` with a single `open-menu-symbolic` (`SMALL_TOOLBAR`, tooltip "Menu", `use_popover = false`) at end (FolderList.vala:63-79). Default width 190 (see 1); `Gtk.Paned` `pack1(..., false, false)` = not resizable-shrinkable (src/MainWindow.vala:150).
- Cell padding: expander `xpad = 3`, badge `xpad = 3` / `xalign = 1`, text `xpad = 6`, spacer `xpad = 3` (SourceList.vala:1057, :1061-1062, :1070, :1081, :1213).
- Rows: items use `ThemedIcon` with names `mail-inbox`, `mail-drafts`, `mail-outbox`, `mail-sent`, `mail-archive`, `user-trash` / `user-trash-full`, `edit-flag`, fallback `folder` (src/FolderList/FolderItemModel.vala:73-103). Pixel size is set by the cell renderer: unverified.
- Section header: top "All Mailboxes" (`SessionItemModel`, src/FolderList/SessionItemModel.vala:28, `collapsible = false`, shown only with >= 2 accounts, :41-49) with Inbox/Archive/Sent (src/FolderList/GroupedFolderItemModel.vala:38-46); then one expandable per account named `display_name` (AccountItemModel.vala:46).
- Conversation list: `VirtualizingListBox` (custom, src/VirtualizingListBox/), single selection, `width_request = 158` on its scrolled window (ConversationList.vala:116-121), box carries `view` class (:48), bottom flat ActionBar with `view-refresh-symbolic` (`SMALL_TOOLBAR`, "Fetch new messages" + F12) crossfading to a `Gtk.Spinner` ("Fetching new messages…") (:123-157).
- Message pane: `Gtk.ListBox` `selection_mode = NONE`, class `background` (MessageList.vala:109-117), rows are `card`s.

## 4. Layout metrics
Hard-coded px (no Granite.Box spacing enums anywhere in src/; `grep -c 'Granite.Box\|Granite.SpacingUnit'` = 0):
- 12 (recurring, dominant): conversation row grid margins 4x12 and `column_spacing = 12` (ConversationListItem.vala:66-71); message card margins 4x12 (MessageListItem.vala:68-71); message header grid margins 4x12 + `column_spacing = 12` (:250-255); info bars margins 4x12 (:274-277, :290-293, :308-311); folder-row margins 12 h (FolderRow.vala:59-60); popover search margins 12 (FolderPopover.vala:14-17); dialog margins (InsertLinkDialog.vala:52-54, SignatureDialog.vala:155-157); `welcome_overlay` `column_spacing = 12` (WelcomeView.vala:65).
- 6: conversation `row_spacing = 6` (ConversationListItem.vala:72); folder row margin v 6 + box spacing 6 (FolderRow.vala:57-58, :55); recipient grid margins 6 + `column_spacing = 6` (Composer.vala:189-193); attachment button margins 6 + column_spacing 6 (AttachmentButton.vala:41-44, :63-67); header fields grid spacing 6 (MessageListItem.vala:136-137); editor toolbar `margin_start/bottom/spacing = 6` (EditorToolbar.vala:112-114); WelcomeView icon `margin_bottom = 6` (:30).
- 3: swipe affordance box spacing 3 (ConversationListItem.vala:237); filter popover box margins top/bottom 3 (ConversationList.vala:91-94); action grid `column_spacing = 3` (MessageListItem.vala:241); composer attachment chips margin 3 (Composer.vala:1039-1042, :1053-1056).
- Others: Welcome icon `pixel_size = 64` (WelcomeView.vala:32), badge overlay `Gtk.IconSize.DIALOG` (:35), welcome button `margin_top = 24` (:60); `Hdy.Avatar (48, ...)` (MessageListItem.vala:98); folder popover `width_request = 250`, `max_content_height = 350` (FolderPopover.vala:55-68); attachment preview `IconSize.DND` (AttachmentButton.vala:74); composer attachment `pixel_size = 24` (Composer.vala:1021).
- Icon sizes used by IconSize enum: `MENU` (status icons, swipe icon, format/composer action bar), `SMALL_TOOLBAR` (refresh, filter, menu), `LARGE_TOOLBAR` (header actions, compose), `DND`/`DIALOG` (placeholders, welcome).
- CSS (rem/em/px): gradient stop `0.444rem` (data/Application.css:6); `.card.collapsed { margin-bottom: -64px }` (:10-12); `affordance { padding: 1em }`, radius `0.5em` (:18-33); `entry button label { padding: 0 3px }` (:58-61).

## 5. Typography
- Classes: `Granite.STYLE_CLASS_H1_LABEL` + `H3_LABEL` on welcome title/description (WelcomeView.vala:50, :57); `H3_LABEL` on conversation sender (ConversationListItem.vala:43); `H2_LABEL` + `dim-label` on "No Message Selected" (MessageList.vala:106-107); `dim-label` on date (ConversationListItem.vala:64) and "From:/To:/Subject:/Cc:" labels (MessageListItem.vala:106,112,118,152); `STYLE_CLASS_SMALL_LABEL` on affordance label (ConversationListItem.vala:235) and placeholder subtitles; `STYLE_CLASS_BADGE` + flat on thread count (:48-49).
- Resolved (stylesheet-8.2.2/src/gtk-3.0/_typography.scss): `.h1` 24pt/700 (:1-5), `.h2` 18pt/300 (:7-11), `.h3` 11pt (:13-15), `.small-label` 0.85em (:30-33), `.dim-label` opacity 0.75 (:138-140); `.badge` min 22px = `rem(22px)` (widgets/_badges.scss:17-18).
- Hard-coded: `.unread-message { font-weight: bolder }` (data/Application.css:80-82); `affordance label { font-weight: 600 }` (:35-38). No `font-size` and no Pango `size=` in app CSS/markup.

## 6. Colours
- data/Application.css (82 lines, gresource: data/io.elementary.mail.gresource.xml). Named palette: `@GRAPE_500` mixed 0.3 into `@theme_bg_color`, text mixed 0.6 (archive affordance, :40-43); `@STRAWBERRY_500` 0.3 / `@error_color` 0.6 (trash, :45-48); `@borders`, `@menu_separator` (:4, :15); `@accent_color` for checked token buttons (:71-74); `@text_color` alpha 0.15 focus (:68).
- Accent: unread sender and unread status icon use `Granite.STYLE_CLASS_ACCENT` (ConversationListItem.vala:169, :173). Other classes: `Granite.STYLE_CLASS_CARD` (MessageListItem.vala:85), `Gtk.STYLE_CLASS_ERROR` on unknown attachment size (AttachmentButton.vala:101) and delete button (SignatureDialog.vala:129), `Gtk.STYLE_CLASS_DESTRUCTIVE_ACTION` (see 7), `Gtk.STYLE_CLASS_FRAME` on info bars (MessageListItem.vala:282, :299).
- Radius/elevation: only `0.5em` on swipe affordances; card elevation from theme (`.card` `shadow(2)`, `.card.collapsed` `shadow(1)` + `bg-color(2)`: widgets/_cards.scss:6-27). Row divider `box-shadow: 0 -1px 0 @menu_separator` (Application.css:15).

## 7. Dialogs and menus
- Dialogs: `Granite.MessageDialog` (error/confirm) and `Granite.Dialog` (InsertLink, Alias). Button order is Cancel/secondary first, then the action.
| Dialog | Primary / secondary | Buttons |
|---|---|---|
| Discard draft (Composer.vala:753-766) | "Permanently delete this draft?" / "You cannot undo this action, nor recover your draft once it has been deleted." image `mail-drafts` badge `edit-delete` | "Cancel", "Delete Draft" (destructive-action) |
| No subject (:788-800) | "Send without subject?" / "This message has an empty subject field. The recipient may be unable to infer its scope or importance." image `mail-send` | "Don't Send", "Send Anyway" (destructive-action) |
| Attachment trust (MessageListItem.vala:690-700) | "Trust and open “%s”?" / "Attachments may cause damage to your system if opened. Only open files from trusted sources." `dialog-warning` | CANCEL, "Open Anyway" (destructive-action) |
| Insert link (InsertLinkDialog.vala:29-72) | labels "URL:", "Link Text:" | "Cancel", "Insert Link" (suggested-action) |
| Aliases (AliasDialog.vala:108-112) | title "Aliases" | "Close" |
- Error dialogs: `Granite.MessageDialog` with `dialog-error` badge, e.g. "Couldn't archive message" / "Couldn't move message" / "Couldn't delete message" (src/MainWindow.vala:285,302,319, builder :343-364).
- Toasts (`Granite.Widgets.Toast`): "Message Archived" / "Message Moved" / "Message Deleted" (ngettext) with default action "Undo" (src/MainWindow.vala:123, :281, :298, :315).
- App menu (Folders action bar, `Menu` model, `use_popover = false`): "Always Show Remote Images" | section: "Edit Signatures…", "Account Settings…" (FolderList.vala:55-61).
- Mark menu: "Mark as Unread", "Mark as Read", "Star", "Unstar" (MessageList.vala:50-54). Message "More" menu (`view-more-symbolic`, flat): section "Reply", "Reply All", "Forward" | "Print…" (MessageListItem.vala:209-238). Conversation context menu: "Move To Trash", "Mark As Unread" / "Mark as Read", "Star" / "Unstar" (ConversationListItem.vala:195-207), note inconsistent casing "Mark As Unread" vs "Mark as Read". Attachment: "Open", "Save As…" (AttachmentButton.vala:57-58). Account context: "Edit Aliases…" (AccountItemModel.vala:155). Filter popover: `Granite.SwitchModelButton` "Hide read conversations", "Hide unstarred conversations" (ConversationList.vala:88-89). Info bars: "This message contains a Calendar Event." + "Open in Calendar"; "This message contains remote images." + "Show Images", "Always Show from Sender" (MessageListItem.vala:281-302).
- Swipe: Hdy.Carousel, left "Archive" (`mail-archive-symbolic`), right "Trash" (`edit-delete-symbolic`) (ConversationListItem.vala:83-99).

## 8. Empty states
- No account: custom grid (not Granite.Placeholder): `io.elementary.mail` 64 px icon + `preferences-desktop-online-accounts` DIALOG badge, title "Connect an Account" (H1), "Mail uses email accounts configured in System Settings." (H3), button "Online Accounts…" (suggested-action) (src/WelcomeView.vala:28-62); left-aligned text (`xalign = 0`, `max_width_chars = 70`).
- No message: `Gtk.Label` "No Message Selected" (H2 + dim) as ListBox placeholder (MessageList.vala:101-117).
- Folder popover: `edit-find-symbolic` DND, "No mailboxes found" / "Try changing search terms" (dim + small) (FolderPopover.vala:20-30). Signatures: "No Signatures" / "Add signatures using the button in the toolbar below" (SignatureDialog.vala:40-49); Aliases: "No Aliases" / "Add aliases using the button in the toolbar below" (AliasDialog.vala:34-43).
- Empty conversation list: no placeholder in `ConversationList.vala` or `VirtualizingListBox` (grep 'placeholder' = 0 matches in VirtualizingListBox).

## 9. Shortcuts (set_accels_for_action)
| Accel | Action | Cite |
|---|---|---|
| Ctrl+N | win.compose_message | src/MainWindow.vala:85 |
| F12 | win.refresh | :86 |
| Ctrl+R / Ctrl+Shift+R / Ctrl+Shift+F | reply / reply-all / forward | :87-89 |
| Ctrl+Shift+I / Ctrl+Shift+U | mark-read / mark-unread | :90, :92 |
| Ctrl+L / Ctrl+Shift+L | mark-star / mark-unstar | :91, :93 |
| Ctrl+Shift+A | archive | :94 |
| Delete, BackSpace | trash | :95-96 |
| F11 | full-screen | :97 |
| Ctrl+Q | app.quit | src/Application.vala:130 |
| Ctrl+Return | send | src/Composer.vala:74 |
| Alt+I, Shift+Ctrl+A | attach | :73 |
| Ctrl+K, Ctrl+%, Ctrl+U | insert link, strikethrough, underline | src/EditorToolbar.vala:41-48 |
| Ctrl+B / Ctrl+I | bold / italic (tooltip only here, WebKit handles) | :55, :62 |

## 10. Settings
n/a: no preferences window. Persisted toggles live in menus/popovers: `always-load-remote-images` (default true), `hide-read-conversations`, `hide-unstarred-conversations` (schema:30-41); accounts are delegated to System Settings (`settings://accounts/online`, src/WelcomeView.vala:87).

## 11. Distinctive facts / deviations
- `skills/header-bar-menus` rule 3 says the menu button is "`open-menu-symbolic` ... `primary = true` so F10 opens it" and sits "last" in the header; Mail puts it in a bottom ActionBar of the sidebar with no `primary` and tooltip "Menu" without accel (FolderList.vala:63-72).
- `tokens/spacing.md`: "keep other values even numbers"; Mail uses odd 3 (section 4) and 9 (FolderPopover.vala:15, SignatureDialog.vala:91). Spacing is literal integers (12/6/3), never `Granite.Box` enums (those exist from Granite 7.7 only).
- Header actions are `LARGE_TOOLBAR` icon-only buttons in flat bars, no text labels even for Reply/Forward; three header bars via `Hdy.HeaderGroup`.
- Mixed casing in one menu: "Mark As Unread" vs "Mark as Read" (ConversationListItem.vala:198-200).
- `.card.collapsed { margin-bottom: -64px }` negative-margin hack on top of the theme's collapsed card (Application.css:10-12).
- Own icons shipped in gresource for mail-archive, mail-move, mail-filter-symbolic: they are not in the shared theme catalogue.

Unverified: Granite 6 internals (`Granite.Dialog` content margins, `Granite.MessageDialog` icon size, `Toast`, `OverlayBar`, `SwitchModelButton` row heights); source-list icon pixel size and row height (cell renderers); real rendered widths of the conversation pane (derived 210 px); `mail-filter-symbolic`/`mail-move` look (shipped in gresource only).
