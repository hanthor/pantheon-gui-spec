"""Deliberately wrong: fixture for scripts/lint-app.sh. Python only, no meson.build.

Proves the checks are not vacuous on Python: every line below must be reported.
"""
import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Granite", "7.0")
from gi.repository import Granite, Gtk

CSS = b"""
.title-label { font-size: 14px; color: #3689e6; }
"""


class Bad(Gtk.Application):
    def do_activate(self):
        window = Gtk.Window()
        dlg = Gtk.MessageDialog(transient_for=window)
        dlg.run()
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=16)
        box.set_margin_top(8)
        box.pack_start(Gtk.Label(label="Untranslated"), True, True, 0)
        label = Gtk.Label(label=_("Loading..."), margin_start=32)
        label.get_style_context().add_class(Granite.STYLE_CLASS_H1_LABEL)
        button = Gtk.Button(label="Save")
        icon = "open-menu-hamburger-symbolic"
        color = "#ff0000"
        window.show_all()
