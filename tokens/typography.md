---
name: pantheon-typography
description: Text rules for Pantheon UI strings - Title Case vs sentence case per widget, punctuation, ellipsis, quotes, .desktop Name/GenericName/Comment formula, header label sizes. Use when writing or reviewing any user-visible string, tooltip, button label, menu item, dialog text or .desktop field.
---

# Typography & writing style

Source: HIG page reference/text and `app-launcher`, `widgets/*` (fetch with `scripts/fetch-docs.sh`).
**This differs from GNOME's HIG** - GNOME uses sentence case for most chrome, elementary uses Title Case for buttons and menus.

## Capitalization matrix

| Where | Case | Example from HIG |
|-------|------|------------------|
| Dialog title (rare - dialogs have no title bar text), welcome-screen title, button, menu item, search placeholder | **Title Case** (AP style: capitalize words > 3 letters, first and last) | "Open File", "Delete 13 Songs", "Search Contacts", "No Videos Open" |
| Labels, descriptions, tooltips, message-dialog primary and secondary text, notification titles | Sentence case | "This folder is empty" |
| `Comment=` in .desktop | Sentence case, no terminal punctuation, starts with a verb | "Browse and manage your files" |
| `GenericName=` | Title Case, no articles, no "app/program" | "Markdown Editor" |
| `Keywords=` | single Title Case words, `;`-terminated | `Folders;Browser;` |
| brand name "elementary" | always lowercase, even at sentence start | |

Tool buttons are icon-only with a tooltip (sentence case, **no** terminal period) that includes the shortcut:
`Granite.markup_accel_tooltip ({"<Ctrl>f"}, _("Find…"))` (HIG `button`; verified `Widgets/Utils.vala:140`).

## Punctuation

- Real ellipsis `…` (U+2026), never `...`. Use it when the action needs more input, opens a window/dialog, or confirms
  something dangerous ("Find…", "Preferences…", "Shut Down…"). Not on submenu items, not in placeholder text, not on
  tab/back buttons.
- Message dialog secondary text ends with a period; primary text and tooltips do not (questions keep `?`).
- Curly quotes (U+201C/U+201D), apostrophe U+2019, real minus U+2212 and times U+00D7. En dash for ranges,
  em dash for interjections.
- Include punctuation inside the translatable string; one space after a period.
- Name an action or a location, never a state: "Remove Account" good; "OK", "Low Battery" bad. Never "OK" as a
  dialog button label ("OK is not Okay").
- Window titles: content name, not app name/version/vendor/paths; join items with an em dash with spaces.

## .desktop formula (HIG `app-launcher`)

*Name is a(n) GenericName that helps you Comment.* `Name` is a bare brand ("Dexter", not "Dexter Address Book").

## Header sizes and type classes

`Granite.HeaderLabel` with `size = H1..H4` (CSS `title-1..4`; see `tokens/style-classes.md`). Default `H4`.
Measured sizes (Granite 7.9 `_label.scss`, `Header.scss`): `title-1` 24pt/700, `title-2` 18pt/300 (as a `HeaderLabel` heading 600), `title-3` 11pt, `title-4` bold; `dim-label` opacity 0.75; `small-label` 0.85rem; dialog primary text 1.22em/500. Table with cites: `tokens/theme-metrics.md`.
Core apps never set a px/pt `font-size` in CSS (two `em` exceptions in 18 repos): reach for these classes instead (`reference/core-app-conventions.md` section 4). In practice menu and button casing is not consistent across first-party apps (Mail "Mark As Unread" next to "Mark as Read"); follow the HIG table above.
