# Sources and how to re-verify

Everything in this repo was checked on **2026-12-14** against the revisions below. Re-check before trusting a version number.

| Source | Revision | Used for |
|--------|----------|----------|
| https://docs.elementary.io/hig | 36 pages, fetched 2026-12-14 | design rules (quoted by page slug, e.g. `providing-feedback`) |
| https://docs.elementary.io/develop | 21 pages, fetched 2026-12-14 | APIs, AppCenter, packaging (runtime numbers in it lag the code) |
| elementary/granite | tag `7.9.0` (GTK4, `granite-7`); `main` = `granite-9` | widget API, line cites in `components/` |
| elementary/flatpak-platform | `f8d3251` (2026-12-13) | runtime 9.1 contents |
| elementary/stylesheet | tag 8.2.2 (`9cfb767`); HEAD `d46c5c6` also read | style classes, theme metrics (`tokens/theme-metrics.md`) |
| elementary/default-settings | `915d1a0` | default font `Inter 9`, theme, button layout |
| elementary/gala, appcenter-reviews, appcenter-dashboard, switchboard, wingpanel, dock | `7378160`, `79f588f`, `ad6f67d`, `0381af7`, `f3db703`, `c7becc5` | Wayland/X11 status, AI-policy checklist, plug and panel facts |
| gitlab.gnome.org/GNOME/gnome-build-meta | branch `gnome-51` | GTK3 in the base platform (`reference/open-questions.md`) |
| https://elementary.io/brand, https://blog.elementary.io (feed, 10 newest posts) | fetched 2026-12-14 | brand palette steps; OS 8.1 Wayland default, OS 9 plans |
| docs.elementary.io `contributor-guide/development/generative-ai-policy` | fetched 2026-12-14 | AI policy wording (`skills/appcenter-metainfo`) |
| elementary/icons | `809bc78` | `reference/icon-names.txt` |
| elementary/{files,code,mail,photos,terminal,calendar,music,videos,tasks,camera,screenshot,switchboard,switchboard-plug-*,wingpanel,wingpanel-indicator-*} | commits listed at the top of each `audits/*.md` | audits |

## Docs are fetched, not mirrored

The HIG and developer docs carry no license statement that this repo could verify, so their text is not copied here (short quotes and slugs only).
Fetch a local copy: `scripts/fetch-docs.sh` (GitBook serves every page as markdown at `<page-url>.md`, and `<book>/llms.txt` lists all pages).
Search the live docs through the MCP endpoint named in `llms.txt`: `https://docs.elementary.io/develop/~gitbook/mcp`.

## Known gaps in the upstream docs (verified absent)

- No developer documentation for Switchboard plugs or Wingpanel indicators (rechecked 2026-12-14: READMEs, docs.elementary.io, blog feed): `skills/switchboard-plug` and `skills/wingpanel-indicator` are derived from source (hosts and plugs listed in `audits/`, measured in `reference/core-apps/`). Only chat pointer found: the Discord invite in the contributor AI-policy page.
- No palette page in the HIG; the brand palette is on `https://elementary.io/brand` (five steps per hue) and Granite extends it to nine (`tokens/palette.md`, `scripts/gen-palette.sh`).
- Develop docs show `runtime-version: '8'` / `'7.2'`; every in-repo manifest audited uses `9.1`.
- Granite class doc-comments still contain GTK3 samples (`show_all`, `run ()`).

## Regenerating generated files

| File | Command |
|------|---------|
| `tokens/palette.md` table | `scripts/gen-palette.sh <granite-checkout>` |
| `reference/icon-names.txt` | `scripts/build-icon-catalog.sh <icons-checkout> <granite-checkout>` |
| `INDEX.md` | `scripts/gen-index.sh` |
| counts block in `README.md` | `scripts/counts.sh --write` |
