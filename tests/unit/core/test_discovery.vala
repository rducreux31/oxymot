// T073 — RED unit tests for the discovered-letters rule (feature 004).
// Canonical constraints: specs/004-discovered-letters-row/data-model.md →
// Round.is_discovered(position), Round.correctly_placed_count() refactor.
//
// is_discovered(p) = (p in [0, word_length - 1])
//                    && (exists accepted guess g with g.evaluations[p] == CORRECT_POSITION
//                        || p == help_position when help_position >= 0)
//
// Red-green: written BEFORE src/core/round.vala implementation (T075).
// These tests reference Round.is_discovered which does not exist yet — the
// expected RED state is a compile error on the missing method.

using Oxymot.Core;
using Oxymot.Dict;

static Dictionary disc_dict;
static CuratedDictionary disc_curated;

static Round disc_round(string target, bool help_enabled = false) {
    try {
        return new Round.with_target(Language.FR, target.length, DifficultyLevel.MEDIUM,
                                      disc_curated, disc_dict, target, help_enabled);
    } catch (RoundError e) {
        GLib.error("disc_round(%s) threw: %s", target, e.message);
    }
}

static void play_accepted(Round round, string[] guesses) {
    foreach (string word in guesses) {
        var result = round.submit_guess(word);
        if (!result.accepted) {
            GLib.error("expected accepted guess: %s (reason: %s)", word, result.reason.to_string());
        }
    }
}

// Assert is_discovered(p) matches expected[p] for every in-range position,
// and that out-of-range positions return false.
static void assert_discovered_set(Round round, bool[] expected, string context) {
    assert_cmpint(expected.length, GLib.CompareOperator.EQ, round.word_length);
    for (int p = 0; p < round.word_length; p++) {
        bool actual = round.is_discovered(p);
        if (actual != expected[p]) {
            GLib.error("%s: is_discovered(%d) = %s, expected %s",
                context, p, actual.to_string(), expected[p].to_string());
        }
    }
    assert_false(round.is_discovered(-1));
    assert_false(round.is_discovered(round.word_length));
    assert_false(round.is_discovered(round.word_length + 100));
}

static int count_discovered(Round round) {
    int count = 0;
    for (int p = 0; p < round.word_length; p++) {
        if (round.is_discovered(p)) {
            count++;
        }
    }
    return count;
}

// --- 1. Fresh round discovers nothing ---
void test_fresh_round_discovers_nothing() {
    var round = disc_round("ABRICOT");
    bool[] expected = {false, false, false, false, false, false, false};
    assert_discovered_set(round, expected, "fresh round");
    assert_cmpint(count_discovered(round), GLib.CompareOperator.EQ, 0);
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 0);
}

// --- 2. Green positions become discovered after accepted guesses ---
// Target ABRICOT (A-B-R-I-C-O-T). Guess BALLAST (B-A-L-L-A-S-T):
//   evaluations: [WRONG, WRONG, ABSENT, ABSENT, ABSENT, ABSENT, CORRECT]
//   only position 6 (T==T) is green.
void test_green_positions_become_discovered() {
    var round = disc_round("ABRICOT");
    play_accepted(round, {"BALLAST"});
    bool[] expected = {false, false, false, false, false, false, true};
    assert_discovered_set(round, expected, "after BALLAST");
}

// --- 3. Orange/red evaluations never discover ---
// Guess TABLEAU (T-A-B-L-E-A-U) vs ABRICOT:
//   evaluations: [WRONG, WRONG, WRONG, ABSENT, ABSENT, ABSENT, ABSENT]
//   no green → nothing newly discovered.
void test_orange_red_never_discover() {
    var round = disc_round("ABRICOT");
    play_accepted(round, {"TABLEAU"});
    bool[] expected = {false, false, false, false, false, false, false};
    assert_discovered_set(round, expected, "after TABLEAU (no greens)");

    // FROMAGE also has zero greens against ABRICOT.
    var round2 = disc_round("ABRICOT");
    play_accepted(round2, {"FROMAGE"});
    assert_discovered_set(round2, expected, "after FROMAGE (no greens)");
}

// --- 4. Accumulation and persistence across later guesses ---
// BALLAST → green {6}. ACABITS (A-C-A-B-I-T-S) → green {0}.
// After both: discovered = {0, 6}. Later guesses with no new greens
// must not remove existing discoveries.
void test_accumulation_and_persistence() {
    var round = disc_round("ABRICOT");
    play_accepted(round, {"BALLAST", "ACABITS"});
    bool[] expected = {true, false, false, false, false, false, true};
    assert_discovered_set(round, expected, "after BALLAST+ACABITS");

    // TABLEAU adds no greens; discovered set must persist unchanged.
    play_accepted(round, {"TABLEAU"});
    assert_discovered_set(round, expected, "after +TABLEAU (persistence)");

    // FROMAGE adds no greens either.
    play_accepted(round, {"FROMAGE"});
    assert_discovered_set(round, expected, "after +FROMAGE (persistence)");
}

// --- 5. Rejected guesses leave the set unchanged ---
void test_rejected_guesses_leave_set_unchanged() {
    var round = disc_round("ABRICOT");
    play_accepted(round, {"BALLAST"}); // discovered = {6}
    bool[] before = {false, false, false, false, false, false, true};
    assert_discovered_set(round, before, "before rejections");

    // Wrong length (6 letters for a 7-letter round).
    var r1 = round.submit_guess("ABCDEF");
    assert_false(r1.accepted);
    assert_cmpint(r1.reason, GLib.CompareOperator.EQ, RejectReason.WRONG_LENGTH);
    assert_discovered_set(round, before, "after wrong-length rejection");

    // Not in dictionary.
    var r2 = round.submit_guess("ZZZZZZZ");
    assert_false(r2.accepted);
    assert_cmpint(r2.reason, GLib.CompareOperator.EQ, RejectReason.NOT_IN_DICTIONARY);
    assert_discovered_set(round, before, "after not-in-dictionary rejection");

    // Invalid characters.
    var r3 = round.submit_guess("ABC123");
    assert_false(r3.accepted);
    assert_cmpint(r3.reason, GLib.CompareOperator.EQ, RejectReason.INVALID_CHARACTERS);
    assert_discovered_set(round, before, "after invalid-characters rejection");

    // No attempt was consumed by any rejection.
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 1);
}

// --- 6. Duplicate letters discover only the exact green position ---
// Target ABATTIS (A-B-A-T-T-I-S): letter A appears at positions 0 and 2.
// (Word updated 2026-12-30: ABACOST left the dictionary when fr.txt was
// regenerated from the MPL 2.0 Dicollecte source; ABATTIS keeps the same
// duplicate-A structure at positions 0 and 2.)
// Guess ACCABLA (A-C-C-A-B-L-A):
//   Pass 1: position 0 A==A → green. Position 2: guess has C, target has A → not green.
//   evaluations: [CORRECT, ABSENT, ABSENT, WRONG, WRONG, ABSENT, ABSENT]
//   Only position 0 is discovered; position 2 (also A in target) is NOT.
void test_duplicate_letters_exact_green_only() {
    var round = disc_round("ABATTIS");
    play_accepted(round, {"ACCABLA"});
    bool[] expected = {true, false, false, false, false, false, false};
    assert_discovered_set(round, expected, "duplicate A: only exact green position 0");
    // Sanity: target does have A at position 2, but it was not guessed green there.
    assert_cmpstr(round.target.letters.substring(2, 1), GLib.CompareOperator.EQ, "A");
    assert_false(round.is_discovered(2));
}

// --- 7. help_position is unioned into the discovered set ---
// Same vector as test_help_leftmost_after_fifth_guess (feature 003):
// target ABRICOT, help enabled, 5 accepted guesses → help_position = 0.
// Green positions from guesses: {6}. Union: {0, 6}.
void test_help_position_unioned_into_set() {
    var round = disc_round("ABRICOT", true);
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT", "REPONSE"});
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    bool[] expected = {true, false, false, false, false, false, true};
    assert_discovered_set(round, expected, "help union {0} + green {6}");
    assert_cmpint(count_discovered(round), GLib.CompareOperator.EQ, 2);
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 2);
}

// --- 7b. Help position already green is not double-counted ---
// After help reveals position 0, a later guess that greens position 0
// must not increase the discovered count beyond the union size.
void test_help_position_not_double_counted() {
    var round = disc_round("ABRICOT", true);
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT", "REPONSE"});
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    assert_cmpint(count_discovered(round), GLib.CompareOperator.EQ, 2); // {0, 6}

    // ACABITS greens position 0 (already discovered via help).
    play_accepted(round, {"ACABITS"});
    assert_cmpint(count_discovered(round), GLib.CompareOperator.EQ, 2); // still {0, 6}
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 2);
}

// --- 8. A winning guess discovers all positions ---
void test_winning_guess_discovers_all() {
    var round = disc_round("ABRICOT");
    play_accepted(round, {"BALLAST"}); // discovered = {6}
    var result = round.submit_guess("ABRICOT");
    assert_true(result.accepted);
    assert_cmpint(round.status, GLib.CompareOperator.EQ, RoundStatus.WON);
    bool[] expected = {true, true, true, true, true, true, true};
    assert_discovered_set(round, expected, "after winning guess");
    assert_cmpint(count_discovered(round), GLib.CompareOperator.EQ, 7);
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 7);
}

// --- 9. Out-of-range positions return false (covered in assert_discovered_set,
//         but tested explicitly here on a mid-round state) ---
void test_out_of_range_returns_false() {
    var round = disc_round("ABRICOT");
    play_accepted(round, {"BALLAST", "ACABITS"}); // discovered = {0, 6}
    assert_false(round.is_discovered(-1));
    assert_false(round.is_discovered(-100));
    assert_false(round.is_discovered(7));
    assert_false(round.is_discovered(8));
    assert_false(round.is_discovered(1000));
    // In-range positions still work.
    assert_true(round.is_discovered(0));
    assert_true(round.is_discovered(6));
    assert_false(round.is_discovered(3));
}

// --- 10. correctly_placed_count() equals the number of discovered positions ---
void test_correctly_placed_count_equals_discovered_count() {
    var round = disc_round("ABRICOT");
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, count_discovered(round));

    play_accepted(round, {"BALLAST"}); // {6}
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, count_discovered(round));
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 1);

    play_accepted(round, {"ACABITS"}); // {0, 6}
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, count_discovered(round));
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 2);

    play_accepted(round, {"TABLEAU", "FROMAGE"}); // no new greens
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, count_discovered(round));
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 2);
}

// --- 11. Discovery queries have no side effects (spec FR-009) ---
// Calling is_discovered and correctly_placed_count any number of times must
// leave attempts_used, status, help_position, and guesses unchanged.
void test_discovery_queries_no_side_effects() {
    var round = disc_round("ABRICOT", true);
    play_accepted(round, {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT", "REPONSE"});
    // State: attempts_used=5, help_position=0, status=IN_PROGRESS, guesses.length=5

    int attempts_before = round.attempts_used;
    RoundStatus status_before = round.status;
    int help_before = round.help_position;
    int guesses_before = round.guesses.length;

    // Hammer the queries.
    for (int i = 0; i < 50; i++) {
        for (int p = -2; p < round.word_length + 2; p++) {
            round.is_discovered(p);
        }
        round.correctly_placed_count();
    }

    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, attempts_before);
    assert_cmpint(round.status, GLib.CompareOperator.EQ, status_before);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, help_before);
    assert_cmpint(round.guesses.length, GLib.CompareOperator.EQ, guesses_before);
}

// --- 11b. No side effects on a fresh round either ---
void test_discovery_queries_no_side_effects_fresh() {
    var round = disc_round("ABRICOT");
    for (int i = 0; i < 20; i++) {
        for (int p = 0; p < round.word_length; p++) {
            round.is_discovered(p);
        }
        round.correctly_placed_count();
    }
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 0);
    assert_cmpint(round.status, GLib.CompareOperator.EQ, RoundStatus.IN_PROGRESS);
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);
    assert_cmpint(round.guesses.length, GLib.CompareOperator.EQ, 0);
}

// --- 12. Discovery is monotonic: once true, stays true until round end ---
void test_discovery_monotonic_within_round() {
    var round = disc_round("ABRICOT");
    play_accepted(round, {"BALLAST"}); // {6}
    assert_true(round.is_discovered(6));

    // Play several more accepted guesses; position 6 must stay discovered.
    play_accepted(round, {"TABLEAU", "FROMAGE", "REPONSE"});
    assert_true(round.is_discovered(6));
    assert_true(round.is_discovered(6)); // repeated query, still true
}

void main(string[] args) {
    GLib.Test.init(ref args);
    try {
        disc_dict = new Dictionary(Language.FR);
        disc_curated = new CuratedDictionary(Language.FR);
    } catch (DictionaryError e) {
        GLib.error("dictionary load failed: %s", e.message);
    }

    GLib.Test.add_func("/discovery/fresh-round-discovers-nothing", test_fresh_round_discovers_nothing);
    GLib.Test.add_func("/discovery/green-positions-become-discovered", test_green_positions_become_discovered);
    GLib.Test.add_func("/discovery/orange-red-never-discover", test_orange_red_never_discover);
    GLib.Test.add_func("/discovery/accumulation-and-persistence", test_accumulation_and_persistence);
    GLib.Test.add_func("/discovery/rejected-guesses-unchanged", test_rejected_guesses_leave_set_unchanged);
    GLib.Test.add_func("/discovery/duplicate-letters-exact-green-only", test_duplicate_letters_exact_green_only);
    GLib.Test.add_func("/discovery/help-position-unioned", test_help_position_unioned_into_set);
    GLib.Test.add_func("/discovery/help-position-not-double-counted", test_help_position_not_double_counted);
    GLib.Test.add_func("/discovery/winning-guess-discovers-all", test_winning_guess_discovers_all);
    GLib.Test.add_func("/discovery/out-of-range-returns-false", test_out_of_range_returns_false);
    GLib.Test.add_func("/discovery/count-equals-discovered-count", test_correctly_placed_count_equals_discovered_count);
    GLib.Test.add_func("/discovery/no-side-effects", test_discovery_queries_no_side_effects);
    GLib.Test.add_func("/discovery/no-side-effects-fresh", test_discovery_queries_no_side_effects_fresh);
    GLib.Test.add_func("/discovery/monotonic-within-round", test_discovery_monotonic_within_round);

    GLib.Test.run();
}
