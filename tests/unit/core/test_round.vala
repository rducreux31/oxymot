// T004 — Unit tests for the Round state machine with difficulty (feature 008).
// Canonical constraints: data-model.md → Round (extended with difficulty),
// RoundStatus, Guess.attempt_index; contracts/settings.md → difficulty capture.
// Red-green: written BEFORE src/core/round.vala amendment (T012).
//
// The Round constructor now takes a DifficultyLevel and a CuratedDictionary
// for target selection, plus the v1 Dictionary for guess acceptance (FR-008).

using Oxymot.Core;
using Oxymot.Dict;

static Dictionary dict_fr;
static CuratedDictionary curated_fr;

static Dictionary load_dict_or_abort(Language lang) {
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

static Round make_round(int length, DifficultyLevel difficulty = DifficultyLevel.MEDIUM) {
    try {
        return new Round(Language.FR, length, difficulty, curated_fr, dict_fr);
    } catch (RoundError e) {
        GLib.error("make_round(%d, %s) threw: %s", length, difficulty.to_string(), e.message);
    }
}

static Round make_round_with_target(int length, DifficultyLevel difficulty, string target) {
    try {
        return new Round.with_target(Language.FR, length, difficulty,
                                      curated_fr, dict_fr, target);
    } catch (RoundError e) {
        GLib.error("make_round_with_target(%d, %s, %s) threw: %s",
                    length, difficulty.to_string(), target, e.message);
    }
}

// A valid FR word of `length` that is NOT the target (from the v1 acceptance list).
static string non_target_word(int length, string target) {
    for (int attempt = 0; attempt < 200; attempt++) {
        try {
            string w = dict_fr.pick_target(length);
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

void test_new_round_initial_state() {
    var round = make_round(7);
    assert(round.status == RoundStatus.IN_PROGRESS);
    assert(round.attempts_used == 0);
    assert(round.guesses.length == 0);
    assert(round.word_length == 7);
    assert(round.target.length == 7);
    assert(round.difficulty == DifficultyLevel.MEDIUM);
    // Target comes from the curated dictionary (FR-011)
    assert(curated_fr.contains(round.target.letters));
    // Target tier matches the round difficulty (SC-004)
    assert(curated_fr.tier_of(round.target.letters) == DifficultyLevel.MEDIUM);
    assert(Round.MAX_ATTEMPTS == 8);
}

void test_target_matches_difficulty_tier() {
    // SC-004: the drawn target always matches (language, length, difficulty).
    foreach (DifficultyLevel diff in new DifficultyLevel[] {
        DifficultyLevel.EASY, DifficultyLevel.MEDIUM, DifficultyLevel.HARD }) {
        foreach (int len in new int[] { 7, 8, 9, 10 }) {
            var round = make_round(len, diff);
            assert(round.difficulty == diff);
            assert(round.target.length == len);
            assert(curated_fr.contains(round.target.letters));
            assert(curated_fr.tier_of(round.target.letters) == diff);
        }
    }
}

void test_submit_valid_guess_stays_in_progress() {
    var round = make_round(7);
    string guess = non_target_word(7, round.target.letters);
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
    var round = make_round(7);
    var res = round.submit_guess(round.target.letters);
    assert(res.accepted);
    assert(round.status == RoundStatus.WON);
    assert(round.attempts_used == 1);
}

void test_wrong_length_rejected_no_attempt() {
    var round = make_round(7);
    var res = round.submit_guess("ABCDEF");
    assert(!res.accepted);
    assert(res.reason == RejectReason.WRONG_LENGTH);
    assert(round.attempts_used == 0);
    assert(round.status == RoundStatus.IN_PROGRESS);
    assert(round.guesses.length == 0);
}

void test_not_in_dictionary_rejected_no_attempt() {
    // FR-008: guess membership is checked against the v1 acceptance list,
    // not the curated set.
    var round = make_round(7);
    var res = round.submit_guess("ZZZZZZZ");
    assert(!res.accepted);
    assert(res.reason == RejectReason.NOT_IN_DICTIONARY);
    assert(round.attempts_used == 0);
    assert(round.guesses.length == 0);
}

void test_guess_accepted_from_v1_not_curated() {
    // FR-008: a legitimate word in the v1 acceptance list but NOT in the
    // curated dictionary must be accepted as a guess.
    var round = make_round(7);
    // Find a word in v1 but not in curated
    string? v1_only_word = null;
    for (int attempt = 0; attempt < 500; attempt++) {
        try {
            string w = dict_fr.pick_target(7);
            if (!curated_fr.contains(w) && w != round.target.letters) {
                v1_only_word = w;
                break;
            }
        } catch (DictionaryError e) {
            break;
        }
    }
    if (v1_only_word != null) {
        var res = round.submit_guess(v1_only_word);
        assert(res.accepted); // FR-008: accepted via v1 list
        assert(round.attempts_used == 1);
    }
}

void test_invalid_characters_rejected() {
    var round = make_round(7);
    var res = round.submit_guess("ABC123");
    assert(!res.accepted);
    assert(res.reason == RejectReason.INVALID_CHARACTERS);
    assert(round.attempts_used == 0);
}

void test_eight_failures_lose() {
    var round = make_round(7);
    string guess = non_target_word(7, round.target.letters);
    for (int i = 1; i <= 7; i++) {
        var res = round.submit_guess(guess);
        assert(res.accepted);
        assert(round.status == RoundStatus.IN_PROGRESS);
        assert(round.attempts_used == i);
    }
    var last = round.submit_guess(guess);
    assert(last.accepted);
    assert(round.attempts_used == 8);
    assert(round.status == RoundStatus.LOST);
}

void test_submit_after_round_end_rejected() {
    var round = make_round(7);
    var win = round.submit_guess(round.target.letters);
    assert(win.accepted);
    assert(round.status == RoundStatus.WON);
    int attempts_before = round.attempts_used;
    int guesses_before = round.guesses.length;
    var res = round.submit_guess("ABRICOT");
    assert(!res.accepted);
    assert(res.reason == RejectReason.ROUND_ENDED);
    assert(round.attempts_used == attempts_before);
    assert(round.guesses.length == guesses_before);
    assert(round.status == RoundStatus.WON);
}

void test_invalid_round_length_throws() {
    bool threw6 = false;
    try {
        Round r = new Round(Language.FR, 6, DifficultyLevel.MEDIUM, curated_fr, dict_fr);
        threw6 = (r == null);
    } catch (RoundError e) {
        threw6 = true;
    }
    assert(threw6);

    bool threw11 = false;
    try {
        Round r = new Round(Language.FR, 11, DifficultyLevel.MEDIUM, curated_fr, dict_fr);
        threw11 = (r == null);
    } catch (RoundError e) {
        threw11 = true;
    }
    assert(threw11);
}

void test_with_target_validates_tier_membership() {
    // The deterministic constructor must reject a target that is not a
    // curated entry for the (language, length, difficulty) cell.
    
    // First, find a word that IS in the curated set for (7, MEDIUM)
    string? valid_target = null;
    try {
        valid_target = curated_fr.pick_target(7, DifficultyLevel.MEDIUM);
    } catch (DictionaryError e) {
        GLib.error("no MEDIUM 7-letter word in curated fixture: %s", e.message);
    }
    
    // This should succeed
    var round = make_round_with_target(7, DifficultyLevel.MEDIUM, valid_target);
    assert(round.target.letters == valid_target);
    assert(round.difficulty == DifficultyLevel.MEDIUM);
    
    // Now try a word that is in the curated set but for a DIFFERENT tier
    string? wrong_tier_word = null;
    try {
        wrong_tier_word = curated_fr.pick_target(7, DifficultyLevel.HARD);
        if (wrong_tier_word != null) {
            bool threw = false;
            try {
                var r2 = new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM,
                                                curated_fr, dict_fr, wrong_tier_word);
            } catch (RoundError e) {
                threw = true;
            }
            assert(threw); // Must reject: word is HARD, not MEDIUM
        }
    } catch (DictionaryError e) {
        // No HARD 7-letter word available — skip this sub-check
    }
}

void test_with_target_rejects_non_curated_word() {
    // A word in the v1 acceptance list but NOT in the curated set must be
    // rejected by with_target.
    bool threw = false;
    try {
        var r = new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM,
                                       curated_fr, dict_fr, "ZZZZZZZ");
    } catch (RoundError e) {
        threw = true;
    }
    assert(threw);
}

void test_definition_exposed_during_round() {
    // FR-012: the definition is retrievable via the public API during the round.
    var round = make_round(7);
    string def = round.target_definition;
    assert(def != null);
    assert(def.length > 0);
    // The definition must not contain the target word (FR-007)
    string normalized_def = Oxymot.Dict.normalize(def);
    assert(!normalized_def.contains(round.target.letters));
}

void test_definition_exposed_at_round_end_win() {
    var round = make_round(7);
    var res = round.submit_guess(round.target.letters);
    assert(res.accepted);
    assert(round.status == RoundStatus.WON);
    // Definition still retrievable at round end
    string def = round.target_definition;
    assert(def != null);
    assert(def.length > 0);
}

void test_definition_exposed_at_round_end_loss() {
    var round = make_round(7);
    string guess = non_target_word(7, round.target.letters);
    for (int i = 0; i < Round.MAX_ATTEMPTS; i++) {
        round.submit_guess(guess);
    }
    assert(round.status == RoundStatus.LOST);
    string def = round.target_definition;
    assert(def != null);
    assert(def.length > 0);
}

// --- Abandon tests (existing, updated for new constructor) ---

void test_abandon_in_progress_transitions() {
    var round = make_round(7);
    string guess = non_target_word(7, round.target.letters);
    var res = round.submit_guess(guess);
    assert(res.accepted);
    assert(round.attempts_used == 1);
    bool ok = round.abandon();
    assert(ok);
    assert(round.status == RoundStatus.ABANDONED);
    assert(round.status.to_string() == "ABANDONED");
    assert(round.attempts_used == 1);
    assert(round.guesses.length == 1);
}

void test_abandon_zero_guesses() {
    var round = make_round(7);
    bool ok = round.abandon();
    assert(ok);
    assert(round.status == RoundStatus.ABANDONED);
    assert(round.attempts_used == 0);
    assert(round.guesses.length == 0);
}

void test_abandon_from_won_returns_false() {
    var round = make_round(7);
    var win = round.submit_guess(round.target.letters);
    assert(win.accepted);
    assert(round.status == RoundStatus.WON);
    bool ok = round.abandon();
    assert(!ok);
    assert(round.status == RoundStatus.WON);
}

void test_abandon_from_lost_returns_false() {
    var round = make_round(7);
    string guess = non_target_word(7, round.target.letters);
    for (int i = 0; i < Round.MAX_ATTEMPTS; i++) {
        round.submit_guess(guess);
    }
    assert(round.status == RoundStatus.LOST);
    bool ok = round.abandon();
    assert(!ok);
    assert(round.status == RoundStatus.LOST);
}

void test_abandon_twice_second_returns_false() {
    var round = make_round(7);
    assert(round.abandon());
    assert(round.status == RoundStatus.ABANDONED);
    bool second = round.abandon();
    assert(!second);
    assert(round.status == RoundStatus.ABANDONED);
}

void test_submit_after_abandon_rejected() {
    var round = make_round(7);
    string guess = non_target_word(7, round.target.letters);
    round.submit_guess(guess);
    assert(round.abandon());
    assert(round.status == RoundStatus.ABANDONED);
    var res = round.submit_guess(guess);
    assert(!res.accepted);
    assert(res.reason == RejectReason.ROUND_ENDED);
    assert(round.attempts_used == 1);
    assert(round.guesses.length == 1);
    assert(round.status == RoundStatus.ABANDONED);
}

int main(string[] args) {
    Test.init(ref args);
    dict_fr = load_dict_or_abort(Language.FR);
    curated_fr = load_curated_or_abort(Language.FR);
    Test.add_func("/round/new-round-state", test_new_round_initial_state);
    Test.add_func("/round/target-matches-difficulty", test_target_matches_difficulty_tier);
    Test.add_func("/round/submit-valid-in-progress", test_submit_valid_guess_stays_in_progress);
    Test.add_func("/round/submit-target-wins", test_submit_target_wins);
    Test.add_func("/round/wrong-length-rejected", test_wrong_length_rejected_no_attempt);
    Test.add_func("/round/not-in-dictionary-rejected", test_not_in_dictionary_rejected_no_attempt);
    Test.add_func("/round/guess-accepted-from-v1-not-curated", test_guess_accepted_from_v1_not_curated);
    Test.add_func("/round/invalid-characters-rejected", test_invalid_characters_rejected);
    Test.add_func("/round/eight-failures-lose", test_eight_failures_lose);
    Test.add_func("/round/submit-after-end-rejected", test_submit_after_round_end_rejected);
    Test.add_func("/round/invalid-round-length", test_invalid_round_length_throws);
    Test.add_func("/round/with-target-validates-tier", test_with_target_validates_tier_membership);
    Test.add_func("/round/with-target-rejects-non-curated", test_with_target_rejects_non_curated_word);
    Test.add_func("/round/definition-during-round", test_definition_exposed_during_round);
    Test.add_func("/round/definition-at-end-win", test_definition_exposed_at_round_end_win);
    Test.add_func("/round/definition-at-end-loss", test_definition_exposed_at_round_end_loss);
    Test.add_func("/round/abandon-in-progress", test_abandon_in_progress_transitions);
    Test.add_func("/round/abandon-zero-guesses", test_abandon_zero_guesses);
    Test.add_func("/round/abandon-from-won", test_abandon_from_won_returns_false);
    Test.add_func("/round/abandon-from-lost", test_abandon_from_lost_returns_false);
    Test.add_func("/round/abandon-twice", test_abandon_twice_second_returns_false);
    Test.add_func("/round/submit-after-abandon", test_submit_after_abandon_rejected);
    return Test.run();
}
