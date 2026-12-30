// T063 — RED integration tests for help settings and round-start capture.
// Canonical constraints: specs/003-help-reveal-letter/data-model.md →
// Settings.help_enabled and Round.help_enabled.

using Oxymot.Core;
using Oxymot.Dict;

static void setup_help_schema() {
    GLib.Environment.set_variable("GSETTINGS_BACKEND", "memory", true);
    string src = GLib.Environment.get_variable("OXYMOT_SCHEMA_DIR");
    if (src == null || src.length == 0) {
        GLib.error("OXYMOT_SCHEMA_DIR env var not set");
    }
    string tmp = GLib.DirUtils.make_tmp("oxymot-help-gschema-XXXXXX");
    string[] argv = { "glib-compile-schemas", "--targetdir=" + tmp, src };
    try {
        var sp = new GLib.Subprocess.newv(argv, GLib.SubprocessFlags.NONE);
        sp.wait(null);
        if (!sp.get_if_exited() || sp.get_exit_status() != 0) {
            GLib.error("glib-compile-schemas failed");
        }
    } catch (GLib.Error e) {
        GLib.error("glib-compile-schemas spawn failed: %s", e.message);
    }
    GLib.Environment.set_variable("GSETTINGS_SCHEMA_DIR", tmp, true);
}

static Oxymot.Core.Settings new_help_settings() {
    try {
        return new Oxymot.Core.Settings();
    } catch (SettingsError e) {
        GLib.error("Settings init failed: %s", e.message);
    }
}

static CuratedDictionary new_help_curated() {
    try {
        return new CuratedDictionary(Language.FR);
    } catch (DictionaryError e) {
        GLib.error("curated load failed: %s", e.message);
    }
}

static Dictionary new_help_dict() {
    try {
        return new Dictionary(Language.FR);
    } catch (DictionaryError e) {
        GLib.error("dictionary load failed: %s", e.message);
    }
}

static void play_help_vector(Round round) {
    foreach (string word in new string[] {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT", "REPONSE"}) {
        var result = round.submit_guess(word);
        if (!result.accepted) {
            GLib.error("expected accepted guess: %s", word);
        }
    }
}

void test_help_round_captures_setting_at_construction() {
    var settings = new_help_settings();
    settings.reset_all();
    settings.language = Language.FR;
    var dict = new_help_dict();
    var curated = new_help_curated();

    settings.help_enabled = true;
    Round enabled;
    try {
        enabled = new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM, curated, dict, "ABRICOT", settings.help_enabled);
    } catch (RoundError e) {
        GLib.error("enabled round failed: %s", e.message);
        return;
    }

    // Mutating persistent settings after launch must not alter this round.
    settings.help_enabled = false;
    assert_true(enabled.help_enabled);
    play_help_vector(enabled);
    assert_cmpint(enabled.help_position, GLib.CompareOperator.EQ, 0);

    Round disabled;
    try {
        disabled = new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM, curated, dict, "ABRICOT", settings.help_enabled);
    } catch (RoundError e) {
        GLib.error("disabled round failed: %s", e.message);
        return;
    }
    settings.help_enabled = true;
    assert_false(disabled.help_enabled);
    play_help_vector(disabled);
    assert_cmpint(disabled.help_position, GLib.CompareOperator.EQ, -1);
}

void test_help_normal_round_constructor_captures_value() {
    var settings = new_help_settings();
    settings.reset_all();
    settings.language = Language.FR;
    var dict = new_help_dict();
    var curated = new_help_curated();

    settings.help_enabled = true;
    try {
        var round = new Round(settings.language, settings.word_length, settings.difficulty, curated, dict, settings.help_enabled);
        assert_true(round.help_enabled);
        assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);
    } catch (RoundError e) {
        GLib.error("normal help round failed: %s", e.message);
    }
}

void test_help_play_does_not_write_preference() {
    var settings = new_help_settings();
    settings.reset_all();
    settings.language = Language.FR;
    settings.help_enabled = true;
    var dict = new_help_dict();
    var curated = new_help_curated();

    try {
        var round = new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM, curated, dict, "ABRICOT", settings.help_enabled);
        play_help_vector(round);
        assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    } catch (RoundError e) {
        GLib.error("round failed: %s", e.message);
    }

    var after = new_help_settings();
    assert_true(after.help_enabled);
}

int main(string[] args) {
    Test.init(ref args);
    setup_help_schema();
    Test.add_func("/help-flow/captured-at-construction", test_help_round_captures_setting_at_construction);
    Test.add_func("/help-flow/normal-constructor", test_help_normal_round_constructor_captures_value);
    Test.add_func("/help-flow/play-does-not-write", test_help_play_does_not_write_preference);
    return Test.run();
}
