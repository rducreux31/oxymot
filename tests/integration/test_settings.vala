// T026 — Integration tests for Settings / GSettings (contracts/settings.md).
// Validates: first-launch OS-locale default (FR-007 + English fallback), schema
// range rejection for word-length, and persistence across restarts.
// Uses the in-memory GSettings backend (GSETTINGS_BACKEND=memory) and a schema
// compiled to a temp dir (GSETTINGS_SCHEMA_DIR) so tests are hermetic.
//
// Red-green: written BEFORE the UI settings wiring (T029/T030).

using Oxymot.Core;
using Oxymot.Dict;

// Compile data/org.oxymot.gschema.xml into a temp dir and point GSettings at it.
static void setup_schema() {
    GLib.Environment.set_variable("GSETTINGS_BACKEND", "memory", true);
    string src = GLib.Environment.get_variable("OXYMOT_SCHEMA_DIR");
    if (src == null || src.length == 0) {
        GLib.error("OXYMOT_SCHEMA_DIR env var not set");
    }
    string tmp = GLib.DirUtils.make_tmp("oxymot-gschema-XXXXXX");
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

static Oxymot.Core.Settings new_settings() {
    try {
        return new Oxymot.Core.Settings();
    } catch (SettingsError e) {
        GLib.error("Settings init failed: %s", e.message);
    }
}

// Reset the shared in-memory backend, then build a fresh Settings whose
// constructor re-applies the first-launch default for the CURRENT locale.
static Oxymot.Core.Settings fresh_settings() {
    var s = new_settings();
    s.reset_all();
    return new_settings();
}

// Validation target 1: fresh profile + locale fr_FR -> language 'fr'.
void test_first_launch_fr_locale() {
    GLib.Environment.set_variable("LC_ALL", "fr_FR.UTF-8", true);
    var s = fresh_settings();
    assert(s.language == Language.FR);
    assert(s.word_length == 7); // schema default
    assert_false(s.help_enabled); // T063: help is opt-in
}

// Validation target 2: fresh profile + locale de_DE -> 'en' (FR-007 fallback).
void test_first_launch_fallback_to_en() {
    GLib.Environment.set_variable("LC_ALL", "de_DE.UTF-8", true);
    var s = fresh_settings();
    assert(s.language == Language.EN);
}

void test_first_launch_en_locale() {
    GLib.Environment.set_variable("LC_ALL", "en_GB.UTF-8", true);
    var s = fresh_settings();
    assert(s.language == Language.EN);
}

// Validation target 3: word-length outside 7-10 is rejected.
void test_word_length_range_enforced() {
    var s = fresh_settings();
    assert(s.try_set_word_length(9));      // valid
    assert(s.word_length == 9);
    assert(!s.try_set_word_length(6));     // below range -> rejected
    assert(!s.try_set_word_length(11));    // above range -> rejected
    assert(s.word_length == 9);            // unchanged after rejections
}

// Validation target 4: values persist across restarts (new Settings instance
// reads back what a previous instance wrote).
void test_persistence_across_restarts() {
    GLib.Environment.set_variable("LC_ALL", "fr_FR.UTF-8", true);
    var s = fresh_settings();
    s.language = Language.EN;       // change language
    s.try_set_word_length(10);      // change length
    s.help_enabled = true;          // T063: opt in to help

    // Simulate a restart: a brand-new Settings object over the same backend.
    var s2 = new_settings();
    assert(s2.language == Language.EN);   // persisted, not re-defaulted to FR
    assert(s2.word_length == 10);         // persisted
    assert_true(s2.help_enabled);         // persisted
}

// First-launch default is applied ONCE: after the user changes the language,
// a restart does NOT re-apply the OS-locale default.
void test_first_launch_default_applied_once() {
    GLib.Environment.set_variable("LC_ALL", "fr_FR.UTF-8", true);
    var s = fresh_settings();
    assert(s.language == Language.FR);    // OS default applied
    s.language = Language.EN;             // user overrides

    // Restart with a DIFFERENT OS locale — the persisted choice must win.
    GLib.Environment.set_variable("LC_ALL", "de_DE.UTF-8", true);
    var s2 = new_settings();
    assert(s2.language == Language.EN);   // still EN, not re-defaulted
}

void test_help_reset_returns_to_default() {
    var s = fresh_settings();
    s.help_enabled = true;
    assert_true(s.help_enabled);
    s.reset_all();
    assert_false(s.help_enabled);
}

int main(string[] args) {
    Test.init(ref args);
    setup_schema();
    Test.add_func("/settings/first-launch-fr", test_first_launch_fr_locale);
    Test.add_func("/settings/first-launch-fallback-en", test_first_launch_fallback_to_en);
    Test.add_func("/settings/first-launch-en", test_first_launch_en_locale);
    Test.add_func("/settings/word-length-range", test_word_length_range_enforced);
    Test.add_func("/settings/persistence", test_persistence_across_restarts);
    Test.add_func("/settings/default-applied-once", test_first_launch_default_applied_once);
    Test.add_func("/settings/help-reset", test_help_reset_returns_to_default);
    return Test.run();
}
