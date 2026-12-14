---
name: pantheon-spacing
description: Spacing, margin, radius and sizing values for Pantheon apps (HIG minimums, Granite.Box.Spacing, Granite's 2px grid, window radius). Use when laying out widgets, choosing margins/padding, or reviewing "off-grid" values in Vala/CSS.
---

# Spacing & sizing

**Correction to a common assumption:** Pantheon does not use an 8px grid. Two verified sources:

| Source | Rule |
|--------|------|
| HIG `widgets/creating-layouts` | window content: **12px minimum** from window border; labels **12px minimum** from their widget; horizontal spacing between buttons **6px** |
| Granite `lib/Styles/STANDARDS.md` | "Granite uses a base grid unit of **2px**." Radii nest: buttons 4px inside 8px window/popover radii. |
| Granite `lib/Styles/Common/_common.scss:2,5` | `$window_radius: 9px`, `$button-spacing: 0.5rem` |
| Granite `lib/Styles/Common/_utilities.scss:1` | `rem($pixels, $text-size: 9pt)` - sizes scale with the **9pt base font**, so px values in Granite CSS are nominal, not fixed device pixels |

So: use HIG minimums (12 / 6) and the Granite spacing classes below; keep other values even numbers.
Multiples of 6 and 12 are the de-facto layout rhythm (see audits); 8/16/24 are not a Pantheon rule.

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

HIG gives no numeric minimum window size. Observed in real apps (see `audits/`): Terminal sets
`MINIMUM_WIDTH = 600`, `MINIMUM_HEIGHT = 400` (`terminal/src/Application.vala:7-8`). Do not copy GNOME's 360px phone rule:
Pantheon targets the desktop and the HIG has no adaptive/phone section.
Dialogs and alerts "should not display a window title" (HIG `container-widgets`).

## Icon sizes

See `tokens/icons.md`.
