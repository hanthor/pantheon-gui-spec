# Sources and how to re-verify

Everything in this repo was checked on **2026-12-14** against the revisions below. Re-check before trusting a version number.

| Source | Revision | Used for |
|--------|----------|----------|
| https://docs.elementary.io/hig | 36 pages, fetched 2026-12-14 | design rules (quoted by page slug, e.g. `providing-feedback`) |
| https://docs.elementary.io/develop | 21 pages, fetched 2026-12-14 | APIs, AppCenter, packaging (runtime numbers in it lag the code) |
| elementary/granite | tag `7.9.0` (GTK4, `granite-7`); `main` = `granite-9` | widget API, line cites in `components/` |
| elementary/flatpak-platform | `f8d3251` (2026-12-13) | runtime 9.1 contents |
| elementary/stylesheet | tag 8.2.2 | style classes |
| elementary/icons | `809bc78` | `reference/icon-names.txt` |
| elementary/{files,code,mail,photos,terminal,calendar,music,videos,tasks,camera,screenshot,switchboard,switchboard-plug-*,wingpanel,wingpanel-indicator-*} | commits listed at the top of each `audits/*.md` | audits |

## Docs are fetched, not mirrored

The HIG and developer docs carry no license statement that this repo could verify, so their text is not copied here (short quotes and slugs only).
Fetch a local copy: `scripts/fetch-docs.sh` (GitBook serves every page as markdown at `<page-url>.md`, and `<book>/llms.txt` lists all pages).
Search the live docs through the MCP endpoint named in `llms.txt`: `https://docs.elementary.io/develop/~gitbook/mcp`.

## Known gaps in the upstream docs (verified absent)

- No developer documentation for Switchboard plugs or Wingpanel indicators: `skills/switchboard-plug` and `skills/wingpanel-indicator` are derived from source (hosts and plugs listed in `audits/`).
- No palette page in the HIG; the palette comes from stylesheet/Granite source (`scripts/gen-palette.sh`).
- Develop docs show `runtime-version: '8'` / `'7.2'`; every in-repo manifest audited uses `9.1`.
- Granite class doc-comments still contain GTK3 samples (`show_all`, `run ()`).

## Regenerating generated files

| File | Command |
|------|---------|
| `tokens/palette.md` table | `scripts/gen-palette.sh <granite-checkout>` |
| `reference/icon-names.txt` | `scripts/build-icon-catalog.sh <icons-checkout> <granite-checkout>` |
| `INDEX.md` | `scripts/gen-index.sh` |
| counts block in `README.md` | `scripts/counts.sh --write` |
