// T006 — Unit tests for accent normalization (FR-013, research R-04).
// Canonical constraint: data-model.md → Word.letters (uppercase A-Z, accent-normalized).
// Red-green: written BEFORE src/dict/normalize.vala implementation (T007).

using Oxymot.Dict;

void test_e_acute() {
    assert(normalize("é") == "E");
}

void test_e_grave() {
    assert(normalize("è") == "E");
}

void test_e_circumflex() {
    assert(normalize("ê") == "E");
}

void test_a_grave() {
    assert(normalize("à") == "A");
}

void test_c_cedilla() {
    assert(normalize("ç") == "C");
}

void test_uppercase_accents() {
    // É→E, È→E, Ê→E, À→A, Ç→C
    assert(normalize("ÉÈÊÀÇ") == "EEEAC");
}

void test_mixed_case_word() {
    assert(normalize("éléphant") == "ELEPHANT");
}

void test_mixed_case_mixed_accents() {
    assert(normalize("ÉléPhAnt") == "ELEPHANT");
}

void test_francais() {
    assert(normalize("français") == "FRANCAIS");
}

void test_noel() {
    assert(normalize("Noël") == "NOEL");
}

void test_already_normalized_unchanged() {
    assert(normalize("ELEPHANT") == "ELEPHANT");
    assert(normalize("ABRICOT") == "ABRICOT");
}

void test_lowercase_word() {
    assert(normalize("abricot") == "ABRICOT");
}

void test_empty_string() {
    assert(normalize("") == "");
}

int main(string[] args) {
    Test.init(ref args);
    Test.add_func("/normalize/e-acute", test_e_acute);
    Test.add_func("/normalize/e-grave", test_e_grave);
    Test.add_func("/normalize/e-circumflex", test_e_circumflex);
    Test.add_func("/normalize/a-grave", test_a_grave);
    Test.add_func("/normalize/c-cedilla", test_c_cedilla);
    Test.add_func("/normalize/uppercase-accents", test_uppercase_accents);
    Test.add_func("/normalize/mixed-case-word", test_mixed_case_word);
    Test.add_func("/normalize/mixed-case-mixed-accents", test_mixed_case_mixed_accents);
    Test.add_func("/normalize/francais", test_francais);
    Test.add_func("/normalize/noel", test_noel);
    Test.add_func("/normalize/already-normalized", test_already_normalized_unchanged);
    Test.add_func("/normalize/lowercase-word", test_lowercase_word);
    Test.add_func("/normalize/empty", test_empty_string);
    return Test.run();
}
