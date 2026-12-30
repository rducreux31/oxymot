// T032 — Replay integration test (US-3.1, FR-012).
// After a round ends (WON or LOST), starting a new round resets attempts to 0,
// clears guesses, and picks a new target matching the CURRENT settings.
// Uses the in-memory GSettings backend + temp-compiled schema (hermetic).

using Oxymot.Core;
using Oxymot.Dict;

static void setup_schema() {
    GLib.Environment.set_variable("GSETTINGS_BACKEND", "memory", true);
    string src = GLib.Environment.get_variable("OXYMOT_SCHEMA_DIR");
    if (src == null || src.length == 0) GLib.error("OXYMOT_SCHEMA_DIR not set");
    string tmp = GLib.DirUtils.make_tmp("oxymot-gschema-XXXXXX");
    string[] argv = { "glib-compile-schemas", "--targetdir=" + tmp, src };
    try {
        var sp = new GLib.Subprocess.newv(argv, GLib.SubprocessFlags.NONE);
        sp.wait(null);
        if (!sp.get_if_exited() || sp.get_exit_status() != 0) GLib.error("compile schemas failed");
    } catch (GLib.Error e) {
        GLib.error("spawn failed: %s", e.message);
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

static Dictionary load_dict(Language lang) {
    try {
        return new Dictionary(lang);
    } catch (DictionaryError e) {
        GLib.error("dict load failed: %s", e.message);
    }
}

static CuratedDictionary load_curated(Language lang) {
    try {
        return new CuratedDictionary(lang);
    } catch (DictionaryError e) {
        GLib.error("curated load failed: %s", e.message);
    }
}

static Round new_round(Oxymot.Core.Settings s, Dictionary dict) {
    var curated = load_curated(s.language);
    try {
        return new Round(s.language, s.word_length, s.difficulty, curated, dict);
    } catch (RoundError e) {
        GLib.error("new round failed: %s", e.message);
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

// After a WIN, a new round resets state and matches current settings.
void test_replay_after_win() {
    GLib.Environment.set_variable("LC_ALL", "fr_FR.UTF-8", true);
    var s = new_settings();
    s.reset_all();
    s.language = Language.FR;
    s.try_set_word_length(7);
    var dict = load_dict(Language.FR);

    var round1 = new_round(s, dict);
    round1.submit_guess(round1.target.letters); // win
    assert(round1.status == RoundStatus.WON);
    assert(round1.attempts_used == 1);

    // Play again -> fresh round (FR-012).
    var round2 = new_round(s, dict);
    assert(round2.status == RoundStatus.IN_PROGRESS);
    assert(round2.attempts_used == 0);       // attempts reset
    assert(round2.guesses.length == 0);      // guesses cleared (fresh grid)
    assert(round2.word_length == 7);         // matches current settings
    assert(round2.target.length == 7);
    assert(dict.contains(round2.target.letters));
}

// After a LOSS, a new round resets state.
void test_replay_after_loss() {
    GLib.Environment.set_variable("LC_ALL", "en_US.UTF-8", true);
    var s = new_settings();
    s.reset_all();
    s.language = Language.EN;
    s.try_set_word_length(8);
    var dict = load_dict(Language.EN);

    var round1 = new_round(s, dict);
    string target = round1.target.letters;
    for (int i = 0; i < 8; i++) {
        round1.submit_guess(valid_not_target(dict, 8, target));
    }
    assert(round1.status == RoundStatus.LOST);
    assert(round1.attempts_used == 8);

    var round2 = new_round(s, dict);
    assert(round2.status == RoundStatus.IN_PROGRESS);
    assert(round2.attempts_used == 0);
    assert(round2.guesses.length == 0);
    assert(round2.word_length == 8);
}

// A new round reflects CURRENT settings (language + length changed between rounds).
void test_replay_uses_current_settings() {
    var s = new_settings();
    s.reset_all();
    s.language = Language.FR;
    s.try_set_word_length(7);
    var dict_fr = load_dict(Language.FR);
    var dict_en = load_dict(Language.EN);

    var round1 = new_round(s, dict_fr);
    assert(round1.language == Language.FR);
    assert(round1.word_length == 7);

    // Player changes settings on the starting page, then plays again.
    s.language = Language.EN;
    s.try_set_word_length(10);

    var dict = (s.language == Language.FR) ? dict_fr : dict_en;
    var round2 = new_round(s, dict);
    assert(round2.language == Language.EN);   // new language (SC-005)
    assert(round2.word_length == 10);         // new length
    assert(round2.target.length == 10);
    assert(dict_en.contains(round2.target.letters)); // target from the new language
}

int main(string[] args) {
    Test.init(ref args);
    setup_schema();
    Test.add_func("/replay/after-win", test_replay_after_win);
    Test.add_func("/replay/after-loss", test_replay_after_loss);
    Test.add_func("/replay/uses-current-settings", test_replay_uses_current_settings);
    return Test.run();
}
