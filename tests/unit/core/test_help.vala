// T062 — RED tests for optional help (feature 003).
// Canonical constraints: specs/003-help-reveal-letter/data-model.md →
// Round.help_enabled, Round.help_position, Round.correctly_placed_count().

using Oxymot.Core;
using Oxymot.Dict;

static Dictionary help_dict;
static CuratedDictionary help_curated;

static Round help_round(string target, bool enabled = true) {
    try {
        return new Round.with_target(Language.FR, target.length, DifficultyLevel.MEDIUM,
                                      help_curated, help_dict, target, enabled);
    } catch (RoundError e) {
        GLib.error("help_round(%s) threw: %s", target, e.message);
    }
}

static void play_accepted(Round round, string[] guesses) {
    foreach (string word in guesses) {
        var result = round.submit_guess(word);
        if (!result.accepted) {
            GLib.error("expected accepted guess: %s", word);
        }
    }
}

static void assert_help_vector(string target, string[] guesses, int expected_position) {
    var round = help_round(target);
    play_accepted(round, guesses);
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 5);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, expected_position);
    if (expected_position >= 0) {
        assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.GE, 1);
    }
}

void test_help_defaults_disabled() {
    Round random_round;
    try {
        random_round = new Round(Language.FR, 7, DifficultyLevel.MEDIUM, help_curated, help_dict);
    } catch (RoundError e) {
        GLib.error("default round threw: %s", e.message);
        return;
    }
    assert_false(random_round.help_enabled);
    assert_cmpint(random_round.help_position, GLib.CompareOperator.EQ, -1);

    Round deterministic;
    try {
        deterministic = new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM,
                                               help_curated, help_dict, "abricot");
    } catch (RoundError e) {
        GLib.error("default with_target threw: %s", e.message);
        return;
    }
    assert_false(deterministic.help_enabled);
    assert_cmpint(deterministic.help_position, GLib.CompareOperator.EQ, -1);
    assert_cmpstr(deterministic.target.letters, GLib.CompareOperator.EQ, "ABRICOT");
}

void test_help_disabled_never_reveals() {
    var round = help_round("ABRICOT", false);
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT", "REPONSE"});
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 5);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);
}

void test_help_leftmost_after_fifth_guess() {
    var round = help_round("ABRICOT");
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT"});
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 4);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);

    var result = round.submit_guess("REPONSE");
    assert_true(result.accepted);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    assert_cmpstr(round.target.letters.substring(round.help_position, 1), GLib.CompareOperator.EQ, "A");
    assert_cmpint(round.status, GLib.CompareOperator.EQ, RoundStatus.IN_PROGRESS);
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 2); // green {6} + revealed {0}
}

void test_help_length_seven_boundaries() {
    assert_help_vector("ABRICOT",
        {"ACABITS", "EBAHIES", "BARAKAS", "TABLEAU", "FROMAGE"}, 3);
    assert_help_vector("ABRICOT",
        {"ACABITS", "EBAHIES", "BARAKAS", "BABILLA", "TABLEAU"}, -1);
}

void test_help_length_eight_boundaries() {
    // Words updated 2026-12-30 (fr.txt regenerated from MPL 2.0 Dicollecte):
    // ABACOSTS → ABATTOIR (same green {0} vs AALENIEN), BEDEASTE → BENEVOLE
    // (same green {3} vs AALENIEN).
    assert_help_vector("AALENIEN",
        {"ABATTOIR", "BAASISME", "BELAIENT", "BEASSENT", "BEATIFIA"}, 3);
    assert_help_vector("AALENIEN",
        {"ABATTOIR", "BAASISME", "BELAIENT", "BENEVOLE", "BEASSENT"}, -1);
}

void test_help_length_nine_boundaries() {
    // BELARUSSE → BELASSIEZ (same green {2} vs AALENIENS).
    assert_help_vector("AALENIENS",
        {"ABAISSAIT", "BABILLAGE", "BELASSIEZ", "BEDEPHILE", "BEATIFIAI"}, 4);
    assert_help_vector("AALENIENS",
        {"ABAISSAIT", "BABILLAGE", "BELASSIEZ", "BEDEPHILE", "BEARNAISE"}, -1);
}

void test_help_length_ten_boundaries() {
    // BELARUSSES → BELFORTAIN (same green {2} vs AALENIENNE).
    assert_help_vector("AALENIENNE",
        {"ABAISSAMES", "BABILLAGES", "BELFORTAIN", "BEDEPHILES", "BEATIFIAIS"}, 4);
    assert_help_vector("AALENIENNE",
        {"ABAISSAMES", "BABILLAGES", "BELFORTAIN", "BEDEPHILES", "BEARNAISES"}, -1);
}

void test_help_counts_distinct_positions_not_green_cells() {
    var round = help_round("ABRICOT");
    // BABOLAT → BABELAT (same green {6} vs ABRICOT).
    play_accepted(round, {"BABELAT", "BACHAIT", "BACHANT", "BACHENT"});
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 1);
    // BABALLE → BABELLE (no green vs ABRICOT).
    round.submit_guess("BABELLE");
    // Four cumulative green cells exist, but only position 6 is distinct.
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
}

void test_help_duplicate_letter_is_position_based() {
    // Target updated 2026-12-30: ABACOST → ABATTIS (same duplicate A at
    // positions 0 and 2; fr.txt regenerated from MPL 2.0 Dicollecte).
    // BABALLE → BABELLE and BABICHE → BABIOLE (no green vs ABATTIS).
    var round = help_round("ABATTIS");
    play_accepted(round, {"ACCABLA", "EBENIER", "BABACHE", "BABELLE", "BABIOLE"});
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 2);
    assert_cmpstr(round.target.letters.substring(2, 1), GLib.CompareOperator.EQ, "A");
    // A is already green at position 0; position 2 remains eligible.
    assert_cmpstr(round.target.letters.substring(0, 1), GLib.CompareOperator.EQ, "A");
}

void test_help_position_not_double_counted() {
    var round = help_round("ABRICOT");
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT", "REPONSE"});
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 2);

    var result = round.submit_guess("ACABITS"); // greens revealed position 0
    assert_true(result.accepted);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 2); // union {0, 6}, not 3
}

void test_help_is_persistent_and_never_repeated() {
    var round = help_round("ABRICOT");
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT", "REPONSE",
                          "GAGNANT", "PERDANT"});
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    assert_cmpint(round.guesses.length, GLib.CompareOperator.EQ, 7);
    assert_cmpint(round.status, GLib.CompareOperator.EQ, RoundStatus.IN_PROGRESS);
}

void test_help_does_not_prevent_later_win() {
    var round = help_round("ABRICOT");
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT", "REPONSE"});
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    var result = round.submit_guess("ABRICOT");
    assert_true(result.accepted);
    assert_cmpint(round.status, GLib.CompareOperator.EQ, RoundStatus.WON);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
}

void test_help_winning_fifth_guess_reveals_nothing() {
    var round = help_round("ABRICOT");
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT", "ABRICOT"});
    assert_cmpint(round.status, GLib.CompareOperator.EQ, RoundStatus.WON);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);
}

void test_help_rejected_guesses_consume_no_attempt() {
    var round = help_round("ABRICOT");
    assert_false(round.submit_guess("ABC123").accepted);
    assert_false(round.submit_guess("ZZZZZZZ").accepted);
    assert_false(round.submit_guess("ABC").accepted);
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 0);
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT"});
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);
    round.submit_guess("REPONSE");
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
}

void test_help_abandon_preserves_single_reveal() {
    var round = help_round("ABRICOT");
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT", "REPONSE"});
    int guesses_before = round.guesses.length;
    assert_true(round.abandon());
    assert_cmpint(round.status, GLib.CompareOperator.EQ, RoundStatus.ABANDONED);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    assert_cmpint(round.guesses.length, GLib.CompareOperator.EQ, guesses_before);
    assert_false(round.submit_guess("GAGNANT").accepted);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
}

void test_with_target_validates_input() {
    string[] invalid_targets = {"ABC", "ABRI123", "ZZZZZZZ"};
    foreach (string target in invalid_targets) {
        bool threw = false;
        try {
            var round = new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM,
                                               help_curated, help_dict, target, true);
            threw = (round == null);
        } catch (RoundError e) {
            threw = true;
        }
        if (!threw) {
            GLib.error("invalid deterministic target accepted: %s", target);
        }
    }

    bool bad_length_threw = false;
    try {
        var round = new Round.with_target(Language.FR, 6, DifficultyLevel.MEDIUM,
                                           help_curated, help_dict, "ABRICOT", true);
        bad_length_threw = (round == null);
    } catch (RoundError e) {
        bad_length_threw = true;
    }
    assert_true(bad_length_threw);
}

// T083 — Timeout-counted help trigger cases (feature 005 amendment,
// user-confirmed 2026-12-29): help activates when only 3 attempts remain,
// counting consumed attempts whether they were accepted guesses or timeouts.
// All pre-existing spec-003 cases above are unchanged: without timeouts,
// consumed attempts equal accepted guesses, so behavior is identical.

void test_help_fifth_consumed_timeout_reveals() {
    // Same vector as test_help_leftmost_after_fifth_guess, but the fifth
    // consumed attempt is a timeout instead of the REPONSE guess.
    var round = help_round("ABRICOT");
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT"});
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 4);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);

    assert_true(round.expire_current_attempt());
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 5);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    assert_cmpstr(round.target.letters.substring(round.help_position, 1),
                  GLib.CompareOperator.EQ, "A");
    assert_cmpint(round.status, GLib.CompareOperator.EQ, RoundStatus.IN_PROGRESS);
}

void test_help_mixed_guesses_and_timeouts_trigger() {
    // Consumed attempts: guess, timeout, guess, timeout, guess — the fifth
    // consumed attempt (a guess) still triggers help exactly at 3 remaining.
    var round = help_round("ABRICOT");
    assert_true(round.submit_guess("BALLAST").accepted);  // 1
    assert_true(round.expire_current_attempt());           // 2
    assert_true(round.submit_guess("TABLEAU").accepted);  // 3
    assert_true(round.expire_current_attempt());           // 4
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);
    assert_true(round.submit_guess("FROMAGE").accepted);  // 5
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 5);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
}

void test_help_timeout_too_many_greens_blocked() {
    // Distinct greens {0,1,2,6} = 4 -> 2*4 >= 7 blocks the trigger (strict
    // half threshold) even though the fifth consumed attempt is a timeout.
    var round = help_round("ABRICOT");
    // ABACOST → ABATTIT (same greens {0,1,6} vs ABRICOT).
    play_accepted(round, {"ABATTIT", "BARAKAS", "BALLAST", "TABLEAU"});
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 4);
    assert_true(round.expire_current_attempt());
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 5);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);
}

void test_help_timeout_disabled_never_reveals() {
    var round = help_round("ABRICOT", false);
    for (int i = 0; i < 5; i++) {
        assert_true(round.expire_current_attempt());
    }
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 5);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);
}

void test_help_timeout_reveal_is_single_and_persistent() {
    var round = help_round("ABRICOT");
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT"});
    assert_true(round.expire_current_attempt()); // 5th consumed -> help at 0
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    // Later consumed attempts never repeat or move the reveal.
    assert_true(round.expire_current_attempt());
    assert_true(round.submit_guess("GAGNANT").accepted);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 7);
    assert_cmpint(round.status, GLib.CompareOperator.EQ, RoundStatus.IN_PROGRESS);
}

void main(string[] args) {
    GLib.Test.init(ref args);
    try {
        help_dict = new Dictionary(Language.FR);
        help_curated = new CuratedDictionary(Language.FR);
    } catch (DictionaryError e) {
        GLib.error("dictionary load failed: %s", e.message);
    }

    GLib.Test.add_func("/help/defaults-disabled", test_help_defaults_disabled);
    GLib.Test.add_func("/help/disabled-never-reveals", test_help_disabled_never_reveals);
    GLib.Test.add_func("/help/leftmost-after-fifth", test_help_leftmost_after_fifth_guess);
    GLib.Test.add_func("/help/length-7-boundaries", test_help_length_seven_boundaries);
    GLib.Test.add_func("/help/length-8-boundaries", test_help_length_eight_boundaries);
    GLib.Test.add_func("/help/length-9-boundaries", test_help_length_nine_boundaries);
    GLib.Test.add_func("/help/length-10-boundaries", test_help_length_ten_boundaries);
    GLib.Test.add_func("/help/distinct-positions", test_help_counts_distinct_positions_not_green_cells);
    GLib.Test.add_func("/help/duplicate-letter-position-based", test_help_duplicate_letter_is_position_based);
    GLib.Test.add_func("/help/no-double-count", test_help_position_not_double_counted);
    GLib.Test.add_func("/help/persistent", test_help_is_persistent_and_never_repeated);
    GLib.Test.add_func("/help/later-win", test_help_does_not_prevent_later_win);
    GLib.Test.add_func("/help/winning-fifth", test_help_winning_fifth_guess_reveals_nothing);
    GLib.Test.add_func("/help/rejected-guesses", test_help_rejected_guesses_consume_no_attempt);
    GLib.Test.add_func("/help/abandon", test_help_abandon_preserves_single_reveal);
    GLib.Test.add_func("/help/with-target-validation", test_with_target_validates_input);
    GLib.Test.add_func("/help/fifth-consumed-timeout", test_help_fifth_consumed_timeout_reveals);
    GLib.Test.add_func("/help/mixed-guesses-and-timeouts", test_help_mixed_guesses_and_timeouts_trigger);
    GLib.Test.add_func("/help/timeout-too-many-greens", test_help_timeout_too_many_greens_blocked);
    GLib.Test.add_func("/help/timeout-disabled", test_help_timeout_disabled_never_reveals);
    GLib.Test.add_func("/help/timeout-reveal-single-persistent", test_help_timeout_reveal_is_single_and_persistent);

    GLib.Test.run();
}
