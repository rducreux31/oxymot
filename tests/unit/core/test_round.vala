// T014 — Unit tests for the Round state machine (FR-005, FR-006, FR-011, FR-014).
// Canonical constraints: data-model.md → Round.max_attempts, Round.status,
// Round.attempts_used, Guess.attempt_index; state transitions table in data-model.md.
// Red-green: written BEFORE src/core/round.vala implementation (T018).

using Oxymot.Core;
using Oxymot.Dict;

static Dictionary dict_fr;

static Dictionary load_or_abort(Language lang) {
    try {
        return new Dictionary(lang);
    } catch (DictionaryError e) {
        GLib.error("dict load failed: %s", e.message);
    }
}

static Round make_round(Dictionary dict, int length) {
    try {
        return new Round(Language.FR, length, dict);
    } catch (RoundError e) {
        GLib.error("make_round(%d) threw: %s", length, e.message);
    }
}

// A valid FR 7-letter word that is NOT the target (all verified present in fr.txt).
static string non_target_word(Dictionary dict, string target) {
    foreach (string c in new string[] { "ABRICOT", "BALLAST", "TABLEAU", "FROMAGE" }) {
        if (c != target && dict.contains(c)) {
            return c;
        }
    }
    GLib.error("no non-target candidate found for target %s", target);
    return "";
}

void test_new_round_initial_state() {
    var round = make_round(dict_fr, 7);
    assert(round.status == RoundStatus.IN_PROGRESS);
    assert(round.attempts_used == 0);
    assert(round.guesses.length == 0);
    assert(round.word_length == 7);
    assert(round.target.length == 7);
    assert(dict_fr.contains(round.target.letters)); // target comes from the dictionary
    assert(Round.MAX_ATTEMPTS == 8);                // FR-005
}

void test_submit_valid_guess_stays_in_progress() {
    var round = make_round(dict_fr, 7);
    string guess = non_target_word(dict_fr, round.target.letters);
    var res = round.submit_guess(guess);
    assert(res.accepted);
    assert(res.reason == RejectReason.NONE);
    assert(round.attempts_used == 1);
    assert(round.status == RoundStatus.IN_PROGRESS);
    assert(round.guesses.length == 1);
    Guess? g = res.guess;
    if (g == null) GLib.error("expected an accepted guess");
    assert(g.evaluations.length == 7);
    assert(g.attempt_index == 1);
}

void test_submit_target_wins() {
    var round = make_round(dict_fr, 7);
    var res = round.submit_guess(round.target.letters);
    assert(res.accepted);
    assert(round.status == RoundStatus.WON); // FR-006
    assert(round.attempts_used == 1);
}

void test_wrong_length_rejected_no_attempt() {
    // V-G1 / FR-014: wrong length consumes NO attempt.
    var round = make_round(dict_fr, 7);
    var res = round.submit_guess("ABCDEF"); // 6 letters
    assert(!res.accepted);
    assert(res.reason == RejectReason.WRONG_LENGTH);
    assert(round.attempts_used == 0);
    assert(round.status == RoundStatus.IN_PROGRESS);
    assert(round.guesses.length == 0);
}

void test_not_in_dictionary_rejected_no_attempt() {
    // V-G2 / FR-011: not in dictionary consumes NO attempt.
    var round = make_round(dict_fr, 7);
    var res = round.submit_guess("ZZZZZZZ"); // 7 letters, not a word
    assert(!res.accepted);
    assert(res.reason == RejectReason.NOT_IN_DICTIONARY);
    assert(round.attempts_used == 0);
    assert(round.guesses.length == 0);
}

void test_invalid_characters_rejected() {
    var round = make_round(dict_fr, 7);
    var res = round.submit_guess("ABC123");
    assert(!res.accepted);
    assert(res.reason == RejectReason.INVALID_CHARACTERS);
    assert(round.attempts_used == 0);
}

void test_eight_failures_lose() {
    // FR-005/FR-006: 8th failed attempt -> LOST (target revealed by the UI).
    var round = make_round(dict_fr, 7);
    string guess = non_target_word(dict_fr, round.target.letters);
    for (int i = 1; i <= 7; i++) {
        var res = round.submit_guess(guess);
        assert(res.accepted);
        assert(round.status == RoundStatus.IN_PROGRESS);
        assert(round.attempts_used == i);
    }
    var last = round.submit_guess(guess); // 8th attempt
    assert(last.accepted);
    assert(round.attempts_used == 8);
    assert(round.status == RoundStatus.LOST);
}

void test_submit_after_round_end_rejected() {
    var round = make_round(dict_fr, 7);
    var win = round.submit_guess(round.target.letters);
    assert(win.accepted);
    assert(round.status == RoundStatus.WON);
    int attempts_before = round.attempts_used;
    int guesses_before = round.guesses.length;
    var res = round.submit_guess("ABRICOT");
    assert(!res.accepted);
    assert(res.reason == RejectReason.ROUND_ENDED);
    assert(round.attempts_used == attempts_before); // no state change
    assert(round.guesses.length == guesses_before);
    assert(round.status == RoundStatus.WON);
}

void test_invalid_round_length_throws() {
    // FR-001: round word length must be 7-10.
    bool threw6 = false;
    try {
        Round r = new Round(Language.FR, 6, dict_fr);
        threw6 = (r == null);
    } catch (RoundError e) {
        threw6 = true;
    }
    assert(threw6);

    bool threw11 = false;
    try {
        Round r = new Round(Language.FR, 11, dict_fr);
        threw11 = (r == null);
    } catch (RoundError e) {
        threw11 = true;
    }
    assert(threw11);
}

// T048 — Unit tests for Round.abandon() (FR-007, FR-009, FR-011).
// Canonical constraints: data-model.md → RoundStatus (ABANDONED), Round.abandon(),
// Round.attempts_used, Round.guesses, state transitions table.
// Red-green: written BEFORE the implementation (T051).

// FR-007: IN_PROGRESS -> ABANDONED; attempts_used and guesses unchanged.
void test_abandon_in_progress_transitions() {
    var round = make_round(dict_fr, 7);
    string guess = non_target_word(dict_fr, round.target.letters);
    var res = round.submit_guess(guess);
    assert(res.accepted);
    assert(round.attempts_used == 1);
    bool ok = round.abandon();
    assert(ok);
    assert(round.status == RoundStatus.ABANDONED);
    assert(round.status.to_string() == "ABANDONED");
    assert(round.attempts_used == 1);   // preserved (FR-007)
    assert(round.guesses.length == 1);  // preserved (FR-007)
}

// Edge case: abandon with zero guesses is allowed.
void test_abandon_zero_guesses() {
    var round = make_round(dict_fr, 7);
    bool ok = round.abandon();
    assert(ok);
    assert(round.status == RoundStatus.ABANDONED);
    assert(round.attempts_used == 0);
    assert(round.guesses.length == 0);
}

// FR-009: abandon() from WON is a no-op returning false.
void test_abandon_from_won_returns_false() {
    var round = make_round(dict_fr, 7);
    var win = round.submit_guess(round.target.letters);
    assert(win.accepted);
    assert(round.status == RoundStatus.WON);
    int attempts_before = round.attempts_used;
    bool ok = round.abandon();
    assert(!ok);
    assert(round.status == RoundStatus.WON); // no state change
    assert(round.attempts_used == attempts_before);
}

// FR-009: abandon() from LOST is a no-op returning false.
void test_abandon_from_lost_returns_false() {
    var round = make_round(dict_fr, 7);
    string guess = non_target_word(dict_fr, round.target.letters);
    for (int i = 0; i < Round.MAX_ATTEMPTS; i++) {
        round.submit_guess(guess);
    }
    assert(round.status == RoundStatus.LOST);
    bool ok = round.abandon();
    assert(!ok);
    assert(round.status == RoundStatus.LOST);
    assert(round.attempts_used == Round.MAX_ATTEMPTS);
}

// FR-009: abandon() from ABANDONED (repeated activation) is a no-op.
void test_abandon_twice_second_returns_false() {
    var round = make_round(dict_fr, 7);
    assert(round.abandon());
    assert(round.status == RoundStatus.ABANDONED);
    bool second = round.abandon();
    assert(!second);
    assert(round.status == RoundStatus.ABANDONED);
}

// ABANDONED -> submit_guess rejected with ROUND_ENDED; no attempt consumed.
void test_submit_after_abandon_rejected() {
    var round = make_round(dict_fr, 7);
    string guess = non_target_word(dict_fr, round.target.letters);
    round.submit_guess(guess);
    assert(round.abandon());
    assert(round.status == RoundStatus.ABANDONED);
    var res = round.submit_guess(guess);
    assert(!res.accepted);
    assert(res.reason == RejectReason.ROUND_ENDED);
    assert(round.attempts_used == 1);   // no attempt consumed
    assert(round.guesses.length == 1);  // grid unchanged
    assert(round.status == RoundStatus.ABANDONED);
}

int main(string[] args) {
    Test.init(ref args);
    dict_fr = load_or_abort(Language.FR);
    Test.add_func("/round/new-round-state", test_new_round_initial_state);
    Test.add_func("/round/submit-valid-in-progress", test_submit_valid_guess_stays_in_progress);
    Test.add_func("/round/submit-target-wins", test_submit_target_wins);
    Test.add_func("/round/wrong-length-rejected", test_wrong_length_rejected_no_attempt);
    Test.add_func("/round/not-in-dictionary-rejected", test_not_in_dictionary_rejected_no_attempt);
    Test.add_func("/round/invalid-characters-rejected", test_invalid_characters_rejected);
    Test.add_func("/round/eight-failures-lose", test_eight_failures_lose);
    Test.add_func("/round/submit-after-end-rejected", test_submit_after_round_end_rejected);
    Test.add_func("/round/invalid-round-length", test_invalid_round_length_throws);
    Test.add_func("/round/abandon-in-progress", test_abandon_in_progress_transitions);
    Test.add_func("/round/abandon-zero-guesses", test_abandon_zero_guesses);
    Test.add_func("/round/abandon-from-won", test_abandon_from_won_returns_false);
    Test.add_func("/round/abandon-from-lost", test_abandon_from_lost_returns_false);
    Test.add_func("/round/abandon-twice", test_abandon_twice_second_returns_false);
    Test.add_func("/round/submit-after-abandon", test_submit_after_abandon_rejected);
    return Test.run();
}
