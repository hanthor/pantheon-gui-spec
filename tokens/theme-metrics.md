---
name: pantheon-theme-metrics
description: Measured numbers of the elementary GTK theme (button/entry/headerbar/popover/menu/list/switch/scale/tooltip paddings, radii, min sizes, window and dialog metrics, default font and rem rule), read from the stylesheet 8.2.2 and Granite 7.9 SCSS shipped in runtime 9.1, plus how Granite main differs. Use when you must match the platform's real sizes, reason about heights, or review CSS overrides.
---

# Theme metrics (measured from SCSS, not rendered)

**Method and limits.** Every number below is read from SCSS; nothing was rendered under the elementary theme in this repo. "Derived" values add arithmetic on top of read values and assume a 16px icon and a 1px border.
Which sheet applies: runtime `io.elementary.Platform//9.1` carries `stylesheet` tag **8.2.2** (`flatpak-platform:io.elementary.Sdk.json.in:98-104`) and `granite-7` tag 7.9.0 built with only `-Ddemo=false` (`:177-186`).
Granite 7.9's own copy of the Gtk sheet (`lib/Styles/Gtk/*`) is compiled only with option `gtk-stylesheets`, default `false` (`granite-7.9/meson_options.txt:4`; `lib/StyleManager.vala:60-62` then sets the theme to `Granite-empty`), so **in the runtime the widget theme is stylesheet 8.2.2 and Granite 7.9 adds only the Granite-widget sheet** (`lib/Styles/Granite/*`).
Citations: `ss:` = `elementary/stylesheet` @ `9cfb767` (tag 8.2.2) `src/gtk-4.0/` (the `src/gtk-3.0/` tree has the same button/headerbar numbers, `ss3:`); `gr:` = `elementary/granite` @ `8dc2b71` (tag 7.9.0) `lib/Styles/`.

## Base units

| Fact | Value | Source |
|------|-------|--------|
| Default UI font | `Inter 9` (GTK and GSettings default); document font `Open Sans 10`; monospace `Roboto Mono 10` | `elementary/default-settings@915d1a0` `overrides/default-settings.gschema.override.in:21,24,27`, `gtk/gtk4-settings.ini:6` |
| Default theme / icons / window buttons | `io.elementary.stylesheet.blueberry`, `elementary`, `button-layout='close:maximize'` (close left, maximize right) | same file `:19-29,83` |
| `rem(px)` | `px / 9pt * 1rem` (+ `1e-9rem` so GTK rounds up); so nominal px are real px at 9pt text and scale with text size | `gr:Common/_utilities.scss:1-14` |
| GTK `rem` | "resolved using the initial font size value" = the `gtk-font-name` size, so 1rem = 9pt = 12px at 96 dpi | `gtk@bc1e3d6 docs/reference/gtk/css-properties.md:33-34` |
| Granite spacing classes | `border-spacing-half` 0.5rem = 6px, `-single` 1rem = 12px, `-double` 2rem = 24px | `gr:Granite/Box.scss:1-9` |
| `$button-spacing` | 0.5rem (6px); `$window_radius` 9px (Granite-widget sheet only) | `gr:Common/_common.scss:2,5` |
| Base grid | 2px ("off-by-one" borders keep alignment); radii nest | `gr:STANDARDS.md` "Padding, Margins, and Border Radii" |

The "px" below are `rem(Npx)` unless marked literal (stroke widths and SSD rules are literal px in the source).

## Controls (ss:, GTK4; ss3: agrees unless noted)

| Widget | Measured | Source |
|--------|----------|--------|
| Button | radius 3px; padding 4px 7px plus a 1px border ("off-by-one", so 5px/8px outer); font-weight 500 | `ss:widgets/_buttons.scss:3,6,8,38-45` |
| Button, icon-only | padding 4px; flat image buttons in a headerbar are round (radius 99px) | `:176-178`, `:26-28` |
| Button height (derived) | icon-only 26px (16 + 2x5); text button = line height + 10px | `_buttons.scss:8` + `_images.scss:13` |
| Focus ring | 2px outline, accent at 30% alpha, `:focus-visible` | `_buttons.scss:118-123` |
| Back button | 16px chevron, left padding 9px + 16px | `_buttons.scss:133-160` |
| Entry | radius 3px, text padding 4px, `min-height` 16px (literal), inner icon 16px with 4px side padding | `_entries.scss:5,46,52,60-62` |
| Switch | radius 16px, slider 24px; mode switch slider 16px | `_switches.scss:5,54-55,58-60` |
| Check / radio | 12px box, 6px gap to label, check radius 3px | `_checkbuttons.scss:9-10,16,66` |
| Scale | trough 3px, slider 14px, radius 12px | `_scales.scss:38,43-44,68-69` |
| Progress bar | radius 2px; horizontal bar/trough `min-height` 6px, `min-width` 3px (vertical swapped) | `_progressbars.scss:2,37-38,82-84` |
| Scrollbar | slider 3px, 9px when hovered; slider min length 32px (h) / 20px (v) | `_scrollbars.scss:32-33,38,45-46,51` |
| Tooltip | padding 6px, radius 3px, margin 3px | `_tooltips.scss:2-5` |
| Notebook tab | radius 3px, `min-width` 24px (literal), padding 3px | `_notebooks.scss:64-80` |
| Icon sizes | `.normal-icons` 16px, `.large-icons` 32px; headerbar `.large-icons` 24px; Granite placeholder icon 48px | `_images.scss:12-18`, `_headerbars.scss:52`, `gr:Granite/Placeholder.scss:4-6` |

## Containers

| Container | Measured | Source |
|-----------|----------|--------|
| Window (CSD) | radius 6px, 1px toplevel border (`rgba(black,0.2)`), shadow level 4 | `ss:widgets/_windows.scss:8-17`, `ss:_index.scss:4` |
| Header bar | background `@color_primary`; radius 6px 6px 0 0; CSD padding 6px (3px for default decoration); title bold; items in `box.start`/`box.end` spaced 6px with a 12px gap to the centre; SSD uses literal 3px padding | `_headerbars.scss:10,15,39,44,49,58-91,99-107` |
| Header bar height (derived) | icon-only button 26px + 2x6px padding = 38px; no `min-height` is set | `_headerbars.scss:61` (unverified by rendering) |
| Inline / bottom toolbar | padding 3px 6px | `_toolbars.scss:32,49` |
| Sidebar | `bg-color(3)`, 1px separator on the content side, rows padding 6px 12px; `.source-list` same background | `_sidebars.scss:21-60` |
| List row | selected = `rgba(fg,0.15)`; `rich-list` row padding 6px, `min-height` 32px | `_lists.scss:9-14,27-30` |
| Popover | contents radius 6px | `_popovers.scss:78` |
| Menu item | padding 6px 12px, gap 6px, `min-width` 150px, no radius; menu padding 6px 0; separator margin 3px 0; accel keycap padding 3px 6px | `_popovers.scss:1-14,44-48,161,211` |
| Popover slider row | scale margin 6px 12px | `_popovers.scss:218` |
| OSD | padding 6px, radius 6px, margin 6px | `_osds.scss:5-8` |
| Info bar | padding 6px, spacing 12px | `_infobars.scss:10-12` |
| Card | radius 3px | `_cards.scss:30` |
| Dialog (Granite sheet) | content margin 12px, top 18px; action area margin 12px, top 16px; text buttons `min-width` 60px; 6px between buttons | `gr:Granite/Dialog.scss:14-33` |
| Granite list item | padding 6px, `min-height` 32px, inner radius 4.5px (`$window_radius`/2) | `gr:Granite/ListItem.scss:1-9` |
| Granite placeholder | grid margin 12px; large icon 48px; `title-1` + `title-2` gap 3px; action button spacing 12px | `gr:Granite/Placeholder.scss:3-7,28,44-45` |
| Paned handle | invisible 9px grab area | `ss:widgets/_panes.scss:12-13` |

## Type

Label classes come from Granite's own sheet (loaded for every `Granite.init ()` app); `Granite.HeaderLabel` adds a `header` node on top. Both are Granite 7.9.

| Class | Measured | Source |
|-------|----------|--------|
| `.title-1` | 24pt, weight 700, letter-spacing -0.04em | `gr:_label.scss:10-14` |
| `.title-2` | 18pt, weight 300, letter-spacing -0.05em | `gr:_label.scss:16-20` |
| `.title-3` | 11pt (the default UI font is 9pt) | `gr:_label.scss:22-24` |
| `.title-4` | weight 700, opacity 0.8, padding 0.5em top and bottom, default size | `gr:_label.scss:26-31` |
| `.dim-label` | opacity 0.75 | `gr:_label.scss:33-35` |
| `.small-label` | `font-size: 0.85rem` in Granite; the stylesheet says `0.85em` | `gr:_label.scss:42-44`; `ss:_typography.scss:8-11` |
| `.accent` (text) | `mix(@accent_color, @fg_color, 0.27)` in Granite; stylesheet uses `shade(@accent_color, 0.75)` (light) | `gr:_label.scss:1-8`; `ss:_typography.scss:13-17` |
| `Granite.HeaderLabel` `title-1` | heading 24pt bold; subtitle 1.3rem | `gr:Granite/Header.scss:16-28` |
| `Granite.HeaderLabel` `title-2` | heading 18pt weight 600 (not 300); subtitle default size, weight 400 | `:31-44` |
| `Granite.HeaderLabel` `title-3` | heading 11pt; subtitle 0.95rem | `:46-56` |
| `Granite.HeaderLabel` `title-4` | heading weight 700; subtitle 0.9em | `:58-70` |
| Dialog primary text (`.primary`, `window.dialog.message .title`) | 1.22em, weight 500 | `ss:_typography.scss:1-5`, `gr:Granite/MessageDialog.scss:2-5` |
| Headerbar `.title` | bold, `text-shadow` etched | `ss:widgets/_headerbars.scss:14-18` |

## Granite main (granite-9) is a different sheet

`elementary/granite@65e1cad` (`meson.build:2-5`, `gtk4 >= 4.22`) builds the Gtk widget sheet into Granite itself and keys radii off `--window-radius: 1em`, `--control-radius: calc(var(--window-radius) / 2)` (`lib/Styles/Common/_borders.scss:2-3`), while its own `STANDARDS.md` says buttons 4px inside 8px windows. Source prose and code disagree; **do not copy granite-9 numbers into a runtime-9.1 app**.
Apps on `main` today: `elementary/onboarding`, `shortcut-overlay`, `feedback` (see `reference/open-questions.md`).
