// Deliberately wrong: fixture for scripts/lint-app.sh. Not compilable on purpose.
public class Bad : Gtk.Application {
    protected override void activate () {
        var window = new Gtk.Window ();
        var dialog = new Granite.MessageDialog ("Are you sure", "Delete?", new ThemedIcon ("fake-icon-zz"));
        dialog.run ();
        var label = new Gtk.Label ("Hello");
        label.get_style_context ().add_class (Granite.STYLE_CLASS_H1_LABEL);
        label.title = "Untranslated title";
        var welcome = new Granite.Widgets.Welcome ("x", "y");
        var color = "#3689e6";
        var item = new Gtk.Button.with_label (_("Loading..."));
        var box = new Gtk.Box (Gtk.Orientation.VERTICAL, 8);
        label.margin_top = 16;
        var menu_icon = "application-menu-symbolic";
        window.show_all ();
    }
}
