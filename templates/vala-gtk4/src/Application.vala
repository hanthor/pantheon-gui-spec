/*
 * SPDX-License-Identifier: GPL-3.0-or-later
 * SPDX-FileCopyrightText: 2026 Your Name <you@example.com>
 */

public class HelloApp.Application : Gtk.Application {
    public Application () {
        Object (
            application_id: "io.github.example.helloapp",
            flags: ApplicationFlags.DEFAULT_FLAGS
        );
    }

    construct {
        Intl.setlocale (LocaleCategory.ALL, "");
        Intl.bindtextdomain (Config.GETTEXT_PACKAGE, Config.LOCALEDIR);
        Intl.bind_textdomain_codeset (Config.GETTEXT_PACKAGE, "UTF-8");
        Intl.textdomain (Config.GETTEXT_PACKAGE);
    }

    protected override void startup () {
        base.startup ();

        // Installs Granite's stylesheet, follows the system dark style and accent color,
        // and loads <resource base path>/Application.css automatically (Granite >= 7.7).
        Granite.init ();

        var quit_action = new SimpleAction ("quit", null);
        quit_action.activate.connect (quit);
        add_action (quit_action);
        set_accels_for_action ("app.quit", {"<Control>q"});
    }

    protected override void activate () {
        if (active_window != null) {
            active_window.present ();
            return;
        }

        var main_window = new MainWindow (this);
        main_window.present ();
    }

    public static int main (string[] args) {
        return new HelloApp.Application ().run (args);
    }
}
