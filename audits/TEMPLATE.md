# Audit: <App Name>

> **App ID**: io.elementary.example · **Language**: Vala · **Source**: https://github.com/elementary/<repo>
> **Audited commit**: `<short sha>` (<YYYY-MM-DD>, branch `<main|master>`) · **Version in meson.build**: <x.y.z or "unset">
> **Toolkit (verified from meson.build)**: GTK3 + `granite` ≥ x / libhandy ≥ x — **or** — GTK4 + `granite-7` ≥ x [+ `libadwaita-1` ≥ x]
> **Flatpak runtime (from manifest, if any)**: `io.elementary.Platform//<ver>`
> **UI construction**: code-built (Vala) / .ui files: N

This is a *pattern-harvest* audit: it records what the app actually does so that
skills and components can cite real code. It is not a compliance audit (use
`skills/pantheon-audit/SKILL.md` for that). Every claim carries a `path:line`
citation relative to the repo root at the audited commit; if you could not
verify something, write "unverified".

## Toolkit & dependencies

Which GTK major, which Granite pkg-config name, any libhandy/libadwaita, where each is declared (`meson.build:N`).

## Window architecture

Widget tree, top 3-4 levels only, with citations:

```
Gtk.ApplicationWindow (MainWindow.vala:NN)
└── Gtk.HeaderBar …
```

## Key patterns

3-8 patterns. For each: **Widgets**, **Where** (`path:line`), **Snippet** (<=12 lines, copied verbatim), **When to copy it**.

## Vitals

| Property | Value | Citation |
|----------|-------|----------|
| Application ID | | |
| Window minimum size | | |
| State saving (GSettings schema / keys) | | |
| Header bar widgets & menu button icon | | |
| Notifications / launcher badge / portals used | | |
| i18n (`GETTEXT_PACKAGE`, POTFILES) | | |
| Metainfo: developer / OARS / screenshots / branding color | | |

## Deviations & novel findings

Things that contradict or go beyond the HIG / Granite docs (say whether they look deliberate).

## Integration checklist

- [ ] Row appears in INDEX.md (run `scripts/gen-index.sh`)
- [ ] Any new class/constant referenced in `components/` or `tokens/` verified against Granite source
