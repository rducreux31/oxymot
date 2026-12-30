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
    return Test.run();
}
