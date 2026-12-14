# Anti-patterns (each one seen in code or named by the HIG)

Detectable ones are flagged by `scripts/lint-app.sh`. "Seen" means present in an audited repo (`audits/`); "HIG" means named by the HIG.

| Anti-pattern | Why | Instead | Source |
|--------------|-----|---------|--------|
| Copying GTK3 idioms (`show_all`, `pack_start`, `Gtk.STYLE_CLASS_*`) into GTK4 | does not compile or silently differs | `skills/toolkit-targeting` map | seen: Files, Code, Mail, Photos |
| `dialog.run ()` | no GTK4 API; blocks | `present ()` + `response` | seen: Photos (23 calls); Granite doc comments |
| Using `Granite.STYLE_CLASS_*` for new code | deprecated 7.7, removed in granite-9 | `Granite.CssClass.*` | seen: keyboard plug |
| `Granite.Widgets.*`, `SourceList`, `ModeButton`, `SettingsSidebar` | gone from Granite 7 | `components/`, `skills/lists-sidebars` | seen: Code, Mail |
| Vendoring widgets that Granite already ships | divergence | use Granite 7.9 widgets | seen: Code, Mail |
| Confirmation dialog for undoable actions | HIG | toast with Undo | HIG `always-provide-an-undo` |
| OK / Yes / No buttons | unclear | verb-based labels | HIG `providing-feedback` |
| Wizard / setup dialog at first launch | HIG | work out of the box + welcome state | HIG `first-launch-experience` |
| Hand-written dark mode or accent switch | duplicates the system | `Granite.init ()` | `skills/dark-style-accent` |
| Hard-coded hex colors | breaks dark style and accent | named colors / palette tokens | HIG, `tokens/palette.md` |
| Window title shown in dialogs; app name in titles | HIG | no title for dialogs | HIG `container-widgets` |
| Global in-app notification toggle | HIG | link to Settings | `skills/notifications-portals` |
| Minimize on close, quit that loses state | HIG | hide + restore | `skills/always-saved` |
| Broad Flatpak permissions without a portal gap | reviewers and users | portals | `skills/flatpak-packaging` |
| Any AI generated content ("code, packaging, documentation, and artworks", not limited to these) in an app submitted to AppCenter | hard requirement; reviewers may reject "at their discretion, without further review" | write it by hand; AI only for research, discussion or debugging with nothing generated landing in the app | develop `appcenter/publishing-requirements`; `skills/appcenter-metainfo` |
| Splitting `granite` and `granite-7` deps in one binary | mixed GTK3/GTK4 | one generation per app | `skills/toolkit-targeting` |
