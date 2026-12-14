# Quickstart: Vala + Meson app to Flatpak on elementary

**Toolkit statement (verified 2026-12-14):** target **GTK4 + `granite-7` >= 7.7.0**, Flatpak runtime **`io.elementary.Platform//9.1`** (SDK `io.elementary.Sdk//9.1`).
The runtime also ships GTK3 `granite` 6.3.0 for the apps not yet ported (Files, Code, Mail, Photos); do not start a new app on it. Granite `main` (`granite-9`) is not in the runtime yet. Details: `skills/toolkit-targeting/SKILL.md`.

## 1. Scaffold

```
scripts/new-app.sh io.github.yourname.myapp "My App" ~/dev/myapp
cd ~/dev/myapp
```
The template is built against Granite 7.9.0, passes `appstreamcli validate --no-net` and `desktop-file-validate`, and starts under Xvfb. What it contains: `skills/quick-start/SKILL.md`.

## 2. Build natively (needs `meson valac libgranite-7-dev libgtk-4-dev`)

```
meson setup build --prefix=/usr && ninja -C build && ./build/io.github.yourname.myapp
```

## 3. Or build as Flatpak (no host libraries)

```
flatpak remote-add --user --if-not-exists appcenter https://flatpak.elementary.io/repo.flatpakrepo
flatpak install --user appcenter io.elementary.Platform//9.1 io.elementary.Sdk//9.1
flatpak-builder --user --install --force-clean build-flatpak io.github.yourname.myapp.yml
flatpak run io.github.yourname.myapp
```
`appcenter` is required because the runtime is not on Flathub; this is elementary's own remote and is correct here. Permissions and manifest rules: `skills/flatpak-packaging/SKILL.md`.

## 4. Check

```
scripts/lint-app.sh ~/dev/myapp          # this repo: heuristic Pantheon lint
```
then fill the placeholders in `data/*.metainfo.xml.in` (developer, screenshots, OARS, releases): `skills/appcenter-metainfo/SKILL.md`.

## 5. Publish

Submission is a pull request to `elementary/appcenter-reviews`; plugins and extensions are not accepted; **AppCenter's hard requirement: "Your app must not include AI generated content, including, but not limited to, code, packaging, documentation, and artworks."** The submission PR checklist makes you attest it (`skills/appcenter-metainfo/SKILL.md`: exact wording, scope, what is still allowed).
