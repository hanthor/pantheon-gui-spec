/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Your Name <you@example.com>
 */

public class HelloApp.MainWindow : Gtk.ApplicationWindow {
    private Granite.Toast toast;
    private Gtk.Stack stack;
    private int items = 0;

    public MainWindow (Gtk.Application application) {
        Object (
            application: application,
            default_height: 400,
            default_width: 600,
            icon_name: "io.github.example.helloapp",
            title: _("Hello App")
        );
    }

    construct {
        // Always saved: restore size, remember it on change (HIG "Always Saved" / "Closing").
        var settings = new Settings ("io.github.example.helloapp");
        settings.bind ("window-width", this, "default-width", DEFAULT);
        settings.bind ("window-height", this, "default-height", DEFAULT);
        if (settings.get_boolean ("is-maximized")) {
            maximize ();
        }
        settings.bind ("is-maximized", this, "maximized", SET);

        // The "settings" menu sits at the END of the header bar; open-menu is a gear in the elementary theme.
        var menu = new Menu ();
        menu.append (_("Preferences…"), "app.preferences");

        var menu_button = new Gtk.MenuButton () {
            icon_name = "open-menu-symbolic",
            menu_model = menu,
            primary = true,
            tooltip_markup = Granite.markup_accel_tooltip ({"F10"}, _("Menu"))
        };

        var add_button = new Gtk.Button.from_icon_name ("list-add-symbolic") {
            tooltip_markup = Granite.markup_accel_tooltip ({"<Control>n"}, _("Add Item"))
        };

        var title_label = new Gtk.Label (null);
        bind_property ("title", title_label, "label", SYNC_CREATE);

        var headerbar = new Gtk.HeaderBar () {
            title_widget = title_label
        };
        headerbar.add_css_class (Granite.STYLE_CLASS_DEFAULT_DECORATION);
        headerbar.pack_start (add_button);
        headerbar.pack_end (menu_button);
        set_titlebar (headerbar);

        // First-launch / empty state: tell the user what to do next, not what is missing.
        var welcome = new Granite.Placeholder (_("No Items")) {
            description = _("Add your first item to get started.")
        };
        var welcome_button = welcome.append_button (
            new ThemedIcon ("list-add"),
            _("Add Item"),
            _("Create an item you can undo removing.")
        );

        var content = new Gtk.Label (_("Items: 0"));
        content.add_css_class (Granite.CssClass.DIM);

        stack = new Gtk.Stack ();
        stack.add_named (welcome, "welcome");
        stack.add_named (content, "content");

        // Reversible actions get a toast with Undo, not a confirmation dialog.
        toast = new Granite.Toast (_("Item removed"));
        toast.set_default_action (_("Undo"));

        var overlay = new Gtk.Overlay () {
            child = stack
        };
        overlay.add_overlay (toast);
        child = overlay;

        add_button.clicked.connect (() => {
            items++;
            content.label = _("Items: %d").printf (items);
            stack.visible_child_name = "content";
        });
        welcome_button.clicked.connect (() => add_button.activate ());

        toast.default_action.connect (() => {
            items++;
            content.label = _("Items: %d").printf (items);
        });
    }
}
