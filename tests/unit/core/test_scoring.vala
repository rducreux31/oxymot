// T013 — Unit tests for the two-pass scoring algorithm (FR-004, FR-015).
// Canonical constraints: data-model.md → LetterState, Guess.evaluations.
// Test vectors from quickstart.md SC-A / SC-B / SC-C.
// Red-green: written BEFORE src/core/scoring.vala implementation (T017).

using Oxymot.Core;

static void assert_states(LetterState[] actual, LetterState[] expected, string label) {
    assert(actual.length == expected.length);
    for (int i = 0; i < expected.length; i++) {
        if (actual[i] != expected[i]) {
            GLib.error("%s: position %d expected %s got %s",
                       label, i, expected[i].to_text(), actual[i].to_text());
        }
    }
}

// SC-A: basic green/orange/red feedback.
void test_sc_a_basic() {
    // target BALLAST, guess TABULAR (quickstart SC-A)
    LetterState[] expected = {
        LetterState.CORRECT_POSITION,  // T (TEMPORARY BREAK FOR CI NEGATIVE TEST)
        LetterState.CORRECT_POSITION,// A
        LetterState.WRONG_POSITION,  // B
        LetterState.ABSENT,          // U
        LetterState.WRONG_POSITION,  // L
        LetterState.WRONG_POSITION,  // A
        LetterState.ABSENT           // R
    };
    try {
        assert_states(evaluate("BALLAST", "TABULAR"), expected, "SC-A");
    } catch (ScoringError e) { GLib.error("SC-A threw: %s", e.message); }
}

// SC-B: repeated letters — each target letter matched at most once (FR-015).
void test_sc_b_repeated() {
    // target BALLAST (L at indices 2,3), guess LLLLLLL (quickstart SC-B)
    LetterState[] expected = {
        LetterState.ABSENT,          // 0
        LetterState.ABSENT,          // 1
        LetterState.CORRECT_POSITION,// 2 (L)
        LetterState.CORRECT_POSITION,// 3 (L)
        LetterState.ABSENT,          // 4
        LetterState.ABSENT,          // 5
        LetterState.ABSENT           // 6
    };
    try {
        assert_states(evaluate("BALLAST", "LLLLLLL"), expected, "SC-B");
    } catch (ScoringError e) { GLib.error("SC-B threw: %s", e.message); }
}

// SC-C: win vector — all green.
void test_sc_c_win() {
    LetterState[] expected = {
        LetterState.CORRECT_POSITION, LetterState.CORRECT_POSITION,
        LetterState.CORRECT_POSITION, LetterState.CORRECT_POSITION,
        LetterState.CORRECT_POSITION, LetterState.CORRECT_POSITION,
        LetterState.CORRECT_POSITION
    };
    try {
        assert_states(evaluate("ABRICOT", "ABRICOT"), expected, "SC-C");
    } catch (ScoringError e) { GLib.error("SC-C threw: %s", e.message); }
}

// FR-015: surplus occurrences are red. Target ABRICOT has a single A (index 0);
// guess RAACCCC has A at indices 1,2 — the first consumes the target A (orange),
// the second is surplus (red/ABSENT).
void test_surplus_occurrence_red() {
    LetterState[] expected = {
        LetterState.WRONG_POSITION,  // 0 R (target R at 2)
        LetterState.WRONG_POSITION,  // 1 A (consumes target A at 0)
        LetterState.ABSENT,          // 2 A (surplus — target A already consumed)
        LetterState.ABSENT,          // 3 C (target's only C already consumed by green at index 4)
        LetterState.CORRECT_POSITION,// 4 C (exact match)
        LetterState.ABSENT,          // 5 C
        LetterState.ABSENT           // 6 C
    };
    try {
        assert_states(evaluate("ABRICOT", "RAACCCC"), expected, "surplus");
    } catch (ScoringError e) { GLib.error("surplus threw: %s", e.message); }
}

// No shared letters at all -> all absent.
void test_all_absent() {
    LetterState[] expected = {
        LetterState.ABSENT, LetterState.ABSENT, LetterState.ABSENT,
        LetterState.ABSENT, LetterState.ABSENT, LetterState.ABSENT,
        LetterState.ABSENT
    };
    try {
        assert_states(evaluate("ABRICOT", "ZZZZZZZ"), expected, "all-absent");
    } catch (ScoringError e) { GLib.error("all-absent threw: %s", e.message); }
}

// Length mismatch is rejected (FR-014 precursor).
void test_length_mismatch_throws() {
    bool threw = false;
    try {
        evaluate("ABRICOT", "ABRICOTS");
    } catch (ScoringError e) {
        threw = true;
    }
    assert(threw);
}

void test_state_text_and_json_names() {
    assert(LetterState.CORRECT_POSITION.to_text() == "CORRECT_POSITION");
    assert(LetterState.WRONG_POSITION.to_text() == "WRONG_POSITION");
    assert(LetterState.ABSENT.to_text() == "ABSENT");
    assert(LetterState.CORRECT_POSITION.to_json() == "correct_position");
    assert(LetterState.WRONG_POSITION.to_json() == "wrong_position");
    assert(LetterState.ABSENT.to_json() == "absent");
}

int main(string[] args) {
    Test.init(ref args);
    Test.add_func("/scoring/sc-a-basic", test_sc_a_basic);
    Test.add_func("/scoring/sc-b-repeated", test_sc_b_repeated);
    Test.add_func("/scoring/sc-c-win", test_sc_c_win);
    Test.add_func("/scoring/surplus-occurrence-red", test_surplus_occurrence_red);
    Test.add_func("/scoring/all-absent", test_all_absent);
    Test.add_func("/scoring/length-mismatch", test_length_mismatch_throws);
    Test.add_func("/scoring/state-names", test_state_text_and_json_names);
    return Test.run();
}
