---
name: github-actions-ci
description: CI for Pantheon apps following the first-party pattern - Meson build in ghcr.io/elementary/docker, Flatpak build in the elementary flatpak-platform container, vala-lint, gettext template update, and release-by-PR-label. Use when adding or reviewing .github/workflows for an elementary OS app.
---

# GitHub Actions CI (first-party pattern)

Reference: `calendar/.github/workflows/ci.yml` (audited commit `994b86e`). Jobs:

1. **build** - container `ghcr.io/elementary/docker:${{ matrix.version }}` (matrix `stable`, `unstable`, `development-target`); `apt install` dev packages (`libgranite-7-dev libgtk-4-dev ... meson valac`); `meson setup build && DESTDIR=out ninja -C build install && ninja -C build test`.
2. **flatpak** - container `ghcr.io/elementary/flatpak-platform/runtime:9.1-<arch>` with `options: --privileged`; step `flatpak/flatpak-github-actions/flatpak-builder@v6.8` with `manifest-path`, `repository-name: appcenter`, `repository-url: https://flatpak.elementary.io/repo.flatpakrepo`, `run-tests`, matrix `x86_64` on `ubuntu-latest`, `aarch64` on `ubuntu-24.04-arm`.
3. **lint** - container `valalang/lint`, `io.elementary.vala-lint -d .`.
Also present in first-party repos: `gettext.yml` (regenerate `.pot`), `release.yml` (merged PR with label `Release` -> `elementary/actions/release@main`; deploy Flatpak), `flatpak-x-checker.yml` (manifest source updates), `dependabot.yml` for actions.
Treat the specific action versions as of the audit date; pin what you use and let Dependabot move them.

Template (adapt ids, deps, manifest name):
```yaml
name: CI
on: { pull_request: { types: [opened, reopened, synchronize] } }
jobs:
  build:
    runs-on: ubuntu-latest
    container: { image: "ghcr.io/elementary/docker:stable" }
    steps:
      - uses: actions/checkout@v4
      - run: apt update && apt install -y libgranite-7-dev libgtk-4-dev meson valac
      - run: meson setup build && DESTDIR=out ninja -C build install
  lint:
    runs-on: ubuntu-latest
    container: { image: valalang/lint }
    steps:
      - uses: actions/checkout@v4
      - run: io.elementary.vala-lint -d .
```
(`actions/checkout@v4` here is a conservative choice; the audited repo uses a newer major.) Add `scripts/lint-app.sh` from this spec as a cheap pre-merge check.
CI-light rule of thumb: build once per PR, run the Flatpak job only on PRs that touch the manifest or `meson.build`.
