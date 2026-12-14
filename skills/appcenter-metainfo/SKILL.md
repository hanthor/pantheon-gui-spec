---
name: appcenter-metainfo
description: Write and validate the AppStream metainfo.xml, .desktop file and release metadata that elementary AppCenter requires (developer tag, OARS, screenshots, branding color, releases), and follow the AppCenter submission flow and publishing policy - including the policy against generative-AI content and the exclusion of plugins. Use when preparing an app for AppCenter, writing metainfo/desktop files, or reviewing publish-readiness.
---

# AppCenter publishing: metainfo, .desktop, submission

Sources: develop `appcenter/publishing-requirements`, `appcenter/submission-process`, `appcenter/publishing-updates`,
`writing-apps/our-first-app/metadata`, HIG `app-launcher`. Real examples: `audits/*.md` "Metainfo" rows.

## Read this first: two policies that gate agent-assisted work

1. **Generative AI.** `publishing-requirements.md` ("Use of Generative AI"): "Your app must not include AI generated content, including,
   but not limited to, code, packaging, documentation, and artworks. Reviewers may reject submission ... at their discretion."
   AI used only for research, discussion or debugging is allowed *when no generated material is included in your app*.
   This repository helps agents build and audit Pantheon apps; for an app headed to AppCenter, the human owner must decide what may be
   included. Use the output of this spec for audits, learning and non-AppCenter distribution unless the owner has cleared it.
2. **No plugins/extensions.** "extensions or plugins (eg. to the Panel, System Settings, or other apps) are not currently supported."
   Switchboard plugs and Wingpanel indicators ship through the OS packages, not AppCenter (`skills/switchboard-plug`, `skills/wingpanel-indicator`).

## Hard requirements (checklist, `publishing-requirements.md`)

- [ ] Public source repository; built from source in a clean environment; **no binaries** in the repo.
- [ ] Native GTK3 or GTK4 front end (web/Electron/Qt/Java rejected; games may be excepted with native decorations + HiDPI/loDPI).
- [ ] **Flatpak manifest using the elementary runtime** (`io.elementary.Platform` + `io.elementary.Sdk`); justified, minimal sandbox holes.
- [ ] Does not modify software sources, other apps or system programs.
- [ ] `metainfo.xml` in `/usr/share/metainfo` with: a `screenshot` of the app at **elementary default settings** (stylesheet, icons, button positions), window only, no marketing text;
      a `<developer>` tag; accurate **OARS** (`<content_rating type="oars-1.1" />` plus any `<content_attribute>`s).
- [ ] No "elementary"/"Elementary OS" in user-facing metadata strings (unless brand-guideline compliant).
- [ ] `.desktop` in `/usr/share/applications`, no `NoDisplay=true`.
- [ ] Icons in `/usr/share/icons/hicolor` at 32, 48, 64, 128 px (docs recommend all six; `tokens/icons.md`).
- [ ] Rights to redistribute; no trademark misuse.
- [ ] Name not generic ("Web Browser"), not "elementary"/"Pantheon"-branded, no leading `e`; not confusingly similar to existing apps.
- [ ] Shows its **own UI on launch** (no immediately opening a file chooser); request elevated permissions on demand after the UI shows.
- [ ] Not an app store; not a near-duplicate of your other apps.
- Suggested: GitHub org as owner (cannot change the linked account later); repo/app id all-lowercase, **no dashes/underscores** (`io.github.myteam.myapp`); follow the HIG (notification guidelines may be strictly enforced).

## metainfo.xml skeleton (valid; see `templates/vala-gtk4/data/*.metainfo.xml.in`)

Required for AppCenter: `<id>` = app id, `<launchable type="desktop-id">`, `<name>`, `<summary>`, licenses, `<description>`, screenshot(s),
`<content_rating>`, `<developer>`, `<releases>` with a `<release>` for **every** published version.
Real first-party conventions (Camera/Calendar): `<translation type="gettext">`, `<provides><binary>`, `<url>` homepage/bugtracker/help/translate,
`<developer id="org.elementaryos">` (use your own reverse-DNS id), `<project_group>`, `<branding><color type="primary">` (palette `*-500`, `tokens/palette.md`).
Monetization needs `<custom><value key="x-appcenter-suggested-price">` and `x-appcenter-stripe` (AppCenter is pay-what-you-want; 70/30 split, min $0.50 to elementary per `monetizing-your-app.md`).
Screenshots are re-hosted at publication; changing UI requires new screenshots. Pin screenshot URLs to the release tag.

Release notes are for users, not developers (`publishing-updates.md`): "Now with support for WebP images ..." not "Refactored utils".
Version in the newest `<release>` must equal the version you submit.

## .desktop (HIG `app-launcher`)

`Name` (bare brand), `GenericName` (Title Case, no articles/"app"), `Comment` (sentence case, verb first, no period), `Categories` (all that apply),
`Keywords` (single Title Case words, `;`-terminated), `Icon=<app id>`, `Exec=<app id>`, `Terminal=false`, `StartupNotify=true`;
`X-GNOME-UsesNotifications=true` if you send notifications; `[Desktop Action ...]` blocks + `DBusActivatable=true` for dock/launcher actions
(`develop/apis/launchers`; needs a D-Bus service file).
Translate both files with `i18n.merge_file` (`skills/i18n-meson`); `<translation type="gettext">` names the gettext domain.

## Validate locally

```bash
meson setup build --prefix=/usr && ninja -C build && DESTDIR=$PWD/out ninja -C build install
appstreamcli validate --no-net out/usr/share/metainfo/*.metainfo.xml
desktop-file-validate out/usr/share/applications/*.desktop
```
`scripts/lint-app.sh` runs the same on the source tree plus the checks above that are greppable (developer, OARS, screenshot, releases, icons).

## Submission flow (`submission-process.md`)

1. Tag a GitHub release with a plain SemVer (no pre-release tag). 2. Settle monetization *before* submitting.
3. PR to `elementary/appcenter-reviews` adding `applications/<app-id>.json`:
   `{ "source": "<git url>", "commit": "<full sha>", "version": "1.0.1" }`.
4. Reviewers run automated `Parse` + `Build`; fix by cutting a new release and updating the PR. 5. After merge it is built into `https://flatpak.elementary.io/`.
Updates repeat steps 1 and 3 with the new commit/version.
