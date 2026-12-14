# Core app: Screenshot
> App ID `io.elementary.screenshot` (`src/Application.vala:55`) · Repo github.com/elementary/screenshot · Commit `7fdb2fb264e6a4d83f7f65d21bed7faccfd55fb9` (2026-11-21) · Toolkit: **GTK4** (`meson.build:44` `gtk4 >= 4.10`, `:45` `granite-7 >= 7.0.0`) ·
> Audit: `audits/screenshot-tool.md` (not repeated here)

Paths are relative to the screenshot repo at that commit. Theme numbers cite `stylesheet-8.2.2/src/gtk-4.0/...` and `granite-7.9/lib/...`. All items are [GTK4]. The app has no main window: the only UI is one save dialog and one error dialog.

## 1. Window
- No main window. `activate` captures (portal, or backend with CLI flags) and then shows `SaveDialog` (`src/Application.vala:92-103,143-169`).
- Dialog default size 500 x 500 (`default_width = 500; default_height = 500`, comment "Prevent large dialog size with large screenshots") (`src/SaveDialog.vala:163-164`). No minimum size set (grep `size_request`: only the preview, below).
- Titlebar: none; `Granite.Dialog` sets an invisible `Gtk.Label` as titlebar and `deletable = false` (`granite-7.9/lib/Widgets/Dialog.vala:67,83-86`; app also passes `deletable: false`, `modal: true`, `src/SaveDialog.vala:34-35`). Window title string "Screenshot" (`:38`) is not drawn.
- Multi-window: n/a (one dialog per capture; Cancel re-runs `take_screenshot`, `Application.vala:163-165`).
- Desktop actions: "Screenshot of the Whole Screen", "Screenshot of the Current Window", "Screenshot of a Selected Area" (`data/screenshot.desktop.in:10-22`). CLI flags `--window/-w`, `--area/-r`, `--screen/-s`, `--delay/-d`, `--grab-pointer/-p`, `--redact/-e`, `--clipboard/-c` (`Application.vala:43-49`).

## 2. Header bar
n/a: no header bar (hidden titlebar, `Dialog.vala:83-86`).

## 3. Navigation / sidebars
n/a.

## 4. Layout metrics
Hard-coded px (all in code; no .ui/.css):
- Preview `Gtk.Picture` `height_request = 128`, margin_top 18, margin_bottom 18 (`SaveDialog.vala:69-73`).
- "Folder" header label `margin_top = 18` (`:138-140`).
- Validation message revealer `margin_top = 3` (`:109-113`); label `max_width_chars = 55`, wrap, right aligned (`:99-105`).
- Folder button content box `spacing = 3` with folder image, name label (hexpand, START) and arrow icon `view-more-horizontal-symbolic` (`:153-156,151`); icon verified.
- Drag icon `image-x-generic` looked up at 32 px (`:58-66`); verified in `icon-names.txt`.
- Content children appended in order with no extra spacing set: HeaderLabel "Save Image as…", preview, "Name" label, entry, validation revealer, "File Type" label, combo, "Folder" label, folder button (`:166-175`). Row gaps therefore come from the `Gtk.Dialog` content area / `Granite.HeaderLabel`, whose internals are not in scope: unverified.
- Theme dialog margins (not set by the app): `.dialog-content-area { margin: rem(12px); margin-top: rem(18px) }` and `.dialog-action-area { margin: rem(12px) }` (`gtk-4.0/widgets/_windows.scss:94-101`); action buttons `min-width: rem(60px)`, 6px between buttons as `rem(6px)` (`gtk-4.0/widgets/_boxes.scss:3-9`); `window.dialog.csd` radius `rem(6px)` (`_windows.scss:73-74`).
- Recurring: 18 (3 occurrences), 3 (2). No Granite.Box spacing enums. No pixel_size set on icons.

## 5. Typography
- `Granite.HeaderLabel` x4: "Save Image as…" (`:79`), "Name" (`:90`), "File Type" (`:115`), "Folder" (`:138`). Default `size = H4` which adds class `title-4` (`granite-7.9/lib/Widgets/HeaderLabel.vala:51,143`) and its label gets class `heading` (same file `:113`). Whether the app sets a different size: no (grep `size =`: none). Resolved font size of `heading`/`title-4`: unverified (not in stylesheet `_typography.scss`).
- Validation text: `Granite.STYLE_CLASS_SMALL_LABEL` (`small-label`, `0.85em`, `gtk-4.0/_typography.scss:8-11`) + `Granite.STYLE_CLASS_ERROR` (`error`) (`SaveDialog.vala:106-107`; `Constants.vala:119,174`).
- No hard-coded font-size or weight; no CSS file.

## 6. Colours
- No app CSS. Preview classes: `card`, `checkerboard`, `rounded` (`SaveDialog.vala:74-76`). Resolved: `.card` shadow(2), `.rounded` radius `rem(3px)` (`gtk-4.0/widgets/_cards.scss:6-31`); `.checkerboard` is `bg-color(3)` with 45deg gradients at `rem(9px)`/`rem(26px)` (`gtk-4.0/widgets/_index.scss:11-20`).
- Save button: `Granite.STYLE_CLASS_SUGGESTED_ACTION` (`SaveDialog.vala:183`). Validation: `Granite.ValidatedEntry` `is_valid` toggles error state (`:92,188,193`).
- Icons shipped in gresource: `grab-area-symbolic`, `grab-screen-symbolic` (+ `-dark`), `grab-window-symbolic` at 32x32 and 32x32@2 (`data/gresource.xml:3-10`); no reference in `src/` (grep `grab-area|grab-screen|grab-window` in `src/`: none), so they are unused by the current UI.

## 7. Dialogs and menus
- `SaveDialog : Granite.Dialog` (`SaveDialog.vala:23`). Button order as added: "Copy to Clipboard" (response 0), "Cancel" (CANCEL), "Save" (APPLY, `receives_default = true`, class `suggested-action`) (`:177-183`). `Granite.Dialog.add_button` grabs focus on each added button, so the last (Save) has focus (`Dialog.vala:93-98`); name entry `activates_default = true` (`:93`). Cancel goes back to capture again (`:210-212`; `Application.vala:163-165`).
- Fields: name entry default text "Screenshot from %s" with `%Y-%m-%d %H.%M.%S`, plus `@%ix` suffix at scale > 1 (`:81-88`); file type `Gtk.ComboBoxText` png / jpeg / bmp / tiff (`:117-121`); folder button opening `Gtk.FileDialog` titled "Select Screenshots Folder…", accept "Select" (`:218-223`).
- Validation strings: "Filename can't be blank", "Filename can't contain “/”" (`:187,190`); Save disabled while invalid (`:197`).
- Error: `Granite.MessageDialog.with_image_from_icon_name` primary "Could not capture screenshot", secondary "Image not saved", icon `dialog-error`, `ButtonsType.CLOSE`, `show_error_details (message)` (`Application.vala:207-216`).
- No menus, popovers or toasts.

## 8. Empty states
n/a.

## 9. Keyboard shortcuts
| Accel | Action | Cite |
|---|---|---|
| Ctrl+Q, Escape | `app.quit` | `src/Application.vala:89` |
| Enter (default response) | Save | `SaveDialog.vala:93,182` |
Nothing else (grep `accel`: 1 call).

## 10. Settings
n/a: no preferences UI. GSettings keys `format` (default "png") and `folder-dir` (default "") (`data/gschema.xml:3-7`) are written from the dialog (`SaveDialog.vala:215,230`).

## 11. Distinctive facts
- No header bar and no window: a modal `Granite.Dialog` with an invisible titlebar and `deletable = false`. Escape quits the whole app (`Application.vala:89`), not just the dialog.
- Button order is Copy to Clipboard, Cancel, Save (affirmative last, suggested style); note "Cancel" re-triggers a new capture rather than dismissing (`Application.vala:163-165`), and the only dismiss path is Escape/Ctrl+Q.
- Dialog action buttons use no icons and no destructive class.

Unverified: spacing between content rows (depends on `Gtk.Dialog` content area and `Granite.HeaderLabel` internals); resolved size of `title-4`/`heading`; rendered size of the 128 px preview (width is not constrained); whether `Granite.ValidatedEntry` draws its error state via theme or icon; the portal capture flow (no UI from this app).

Resolved after this note was written: `title-1..4`, `dim-label`, `small-label` sizes come from Granite 7.9 `lib/Styles/_label.scss` (24pt/700, 18pt/300, 11pt, bold) and are tabulated in `tokens/theme-metrics.md`; any "unverified" about those classes above is superseded.
