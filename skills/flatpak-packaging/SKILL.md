---
name: flatpak-packaging
description: Package a Pantheon app as a Flatpak on the io.elementary.Platform runtime and io.elementary.Sdk, choose runtime-version, set finish-args/portals, add the appcenter remote, build and test locally, and migrate GSettings. Use when writing or reviewing a Pantheon Flatpak manifest or fixing runtime/permission build errors.
---

# Flatpak packaging (elementary runtime)

AppCenter **requires** a manifest on the elementary runtime; the GNOME runtime "will fail to build since that runtime is not available in the AppCenter remote" (`publishing-requirements.md`).

## Runtime selection (verified 2026-12-14)

Use `runtime: io.elementary.Platform`, `sdk: io.elementary.Sdk`, `runtime-version: '9.1'`.
Evidence: every in-repo manifest audited uses `9.1` (calendar, camera, music, videos, tasks, screenshot-tool, mail, photos, code; see `audits/<app>.md`),
and the runtime builder's `RUNTIME_VERSION: 9.1` (`flatpak-platform/.github/workflows/release.yml:12`).
The develop docs still show `'8'` (`packaging.md:31`) and `'7.2'` (`system-settings.md:36`): stale examples.
Special case: Code uses `io.elementary.Sdk//9.1` as the *runtime* because its Outline plugin needs libvala, which only the SDK carries
(`code/io.elementary.code.yml:2-4`).
What the runtime contains: Granite 6.3.0 + 7.9.0, stylesheet 8.2.2, icons 9.0.0 on top of `org.gnome.Platform` 51 (`skills/toolkit-targeting`).

## Minimal manifest

```yaml
app-id: io.github.yourname.myapp
runtime: io.elementary.Platform
runtime-version: '9.1'
sdk: io.elementary.Sdk
command: io.github.yourname.myapp
finish-args:
  - '--share=ipc'
  - '--socket=fallback-x11'
  - '--socket=wayland'
modules:
  - name: myapp
    buildsystem: meson
    sources:
      - type: dir
        path: .
```
(`app-id:` is accepted by flatpak-builder; the docs use `id:`; first-party repos use `app-id:`.) For AppCenter builds the source becomes the git commit from your review PR.

## Permissions: portals first

Real manifests and why (see each audit's "Flatpak finish-args"):
- Camera: `--device=all` + `--socket=pulseaudio` + `xdg-pictures/xdg-videos` (v4l2 direct; no camera portal) - heavy, justified in `camera/io.elementary.camera.yml:13-21`.
- Music: `--filesystem=xdg-music:ro` (`io.elementary.music.yml:12`). Screenshot: `--talk-name=org.gnome.Shell.Screenshot` + `--filesystem=home` for the non-portal fast path (`io.elementary.screenshot.yml:13-14`).
- Calendar: EDS talk-names, Notifications, GeoClue2, login1.
- Reading the system dark-style on the AccountsService fallback path needs `--system-talk-name=org.freedesktop.Accounts` (Granite doc comment, `Widgets/Settings.vala`); the XDG settings portal path needs nothing.
- Files/camera/screenshots/background: prefer `Gtk.FileDialog`, `Xdp.Portal.take_screenshot`, `Xdp.Portal.request_background` (`skills/notifications-portals`).
AppCenter shows reviewers/users a warning for every hole: keep them few and be ready to explain each.

## GSettings and dconf

Install the schema (`glib-2.0/schemas`); migrate from a legacy path with `--metadata=X-DConf=migrate-path=/io/elementary/camera/` (Camera, `io.elementary.camera.yml:22`).

## Build and test

```bash
flatpak remote-add --if-not-exists --system appcenter https://flatpak.elementary.io/repo.flatpakrepo   # develop the-basic-setup
flatpak install -y appcenter io.elementary.Platform//9.1 io.elementary.Sdk//9.1
flatpak-builder --user --install --force-clean build-flatpak io.github.yourname.myapp.yml
flatpak run io.github.yourname.myapp
```
On elementary OS the `appcenter` remote already exists. (This is elementary's own remote; unrelated to other distros' app remotes.)
CI: build inside `ghcr.io/elementary/flatpak-platform/runtime:9.1-<arch>` with `flatpak/flatpak-github-actions/flatpak-builder` (`skills/github-actions-ci`).

## Non-Flatpak dependencies

Things missing from the runtime go in extra `modules:` with pinned `type: archive` + `sha256` or `type: git` + `commit` (Camera builds canberra and `gst-plugins-rs` this way; the latter uses `--share=network` at build time, which AppCenter reviewers may question).
