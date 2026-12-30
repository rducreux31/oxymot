// T082 — RED unit tests for the per-attempt timer (feature 005).
// Canonical constraints: specs/005-attempt-timer/data-model.md → AttemptState,
// Round.attempt_state(row), Round.expire_current_attempt(), Round state
// transitions, amended help trigger (consumed attempts including timeouts).
// Red-green: written BEFORE the implementation (T085/T087); constitution III
// requires user approval and a recorded RED run before implementing.

using Oxymot.Core;
using Oxymot.Dict;

static Dictionary dict_fr;
static CuratedDictionary curated_fr;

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

static Round make_round(int length, bool help_enabled = false) {
    try {
        return new Round(Language.FR, length, DifficultyLevel.MEDIUM, curated_fr, dict_fr, help_enabled);
    } catch (RoundError e) {
        GLib.error("make_round(%d) threw: %s", length, e.message);
    }
}

static Round make_deterministic_round(string target, bool help_enabled = false) {
    try {
        return new Round.with_target(Language.FR, target.length, DifficultyLevel.MEDIUM,
                                      curated_fr, dict_fr, target, help_enabled);
    } catch (RoundError e) {
        GLib.error("make_deterministic_round(%s) threw: %s", target, e.message);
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

// Expected initial states (data-model.md → Round start): row 0 ACTIVE, all
// other rows PENDING (PENDING is the enum zero value).
static AttemptState[] fresh_states() {
    var states = new AttemptState[Round.MAX_ATTEMPTS];
    states[0] = AttemptState.ACTIVE;
    return states;
}

static void assert_states(Round round, AttemptState[] expected) {
    for (int row = 0; row < Round.MAX_ATTEMPTS; row++) {
        if (round.attempt_state(row) != expected[row]) {
            GLib.error("row %d: expected attempt state %d, got %d",
                       row, (int) expected[row], (int) round.attempt_state(row));
        }
    }
}

// Round invariant (data-model.md): while IN_PROGRESS, exactly one row is
// ACTIVE and its 0-based index == attempts_used.
static void assert_active_invariant(Round round) {
    if (round.status != RoundStatus.IN_PROGRESS) {
        return;
    }
    int active_count = 0;
    for (int row = 0; row < Round.MAX_ATTEMPTS; row++) {
        if (round.attempt_state(row) == AttemptState.ACTIVE) {
            active_count++;
            assert_cmpint(row, GLib.CompareOperator.EQ, round.attempts_used);
        }
    }
    assert_cmpint(active_count, GLib.CompareOperator.EQ, 1);
}

void test_fresh_round_initial_states() {
    var round = make_round(7);
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 0);
    assert_states(round, fresh_states());
    assert_active_invariant(round);
}

void test_attempt_state_out_of_range_returns_pending() {
    var round = make_deterministic_round("ABRICOT");
    assert(round.attempt_state(-1) == AttemptState.PENDING);
    assert(round.attempt_state(Round.MAX_ATTEMPTS) == AttemptState.PENDING);
    assert(round.attempt_state(100) == AttemptState.PENDING);
    // Read-only query: no side effects on round state.
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 0);
    assert(round.status == RoundStatus.IN_PROGRESS);
    assert_states(round, fresh_states());
}

void test_expire_consumes_attempt_and_advances() {
    var round = make_deterministic_round("ABRICOT");
    assert_true(round.expire_current_attempt());
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 1);
    assert_cmpint(round.guesses.length, GLib.CompareOperator.EQ, 0); // no guess recorded
    assert(round.status == RoundStatus.IN_PROGRESS);
    var expected = fresh_states();
    expected[0] = AttemptState.EXPIRED;
    expected[1] = AttemptState.ACTIVE;
    assert_states(round, expected);
    assert_active_invariant(round);
}

void test_expire_guard_after_win() {
    var round = make_deterministic_round("ABRICOT");
    assert_true(round.submit_guess("ABRICOT").accepted);
    assert(round.status == RoundStatus.WON);
    assert_false(round.expire_current_attempt());
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 1);
    // Nothing changes: row 0 COMPLETED, no row ACTIVE, rest PENDING.
    var expected = fresh_states();
    expected[0] = AttemptState.COMPLETED;
    assert_states(round, expected);
}

void test_expire_guard_after_loss_by_guesses() {
    var round = make_deterministic_round("ABRICOT");
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT",
                          "REPONSE", "GAGNANT", "PERDANT", "BABELAT"});
    assert(round.status == RoundStatus.LOST);
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, Round.MAX_ATTEMPTS);
    assert_false(round.expire_current_attempt());
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, Round.MAX_ATTEMPTS);
    var expected = new AttemptState[Round.MAX_ATTEMPTS];
    for (int row = 0; row < Round.MAX_ATTEMPTS; row++) {
        expected[row] = AttemptState.COMPLETED;
    }
    assert_states(round, expected);
}

void test_expire_guard_after_abandon() {
    var round = make_deterministic_round("ABRICOT");
    assert_true(round.expire_current_attempt()); // row 0 EXPIRED, row 1 ACTIVE
    assert_true(round.abandon());
    assert(round.status == RoundStatus.ABANDONED);
    assert_false(round.expire_current_attempt());
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 1);
    // Attempt states frozen by abandon (data-model.md → abandon: unchanged).
    var expected = fresh_states();
    expected[0] = AttemptState.EXPIRED;
    expected[1] = AttemptState.ACTIVE;
    assert_states(round, expected);
}

void test_expire_on_last_attempt_loses() {
    var round = make_deterministic_round("ABRICOT");
    for (int i = 1; i <= Round.MAX_ATTEMPTS - 1; i++) {
        assert_true(round.expire_current_attempt());
        assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, i);
        assert(round.status == RoundStatus.IN_PROGRESS);
        assert_active_invariant(round);
    }
    // 8th expiry consumes the last attempt -> LOST.
    assert_true(round.expire_current_attempt());
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, Round.MAX_ATTEMPTS);
    assert(round.status == RoundStatus.LOST);
    var expected = new AttemptState[Round.MAX_ATTEMPTS];
    for (int row = 0; row < Round.MAX_ATTEMPTS; row++) {
        expected[row] = AttemptState.EXPIRED;
    }
    assert_states(round, expected);
    // Guard: the round is over -> no-op returning false.
    assert_false(round.expire_current_attempt());
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, Round.MAX_ATTEMPTS);
    assert_states(round, expected);
}

void test_help_revealed_when_fifth_consumed_is_timeout() {
    var round = make_deterministic_round("ABRICOT", true);
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT"});
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 4);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);
    // The fifth consumed attempt is a timeout: the amended spec-003 trigger
    // (consumed attempts including timeouts) fires with 3 attempts remaining.
    assert_true(round.expire_current_attempt());
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 5);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    assert_true(round.is_discovered(0));
    assert_cmpstr(round.target.letters.substring(0, 1), GLib.CompareOperator.EQ, "A");
}

void test_help_not_revealed_on_timeout_when_disabled() {
    var round = make_deterministic_round("ABRICOT", false);
    for (int i = 0; i < 5; i++) {
        assert_true(round.expire_current_attempt());
    }
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 5);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);
}

void test_help_not_revealed_on_timeout_when_too_many_greens() {
    // Distinct green positions after these four guesses: {0,1,6} (ABATTIT,
    // replacing ABACOST on 2026-12-30 — same greens vs ABRICOT)
    // + {2} (BARAKAS) = 4, so 2*4 >= 7 blocks the trigger (spec-003 strict
    // half threshold) even though the fifth consumed attempt is a timeout.
    var round = make_deterministic_round("ABRICOT", true);
    play_accepted(round, {"ABATTIT", "BARAKAS", "BALLAST", "TABLEAU"});
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 4);
    assert_true(round.expire_current_attempt());
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 5);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);
}

void test_rejected_guesses_leave_states_unchanged() {
    var round = make_deterministic_round("ABRICOT");
    assert_false(round.submit_guess("ABC").accepted);      // wrong length
    assert_false(round.submit_guess("ZZZZZZZ").accepted);  // not in dictionary
    assert_false(round.submit_guess("ABC123").accepted);   // invalid characters
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 0);
    assert_states(round, fresh_states());
    // Same after partial progress: rejections never touch attempt states.
    assert_true(round.expire_current_attempt());
    var expected = fresh_states();
    expected[0] = AttemptState.EXPIRED;
    expected[1] = AttemptState.ACTIVE;
    assert_false(round.submit_guess("ABC").accepted);
    assert_false(round.submit_guess("ZZZZZZZ").accepted);
    assert_false(round.submit_guess("ABC123").accepted);
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 1);
    assert_states(round, expected);
}

void test_guess_after_interleaved_timeout_attempt_index() {
    var round = make_deterministic_round("ABRICOT");
    assert_true(round.expire_current_attempt()); // consumes row 0 (attempt 1)
    var res = round.submit_guess("BALLAST");
    assert_true(res.accepted);
    Guess? g = res.guess;
    if (g == null) GLib.error("expected an accepted guess");
    assert_cmpint(g.attempt_index, GLib.CompareOperator.EQ, 2); // 1-based row number
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 2);
    var expected = fresh_states();
    expected[0] = AttemptState.EXPIRED;
    expected[1] = AttemptState.COMPLETED;
    expected[2] = AttemptState.ACTIVE;
    assert_states(round, expected);
    // A second guess continues on the next row with the correct index.
    var res2 = round.submit_guess("TABLEAU");
    assert_true(res2.accepted);
    Guess? g2 = res2.guess;
    if (g2 == null) GLib.error("expected an accepted guess");
    assert_cmpint(g2.attempt_index, GLib.CompareOperator.EQ, 3);
    expected[2] = AttemptState.COMPLETED;
    expected[3] = AttemptState.ACTIVE;
    assert_states(round, expected);
    assert_active_invariant(round);
}

void test_attempts_used_monotonic() {
    var round = make_deterministic_round("ABRICOT");
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 0);

    // Accepted guess: +1.
    assert_true(round.submit_guess("BALLAST").accepted);
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 1);

    // Rejections: +0.
    assert_false(round.submit_guess("ABC").accepted);
    assert_false(round.submit_guess("ZZZZZZZ").accepted);
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 1);

    // Expiry: +1.
    assert_true(round.expire_current_attempt());
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 2);

    // Never decreases across a longer mixed sequence; each transition
    // consumes at most one attempt.
    for (int i = 0; i < 10; i++) {
        int before = round.attempts_used;
        if (i % 3 == 0) {
            round.submit_guess("TABLEAU"); // accepted while IN_PROGRESS
        } else if (i % 3 == 1) {
            round.submit_guess("XYZ");     // rejected (wrong length)
        } else {
            round.expire_current_attempt();
        }
        assert(round.attempts_used >= before);
        assert(round.attempts_used - before <= 1);
    }
}

void test_accepted_guess_marks_completed_and_activates_next() {
    var round = make_deterministic_round("ABRICOT");
    assert_true(round.submit_guess("BALLAST").accepted);
    var expected = fresh_states();
    expected[0] = AttemptState.COMPLETED;
    expected[1] = AttemptState.ACTIVE;
    assert_states(round, expected);
    assert_active_invariant(round);

    // Win: the winning row is COMPLETED and no new row becomes ACTIVE.
    var win_round = make_deterministic_round("ABRICOT");
    assert_true(win_round.submit_guess("ABRICOT").accepted);
    assert(win_round.status == RoundStatus.WON);
    var win_expected = fresh_states();
    win_expected[0] = AttemptState.COMPLETED;
    assert_states(win_round, win_expected);

    // Loss on the 8th guess: all rows COMPLETED, no ACTIVE row.
    var loss_round = make_deterministic_round("ABRICOT");
    play_accepted(loss_round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT",
                               "REPONSE", "GAGNANT", "PERDANT", "BABELAT"});
    assert(loss_round.status == RoundStatus.LOST);
    var loss_expected = new AttemptState[Round.MAX_ATTEMPTS];
    for (int row = 0; row < Round.MAX_ATTEMPTS; row++) {
        loss_expected[row] = AttemptState.COMPLETED;
    }
    assert_states(loss_round, loss_expected);
}

void main(string[] args) {
    GLib.Test.init(ref args);
    dict_fr = load_or_abort(Language.FR);
    curated_fr = load_curated_or_abort(Language.FR);

    GLib.Test.add_func("/timeout/fresh-round-initial-states", test_fresh_round_initial_states);
    GLib.Test.add_func("/timeout/out-of-range-pending", test_attempt_state_out_of_range_returns_pending);
    GLib.Test.add_func("/timeout/expire-consumes-and-advances", test_expire_consumes_attempt_and_advances);
    GLib.Test.add_func("/timeout/guard-after-win", test_expire_guard_after_win);
    GLib.Test.add_func("/timeout/guard-after-loss-by-guesses", test_expire_guard_after_loss_by_guesses);
    GLib.Test.add_func("/timeout/guard-after-abandon", test_expire_guard_after_abandon);
    GLib.Test.add_func("/timeout/last-attempt-loss", test_expire_on_last_attempt_loses);
    GLib.Test.add_func("/timeout/help-via-timeout", test_help_revealed_when_fifth_consumed_is_timeout);
    GLib.Test.add_func("/timeout/help-timeout-disabled", test_help_not_revealed_on_timeout_when_disabled);
    GLib.Test.add_func("/timeout/help-timeout-too-many-greens", test_help_not_revealed_on_timeout_when_too_many_greens);
    GLib.Test.add_func("/timeout/rejected-guesses-unchanged", test_rejected_guesses_leave_states_unchanged);
    GLib.Test.add_func("/timeout/interleaved-attempt-index", test_guess_after_interleaved_timeout_attempt_index);
    GLib.Test.add_func("/timeout/attempts-used-monotonic", test_attempts_used_monotonic);
    GLib.Test.add_func("/timeout/accepted-marks-completed", test_accepted_guess_marks_completed_and_activates_next);

    GLib.Test.run();
}
