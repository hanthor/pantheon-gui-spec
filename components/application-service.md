---
name: component-application-service
description: Granite.Services.Application - dock badge and progress bar via the Unity LauncherEntry D-Bus path, plus Granite.SettingsUri constants for deep-linking System Settings. Use for badges/progress on the app icon and for pointing users to a settings pane.
---

# Dock badge/progress and settings:// links

`Granite.Services.Application` (`lib/Services/Application.vala`): static async `set_badge (int64)`, `set_badge_visible (bool)`, `set_progress (double 0..1)`, `set_progress_visible (bool)`; same D-Bus path as the Unity Launcher API (develop `apis/launchers`).
```vala
Granite.Services.Application.set_badge_visible.begin (true);
Granite.Services.Application.set_badge.begin (12);
Granite.Services.Application.set_progress_visible.begin (true);
Granite.Services.Application.set_progress.begin (0.2);
```
HIG `providing-feedback`: a badge counts *new actionable* items (unseen messages), never totals; a progress bar refers to one specific task, never a blend.
`Granite.SettingsUri` (`lib/Constants.vala:305-347`, since 7.3.0 for the first six): `LOCATION`, `ONLINE_ACCOUNTS`, `NETWORK`, `PERMISSIONS`, `NOTIFICATIONS`, `SOUND_INPUT`, `SHORTCUTS` (`settings://...`):
```vala
var launcher = new Gtk.UriLauncher (Granite.SettingsUri.NOTIFICATIONS);
launcher.launch.begin (window, null);
```
Link to Settings instead of adding your own global notification toggle (HIG). `Granite.Services.ContractorProxy` exposes Contractor (cross-app file actions) - Files uses it (`audits/files.md`).
