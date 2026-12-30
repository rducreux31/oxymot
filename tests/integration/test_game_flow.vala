// T025 — Headless end-to-end integration test for User Story 1 (no GUI).
// Covers acceptance scenarios US-1.1…US-1.6 via liboxymot-core + liboxymot-dict
// with the real bundled dictionaries loaded from GResource (constitution IV).

using Oxymot.Core;
using Oxymot.Dict;

static Dictionary dict_fr;
static CuratedDictionary curated_fr;
static Dictionary dict_en;
static CuratedDictionary curated_en;

static Dictionary load_or_abort(Language lang) {
    try {
        return new Dictionary(lang);
    } catch (DictionaryError e) {
        GLib.error("dict load failed: %s", e.message);
    }
}

static CuratedDictionary load_curated_or_abort(Language lang) {
    try {
        return new CuratedDictionary(lang);
    } catch (DictionaryError e) {
        GLib.error("curated dict load failed: %s", e.message);
    }
}

static Round make_round(Dictionary dict, Language lang, int length) {
    var curated = (lang == Language.FR) ? curated_fr : curated_en;
    try {
        return new Round(lang, length, DifficultyLevel.MEDIUM, curated, dict);
    } catch (RoundError e) {
        GLib.error("make_round(%d) threw: %s", length, e.message);
    }
}

// A valid dictionary word of `length` that is NOT the target (robust for any length).
static string valid_not_target(Dictionary dict, int length, string target) {
    for (int attempt = 0; attempt < 200; attempt++) {
        try {
            string w = dict.pick_target(length);
            if (w != target) {
                return w;
            }
        } catch (DictionaryError e) {
            GLib.error("pick_target(%d) failed: %s", length, e.message);
        }
    }
    GLib.error("could not find a non-target word of length %d", length);
    return "";
}

// US-1.1: selecting a word length (7-10) starts a round sized to that length.
void test_us_1_1_round_starts_with_length() {
    foreach (int len in new int[] { 7, 8, 9, 10 }) {
        var round = make_round(dict_fr, Language.FR, len);
        assert(round.status == RoundStatus.IN_PROGRESS);
        assert(round.word_length == len);
        assert(round.target.length == len);
        assert(round.attempts_used == 0);
        assert(round.guesses.length == 0); // empty grid
        assert(dict_fr.contains(round.target.letters)); // target from the dictionary
    }
}

// US-1.2: a valid guess returns per-letter color feedback.
void test_us_1_2_valid_guess_feedback() {
    var round = make_round(dict_fr, Language.FR, 8);
    string guess = valid_not_target(dict_fr, 8, round.target.letters);
    var res = round.submit_guess(guess);
    assert(res.accepted);
    Guess? g = res.guess;
    if (g == null) GLib.error("expected accepted guess");
    assert(g.evaluations.length == 8);
    // every evaluation is a valid state
    foreach (var st in g.evaluations) {
        assert(st == LetterState.CORRECT_POSITION ||
               st == LetterState.WRONG_POSITION ||
               st == LetterState.ABSENT);
    }
    assert(round.attempts_used == 1);
}

// US-1.3: guessing the target word wins and ends the round.
void test_us_1_3_win() {
    var round = make_round(dict_en, Language.EN, 7);
    // play a couple of valid non-target guesses first (realistic flow)
    for (int i = 0; i < 2; i++) {
        string g = valid_not_target(dict_en, 7, round.target.letters);
        var r = round.submit_guess(g);
        assert(r.accepted);
        assert(round.status == RoundStatus.IN_PROGRESS);
    }
    var win = round.submit_guess(round.target.letters);
    assert(win.accepted);
    assert(round.status == RoundStatus.WON);
    assert(round.attempts_used == 3);
}

// US-1.4: 8th failed attempt loses and the target is revealed.
void test_us_1_4_loss_reveals_target() {
    var round = make_round(dict_fr, Language.FR, 7);
    string target = round.target.letters;
    for (int i = 1; i <= 8; i++) {
        string g = valid_not_target(dict_fr, 7, target);
        var r = round.submit_guess(g);
        assert(r.accepted);
        if (i < 8) {
            assert(round.status == RoundStatus.IN_PROGRESS);
        }
    }
    assert(round.status == RoundStatus.LOST);
    assert(round.attempts_used == 8);
    // target revealed (FR-006): still accessible and a real dictionary word
    assert(round.target.letters == target);
    assert(dict_fr.contains(round.target.letters));
    // no further guesses accepted after the limit (SC-004)
    var extra = round.submit_guess(valid_not_target(dict_fr, 7, target));
    assert(!extra.accepted);
    assert(extra.reason == RejectReason.ROUND_ENDED);
    assert(round.attempts_used == 8);
}

// US-1.5: a word not in the dictionary is rejected; grid + counter unchanged.
void test_us_1_5_not_in_dictionary_rejected() {
    var round = make_round(dict_fr, Language.FR, 7);
    var res = round.submit_guess("ZZZZZZZ");
    assert(!res.accepted);
    assert(res.reason == RejectReason.NOT_IN_DICTIONARY);
    assert(res.reason.to_message() == "not in dictionary");
    assert(round.attempts_used == 0);   // no attempt consumed
    assert(round.guesses.length == 0);  // grid unchanged
    assert(round.status == RoundStatus.IN_PROGRESS);
}

// US-1.6: a wrong-length word is rejected; no attempt consumed.
void test_us_1_6_wrong_length_rejected() {
    var round = make_round(dict_fr, Language.FR, 9);
    var res = round.submit_guess("ABRICOT"); // 7 letters, round is 9
    assert(!res.accepted);
    assert(res.reason == RejectReason.WRONG_LENGTH);
    assert(res.reason.to_message() == "wrong length");
    assert(round.attempts_used == 0);
    assert(round.guesses.length == 0);
}

// Edge case: empty input is rejected and consumes no attempt.
void test_empty_input_rejected() {
    var round = make_round(dict_fr, Language.FR, 7);
    var res = round.submit_guess("");
    assert(!res.accepted);
    assert(round.attempts_used == 0);
    assert(round.guesses.length == 0);
}

// Edge case: accented input is normalized before validation (FR-013).
void test_accented_guess_normalized() {
    var round = make_round(dict_fr, Language.FR, 8);
    // ÉLÉPHANT normalizes to ELEPHANT (8 letters, in fr.txt)
    var res = round.submit_guess("éléphant");
    // Either accepted (if ELEPHANT != target) or a win (if it equals target);
    // either way it must NOT be rejected as invalid/not-in-dictionary.
    assert(res.accepted || res.reason == RejectReason.NONE);
    assert(res.reason != RejectReason.NOT_IN_DICTIONARY);
    assert(res.reason != RejectReason.INVALID_CHARACTERS);
}

// T050 — Headless integration tests for the abandon flow (US-2.1…US-2.3,
// feature 002). Canonical constraint: data-model.md → Round state transitions
// table. Red-green: written BEFORE the implementation (T051).

// US-2.1 headless: abandon mid-round -> ABANDONED, attempts/guesses preserved.
void test_us_2_1_abandon_mid_round() {
    var round = make_round(dict_fr, Language.FR, 7);
    string g1 = valid_not_target(dict_fr, 7, round.target.letters);
    string g2 = valid_not_target(dict_fr, 7, round.target.letters);
    assert(round.submit_guess(g1).accepted);
    assert(round.submit_guess(g2).accepted);
    assert(round.attempts_used == 2);
    assert(round.status == RoundStatus.IN_PROGRESS);
    bool ok = round.abandon();
    assert(ok);
    assert(round.status == RoundStatus.ABANDONED);
    assert(round.attempts_used == 2);   // preserved (FR-007)
    assert(round.guesses.length == 2);  // preserved (FR-007)
}

// Edge case (FR-006): abandon with zero guesses works.
void test_us_2_1_abandon_zero_guesses() {
    var round = make_round(dict_fr, Language.FR, 7);
    assert(round.abandon());
    assert(round.status == RoundStatus.ABANDONED);
    assert(round.attempts_used == 0);
    assert(round.guesses.length == 0);
}

// US-2.2 headless: a new round after abandon is a fresh IN_PROGRESS round
// with a new target matching the current settings.
void test_us_2_2_new_round_after_abandon() {
    var round = make_round(dict_fr, Language.FR, 8);
    assert(round.abandon());
    assert(round.status == RoundStatus.ABANDONED);
    var fresh = make_round(dict_fr, Language.FR, 8);
    assert(fresh.status == RoundStatus.IN_PROGRESS);
    assert(fresh.attempts_used == 0);
    assert(fresh.guesses.length == 0); // fresh grid
    assert(fresh.word_length == 8);
    assert(fresh.target.length == 8);
    assert(dict_fr.contains(fresh.target.letters)); // new target from dictionary
}

// US-2.3 headless: submit after abandon is rejected; no attempt consumed.
void test_us_2_3_submit_after_abandon_rejected() {
    var round = make_round(dict_fr, Language.FR, 7);
    string g = valid_not_target(dict_fr, 7, round.target.letters);
    round.submit_guess(g);
    assert(round.abandon());
    var res = round.submit_guess(g);
    assert(!res.accepted);
    assert(res.reason == RejectReason.ROUND_ENDED);
    assert(round.attempts_used == 1);
    assert(round.status == RoundStatus.ABANDONED);
}

// US-2.4 / FR-009 headless: abandon after the round has ended (win) is a
// no-op returning false.
void test_us_2_4_abandon_after_win_rejected() {
    var round = make_round(dict_fr, Language.FR, 7);
    assert(round.submit_guess(round.target.letters).accepted);
    assert(round.status == RoundStatus.WON);
    assert(!round.abandon());
    assert(round.status == RoundStatus.WON);
}

int main(string[] args) {
    Test.init(ref args);
    dict_fr = load_or_abort(Language.FR);
    curated_fr = load_curated_or_abort(Language.FR);
    dict_en = load_or_abort(Language.EN);
    curated_en = load_curated_or_abort(Language.EN);
    Test.add_func("/game-flow/us-1-1-round-starts-with-length", test_us_1_1_round_starts_with_length);
    Test.add_func("/game-flow/us-1-2-valid-guess-feedback", test_us_1_2_valid_guess_feedback);
    Test.add_func("/game-flow/us-1-3-win", test_us_1_3_win);
    Test.add_func("/game-flow/us-1-4-loss-reveals-target", test_us_1_4_loss_reveals_target);
    Test.add_func("/game-flow/us-1-5-not-in-dictionary", test_us_1_5_not_in_dictionary_rejected);
    Test.add_func("/game-flow/us-1-6-wrong-length", test_us_1_6_wrong_length_rejected);
    Test.add_func("/game-flow/empty-input-rejected", test_empty_input_rejected);
    Test.add_func("/game-flow/accented-guess-normalized", test_accented_guess_normalized);
    Test.add_func("/game-flow/us-2-1-abandon-mid-round", test_us_2_1_abandon_mid_round);
    Test.add_func("/game-flow/us-2-1-abandon-zero-guesses", test_us_2_1_abandon_zero_guesses);
    Test.add_func("/game-flow/us-2-2-new-round-after-abandon", test_us_2_2_new_round_after_abandon);
    Test.add_func("/game-flow/us-2-3-submit-after-abandon", test_us_2_3_submit_after_abandon_rejected);
    Test.add_func("/game-flow/us-2-4-abandon-after-win", test_us_2_4_abandon_after_win_rejected);
    return Test.run();
}
