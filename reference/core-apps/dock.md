# Core app: Dock
> App ID `io.elementary.dock` (`src/Application.vala:8`) · Repo https://github.com/elementary/dock · Commit `c7becc59031e3b0d40d8dfd98ab3bab0ec5f84fe` (2026-12-08) · Toolkit: **GTK4** (`meson.build:29` gtk4, `:30` gtk4-wayland, `:31` granite-7 >=7.7.0) ·
> Audit: none exists (`audits/` has no dock file); this page is the only record
> Theme numbers: `ss:` = stylesheet 8.2.2 `src/gtk-4.0/widgets/`, `gr:` = granite 7.9.0 `lib/`; `dock:data/Application.css` is the app's only CSS. Everything is [GTK4]; there is no GTK3 variant.

## What it is
A GTK4 app with real widgets, not a compositor plugin: `Dock.Application : Gtk.Application` creates one `Dock.MainWindow : Gtk.ApplicationWindow` (`src/Application.vala:6-30`; css-name `dock-window`, `src/MainWindow.vala:28-30`). The window is made a Wayland panel through the private `io_elementary_pantheon_shell_v1` protocol: `get_panel (wl_surface)`, `set_anchor (BOTTOM)`, `set_hide_mode (<autohide-mode>)`, `add_blur (...)` (`MainWindow.vala:89-103,146-148`; X11 is skipped, `:153`). The visible bar is a custom `Container : Gtk.Widget` with css-name `dock` (`:7-15`). Launchers are `Gtk.Box` subclasses (`Launcher : BaseItem : Gtk.Box`, css-name `launcher`, `src/AppSystem/Launcher.vala:6,67-69`; `src/BaseItem.vala:6`) laid out in `Gtk.Fixed` groups (`src/ItemGroup.vala:8`) and animated with `Adw.TimedAnimation` (libadwaita-1 is a hard dependency, `meson.build:32,47`; `Adw.TimedAnimation` at `BaseItem.vala:76-78`).

## 1. Window
- `resizable = false`, `overflow = VISIBLE`, hidden `Gtk.Label ("")` as titlebar, `remove_css_class ("background")`; single window, no CSD header (`MainWindow.vala:33-35,56`). No `default_size`/`set_size_request`.
- Size is content-driven: `Gtk.Box (VERTICAL, 0){TopMargin, Container, BottomMargin}` in an overlay with the `ItemManager` (`:37-54`). `TopMargin.SIZE = 64` px `height_request` (`src/TopMargin.vala:6-11`), a transparent strip so bouncing icons are not clipped; `compute_size` sets the shadow width and the input region excludes margins (`MainWindow.vala:109-129`). Item width = `icon-size + 2 x Launcher.PADDING` = 48 + 12 = 60 (`src/ItemGroup.vala:88`). Derived visible height: padding-top 6 + icon 48 + `bottom-margin` 9 = 63px (unverified in a render).
- Hide mode enum (`data/dock.gschema.xml:3-16`): never, maximized-focus-window, overlapping-focus-window (default), overlapping-window, always. Transparency follows `io.elementary.desktop.wingpanel use-transparency` via class `reduce-transparency` (`MainWindow.vala:70-87`).

## 2. Header bar
n/a (no header bar, no menu bar). Hover tooltip is a `Gtk.Popover` (css-name `tooltip`, `has_arrow false`, `position TOP`, shown 100 ms after pointer motion, not on touch) (`BaseItem.vala:107-123,158-167,325-338,340-344`); CSS `tooltip { margin-bottom: 0.5em }` (`dock:Application.css:69-71`). Tooltip text = `Granite.markup_accel_tooltip (accels, app display name)` with `<Super>1`..`<Super>9` for the first nine launchers (`Launcher.vala:338-348`; keys `data/dock.gschema.xml:31-75`).

## 3. Navigation / items
- Order in `ItemManager` (`src/ItemManager.vala:6-49`): pinned/running app launchers, then the "Background Apps" item (`BackgroundItem`), then, when built with `-Dworkspace-switcher` (default true, `meson_options.txt:1`, `meson.build:18-19`), a vertical `Gtk.Separator` (`margin_top = Launcher.PADDING` = 6, `height-request` bound to icon-size, `ItemManager.vala:28-31`), workspace icon groups and a "new workspace" item. Default pinned list (`gschema:24-25`): files, epiphany, mail, tasks, calendar, music, videos, photos, appcenter, installer `.desktop` ids.
- Running indicator: `Gtk.Image` `pager-checked-symbolic` (in icon-names.txt) with class `running-indicator`, `-gtk-icon-size: 9px`, colour `@selected_fg_color` (`@fg_color` when disabled), one extra dot per additional window; revealed with CROSSFADE under the icon (`Launcher.vala:144-160,42-54`; `dock:Application.css:167-174`).
- Icon groups (workspaces, background apps): 2x2 `Gtk.FlowBox` of up to 4 mini icons (`MAX_IN_ROW = 2`, `src/BaseIconGroup.vala:7-9`); mini `pixel_size` mapping 64 to 24, 48 to 16, 32 to 8, else round(size/3), margin = (icon_size - pixel x 2) / 6 (`:52-75`).

## 4. Layout metrics
- Icon size: GSettings `icon-size`, int, default **48** logical px (`gschema:18-22`), applied as `Gtk.Image.pixel-size` (`Launcher.vala:242`); code constants `ICON_SIZE = 48`, `PADDING = 6` ("Matches icon size and padding in Launcher.css", `:24-26`). Workspace "+" icon = icon-size/2 (`src/WorkspaceSystem/DynamicWorkspaceItem.vala:33-42`); `ContainerItem` squares are `icon-size x icon-size` (`src/ContainerItem.vala:18-19`).
- Padding: `launcher { padding: 6px; padding-bottom: 0 }`; `backgrounditem, icongroup { padding: 6px; padding-bottom: 9px }` with comment "Bottom padding must the the same size as running indicator size" (`dock:Application.css:39-42,73-77`); `bottom-margin { min-height: 9px }` (`:35-37`).
- Radius: `dock { border-radius: 9px; min-width/min-height: 18px }` (min size required so the blur radius is read correctly, `:18-23`); icon-group tile `border-radius: 6px; border-spacing: 3px` (`:89-90`).
- Progress bar (below icon): `launcher progressbar` margins left/right/bottom 6; trough `min-height 3px; padding 1px; radius 99px; background #333`; progress `min-height 3px; radius 99px; background white` (`:44-67`). Widget: `Gtk.ProgressBar { valign END }` in a CROSSFADE revealer, created on demand and destroyed after hiding (dock issue 279, `Launcher.vala:127-130,162-168,436-448`).
- Badge: `Gtk.Label` with `Granite.STYLE_CLASS_BADGE` ("badge") at `halign END, valign START`, scale 0.25 to 1 and fade over `TRANSITION_DURATION_OPEN` = 250 ms (close = 200 ms) (`Launcher.vala:112-125,209-221`; `gr:lib/Constants.vala:207,217`). Theme `.badge`: strawberry 300 to 500 gradient, `border: 1px solid` 700, `border-radius: 99px`, `color: white`, `font-weight: 700`, `min-height/min-width: rem(22px)` (`ss:_badges.scss:1-19`). Text: count as integer when > 0, else "!" (`Launcher.vala:459-463`); hidden while GSettings `io.elementary.notifications do-not-disturb` is true (`:416`).
- Animations: launch bounce up 200 ms then bounce down 600 ms (EASE_OUT_BOUNCE), up distance = 0.5 x icon height (`:172-196,305-314`); shake 70 ms x5 for a failed middle-click, amplitude 0.1 x width (`:198-207,316-336`); press `transform: scale(0.92)` 250 ms, drop target `scale(1.1)` 300 ms (`dock:Application.css:109-139`).
- Recurring numbers: 6 (padding, tile radius, separator margin), 9 (running indicator size, bottom margin, dock radius), 3 (progress bar, border-spacing), 48, 64.

## 5. Typography
No dock-specific text styling except: background-app popover header `padding: 0.5em 1em`, `.heading` margin 0 (`dock:Application.css:150-157`); message labels use `Granite.CssClass.DIM` + `SMALL` (`src/AppSystem/Background/BackgroundAppRow.vala` message label, `Gtk.Label` after `name`); tooltips via `Granite.markup_accel_tooltip` (accel shown as keycap markup).

## 6. Colours
- `dock` background `alpha(@bg_color, 0.8)`, `opacity: 0.6`; with `.reduce-transparency` `@bg_color` and `opacity: 1` (`Application.css:6-29`); multi-layer `box-shadow` with `@highlight_color` insets (0.4/0.6/0.14 alpha) and outer rings `@borders`, `0 1px 3px alpha(black,0.2)`, `0 3px 9px alpha(black,0.3)` (`:8-15`). Vertical separator `border-right-color: alpha(@highlight_color, 0.15)` (`:31-33`).
- Icon-group tiles `alpha(@base_color, 0.4)`; running `alpha(@base_color, 0.7)`; drop target 0.5 (`:80,98,126`); "+" glyph `alpha(@selected_fg_color, 0.75)` (`:145-148`). Progress colours `#333` / `white` are hard-coded (`:51,60`).
- Style classes used: `Granite.STYLE_CLASS_BADGE`, `STYLE_CLASS_MENU` (background popover, `BackgroundItem.vala:50`), `Granite.CssClass.CIRCULAR`, `DESTRUCTIVE`, `DIM`, `SMALL`.

## 7. Dialogs and menus
Launcher context menu = `Gtk.PopoverMenu.from_model` (`autohide true`, `position TOP`, offset (0,-1)), opened by secondary click or touch long-press (`Launcher.vala:86-97,226-233,298-301`). Sections, in order (`:78-88`; `src/AppSystem/App.vala:75-96`):
1. Desktop-entry actions: each `app_info.get_action_name (action)` as-is (e.g. "New Window"); then, on dual-GPU machines, "Open with %s Graphics".
2. "Keep in Dock" (stateful `launcher.pinned` property action); only if `io.elementary.appcenter` is in PATH: "Uninstall" and "View in AppCenter" (`Launcher.vala:78-84`; enabled only when an AppStream id is known, `App.vala:354-355`).
No accelerators, no icons in the menu. Click behaviour: primary = launch/focus, middle = new instance (shake + beep if impossible), vertical scroll = next/previous window, hovering a drag over it for 1000 ms cycles windows (`:281-302,235-240,11,396-399`). Dragging a pinned launcher off the dock shows a "poof" sprite popover and unpins (`:350-383`; `src/AppSystem/PoofPopover.vala:11-18`).
Background Apps popover (`BackgroundItem.vala:33-50`): `Granite.HeaderLabel ("Background Apps")` secondary "Apps running without a visible window.", separator, `Gtk.ListBox` (BROWSE); row = grid `column_spacing 9, row_spacing 3`: icon, name, dim/small message, round "Quit" button (`window-close-symbolic`, classes `close-button` + `circular` + `destructive-action`, tooltip "Quit"), swapped for a `Gtk.Spinner` while killing (`BackgroundAppRow.vala:30-60`, approx; CSS padding 0.125em `Application.css:159-161`). Workspace "+" tooltip: "New Workspace" + accel from `switch-to-workspace-last` (`DynamicWorkspaceItem.vala:24-28`).

## 8. Empty states
n/a. The dock never shows a placeholder: an app without a themed icon falls back to `application-default-icon` (`Launcher.vala:105-110`); the background item and workspace items are simply absent/hidden when empty (unverified).

## 9. Keyboard shortcuts
| Accel | Action | Cite |
|---|---|---|
| `<Super>1` .. `<Super>9` | launch/focus the Nth dock item (global, grabbed through the shell key grabber) | `data/dock.gschema.xml:31-75`, `src/DBus/ShellKeyGrabber.vala:63-90` |
| (tooltip) | shows the same accel for items 1-9 | `Launcher.vala:339-347` |
No in-window accelerators.

## 10. Settings
GSettings only, no UI here: `autohide-mode` (enum above), `icon-size` (48), `launchers` (pinned `.desktop` ids), `io.elementary.dock.keybindings launch-dock-N` (`data/dock.gschema.xml:11-75`). The UI for them is in Switchboard (Desktop plug, not in these clones; unverified).

## 11. Distinctive facts
- Not a compositor widget: an ordinary GTK4 toplevel promoted by a Wayland shell protocol; GTK-side tricks (64px transparent top margin, 1px window overshoot, `set_offset (0, -1)` for popovers because "dock window's height is 1px larger than its visible area", `BaseItem.vala:120-122`).
- Colours/opacity use theme tokens plus hard-coded `#333`/`white` for the progress bar; no Granite palette names.
- Radii (9px dock, 6px tile) and 6/9 padding differ from the 3/6/12 popover scale used by wingpanel indicators; use these only for dock-like surfaces.

Unverified: rendered dock height/width, desktop-entry action strings (come from each app's `.desktop`), item behaviour for empty workspace/background groups, Switchboard Desktop plug options.
