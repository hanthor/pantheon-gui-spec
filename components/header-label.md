---
name: component-header-label
description: Granite.HeaderLabel - section header label with size H1-H4, optional secondary text and mnemonic. Use for form and section headers instead of hand-styled labels or the deprecated STYLE_CLASS_H*_LABEL constants.
---

# Granite.HeaderLabel

`public class Granite.HeaderLabel : Gtk.Widget` (`lib/Widgets/HeaderLabel.vala:11`). `HeaderLabel (string label)`.
Properties: `label`, `secondary_text` (since 7.1.0; dim line under the header; sets the accessible description), `mnemonic_widget` (7.4.0),
`size` (`Granite.HeaderLabel.Size.H1..H4`, default `H4`, since 7.7.0; maps to CSS `title-1..4`), `ellipsize` (7.8.0).

```vala
var header = new Granite.HeaderLabel (_("Appearance")) { secondary_text = _("Choose how items look") };
var big = new Granite.HeaderLabel (_("Welcome")) { size = H1 };
```
Used by Calendar 26 occurrences; Display/Keyboard plugs for settings sections (`audits/switchboard-plug-display.md` pattern 3).
CSS details: `tokens/style-classes.md` (`title-1` 24pt/700 ... `title-4` bold at 0.8 opacity). Header text is Title Case (HIG `text`).
