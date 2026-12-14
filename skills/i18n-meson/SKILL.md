---
name: i18n-meson
description: Make a Pantheon app translatable and build it with Meson - gettext setup (_() / N_(), GETTEXT_PACKAGE, Intl.bindtextdomain), po/ POTFILES and LINGUAS, i18n.merge_file for desktop and metainfo, the -pot and -update-po targets, translator comments, and project layout and code style. Use when adding translations, fixing untranslated strings, or writing meson.build.
---

# i18n and Meson

Sources: develop `our-first-app/translations`, `the-build-system`, `code-style`; template `templates/vala-gtk4/`.

## Strings
- Wrap every user-visible string: `_("Save")`; use `N_("...")` for strings declared statically. Include punctuation inside the string; never concatenate fragments; use `"%d items".printf` style with full sentences (and `ngettext` for plurals).
- Add `/// TRANSLATORS:` comments above ambiguous strings.
- No space between `_` and `(`; spaces before other parentheses (`code-style`). HIG text rules: `tokens/typography.md`.

## Wiring
```vala
Intl.setlocale (LocaleCategory.ALL, "");
Intl.bindtextdomain (Config.GETTEXT_PACKAGE, Config.LOCALEDIR);
Intl.bind_textdomain_codeset (Config.GETTEXT_PACKAGE, "UTF-8");
Intl.textdomain (Config.GETTEXT_PACKAGE);
```
`GETTEXT_PACKAGE` = project name (app id) via `Config.vala.in` + `add_project_arguments ('-DGETTEXT_PACKAGE=...', language: 'c')`; `Granite.init ()` binds Granite's own domain.
```meson
i18n = import('i18n')
subdir('po')
```
`po/meson.build`: `i18n.gettext (meson.project_name (), args: '--directory=' + meson.project_source_root (), preset: 'glib')`. `po/POTFILES` lists every source with strings **plus** `data/*.desktop.in` and `data/*.metainfo.xml.in`.
`po/LINGUAS`: language codes (an empty file is valid; every listed code needs a `.po`). Desktop/metainfo: `i18n.merge_file (..., po_dir: ..., type: 'desktop'|'xml')` with `.in` inputs.
First-party repos keep a second catalog `po/extra` for desktop/metainfo (`camera/data/meson.build`, display plug `po/extra/POTFILES`); one catalog also works (template).
Targets (run inside the build dir): `ninja <project>-pot`, `ninja <project>-update-po`. First-party apps translate through Weblate (`l10n.elementary.io`, see metainfo `<url type="translate">`).
Metainfo: `<translation type="gettext">io.github.me.app</translation>`.

## meson.build conventions
- `project (app_id, 'vala', 'c', version, meson_version: '>= 0.61.0')`; executable named `meson.project_name ()`; `dependency ('granite-7', version: '>= 7.7.0')`, `dependency ('gtk4')`.
- Install: `.desktop` to `datadir/applications`, metainfo to `datadir/metainfo`, schema to `datadir/glib-2.0/schemas`, icons to `datadir/icons/hicolor/<n>x<n>[@2]/apps` named `<app id>.svg`, post-install `glib_compile_schemas`/`gtk_update_icon_cache`.
- Do not commit `build/`. Code style: 4 spaces, K&R braces, braces on single-line bodies, space before `(` (develop `code-style`); `.editorconfig` as in first-party repos (utf-8, lf, 80 cols, 2-space xml/yml); lint with `io.elementary.vala-lint` (`valalang/lint` image).
