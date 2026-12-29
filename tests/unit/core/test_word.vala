// T010 — Unit tests for the Word entity (FR-013, FR-001, FR-014).
// Canonical constraints: data-model.md → Word.letters, Word.length.
// Red-green: written BEFORE src/core/word.vala implementation (T011).

using Oxymot.Core;
using Oxymot.Dict;

// Construct a Word expected to be valid; abort the test run on unexpected error
// (keeps TestFunc signatures non-throwing while still surfacing failures).
static Word valid_word(string input, Language lang) {
    try {
        return new Word(input, lang);
    } catch (WordError e) {
        GLib.error("valid_word('%s') unexpectedly threw: %s", input, e.message);
    }
}

// Assert that constructing a Word from `input` throws a WordError.
static bool throws_word_error(string input, Language lang) {
    try {
        Word w = new Word(input, lang);
        return w == null; // constructed without error -> did not throw
    } catch (WordError e) {
        return true;
    }
}

void test_normalizes_accents() {
    var w = valid_word("éléphant", Language.FR);
    assert(w.letters == "ELEPHANT");
}

void test_normalizes_mixed_case_and_accents() {
    var w = valid_word("ÉléPhAnt", Language.FR);
    assert(w.letters == "ELEPHANT");
}

void test_lowercase_to_uppercase() {
    var w = valid_word("abricot", Language.EN);
    assert(w.letters == "ABRICOT");
}

void test_length_derived_from_letters() {
    var w = valid_word("elephant", Language.EN);
    assert(w.length == 8);
    assert(w.length == w.letters.length);
    var w2 = valid_word("abricot", Language.FR);
    assert(w2.length == 7);
}

void test_language_field_preserved() {
    var w = valid_word("abricot", Language.FR);
    assert(w.language == Language.FR);
    var w2 = valid_word("abricot", Language.EN);
    assert(w2.language == Language.EN);
}

void test_game_length_range() {
    // V-W2: game-level words are 7-10 (FR-001).
    assert(Word.is_valid_game_length(7));
    assert(Word.is_valid_game_length(8));
    assert(Word.is_valid_game_length(9));
    assert(Word.is_valid_game_length(10));
    assert(!Word.is_valid_game_length(6));
    assert(!Word.is_valid_game_length(11));
    assert(!Word.is_valid_game_length(1));
}

void test_invalid_characters_throw() {
    // V-W1: only A-Z after normalization.
    assert(throws_word_error("ABC123", Language.EN));
    assert(throws_word_error("AB CD", Language.EN));
    assert(throws_word_error("AB-CD", Language.EN));
}

void test_library_length_bound() {
    // Library level: length 1-10 (data-model.md → Word.letters).
    assert(throws_word_error("ABCDEFGHIJK", Language.EN)); // 11 chars
    assert(throws_word_error("", Language.EN));            // empty
}

int main(string[] args) {
    Test.init(ref args);
    Test.add_func("/word/normalizes-accents", test_normalizes_accents);
    Test.add_func("/word/normalizes-mixed-case", test_normalizes_mixed_case_and_accents);
    Test.add_func("/word/lowercase-to-uppercase", test_lowercase_to_uppercase);
    Test.add_func("/word/length-derived", test_length_derived_from_letters);
    Test.add_func("/word/language-field", test_language_field_preserved);
    Test.add_func("/word/game-length-range", test_game_length_range);
    Test.add_func("/word/invalid-characters", test_invalid_characters_throw);
    Test.add_func("/word/library-length-bound", test_library_length_bound);
    return Test.run();
}
