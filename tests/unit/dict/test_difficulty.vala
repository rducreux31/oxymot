// T001 — Unit tests for DifficultyLevel enum (feature 008, FR-001…FR-004).
// Canonical constraints: data-model.md → DifficultyLevel,
// contracts/settings.md → difficulty key mapping.
// Red-green: written BEFORE src/dict/difficulty.vala implementation (T007).

using Oxymot.Dict;

void test_gsettings_string_to_enum() {
    assert(difficulty_from_gsettings_string("easy") == DifficultyLevel.EASY);
    assert(difficulty_from_gsettings_string("medium") == DifficultyLevel.MEDIUM);
    assert(difficulty_from_gsettings_string("hard") == DifficultyLevel.HARD);
}

void test_enum_to_gsettings_string() {
    assert(difficulty_to_gsettings_string(DifficultyLevel.EASY) == "easy");
    assert(difficulty_to_gsettings_string(DifficultyLevel.MEDIUM) == "medium");
    assert(difficulty_to_gsettings_string(DifficultyLevel.HARD) == "hard");
}

void test_round_trip() {
    foreach (string s in new string[] { "easy", "medium", "hard" }) {
        var level = difficulty_from_gsettings_string(s);
        assert(difficulty_to_gsettings_string(level) == s);
    }
}

void test_file_code_to_enum() {
    assert(difficulty_from_file_code("E") == DifficultyLevel.EASY);
    assert(difficulty_from_file_code("M") == DifficultyLevel.MEDIUM);
    assert(difficulty_from_file_code("H") == DifficultyLevel.HARD);
}

void test_enum_to_file_code() {
    assert(difficulty_to_file_code(DifficultyLevel.EASY) == "E");
    assert(difficulty_to_file_code(DifficultyLevel.MEDIUM) == "M");
    assert(difficulty_to_file_code(DifficultyLevel.HARD) == "H");
}

void test_unknown_gsettings_string_throws() {
    // Contract: unknown string → error, never silent fallback.
    bool threw = false;
    try {
        difficulty_from_gsettings_string("impossible");
    } catch (DifficultyError e) {
        threw = true;
    }
    assert(threw);

    threw = false;
    try {
        difficulty_from_gsettings_string("");
    } catch (DifficultyError e) {
        threw = true;
    }
    assert(threw);
}

void test_unknown_file_code_throws() {
    bool threw = false;
    try {
        difficulty_from_file_code("X");
    } catch (DifficultyError e) {
        threw = true;
    }
    assert(threw);

    threw = false;
    try {
        difficulty_from_file_code("");
    } catch (DifficultyError e) {
        threw = true;
    }
    assert(threw);
}

void test_level_name() {
    // Used in logging (R-09): level name only, never word content.
    assert(DifficultyLevel.EASY.to_string() == "EASY");
    assert(DifficultyLevel.MEDIUM.to_string() == "MEDIUM");
    assert(DifficultyLevel.HARD.to_string() == "HARD");
}

// Feature 011 (T002, red-green): dropdown index mapping helpers.
// Canonical constraints: data-model.md → "Dropdown index mapping",
// contracts/ui.md → Library contract.

void test_level_to_index() {
    assert(difficulty_to_index(DifficultyLevel.EASY) == 0u);
    assert(difficulty_to_index(DifficultyLevel.MEDIUM) == 1u);
    assert(difficulty_to_index(DifficultyLevel.HARD) == 2u);
}

void test_index_to_level() {
    assert(difficulty_from_index(0u) == DifficultyLevel.EASY);
    assert(difficulty_from_index(1u) == DifficultyLevel.MEDIUM);
    assert(difficulty_from_index(2u) == DifficultyLevel.HARD);
}

void test_index_round_trip() {
    foreach (DifficultyLevel level in new DifficultyLevel[] {
        DifficultyLevel.EASY, DifficultyLevel.MEDIUM, DifficultyLevel.HARD }) {
        assert(difficulty_from_index(difficulty_to_index(level)) == level);
    }
}

void test_invalid_index_throws() {
    // Contract: any index outside {0,1,2} throws, including uint.MAX
    // (the GTK "no selection" sentinel, treated as invalid without naming GTK).
    foreach (uint bad in new uint[] { 3u, 4u, uint.MAX }) {
        bool threw = false;
        try {
            difficulty_from_index(bad);
        } catch (DifficultyError e) {
            threw = true;
        }
        assert(threw);
    }
}

void test_resolve_selected_index_valid_current() {
    // A valid current index is always preserved, whatever the stored level.
    assert(resolve_selected_index(0u, DifficultyLevel.HARD) == 0u);
    assert(resolve_selected_index(1u, DifficultyLevel.EASY) == 1u);
    assert(resolve_selected_index(2u, DifficultyLevel.MEDIUM) == 2u);
}

void test_resolve_selected_index_invalid_current() {
    // Invalid current (uint.MAX sentinel or out of range) → stored level's index.
    assert(resolve_selected_index(uint.MAX, DifficultyLevel.EASY) == 0u);
    assert(resolve_selected_index(uint.MAX, DifficultyLevel.MEDIUM) == 1u);
    assert(resolve_selected_index(uint.MAX, DifficultyLevel.HARD) == 2u);
    assert(resolve_selected_index(3u, DifficultyLevel.HARD) == 2u);
    assert(resolve_selected_index(42u, DifficultyLevel.EASY) == 0u);
}

int main(string[] args) {
    Test.init(ref args);
    Test.add_func("/difficulty/gsettings-to-enum", test_gsettings_string_to_enum);
    Test.add_func("/difficulty/enum-to-gsettings", test_enum_to_gsettings_string);
    Test.add_func("/difficulty/round-trip", test_round_trip);
    Test.add_func("/difficulty/file-code-to-enum", test_file_code_to_enum);
    Test.add_func("/difficulty/enum-to-file-code", test_enum_to_file_code);
    Test.add_func("/difficulty/unknown-gsettings-throws", test_unknown_gsettings_string_throws);
    Test.add_func("/difficulty/unknown-file-code-throws", test_unknown_file_code_throws);
    Test.add_func("/difficulty/level-name", test_level_name);
    Test.add_func("/difficulty/level-to-index", test_level_to_index);
    Test.add_func("/difficulty/index-to-level", test_index_to_level);
    Test.add_func("/difficulty/index-round-trip", test_index_round_trip);
    Test.add_func("/difficulty/invalid-index-throws", test_invalid_index_throws);
    Test.add_func("/difficulty/resolve-valid-current", test_resolve_selected_index_valid_current);
    Test.add_func("/difficulty/resolve-invalid-current", test_resolve_selected_index_invalid_current);
    return Test.run();
}
