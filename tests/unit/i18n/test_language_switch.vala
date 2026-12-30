// T006 — Unit tests for language switching (catalog lookup follows requested Language).
// Red-green: written BEFORE src/i18n/ implementation (T008/T009).

using Oxymot.Dict;
using Oxymot.I18n;

// get_string returns the variant of the requested language, not the OS locale.
void test_lookup_follows_requested_language() {
    // Same StringId, different Language -> different string.
    string en = Catalog.get_string(Language.EN, StringId.PLAY);
    string fr = Catalog.get_string(Language.FR, StringId.PLAY);
    assert(en == "Play");
    assert(fr == "Jouer");
    assert(en != fr);
}

void test_lookup_representative_ids() {
    // Starting page
    assert(Catalog.get_string(Language.EN, StringId.LANGUAGE_LABEL) == "Language:");
    assert(Catalog.get_string(Language.FR, StringId.LANGUAGE_LABEL) == "Langue :");
    // Game page
    assert(Catalog.get_string(Language.EN, StringId.ABANDON) == "Abandon");
    assert(Catalog.get_string(Language.FR, StringId.ABANDON) == "Abandonner");
    // Dialogs
    assert(Catalog.get_string(Language.EN, StringId.CANCEL) == "Cancel");
    assert(Catalog.get_string(Language.FR, StringId.CANCEL) == "Annuler");
    assert(Catalog.get_string(Language.EN, StringId.WIN_HEADING) == "Congratulations!");
    assert(Catalog.get_string(Language.FR, StringId.WIN_HEADING) == "Félicitations !");
    // A11y
    assert(Catalog.get_string(Language.EN, StringId.A11Y_STATE_CORRECT) == "correct position");
    assert(Catalog.get_string(Language.FR, StringId.A11Y_STATE_CORRECT) == "bonne position");
}

// Format helpers also follow the requested language.
void test_format_helpers_follow_language() {
    assert(Catalog.format_attempts(Language.EN, 1, 8) == "Attempt 1/8");
    assert(Catalog.format_attempts(Language.FR, 1, 8) == "Essai 1/8");
    assert(Catalog.format_countdown(Language.EN, 30) == "Time left: 30s");
    assert(Catalog.format_countdown(Language.FR, 30) == "Temps restant : 30s");
}

int main(string[] args) {
    Test.init(ref args);
    Test.add_func("/language-switch/lookup", test_lookup_follows_requested_language);
    Test.add_func("/language-switch/representative-ids", test_lookup_representative_ids);
    Test.add_func("/language-switch/format-helpers", test_format_helpers_follow_language);
    return Test.run();
}
