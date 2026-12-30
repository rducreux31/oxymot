// T002 — Unit tests for CuratedDictionary (format v2) and DictionaryEntry.
// Canonical constraints: data-model.md → CuratedDictionary, DictionaryEntry;
// contracts/dictionary-format.md → format v2 specification.
// Red-green: written BEFORE src/dict/curated-dictionary.vala implementation (T008).

using Oxymot.Dict;

// Load a fixture file; aborts the test run on unexpected failure.
static CuratedDictionary load_fixture(string filename) {
    string src_dir = GLib.Environment.get_variable("OXYMOT_TEST_SRC_DIR")
        ?? GLib.Path.get_dirname(".");
    string path = GLib.Path.build_filename(src_dir, "fixtures", filename);
    try {
        return new CuratedDictionary.from_file(Language.FR, path);
    } catch (DictionaryError e) {
        GLib.error("Failed to load fixture '%s': %s", filename, e.message);
    }
}

void test_valid_v2_loads() {
    var d = load_fixture("valid-v2.txt");
    assert(d.format_version == 2);
    assert(d.language == Language.FR);
    assert(d.total_count == 6);
    assert(d.malformed_count == 0);
}

void test_wrong_version_rejected() {
    // Contract: any version other than 2 → BAD_FORMAT.
    string src_dir = GLib.Environment.get_variable("OXYMOT_TEST_SRC_DIR")
        ?? GLib.Path.get_dirname(".");
    string path = GLib.Path.build_filename(src_dir, "fixtures", "wrong-version.txt");
    bool threw = false;
    try {
        var d = new CuratedDictionary.from_file(Language.FR, path);
    } catch (DictionaryError e) {
        threw = true;
    }
    assert(threw);
}

void test_malformed_lines_counted() {
    var d = load_fixture("malformed-v2.txt");
    assert(d.format_version == 2);
    // Valid entries: ABRICOT, ELEPHANT, XYLOPHAGE = 3
    assert(d.total_count == 3);
    // Malformed (5): BADLINE_NO_TABS (1 field), ALSO|BAD|TIER|CODE (4 fields),
    //   TOO|SHORT (2 fields), lowerCase (lowercase), TOOLONGWORDHERE (15 letters)
    assert(d.malformed_count == 5);
}

void test_contains() {
    var d = load_fixture("valid-v2.txt");
    assert(d.contains("ABRICOT"));
    assert(d.contains("abricot"));  // normalized
    assert(d.contains("Éléphant")); // accents + case normalized
    assert(!d.contains("ZZZZZZZ"));
    assert(!d.contains("UNKNOWN"));
}

void test_definition_of() {
    var d = load_fixture("valid-v2.txt");
    string def = d.definition_of("ABRICOT");
    assert(def == "Fruit comestible à noyau.");
    
    def = d.definition_of("éléphant"); // normalized lookup
    assert(def == "Grand mammifère gris.");
}

void test_definition_of_unknown_throws() {
    var d = load_fixture("valid-v2.txt");
    bool threw = false;
    try {
        d.definition_of("ZZZZZZZ");
    } catch (DictionaryError e) {
        threw = true;
    }
    assert(threw);
}

void test_entry_tier() {
    var d = load_fixture("valid-v2.txt");
    assert(d.tier_of("ABRICOT") == DifficultyLevel.EASY);
    assert(d.tier_of("ELEPHANT") == DifficultyLevel.MEDIUM);
    assert(d.tier_of("XYLOPHAGE") == DifficultyLevel.HARD);
}

void test_by_length_tier_grouping() {
    var d = load_fixture("by-tier-length.txt");
    assert(d.format_version == 2);
    assert(d.total_count == 12);
    
    // Each (length, tier) cell should have exactly 1 word
    assert(d.count_for_length_tier(7, DifficultyLevel.EASY) == 1);
    assert(d.count_for_length_tier(7, DifficultyLevel.MEDIUM) == 1);
    assert(d.count_for_length_tier(7, DifficultyLevel.HARD) == 1);
    assert(d.count_for_length_tier(8, DifficultyLevel.EASY) == 1);
    assert(d.count_for_length_tier(8, DifficultyLevel.MEDIUM) == 1);
    assert(d.count_for_length_tier(8, DifficultyLevel.HARD) == 1);
    assert(d.count_for_length_tier(9, DifficultyLevel.EASY) == 1);
    assert(d.count_for_length_tier(9, DifficultyLevel.MEDIUM) == 1);
    assert(d.count_for_length_tier(9, DifficultyLevel.HARD) == 1);
    assert(d.count_for_length_tier(10, DifficultyLevel.EASY) == 1);
    assert(d.count_for_length_tier(10, DifficultyLevel.MEDIUM) == 1);
    assert(d.count_for_length_tier(10, DifficultyLevel.HARD) == 1);
}

void test_pick_target_returns_matching_cell() {
    var d = load_fixture("by-tier-length.txt");
    
    // Pick from each cell and verify the word matches (length, tier)
    foreach (int len in new int[] { 7, 8, 9, 10 }) {
        foreach (DifficultyLevel tier in new DifficultyLevel[] {
            DifficultyLevel.EASY, DifficultyLevel.MEDIUM, DifficultyLevel.HARD }) {
            string w = d.pick_target(len, tier);
            assert(w.length == len);
            assert(d.tier_of(w) == tier);
            assert(d.contains(w));
        }
    }
}

void test_pick_target_empty_cell_throws() {
    var d = load_fixture("valid-v2.txt");
    // valid-v2.txt cells: (7,E)=ABRICOT,BALLAST,ZEBRURE  (8,M)=ELEPHANT,DIAPHANE
    //                     (9,H)=XYLOPHAGE
    // No (7,H), (7,M), (8,E), (8,H), (9,E), (9,M), (10,*) cells exist.
    bool threw = false;
    try {
        d.pick_target(7, DifficultyLevel.HARD);
    } catch (DictionaryError e) {
        threw = true;
    }
    assert(threw);
}

void test_word_normalization_enforced() {
    // The malformed-v2.txt fixture has LOWERCASE (lowercase letters) and
    // TOOLONGWORDHERE (15 letters) — both must be rejected at load.
    var d = load_fixture("malformed-v2.txt");
    assert(!d.contains("lowerCase"));
    assert(!d.contains("TOOLONGWORDHERE"));
}

void test_entry_word_length_derived() {
    var d = load_fixture("valid-v2.txt");
    assert(d.length_of("ABRICOT") == 7);
    assert(d.length_of("ELEPHANT") == 8);
    assert(d.length_of("XYLOPHAGE") == 9);
}

int main(string[] args) {
    Test.init(ref args);
    Test.add_func("/curated/valid-v2-loads", test_valid_v2_loads);
    Test.add_func("/curated/wrong-version-rejected", test_wrong_version_rejected);
    Test.add_func("/curated/malformed-lines-counted", test_malformed_lines_counted);
    Test.add_func("/curated/contains", test_contains);
    Test.add_func("/curated/definition-of", test_definition_of);
    Test.add_func("/curated/definition-of-unknown-throws", test_definition_of_unknown_throws);
    Test.add_func("/curated/entry-tier", test_entry_tier);
    Test.add_func("/curated/by-length-tier-grouping", test_by_length_tier_grouping);
    Test.add_func("/curated/pick-target-matching-cell", test_pick_target_returns_matching_cell);
    Test.add_func("/curated/pick-target-empty-cell-throws", test_pick_target_empty_cell_throws);
    Test.add_func("/curated/word-normalization-enforced", test_word_normalization_enforced);
    Test.add_func("/curated/entry-word-length-derived", test_entry_word_length_derived);
    return Test.run();
}
