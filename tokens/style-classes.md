---
name: pantheon-style-classes
description: CSS style classes available to Pantheon apps - Granite.CssClass.* constants, deprecated Granite.STYLE_CLASS_* names, and which GTK/stylesheet classes (suggested-action, destructive-action, title-1..4) to use. Use when adding add_css_class(), styling buttons, or replacing deprecated constants.
---

# Style classes

Verified against Granite 7.9.0 `lib/Constants.vala` (the version apps build against, `granite-7`) and Granite `main`
(`granite-9`, in development, requires GTK >= 4.22). Granite 7.7.0 introduced `Granite.CssClass` and deprecated most
`STYLE_CLASS_*` constants.

## Use these (Granite >= 7.7.0)

| Constant | String | Notes |
|----------|--------|-------|
| `Granite.CssClass.ACCENT` | `accent` | text tinted with `@accent_color` |
| `Granite.CssClass.CARD` | `card` | raised container; HIG `lists`: put a list in a card instead of its own scrolled window |
| `Granite.CssClass.CHECKERBOARD` | `checkerboard` | transparency preview |
| `Granite.CssClass.CIRCULAR` | `circular` | `border-radius: 9999px` |
| `Granite.CssClass.DESTRUCTIVE` | `destructive` | styled via stylesheet `.destructive { @extend .destructive-action }` |
| `Granite.CssClass.SUGGESTED` | `suggested` | styled via stylesheet `.suggested { @extend .suggested-action }` |
| `Granite.CssClass.DIM` | `dim-label` | `opacity: 0.75` |
| `Granite.CssClass.SMALL` | `small-label` | `font-size: 0.85rem` |
| `Granite.CssClass.NUMERIC` | `numeric` | tabular figures |
| `Granite.CssClass.MONOSPACE` | `monospace` | |
| `Granite.CssClass.ERROR` / `SUCCESS` / `WARNING` | same | semantic text colors |
| `Granite.CssClass.DEVEL` | `devel` | **main/granite-9 only** |

Evidence for the `.suggested`/`.destructive` aliases: `stylesheet/src/gtk-4.0/widgets/_buttons.scss:184-190` (stylesheet 8.2.2).
HIG text still says `.suggested-action` / `.destructive-action`; both spellings work.

## Still current in 7.9 and main (not deprecated)

`STYLE_CLASS_BACKGROUND`, `_BADGE`, `_COLOR_BUTTON`, `_DEFAULT_DECORATION`, `_FLAT`, `_LARGE_ICONS`, `_OSD`, `_SIDEBAR`,
`_TERMINAL`, `_VIEW`. Transition constants `TRANSITION_DURATION_OPEN=250`, `_CLOSE=200`, `_IN_PLACE=100` exist in 7.9.0.

## Deprecated in 7.9.0 -> replacement (removed from `main`)

| Deprecated | Replace with |
|------------|--------------|
| `STYLE_CLASS_ACCENT/CARD/CHECKERBOARD/CIRCULAR/ERROR/SUCCESS/WARNING` | `Granite.CssClass.*` |
| `STYLE_CLASS_DESTRUCTIVE_ACTION` / `STYLE_CLASS_SUGGESTED_ACTION` | `CssClass.DESTRUCTIVE` / `CssClass.SUGGESTED` |
| `STYLE_CLASS_DIM_LABEL` / `STYLE_CLASS_SMALL_LABEL` | `CssClass.DIM` / `CssClass.SMALL` |
| `STYLE_CLASS_H1_LABEL`..`H4_LABEL` | `Granite.HeaderLabel` with `Size.H1`..`H4` (CSS `title-1`..`title-4`) |
| `STYLE_CLASS_BACK_BUTTON` | `Granite.BackButton` |
| `STYLE_CLASS_LINKED` | `Granite.Box` with `child_spacing = LINKED` |
| `STYLE_CLASS_MENU` / `_MENUITEM` | `Gtk.PopoverMenu` (+ `add_child()`) |
| `STYLE_CLASS_RICH_LIST` | `Granite.ListItem` |
| `STYLE_CLASS_KEYCAP` | `Granite.AccelLabel` |
| `STYLE_CLASS_MODE_SWITCH` | `Granite.ModeSwitch` |
| `STYLE_CLASS_MESSAGE_DIALOG` / `_TITLE_LABEL` | `Granite.MessageDialog` |
| `STYLE_CLASS_DIALOG_CONTENT_AREA` | `Granite.Dialog` |
| `STYLE_CLASS_FRAME` | `has_frame = true`, `CssClass.CARD`, or `Gtk.Frame` |
| `STYLE_CLASS_ROUNDED` | `CssClass.CARD` |
| `STYLE_CLASS_WARMTH`, `_TEMPERATURE` | none given |

Real apps still use the deprecated names (e.g. `screenshot-tool/src/SaveDialog.vala:183` uses
`STYLE_CLASS_SUGGESTED_ACTION`); do not copy them into new code. `scripts/lint-app.sh` flags them.
Apps that must also build against Granite 6 (GTK3) cannot use `Granite.CssClass` at all.

## Typography classes (from `lib/Styles/_label.scss`, 7.9)

`title-1` 24pt/700, `title-2` 18pt/300, `title-3` 11pt, `title-4` 700 at 0.8 opacity. Prefer
`Granite.HeaderLabel` (props: `label`, `size`, `mnemonic_widget`, `secondary_text`, `ellipsize`).

## Public color exports (`@define-color`, usable in app CSS)

`fg_color`, `bg_color`, `base_color`, `highlight_color`, `borders`, `selected_bg_color`, `selected_fg_color`
(Granite `lib/Styles/_exported.scss`) and `accent_color` (set at runtime by `Granite.StyleManager`,
`StyleManager.vala:186-195`). Palette steps: `tokens/palette.md`.

## Your own CSS

If the app's GResource base path contains `Application.css`, Granite loads it automatically at application priority
(`StyleManager.vala:84-95`, 7.9). Videos, Music, Camera and Tasks rely on this and contain no `CssProvider` code.
