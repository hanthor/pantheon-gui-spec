"""Clean fixture for scripts/lint-app.sh: Python, GTK4 + Granite 7, no meson.build, documented exceptions."""
import gi

gi.require_version("Gtk", "4.0")
gi.require_version("Granite", "7.0")
from gi.repository import Granite, Gtk

from .i18n import _


class Good(Gtk.Application):
    def do_startup(self):
        Gtk.Application.do_startup(self)
        Granite.init()

    def do_activate(self):
        window = Gtk.Window(title=_("Good"))
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
        box.set_margin_top(12)
        box.append(Gtk.Label(label=_("Hello")))
        # same-line suppression, with a reason
        box.set_margin_start(16)  # lint-ignore: spacing-literal -- matches the vendor's fixed splash art
        # lint-ignore: hex-color-src
        splash = "#3689e6"
        window.set_child(box)
