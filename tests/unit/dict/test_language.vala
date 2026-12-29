// T008 — Unit tests for the Language enum and OS-locale default (FR-007).
// Canonical constraint: data-model.md → Language.
// Red-green: written BEFORE src/dict/language.vala implementation (T009).

using Oxymot.Dict;

void test_locale_fr() {
    assert(language_from_locale("fr_FR") == Language.FR);
    assert(language_from_locale("fr") == Language.FR);
    assert(language_from_locale("fr_CA.UTF-8") == Language.FR);
    assert(language_from_locale("FR_fr") == Language.FR); // case-insensitive
}

void test_locale_en() {
    assert(language_from_locale("en_US") == Language.EN);
    assert(language_from_locale("en") == Language.EN);
    assert(language_from_locale("en_GB.UTF-8") == Language.EN);
}

void test_locale_fallback_to_en() {
    // FR-007: any non-fr/en locale falls back to English.
    assert(language_from_locale("de_DE") == Language.EN);
    assert(language_from_locale("es_ES") == Language.EN);
    assert(language_from_locale("ja_JP") == Language.EN);
    assert(language_from_locale("pt_BR") == Language.EN);
}

void test_locale_null_empty() {
    assert(language_from_locale(null) == Language.EN);
    assert(language_from_locale("") == Language.EN);
}

void test_to_code() {
    assert(language_to_code(Language.FR) == "fr");
    assert(language_to_code(Language.EN) == "en");
}

void test_from_code() {
    assert(language_from_code("fr") == Language.FR);
    assert(language_from_code("en") == Language.EN);
    assert(language_from_code("FR") == Language.FR); // case-insensitive
    assert(language_from_code("de") == Language.EN); // fallback
}

void test_resource_path() {
    assert(language_resource_path(Language.FR) == "/org/oxymot/dictionaries/fr.txt");
    assert(language_resource_path(Language.EN) == "/org/oxymot/dictionaries/en.txt");
}

int main(string[] args) {
    Test.init(ref args);
    Test.add_func("/language/locale-fr", test_locale_fr);
    Test.add_func("/language/locale-en", test_locale_en);
    Test.add_func("/language/locale-fallback", test_locale_fallback_to_en);
    Test.add_func("/language/locale-null-empty", test_locale_null_empty);
    Test.add_func("/language/to-code", test_to_code);
    Test.add_func("/language/from-code", test_from_code);
    Test.add_func("/language/resource-path", test_resource_path);
    return Test.run();
}
