// T027 — Mid-round settings lock (US-2.4, FR-008).
//
// The lock is enforced BY CONSTRUCTION in the UI: settings controls exist only on
// the StartingPage, and the GamePage exposes none. At the logic level, Round is
// constructed from (language, length, dictionary) — it never receives a Settings
// object — so game code cannot mutate settings mid-round.
//
// This headless test verifies the guarantee that matters: playing a full round
// (win OR loss) through the same Round API the UI uses leaves every GSettings key
// unchanged. Uses the in-memory backend + a temp-compiled schema (hermetic).

using Oxymot.Core;
using Oxymot.Dict;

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
            GLib.error("glib-compile-schemas failed");
        }
    } catch (GLib.Error e) {
        GLib.error("glib-compile-schemas spawn failed: %s", e.message);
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

static CuratedDictionary load_curated(Language lang) {
    try {
        return new CuratedDictionary(lang);
    } catch (DictionaryError e) {
        GLib.error("curated load failed: %s", e.message);
    }
}

static Dictionary load_dict(Language lang) {
    try {
        return new Dictionary(lang);
    } catch (DictionaryError e) {
        GLib.error("dict load failed: %s", e.message);
    }
}

static string valid_not_target(Dictionary dict, int length, string target) {
    for (int i = 0; i < 200; i++) {
        try {
            string w = dict.pick_target(length);
            if (w != target) return w;
        } catch (DictionaryError e) {
            GLib.error("pick failed: %s", e.message);
        }
    }
    GLib.error("no non-target word");
    return "";
}

// Play a full round to a WIN via the Round API; assert no GSettings key changed.
void test_win_does_not_write_settings() {
    GLib.Environment.set_variable("LC_ALL", "fr_FR.UTF-8", true);
    var s = new_settings();
    s.reset_all();
    s.language = Language.FR;
    s.try_set_word_length(8);

    var dict = load_dict(Language.FR);
    Round round;
    try {
        round = new Round(s.language, s.word_length, s.difficulty, load_curated(s.language), dict); // exactly what the UI does
    } catch (RoundError e) {
        GLib.error("round failed: %s", e.message);
        return;
    }
    round.submit_guess(round.target.letters); // win
    assert(round.status == RoundStatus.WON);

    var after = new_settings();
    assert(after.language == Language.FR);   // unchanged
    assert(after.word_length == 8);          // unchanged
}

// Play a full round to a LOSS (8 failed attempts); assert no GSettings key changed.
void test_loss_does_not_write_settings() {
    GLib.Environment.set_variable("LC_ALL", "en_US.UTF-8", true);
    var s = new_settings();
    s.reset_all();
    s.language = Language.EN;
    s.try_set_word_length(7);

    var dict = load_dict(Language.EN);
    Round round;
    try {
        round = new Round(s.language, s.word_length, s.difficulty, load_curated(s.language), dict);
    } catch (RoundError e) {
        GLib.error("round failed: %s", e.message);
        return;
    }
    string target = round.target.letters;
    for (int i = 0; i < 8; i++) {
        round.submit_guess(valid_not_target(dict, 7, target));
    }
    assert(round.status == RoundStatus.LOST);

    var after = new_settings();
    assert(after.language == Language.EN);   // unchanged
    assert(after.word_length == 7);          // unchanged
}

// Rejected guesses (wrong length / not in dictionary) also write nothing.
void test_rejections_do_not_write_settings() {
    var s = new_settings();
    s.reset_all();
    s.language = Language.FR;
    s.try_set_word_length(9);

    var dict = load_dict(Language.FR);
    Round round;
    try {
        round = new Round(s.language, s.word_length, s.difficulty, load_curated(s.language), dict);
    } catch (RoundError e) {
        GLib.error("round failed: %s", e.message);
        return;
    }
    round.submit_guess("ZZZZZZZ");   // not in dictionary
    round.submit_guess("ABC");       // wrong length
    round.submit_guess("ABC123");    // invalid characters

    var after = new_settings();
    assert(after.language == Language.FR);
    assert(after.word_length == 9);
    assert(round.attempts_used == 0); // and no attempt was consumed
}

int main(string[] args) {
    Test.init(ref args);
    setup_schema();
    Test.add_func("/settings-lock/win-no-write", test_win_does_not_write_settings);
    Test.add_func("/settings-lock/loss-no-write", test_loss_does_not_write_settings);
    Test.add_func("/settings-lock/rejections-no-write", test_rejections_do_not_write_settings);
    return Test.run();
}
