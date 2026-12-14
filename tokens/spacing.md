---
name: pantheon-spacing
description: Spacing, margin, radius and sizing values for Pantheon apps (HIG minimums, Granite.Box.Spacing, Granite's 2px grid, window radius). Use when laying out widgets, choosing margins/padding, or reviewing "off-grid" values in Vala/CSS.
---

# Spacing & sizing

**Correction to a common assumption:** Pantheon does not use an 8px grid. Sources:

| Source | Rule |
|--------|------|
| HIG `widgets/creating-layouts` (Spacing) | window content: **12px (minimum)** from the window border; labels **12px (minimum)** from their widgets; "Horizontal spacing between buttons is 6px". No grid rule anywhere in the 36 HIG pages fetched 2026-12-14 (the only "grid" is a Grid view-mode example in `selection-controls`) |
| Granite `lib/Styles/STANDARDS.md` | "Granite uses a base grid unit of **2px**"; some bordered widgets are "off-by-one" |
| Granite `lib/Styles/Common/_utilities.scss:1-14` | `rem($pixels, $text-size: 9pt)` = `px / 9pt * 1rem`: nominal px scale with the text size; at the default `Inter 9` 12px = 1rem (`tokens/theme-metrics.md`) |
| Practice, 18 first-party repos | literal margin/spacing: **12 (305 uses), 6 (252), 3 (102)**, then 24 (17), 9 (10), 18 (5); 8 and 16 never; 32 once (`reference/core-app-conventions.md` section 1) |

So: use **12** for outer margins and between groups, **6** between related controls and in rows, **3** for tight gaps (separators, list ends, badges), **24** between sections. 3 and 9 are odd and legitimate (the theme itself uses `rem(3px)` radii and paddings); the earlier rule "keep other values even" was wrong. Prefer `Granite.Box` spacing enums or `rem` CSS so values follow text size; `scripts/lint-app.sh` warns on literal 8/16/32.
Radii (do not hard-code; use classes): in runtime 9.1 the CSD window, header bar and popover radius is 6px and controls 3px (stylesheet 8.2.2); the Granite-widget sheet has `$window_radius: 9px` (`granite-7.9/lib/Styles/Common/_common.scss:2`); Granite main derives all radii from `--window-radius` (`tokens/theme-metrics.md`).

## Granite.Box (since 7.7.0): stop hand-setting `spacing`

`Granite.Box (orientation, child_spacing)` maps an enum to CSS classes
(`granite-7.9/lib/Widgets/Box.vala:14-35`, `lib/Styles/Granite/Box.scss`):

| `Granite.Box.Spacing` | CSS class | Value | Use for (from source comments) |
|---|---|---|---|
| `NONE` | - | 0 | |
| `HALF` | `border-spacing-half` | `0.5rem` | related controls such as `Gtk.CheckButton` |
| `SINGLE` (default) | `border-spacing-single` | `1rem` | default box spacing |
| `DOUBLE` | `border-spacing-double` | `2rem` | between sections, usually separated by a `Granite.HeaderLabel` |
| `LINKED` | `linked` | - | tightly grouped `Gtk.ToggleButton`s |

```vala
var form = new Granite.Box (VERTICAL, DOUBLE);   // section spacing
form.append (new Granite.HeaderLabel (_("Appearance")));
```

## Window & dialog sizes

HIG gives no numeric window size. Measured defaults (`reference/core-app-conventions.md` section 1): 1000-1024 wide by 680-750 tall for Mail, Calendar, Tasks, Files, Videos, Photos, Terminal; 650 x 475 Music; 500 x 500 Screenshot dialog. Minimums, where set: Files 500x300, Code 450x400, Terminal 600x400 (`terminal/src/Application.vala:7-8`), Calendar 625x400, Mail 800x600. Four of ten windowed apps set none. Do not copy GNOME's 360px phone rule: Pantheon targets the desktop and the HIG has no adaptive section.
Dialogs and alerts "should not display a window title" (HIG `container-widgets`). Theme dialog metrics: content margin 12 (18 top), action area margin 12 (16 top), button `min-width` 60, 6 between buttons (`tokens/theme-metrics.md`).

## Icon sizes

See `tokens/icons.md`. All measured control, popover and container numbers: `tokens/theme-metrics.md`.
