// T007 — Integration test: catalog language follows Settings.language.
// Headless: uses GSETTINGS_BACKEND=memory + compiled schema (same pattern as
// tests/integration/test_settings.vala).
// Red-green: written BEFORE src/i18n/ implementation (T008/T009).

using Oxymot.Core;
using Oxymot.Dict;
using Oxymot.I18n;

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

static Oxymot.Core.Settings fresh_settings() {
    var s = new_settings();
    s.reset_all();
    return new_settings();
}

// When Settings.language is FR, catalog lookups with that language return FR strings.
void test_settings_fr_selects_fr_catalog() {
    GLib.Environment.set_variable("LC_ALL", "fr_FR.UTF-8", true);
    var s = fresh_settings();
    assert(s.language == Language.FR);
    // The UI derives its language from Settings.language; catalog must match.
    assert(Catalog.get_string(s.language, StringId.PLAY) == "Jouer");
    assert(Catalog.get_string(s.language, StringId.QUIT) == "Quitter");
    assert(Catalog.get_string(s.language, StringId.LANGUAGE_LABEL) == "Langue :");
    assert(Catalog.format_attempts(s.language, 1, 8) == "Essai 1/8");
}

// When Settings.language is EN, catalog lookups return EN strings.
void test_settings_en_selects_en_catalog() {
    GLib.Environment.set_variable("LC_ALL", "en_US.UTF-8", true);
    var s = fresh_settings();
    assert(s.language == Language.EN);
    assert(Catalog.get_string(s.language, StringId.PLAY) == "Play");
    assert(Catalog.get_string(s.language, StringId.QUIT) == "Quit");
    assert(Catalog.get_string(s.language, StringId.LANGUAGE_LABEL) == "Language:");
    assert(Catalog.format_attempts(s.language, 1, 8) == "Attempt 1/8");
}

// Changing Settings.language changes which catalog variant is selected.
void test_settings_language_switch_changes_catalog() {
    var s = fresh_settings();
    s.language = Language.FR;
    assert(Catalog.get_string(s.language, StringId.PLAY) == "Jouer");
    s.language = Language.EN;
    assert(Catalog.get_string(s.language, StringId.PLAY) == "Play");
    s.language = Language.FR;
    assert(Catalog.get_string(s.language, StringId.PLAY) == "Jouer");
}

int main(string[] args) {
    Test.init(ref args);
    setup_schema();
    Test.add_func("/i18n-settings/fr-selects-fr", test_settings_fr_selects_fr_catalog);
    Test.add_func("/i18n-settings/en-selects-en", test_settings_en_selects_en_catalog);
    Test.add_func("/i18n-settings/switch-changes-catalog", test_settings_language_switch_changes_catalog);
    return Test.run();
}
