// T015 — Unit tests for Dictionary (FR-010, FR-011, FR-013).
// Canonical constraints: data-model.md → Dictionary.words_by_length, Dictionary.lookup_set.
// Loads the real bundled dictionaries from GResource.
// Red-green: written BEFORE src/dict/dictionary.vala implementation (T019).

using Oxymot.Dict;

// Load a dictionary expected to succeed; abort the test run on unexpected failure.
static Dictionary load_or_abort(Language lang) {
    try {
        return new Dictionary(lang);
    } catch (DictionaryError e) {
        GLib.error("Dictionary load failed for '%s': %s", language_to_code(lang), e.message);
    }
}

void test_load_fr() {
    var d = load_or_abort(Language.FR);
    assert(d.language == Language.FR);
    assert(d.format_version == 1);       // contracts/dictionary-format.md v1
    assert(d.total_count > 1000);        // real bundled list
    assert(d.malformed_count == 0);      // generated file is well-formed
}

void test_load_en() {
    var d = load_or_abort(Language.EN);
    assert(d.language == Language.EN);
    assert(d.format_version == 1);
    assert(d.total_count > 1000);
}

void test_membership_fr() {
    var d = load_or_abort(Language.FR);
    assert(d.contains("ABRICOT"));       // verified present in fr.txt
    assert(d.contains("ELEPHANT"));
    assert(!d.contains("ZZZZZZZ"));      // verified absent
}

void test_membership_normalizes_input() {
    // V-D2: same normalization as player input (FR-013) before comparison.
    var d = load_or_abort(Language.FR);
    assert(d.contains("abricot"));       // lowercase
    assert(d.contains("élÉphant"));      // accents + mixed case -> ELEPHANT
    assert(d.contains("Éléphant"));
}

void test_membership_en() {
    var d = load_or_abort(Language.EN);
    assert(d.contains("DIAMOND"));       // verified present in en.txt
    assert(d.contains("TABULAR"));
    assert(!d.contains("ZZZZZZZ"));
}

void test_pick_target_length_and_membership() {
    // FR-010: pick returns a word of the requested length present in the list.
    var d = load_or_abort(Language.FR);
    foreach (int len in new int[] { 7, 8, 9, 10 }) {
        string w = null;
        try {
            w = d.pick_target(len);
        } catch (DictionaryError e) {
            GLib.error("pick_target(%d) threw: %s", len, e.message);
        }
        assert(w != null);
        assert(w.length == len);
        assert(d.contains(w));
    }
}

void test_pick_target_invalid_length_throws() {
    // V-D3: empty list for a length -> error (no round can start).
    var d = load_or_abort(Language.FR);
    bool threw_low = false;
    try {
        d.pick_target(5);
    } catch (DictionaryError e) {
        threw_low = true;
    }
    assert(threw_low);

    bool threw_high = false;
    try {
        d.pick_target(11);
    } catch (DictionaryError e) {
        threw_high = true;
    }
    assert(threw_high);
}

void test_count_for_length() {
    var d = load_or_abort(Language.FR);
    foreach (int len in new int[] { 7, 8, 9, 10 }) {
        assert(d.count_for_length(len) > 0);
    }
    assert(d.count_for_length(5) == 0);
    assert(d.count_for_length(11) == 0);
}

int main(string[] args) {
    Test.init(ref args);
    Test.add_func("/dictionary/load-fr", test_load_fr);
    Test.add_func("/dictionary/load-en", test_load_en);
    Test.add_func("/dictionary/membership-fr", test_membership_fr);
    Test.add_func("/dictionary/membership-normalizes", test_membership_normalizes_input);
    Test.add_func("/dictionary/membership-en", test_membership_en);
    Test.add_func("/dictionary/pick-target", test_pick_target_length_and_membership);
    Test.add_func("/dictionary/pick-target-invalid-length", test_pick_target_invalid_length_throws);
    Test.add_func("/dictionary/count-for-length", test_count_for_length);
    return Test.run();
}
