// T074 — RED integration tests for the discovered-letters rule (feature 004).
// Canonical constraints: specs/004-discovered-letters-row/data-model.md →
// Round.is_discovered(position); constitution IV (integration testing).
//
// Plays full rounds through the public Round API with the real bundled
// dictionary. After each accepted guess, asserts that Round.is_discovered
// matches an independently computed union of green positions plus
// Round.help_position (computed from raw guess data, not via is_discovered).
//
// Red-green: written BEFORE src/core/round.vala implementation (T075).
// These tests reference Round.is_discovered which does not exist yet — the
// expected RED state is a compile error on the missing method.

using Oxymot.Core;
using Oxymot.Dict;

static Dictionary flow_dict;
static CuratedDictionary flow_curated;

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

// Independent computation of the discovered set, derived ONLY from raw
// public Round state (guesses' evaluations + help_position). This deliberately
// does NOT call Round.is_discovered, so a bug in is_discovered is caught.
static bool independent_is_discovered(Round round, int position) {
    if (position < 0 || position >= round.word_length) {
        return false;
    }
    if (round.help_position >= 0 && position == round.help_position) {
        return true;
    }
    foreach (Guess g in round.guesses) {
        if (g.evaluations[position] == LetterState.CORRECT_POSITION) {
            return true;
        }
    }
    return false;
}

// After each accepted guess, verify is_discovered matches the independent
// union for every position (in-range and out-of-range).
static void assert_discovery_matches_independent(Round round, string context) {
    for (int p = -1; p <= round.word_length; p++) {
        bool expected = independent_is_discovered(round, p);
        bool actual = round.is_discovered(p);
        if (actual != expected) {
            GLib.error("%s: is_discovered(%d) = %s, independent union says %s "
                       + "(attempts_used=%d, help_position=%d, guesses=%d)",
                context, p, actual.to_string(), expected.to_string(),
                round.attempts_used, round.help_position, round.guesses.length);
        }
    }
    // correctly_placed_count must equal the size of the discovered set.
    int independent_count = 0;
    for (int p = 0; p < round.word_length; p++) {
        if (independent_is_discovered(round, p)) {
            independent_count++;
        }
    }
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, independent_count);
}

// Pick a valid dictionary word of `length` that is not the target.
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

// --- 1. Full random round (no help): verify after every accepted guess ---
void test_discovery_flow_random_round_no_help() {
    Round round;
    try {
        round = new Round(Language.FR, 7, DifficultyLevel.MEDIUM, flow_curated, flow_dict);
    } catch (RoundError e) {
        GLib.error("round creation failed: %s", e.message);
        return;
    }

    // Fresh round: nothing discovered.
    assert_discovery_matches_independent(round, "fresh random round");

    // Play up to 8 guesses; verify after each accepted one.
    for (int i = 0; i < Round.MAX_ATTEMPTS; i++) {
        if (round.status != RoundStatus.IN_PROGRESS) {
            break;
        }
        string guess = valid_not_target(flow_dict, 7, round.target.letters);
        var res = round.submit_guess(guess);
        assert_true(res.accepted);
        assert_discovery_matches_independent(round,
            "random round after guess %d ('%s')".printf(i + 1, guess));
    }
}

// --- 2. Full random round with help enabled ---
void test_discovery_flow_random_round_with_help() {
    Round round;
    try {
        round = new Round(Language.FR, 7, DifficultyLevel.MEDIUM, flow_curated, flow_dict, true);
    } catch (RoundError e) {
        GLib.error("round creation failed: %s", e.message);
        return;
    }
    assert_true(round.help_enabled);

    assert_discovery_matches_independent(round, "fresh help round");

    for (int i = 0; i < Round.MAX_ATTEMPTS; i++) {
        if (round.status != RoundStatus.IN_PROGRESS) {
            break;
        }
        string guess = valid_not_target(flow_dict, 7, round.target.letters);
        var res = round.submit_guess(guess);
        assert_true(res.accepted);
        assert_discovery_matches_independent(round,
            "help round after guess %d (help_position=%d)".printf(i + 1, round.help_position));
    }
}

// --- 3. Deterministic round with known target: precise vector check ---
// Target ABRICOT. Play a fixed sequence and verify the exact discovered set
// after each guess, cross-checked against the independent computation.
void test_discovery_flow_deterministic_vector() {
    Round round;
    try {
        round = new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM, flow_curated, flow_dict, "ABRICOT");
    } catch (RoundError e) {
        GLib.error("deterministic round failed: %s", e.message);
        return;
    }

    // Expected discovered sets (independently derived from scoring):
    //   BALLAST → green {6}
    //   ACABITS → green {0}  → union {0, 6}
    //   TABLEAU → no greens  → union {0, 6}
    //   FROMAGE → no greens  → union {0, 6}
    // Vala does not support stacked arrays, so expected sets are checked inline.
    string[] guesses = {"BALLAST", "ACABITS", "TABLEAU", "FROMAGE"};
    for (int i = 0; i < guesses.length; i++) {
        var res = round.submit_guess(guesses[i]);
        assert_true(res.accepted);
        // Cross-check against independent computation.
        assert_discovery_matches_independent(round, "deterministic after " + guesses[i]);
        // And against the hardcoded expected vector.
        for (int p = 0; p < 7; p++) {
            bool expected;
            if (i == 0) {
                // After BALLAST: only position 6.
                expected = (p == 6);
            } else {
                // After ACABITS/TABLEAU/FROMAGE: positions {0, 6}.
                expected = (p == 0 || p == 6);
            }
            bool actual = round.is_discovered(p);
            if (actual != expected) {
                GLib.error("after %s: is_discovered(%d) = %s, expected %s",
                    guesses[i], p, actual.to_string(), expected.to_string());
            }
        }
    }
}

// --- 4. Deterministic round with help: help letter unioned mid-round ---
void test_discovery_flow_deterministic_with_help() {
    Round round;
    try {
        round = new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM, flow_curated, flow_dict, "ABRICOT", true);
    } catch (RoundError e) {
        GLib.error("deterministic help round failed: %s", e.message);
        return;
    }

    // Same 5-guess vector as feature 003 tests: triggers help at position 0.
    string[] guesses = {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT", "REPONSE"};
    for (int i = 0; i < guesses.length; i++) {
        var res = round.submit_guess(guesses[i]);
        assert_true(res.accepted);
        assert_discovery_matches_independent(round, "help vector after " + guesses[i]);
    }

    // Help must have triggered at position 0.
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    // Discovered = help {0} + green {6}.
    assert_true(round.is_discovered(0));
    assert_true(round.is_discovered(6));
    assert_false(round.is_discovered(1));
    assert_false(round.is_discovered(2));
    assert_false(round.is_discovered(3));
    assert_false(round.is_discovered(4));
    assert_false(round.is_discovered(5));
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 2);
}

// --- 5. Winning round: all positions discovered at win ---
void test_discovery_flow_win_discovers_all() {
    Round round;
    try {
        round = new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM, flow_curated, flow_dict, "ABRICOT");
    } catch (RoundError e) {
        GLib.error("round failed: %s", e.message);
        return;
    }

    // A couple of non-winning guesses first.
    assert_true(round.submit_guess("BALLAST").accepted);
    assert_discovery_matches_independent(round, "pre-win guess");

    // Win.
    var win = round.submit_guess("ABRICOT");
    assert_true(win.accepted);
    assert_cmpint(round.status, GLib.CompareOperator.EQ, RoundStatus.WON);
    assert_discovery_matches_independent(round, "after win");
    for (int p = 0; p < 7; p++) {
        assert_true(round.is_discovered(p));
    }
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 7);
}

// --- 6. Losing round: discovered set frozen at loss, not full target ---
void test_discovery_flow_loss_freezes_discovered() {
    Round round;
    try {
        round = new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM, flow_curated, flow_dict, "ABRICOT");
    } catch (RoundError e) {
        GLib.error("round failed: %s", e.message);
        return;
    }

    // Play 8 non-winning guesses to lose. Use words with no green against
    // ABRICOT so the discovered set stays small and we can verify the loss
    // does not reveal the full target through is_discovered.
    string[] guesses = {"TABLEAU", "FROMAGE", "REPONSE", "TABLEAU",
                        "FROMAGE", "REPONSE", "TABLEAU", "FROMAGE"};
    for (int i = 0; i < guesses.length; i++) {
        var res = round.submit_guess(guesses[i]);
        assert_true(res.accepted);
        assert_discovery_matches_independent(round, "loss path after guess %d".printf(i + 1));
    }
    assert_cmpint(round.status, GLib.CompareOperator.EQ, RoundStatus.LOST);

    // The discovered set is frozen: is_discovered still reflects only what
    // was actually found (green positions + help), NOT the full target.
    assert_discovery_matches_independent(round, "after loss");
    // None of these guesses greened any position against ABRICOT, so the
    // discovered set must be empty even though the round is lost.
    for (int p = 0; p < 7; p++) {
        assert_false(round.is_discovered(p));
    }
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 0);
}

// --- 7. Abandoned round: discovered set frozen, queries still consistent ---
void test_discovery_flow_abandon_freezes_discovered() {
    Round round;
    try {
        round = new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM, flow_curated, flow_dict, "ABRICOT");
    } catch (RoundError e) {
        GLib.error("round failed: %s", e.message);
        return;
    }

    assert_true(round.submit_guess("BALLAST").accepted); // green {6}
    assert_true(round.submit_guess("ACABITS").accepted); // green {0} → {0,6}
    assert_discovery_matches_independent(round, "pre-abandon");

    assert_true(round.abandon());
    assert_cmpint(round.status, GLib.CompareOperator.EQ, RoundStatus.ABANDONED);

    // Discovered set unchanged by abandon.
    assert_discovery_matches_independent(round, "post-abandon");
    assert_true(round.is_discovered(0));
    assert_true(round.is_discovered(6));
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 2);
}

// --- 8. Rejected guesses during a flow leave discovery unchanged ---
void test_discovery_flow_rejected_guesses_neutral() {
    Round round;
    try {
        round = new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM, flow_curated, flow_dict, "ABRICOT");
    } catch (RoundError e) {
        GLib.error("round failed: %s", e.message);
        return;
    }

    assert_true(round.submit_guess("BALLAST").accepted); // green {6}
    assert_discovery_matches_independent(round, "after accepted guess");

    // Capture discovered state.
    bool[] before = new bool[7];
    for (int p = 0; p < 7; p++) {
        before[p] = round.is_discovered(p);
    }

    // Rejected guesses of each kind.
    assert_false(round.submit_guess("ABC").accepted);       // wrong length
    assert_false(round.submit_guess("ZZZZZZZ").accepted);   // not in dictionary
    assert_false(round.submit_guess("ABC123").accepted);    // invalid characters

    // Discovered set unchanged.
    for (int p = 0; p < 7; p++) {
        assert_cmpint(round.is_discovered(p) ? 1 : 0, GLib.CompareOperator.EQ, before[p] ? 1 : 0);
    }
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 1);
    assert_discovery_matches_independent(round, "after rejections");
}

// --- 9. Multiple word lengths (7-10) all behave consistently ---
void test_discovery_flow_all_word_lengths() {
    foreach (int len in new int[] {7, 8, 9, 10}) {
        Round round;
        try {
            round = new Round(Language.FR, len, DifficultyLevel.MEDIUM, flow_curated, flow_dict);
        } catch (RoundError e) {
            GLib.error("round(len=%d) failed: %s", len, e.message);
            continue;
        }
        assert_discovery_matches_independent(round, "fresh len=%d".printf(len));

        for (int i = 0; i < 3 && round.status == RoundStatus.IN_PROGRESS; i++) {
            string guess = valid_not_target(flow_dict, len, round.target.letters);
            var res = round.submit_guess(guess);
            assert_true(res.accepted);
            assert_discovery_matches_independent(round,
                "len=%d after guess %d".printf(len, i + 1));
        }
    }
}

int main(string[] args) {
    Test.init(ref args);
    flow_dict = load_or_abort(Language.FR);
    flow_curated = load_curated_or_abort(Language.FR);

    Test.add_func("/discovery-flow/random-round-no-help", test_discovery_flow_random_round_no_help);
    Test.add_func("/discovery-flow/random-round-with-help", test_discovery_flow_random_round_with_help);
    Test.add_func("/discovery-flow/deterministic-vector", test_discovery_flow_deterministic_vector);
    Test.add_func("/discovery-flow/deterministic-with-help", test_discovery_flow_deterministic_with_help);
    Test.add_func("/discovery-flow/win-discovers-all", test_discovery_flow_win_discovers_all);
    Test.add_func("/discovery-flow/loss-freezes-discovered", test_discovery_flow_loss_freezes_discovered);
    Test.add_func("/discovery-flow/abandon-freezes-discovered", test_discovery_flow_abandon_freezes_discovered);
    Test.add_func("/discovery-flow/rejected-guesses-neutral", test_discovery_flow_rejected_guesses_neutral);
    Test.add_func("/discovery-flow/all-word-lengths", test_discovery_flow_all_word_lengths);

    return Test.run();
}
