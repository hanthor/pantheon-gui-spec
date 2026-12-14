---
name: search-find
description: Implement search and find on Pantheon per the HIG - Search filters a library as you type with a Gtk.SearchEntry at the right of the toolbar; Find (Ctrl+F) highlights matches in a revealer below the header bar. Use when adding search, filter or in-document find.
---

# Search vs find

HIG `widgets/ui-toolkit-elements/search-entry`.

| | Search | Find |
|---|--------|------|
| Purpose | filter a library (Music, Videos, Contacts) | highlight matches in text/page/terminal |
| Trigger | typing anywhere in the library view, or entry focus | `<Control>f` or a search icon |
| UI | `Gtk.SearchEntry` at the **right of the toolbar**; results live while typing | revealer under the header bar with next/previous/highlight-all (+ replace, go to line) |
| Case | insensitive, or smart-case | same |

Placeholder text: "Search OBJECTS" in Title Case ("Search Contacts"); name the service when it queries one. No ellipsis in placeholders.
Examples: Terminal's find is `Gtk.ToggleButton` + `SearchToolbar` swapped into the title stack (`audits/terminal.md`; `MainWindow.vala:86` binds `<Control><Shift>f`, not plain Ctrl+F); Code has a `SearchBar` widget (`audits/code.md`); Music's search is a header revealer (`audits/music.md`).
Show a `Granite.Placeholder` for no-results (`skills/empty-state`). Hide the clear button when empty instead of disabling it (HIG "avoid widgets that do nothing").
