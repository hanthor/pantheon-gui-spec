---
name: notifications-portals
description: Notifications, dock badge/progress, launcher actions, background running, settings deep links and portals (file chooser, screenshot, background, location) for Pantheon apps and their Flatpak permissions. Use when sending notifications, running in background, opening files/screenshots, or minimizing sandbox permissions.
---

# Notifications, launcher integration, portals, privacy

## Notifications (develop `apis/notifications`, HIG `providing-feedback`)

1. `.desktop`: add `X-GNOME-UsesNotifications=true` so the app appears in System Settings > Notifications.
2. Send with `GLib.Notification` through `GLib.Application`:
```vala
var notification = new GLib.Notification (_("Download finished"));
notification.set_body (_("Your file is ready."));
notification.set_icon (new ThemedIcon ("process-completed"));          // optional badge on the app icon
notification.set_default_action ("app.show-downloads");                // actions must be in the app. namespace
notification.add_button (_("Open"), "app.open");
send_notification ("download-done", notification);                      // fixed id replaces the previous one
```
3. `NotificationPriority.URGENT` stays on screen until dismissed: extreme cases only. Notification sound comes from the system; use libnotify/GNotification so user settings apply (no duplicate sound).
4. Send a notification when the window is **not** focused (Music: `PlaybackManager.vala:146-165`; Terminal: only when unfocused after process completion `audits/terminal.md` pattern 4); in-window use a toast.
5. No in-app global notification switch: link `Granite.SettingsUri.NOTIFICATIONS`.

## Dock: badge, progress, actions (develop `apis/launchers`)

`Granite.Services.Application.set_badge/_visible/set_progress/_visible` (`components/application-service.md`). Badge = new unseen actionable items; progress = one task.
Launcher **Actions**: define `app.*` GActions, list them in `Actions=` + `[Desktop Action id]` groups (`Name`, `Exec`, optional `Icon` that is not the app icon), set `DBusActivatable=true`, install a D-Bus `.service` file (`Name=<app id>`, `Exec=<binary> --gapplication-service`).
Examples: Calendar `AddEvent`, Screenshot's three capture modes (`screenshot-tool/data/screenshot.desktop.in:10-22`).

## Portals and sandbox (HIG "Think in modules": use portals)

| Task | Use | Evidence |
|------|-----|----------|
| open/save files | `Gtk.FileDialog` (GTK4, portal-capable) | Music `MainWindow.vala:73-101` |
| screenshots | `Xdp.Portal.take_screenshot (null, INTERACTIVE, null)` (libportal) | Screenshot `Application.vala:105-121` |
| keep running after window closes / autostart | `Xdp.Portal.request_background` with `AUTOSTART` | Calendar `Application.vala:162-189`, Tasks, Mail |
| deep-link to a Settings pane | `Gtk.UriLauncher (Granite.SettingsUri.X)` | `develop/apis/system-settings` |
| system dark style / accent | `org.freedesktop.appearance` settings portal (Granite does it) | `skills/dark-style-accent` |
| default app / open URI | `AppInfo.launch_default_for_uri`, `Gtk.UriLauncher` | |
Flatpak: start minimal (`--share=ipc`, `--socket=wayland`, `--socket=fallback-x11`) and add holes only with a reason; AppCenter warns users about each. Device/home access (`--device=all`, `--filesystem=home`) exists in Camera and Screenshot only where no portal covers the need.
Windowless/async apps: `hold ()`/`release ()` around async work (Screenshot). When requesting elevated permissions, do it after the UI is visible and on demand (AppCenter requirement).
Location: link users to `settings://privacy/location` (`Granite.SettingsUri.LOCATION`) instead of re-implementing prompts; Calendar/Tasks use GeoClue (`finish-args` in their manifests).
