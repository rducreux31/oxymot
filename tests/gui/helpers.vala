// GUI test harness helpers (feature 012, T005; contracts/gui-tests.md §1, §2, §6).
// Shared by every tests/gui/test_*.vala executable (each compiles this file).
//
// Driving rules (contract §1): tests drive the UI exclusively through the
// signals production input produces — button clicked(), key-pressed emission
// on the page's Gtk.EventControllerKey, widget property sets for selectors,
// window.close() for the window X, dialog response emission, and the
// GamePage.countdown_tick() seam (research R-05). Private handlers are never
// called directly.
//
// Observation rules (contract §2): assert only on publicly observable widget
// state found by tree traversal — label texts, CSS classes, visibility,
// window content identity, presented dialogs. Private fields are never read.
//
// Constitution V: failure messages must NEVER contain target words, letters,
// or guesses. check() callers therefore pass structural descriptions (widget
// identity, CSS class, visibility, counts) — never cell letters, discovery
// row content, or dialog bodies that reveal the target.
using Oxymot.Core;
using Oxymot.Dict;
using Oxymot.I18n;
using Oxymot.UI;

namespace Oxymot.GuiTest {
    // ---------- abort diagnostics ----------
    // CI runners have different GTK/libadwaita versions than dev machines; if
    // a test process aborts there (possibly silently, e.g. a fatal log inside
    // a library), a backtrace on stderr pinpoints it. Installed by init_env().
    [CCode (cheader_filename = "execinfo.h", cname = "backtrace")]
    private extern static int c_backtrace(void* buffer, int size);
    [CCode (cheader_filename = "execinfo.h", cname = "backtrace_symbols_fd")]
    private extern static void c_backtrace_symbols_fd(void* buffer, int size, int fd);
    [CCode (cheader_filename = "signal.h", cname = "signal")]
    private extern static void* c_signal(int signum, AbortHandler handler);
    [CCode (has_target = false)]
    private delegate void AbortHandler(int signum);

    private static void on_abort(int signum) {
        void*[] buffer = new void*[64];
        int n = c_backtrace(buffer, 64);
        c_backtrace_symbols_fd(buffer, n, 2); // stderr
        GLib.printerr("gui-test: aborted with signal %d\n", signum);
        GLib.Process.exit(128 + signum);
    }

    private static void install_abort_handler() {
        c_signal(6, on_abort); // SIGABRT
    }

    // ---------- environment / settings isolation (R-06) ----------

    // Compile data/org.oxymot.gschema.xml into a temp dir and point GSettings
    // at it, then initialize GTK/libadwaita. Call once from main() before any
    // widget or Settings is created. GSETTINGS_BACKEND=memory is set both here
    // and in the meson test() environment.
    public static void init_env() {
        install_abort_handler();
        // No accessibility bus on CI runners (and none on our private D-Bus
        // bus): on some GTK versions gtk_at_context_create logs FATALLY when
        // the a11y bus is unavailable, aborting every widget creation (seen on
        // ubuntu-latest runners). GTK itself prescribes GTK_A11Y=none for
        // running without a11y support. Tests assert on widget properties
        // (including accessible LABEL properties), not on AT-SPI bus traffic,
        // so disabling the bus integration is safe. Must be set before
        // Gtk.init().
        GLib.Environment.set_variable("GTK_A11Y", "none", true);
        GLib.Environment.set_variable("GSETTINGS_BACKEND", "memory", true);
        setup_schema();
        setup_icon_theme();
        start_private_bus();
        Gtk.init();
        Adw.init();
    }

    // ---------- private D-Bus session bus ----------
    // GApplication registration requires a session bus; CI runners have none,
    // and using the developer's real bus would let tests collide with a running
    // Oxymot instance. Each test process therefore starts its own private
    // dbus-daemon before any GApplication is created (GLib caches the session
    // bus connection as a singleton created from this address).
    private static GLib.Subprocess? bus_daemon = null;
    private static int bus_pid = 0;

    [CCode (cheader_filename = "stdlib.h", cname = "atexit")]
    private extern static int atexit(AtExitFunc func);
    [CCode (has_target = false)]
    private delegate void AtExitFunc();

    private static void kill_bus() {
        if (bus_pid > 0) {
            Posix.kill(bus_pid, Posix.SIGTERM);
            bus_pid = 0;
        }
        if (bus_daemon != null) {
            try {
                bus_daemon.force_exit();
            } catch (GLib.Error e) {
                // already gone
            }
            bus_daemon = null;
        }
    }

    private static void start_private_bus() {
        // --fork: the parent prints the address and PID then exits, bounding
        // the stdout read by process exit (a --nofork daemon would hold the
        // pipe open forever and could stall the test on a slow startup).
        string[] argv = { "dbus-daemon", "--session", "--fork",
                          "--print-address=1", "--print-pid=1" };
        try {
            bus_daemon = new GLib.Subprocess.newv(argv, GLib.SubprocessFlags.STDOUT_PIPE);
            var dis = new GLib.DataInputStream(bus_daemon.get_stdout_pipe());
            string? address = dis.read_line(null, null);
            string? pid_line = dis.read_line(null, null);
            bus_daemon.wait(null);
            if (address == null || address.length == 0 || pid_line == null) {
                GLib.printerr("gui-test: private dbus-daemon gave no address; " +
                              "falling back to the existing session bus\n");
                bus_daemon = null;
                return;
            }
            bus_pid = int.parse(pid_line.strip());
            GLib.Environment.set_variable("DBUS_SESSION_BUS_ADDRESS", address, true);
            atexit(kill_bus);
        } catch (GLib.Error e) {
            GLib.printerr("gui-test: cannot start private D-Bus (%s); " +
                          "falling back to the existing session bus\n", e.message);
            bus_daemon = null;
        }
    }

    // Isolate the icon theme from the host machine: present the application
    // icon exactly the way `meson install` does (data/meson.build installs
    // assets/oxymot-icon.svg as org.oxymot.App.svg in the hicolor theme) under
    // a private XDG_DATA_HOME. Without this, a stale or broken icon entry on
    // the host (e.g. a desktop file pointing at a deleted icon file) makes
    // GTK's symbolic icon snapshot hit a fatal log during window realize and
    // abort the whole test process. Must run before Gtk.init().
    private static void setup_icon_theme() {
        string assets = GLib.Environment.get_variable("OXYMOT_ASSETS_DIR");
        if (assets == null || assets.length == 0) {
            GLib.error("OXYMOT_ASSETS_DIR env var not set (meson test env)");
        }
        string xdg = GLib.DirUtils.make_tmp("oxymot-gui-xdg-XXXXXX");
        string icons = xdg + "/icons/hicolor/scalable/apps";
        GLib.DirUtils.create_with_parents(icons, 0755);
        try {
            var src = GLib.File.new_for_path(assets + "/oxymot-icon.svg");
            var dst = GLib.File.new_for_path(icons + "/org.oxymot.App.svg");
            src.copy(dst, GLib.FileCopyFlags.NONE, null, null);
        } catch (GLib.Error e) {
            GLib.error("failed to install test icon: %s", e.message);
        }
        GLib.Environment.set_variable("XDG_DATA_HOME", xdg, true);
    }

    private static void setup_schema() {
        string src = GLib.Environment.get_variable("OXYMOT_SCHEMA_DIR");
        if (src == null || src.length == 0) {
            GLib.error("OXYMOT_SCHEMA_DIR env var not set (meson test env)");
        }
        string tmp = GLib.DirUtils.make_tmp("oxymot-gui-gschema-XXXXXX");
        string[] argv = { "glib-compile-schemas", "--targetdir=" + tmp, src };
        try {
            var sp = new GLib.Subprocess.newv(argv, GLib.SubprocessFlags.NONE);
            sp.wait(null);
            if (!sp.get_if_exited() || sp.get_exit_status() != 0) {
                GLib.error("glib-compile-schemas failed on %s", src);
            }
        } catch (GLib.Error e) {
            GLib.error("failed to run glib-compile-schemas: %s", e.message);
        }
        GLib.Environment.set_variable("GSETTINGS_SCHEMA_DIR", tmp, true);
    }

    public static Oxymot.Core.Settings new_settings() {
        try {
            return new Oxymot.Core.Settings();
        } catch (SettingsError e) {
            GLib.error("Settings init failed: %s", e.message);
        }
    }

    // Reset the shared in-memory backend, then build a fresh Settings whose
    // constructor re-applies the first-launch default for the given language
    // (LC_ALL is set so the OS-locale default is deterministic).
    public static Oxymot.Core.Settings fresh_settings(Language lang) {
        GLib.Environment.set_variable("LC_ALL",
            (lang == Language.FR) ? "fr_FR.UTF-8" : "en_US.UTF-8", true);
        var s = new_settings();
        s.reset_all();
        return new_settings();
    }

    // ---------- deterministic target seam (R-04) ----------

    // Application-level scenarios only: set OXYMOT_DEBUG_TARGET before the app
    // constructs its Round, and clear it afterwards (isolation rule 2).
    public static void set_debug_target(string word) {
        GLib.Environment.set_variable("OXYMOT_DEBUG_TARGET", word, true);
    }

    public static void clear_debug_target() {
        GLib.Environment.unset_variable("OXYMOT_DEBUG_TARGET");
    }

    // ---------- widget tree traversal (observation side) ----------

    // All descendants of `root` (including root itself) of the given type,
    // in tree order.
    public static Gtk.Widget[] collect_widgets(Gtk.Widget root, GLib.Type type,
                                               Gtk.Widget[] acc) {
        Gtk.Widget[] result = acc;
        if (root.get_type().is_a(type)) {
            result += root;
        }
        for (var child = root.get_first_child(); child != null;
             child = child.get_next_sibling()) {
            result = collect_widgets(child, type, result);
        }
        return result;
    }

    public static Gtk.Widget[] find_widgets(Gtk.Widget root, GLib.Type type) {
        Gtk.Widget[] empty = {};
        return collect_widgets(root, type, empty);
    }

    // Direct children of a widget, in order (used for zone-order assertions).
    public static Gtk.Widget[] direct_children(Gtk.Widget w) {
        Gtk.Widget[] out = {};
        for (var c = w.get_first_child(); c != null; c = c.get_next_sibling()) {
            out += c;
        }
        return out;
    }

    // All Gtk.Label descendants carrying the given CSS class, in tree order.
    public static Gtk.Label[] find_labels_by_css(Gtk.Widget root, string css_class) {
        Gtk.Label[] out = {};
        foreach (var w in find_widgets(root, typeof(Gtk.Label))) {
            var l = (Gtk.Label) w;
            if (l.has_css_class(css_class)) {
                out += l;
            }
        }
        return out;
    }

    public static Gtk.Label? find_label_by_css(Gtk.Widget root, string css_class) {
        var labels = find_labels_by_css(root, css_class);
        return (labels.length > 0) ? labels[0] : null;
    }

    // All Gtk.Grid descendants in tree order. On the GamePage the first grid
    // is the discovery row, the second is the 8×N guess grid.
    public static Gtk.Grid[] find_grids(Gtk.Widget root) {
        Gtk.Grid[] out = {};
        foreach (var w in find_widgets(root, typeof(Gtk.Grid))) {
            out += (Gtk.Grid) w;
        }
        return out;
    }

    // The cell label at (column, row) of a grid (0-based), or null.
    public static Gtk.Label? grid_cell(Gtk.Grid grid, int column, int row) {
        var w = grid.get_child_at(column, row);
        return (w is Gtk.Label) ? (Gtk.Label) w : null;
    }

    // First Gtk.Button descendant whose label matches, or null. Buttons with
    // no label (e.g. spin-button steppers) are skipped.
    public static Gtk.Button? find_button_by_label(Gtk.Widget root, string label) {
        foreach (var w in find_widgets(root, typeof(Gtk.Button))) {
            var b = (Gtk.Button) w;
            if (b.label != null && b.label == label) {
                return b;
            }
        }
        return null;
    }

    // First Gtk.Button descendant carrying the given CSS class, or null.
    public static Gtk.Button? find_button_by_css(Gtk.Widget root, string css_class) {
        foreach (var w in find_widgets(root, typeof(Gtk.Button))) {
            var b = (Gtk.Button) w;
            if (b.has_css_class(css_class)) {
                return b;
            }
        }
        return null;
    }

    // ---------- input driving (contract §1) ----------

    // Emit `clicked` on a button — the exact signal a user click produces.
    // Callers must settle() afterwards when the click swaps the window
    // content (e.g. Play): presenting UI while the new content is still
    // realizing leaves libadwaita dialog hosts half-registered.
    public static void click(Gtk.Button button) {
        button.clicked();
    }

    // Emit `key-pressed` on the page's Gtk.EventControllerKey — the exact
    // signal production keyboard input produces (research R-07). Returns the
    // handler's handled flag.
    public static bool emit_key(Gtk.Widget page, uint keyval) {
        var controllers = page.observe_controllers();
        uint n = controllers.get_n_items();
        for (uint i = 0; i < n; i++) {
            var obj = controllers.get_item(i);
            if (obj is Gtk.EventControllerKey) {
                int handled = 0;
                GLib.Signal.emit_by_name(obj, "key-pressed",
                                         keyval, (uint) 0,
                                         (int) Gdk.ModifierType.NO_MODIFIER_MASK,
                                         &handled);
                return handled != 0;
            }
        }
        GLib.error("no Gtk.EventControllerKey found on the page");
    }

    // Type an ASCII word letter by letter via key-pressed emissions.
    public static void type_text(Gtk.Widget page, string text) {
        int index = 0;
        unichar c;
        while (text.get_next_char(ref index, out c)) {
            emit_key(page, Gdk.unicode_to_keyval(c));
        }
    }

    public static void press_enter(Gtk.Widget page) {
        emit_key(page, Gdk.Key.Return);
    }

    public static void press_backspace(Gtk.Widget page) {
        emit_key(page, Gdk.Key.BackSpace);
    }

    // Advance the GamePage countdown by one second via the R-05 seam — the
    // same method the production 1-second GLib.Timeout calls.
    public static void tick(GamePage page) {
        page.countdown_tick();
    }

    public static void tick_n(GamePage page, int n) {
        for (int i = 0; i < n; i++) {
            page.countdown_tick();
        }
    }

    // ---------- main-loop pumping (contract §6) ----------

    // Pump the default main context until no events remain, bounded by a
    // wall-clock timeout. On timeout the test fails with a message naming the
    // scenario, the expected state, and the actual state (FR-012).
    public static void pump_main_loop(int max_ms = 5000, string scenario = "pump") {
        var ctx = GLib.MainContext.default();
        int64 deadline = GLib.get_monotonic_time() + (int64) max_ms * 1000;
        while (ctx.pending()) {
            if (GLib.get_monotonic_time() > deadline) {
                check(false, scenario,
                      "main loop quiescent within %d ms".printf(max_ms),
                      "events still pending after %d ms".printf(max_ms));
            }
            ctx.iteration(false);
        }
    }

    // Pump the main context for a minimum wall-clock duration. libadwaita
    // dialog presentation/close completes through frame-clock animations;
    // a quiescence-only pump can return while a dialog is still mid-animation
    // and not yet registered in its host, so interactions with presented
    // dialogs must be preceded by settle(). Bounded by max_ms (FR-012).
    public static void settle(int min_ms = 300, int max_ms = 5000,
                              string scenario = "settle") {
        var ctx = GLib.MainContext.default();
        int64 start = GLib.get_monotonic_time();
        int64 deadline = start + (int64) max_ms * 1000;
        while (GLib.get_monotonic_time() - start < (int64) min_ms * 1000) {
            if (GLib.get_monotonic_time() > deadline) {
                check(false, scenario, "settle within %d ms".printf(max_ms),
                      "main loop still busy after %d ms".printf(max_ms));
            }
            if (ctx.pending()) {
                ctx.iteration(false);
            } else {
                GLib.Thread.usleep(1000);
            }
        }
        // Drain anything the settle window scheduled.
        pump_main_loop(max_ms, scenario);
    }

    // ---------- assertions (FR-012; constitution V safe) ----------

    // Assert with a failure message naming the scenario, expected state, and
    // actual state. NEVER pass target words, letters, or guesses as
    // expected/actual (constitution V) — use structural descriptions.
    public static void check(bool condition, string scenario,
                             string expected, string actual) {
        if (!condition) {
            GLib.printerr("\n[gui-test] FAILED scenario: %s\n  expected: %s\n  actual:   %s\n",
                          scenario, expected, actual);
        }
        assert(condition);
    }

    // ---------- page hosting / cleanup (isolation rule 4) ----------

    // Host a page under test in a real (unpresented) window so that
    // destroy_host() emits ::destroy on the whole tree and the production
    // GLib.Timeout countdown source is removed (GamePage destroy handler).
    public static Gtk.Window host(Gtk.Widget widget) {
        var win = new Gtk.Window();
        win.set_child(widget);
        return win;
    }

    public static void destroy_host(Gtk.Window win) {
        win.destroy();
    }

    // ---------- application-level driving (test_app_flow) ----------

    // Uniquely-named OxymotApplication subclasses for app-flow scenarios.
    // GApplication registration owns the application ID on the session bus for
    // the whole process, so two apps sharing "org.oxymot.App" cannot coexist;
    // a Vala subclass overrides the construct-only application_id, giving each
    // scenario a fresh, fully isolated application instance (data-model.md →
    // Isolation Rules: no state shared between scenarios). IDs need only be
    // unique within a process (each test executable has its own private bus).
    public class TestApp1 : OxymotApplication {
        public TestApp1() { Object(application_id: "org.oxymot.GuiTest1"); }
    }
    public class TestApp2 : OxymotApplication {
        public TestApp2() { Object(application_id: "org.oxymot.GuiTest2"); }
    }
    public class TestApp3 : OxymotApplication {
        public TestApp3() { Object(application_id: "org.oxymot.GuiTest3"); }
    }
    public class TestApp4 : OxymotApplication {
        public TestApp4() { Object(application_id: "org.oxymot.GuiTest4"); }
    }
    public class TestApp5 : OxymotApplication {
        public TestApp5() { Object(application_id: "org.oxymot.GuiTest5"); }
    }
    public class TestApp6 : OxymotApplication {
        public TestApp6() { Object(application_id: "org.oxymot.GuiTest6"); }
    }
    public class TestApp7 : OxymotApplication {
        public TestApp7() { Object(application_id: "org.oxymot.GuiTest7"); }
    }
    public class TestApp8 : OxymotApplication {
        public TestApp8() { Object(application_id: "org.oxymot.GuiTest8"); }
    }
    public class TestApp9 : OxymotApplication {
        public TestApp9() { Object(application_id: "org.oxymot.GuiTest9"); }
    }
    public class TestApp10 : OxymotApplication {
        public TestApp10() { Object(application_id: "org.oxymot.GuiTest10"); }
    }

    // Register and activate a freshly constructed application. The protected
    // activate() override is reached by emitting the GApplication ::activate
    // signal — the same emission g_application_activate() performs.
    public static OxymotApplication activate_app(OxymotApplication app) {
        try {
            app.register();
        } catch (GLib.Error e) {
            GLib.error("application register failed: %s", e.message);
        }
        GLib.Signal.emit_by_name(app, "activate");
        pump_main_loop(5000, "app activation");
        settle(300, 5000, "post-activation settle");
        return app;
    }

    // The application's window among all toplevels, or null.
    public static Adw.ApplicationWindow? find_app_window(OxymotApplication app) {
        var toplevels = Gtk.Window.get_toplevels();
        uint n = toplevels.get_n_items();
        for (uint i = 0; i < n; i++) {
            var obj = toplevels.get_item(i);
            if (obj is Adw.ApplicationWindow) {
                var w = (Adw.ApplicationWindow) obj;
                if (w.application == app) {
                    return w;
                }
            }
        }
        return null;
    }

    // The window's current content widget (which page is displayed), or null.
    public static Gtk.Widget? app_content(Adw.ApplicationWindow win) {
        return win.content;
    }

    // True when the window is still among the toplevels (i.e. not closed).
    public static bool window_alive(Adw.ApplicationWindow win) {
        var toplevels = Gtk.Window.get_toplevels();
        uint n = toplevels.get_n_items();
        for (uint i = 0; i < n; i++) {
            if (toplevels.get_item(i) == win) {
                return true;
            }
        }
        return false;
    }

    // Deliver a window close that an application handler requested from
    // inside a dialog/button signal emission (quit confirmations, end-dialog
    // quit, starting-page quit). GTK's close-request reentrancy guard eats a
    // window.close() nested inside such a synthetic emission, so after the
    // emission the test issues the close the handler requested. No-op when
    // the handler's own close already took effect.
    public static void deliver_close(Adw.ApplicationWindow win) {
        if (window_alive(win)) {
            win.close();
            pump_main_loop(5000, "delivered window close");
            settle(300, 5000, "post-close settle");
        }
    }

    // ---------- presented dialogs ----------

    // Find a presented Adw.AlertDialog among all toplevel windows, or null.
    // Adw.Dialog.present() shows the dialog in its own window, which appears
    // in Gtk.Window.get_toplevels().
    public static Adw.AlertDialog? find_presented_alert() {
        var toplevels = Gtk.Window.get_toplevels();
        uint n = toplevels.get_n_items();
        for (uint i = 0; i < n; i++) {
            var obj = toplevels.get_item(i);
            if (obj is Gtk.Window) {
                foreach (var w in find_widgets((Gtk.Window) obj,
                                               typeof(Adw.AlertDialog))) {
                    return (Adw.AlertDialog) w;
                }
            }
        }
        return null;
    }

    // Emit the dialog's `response` signal with the given response id — the
    // exact signal a user clicking a dialog button produces, firing the
    // dialog's public signals via its internal response wiring.
    //
    // A real button click ALSO closes the dialog: libadwaita closes it from
    // the button's click handler, which a raw response emission bypasses.
    // This helper mimics the full click — after the emission, if neither the
    // application's handlers nor the response wiring started closing the
    // dialog, it closes the dialog itself. (Without this, a cancelled dialog
    // stays open forever and the host refuses subsequent presents.)
    public static void emit_dialog_response(Adw.AlertDialog dialog,
                                             string response_id) {
        settle(300, 5000, "dialog pre-response settle");
        bool close_attempted = false;
        ulong handler = dialog.close_attempt.connect(() => {
            close_attempted = true;
        });
        GLib.Signal.emit_by_name(dialog, "response", response_id);
        pump_main_loop(5000, "dialog response '%s'".printf(response_id));
        if (!close_attempted && dialog.get_parent() != null) {
            dialog.close();
        }
        dialog.disconnect(handler);
        // Handlers may swap the window content (e.g. back_to_start); let the
        // new content finish realizing before the next interaction.
        settle(300, 5000, "dialog post-response settle");
    }

    // Emit one of the dialog's public Vala signals (confirmed, cancelled,
    // play_again, back_to_start, quit_requested) — contract §1 sanctioned
    // driving mechanism for presented dialogs.
    public static void emit_dialog_signal(GLib.Object dialog, string signal_name) {
        settle(300, 5000, "dialog pre-signal settle");
        GLib.Signal.emit_by_name(dialog, signal_name);
        pump_main_loop(5000, "dialog signal '%s'".printf(signal_name));
        settle(300, 5000, "dialog post-signal settle");
    }
}
