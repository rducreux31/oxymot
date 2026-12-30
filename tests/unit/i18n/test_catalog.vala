// T004 — Unit tests for catalog completeness (V-I18N-1).
// Every StringId MUST have a non-empty FR and EN string.
// Canonical inventory: contracts/i18n-catalog.md.
// Red-green: written BEFORE src/i18n/ implementation (T008/T009).

using Oxymot.Dict;
using Oxymot.I18n;

// Iterate every StringId value and assert both language variants are non-empty.
void test_completeness_all_ids() {
    // Enumerate all StringId values explicitly (Vala has no reflection over enums).
    StringId[] all_ids = {
        // Starting page
        StringId.LANGUAGE_LABEL,
        StringId.WORD_LENGTH_LABEL,
        StringId.DIFFICULTY_LABEL,
        StringId.DIFFICULTY_EASY,
        StringId.DIFFICULTY_MEDIUM,
        StringId.DIFFICULTY_HARD,
        StringId.HELP_CHECKBOX,
        StringId.PLAY,
        StringId.QUIT,
        // Game page
        StringId.ATTEMPTS,
        StringId.TIME_LEFT,
        StringId.DISCOVERED_LABEL,
        StringId.DEFINITION_LABEL,
        StringId.ABANDON,
        StringId.REJECT_WRONG_LENGTH,
        StringId.REJECT_NOT_IN_DICTIONARY,
        StringId.REJECT_INVALID_CHARACTERS,
        StringId.REJECT_ROUND_ENDED,
        // Confirmation dialogs
        StringId.QUIT_CONFIRM_HEADING,
        StringId.QUIT_CONFIRM_BODY,
        StringId.ABANDON_CONFIRM_HEADING,
        StringId.ABANDON_CONFIRM_BODY,
        StringId.CANCEL,
        // End-of-round dialog
        StringId.WIN_HEADING,
        StringId.WIN_BODY,
        StringId.LOSS_HEADING,
        StringId.LOSS_BODY,
        StringId.ABANDONED_HEADING,
        StringId.ABANDONED_BODY,
        StringId.BACK_TO_START,
        StringId.PLAY_AGAIN,
        // Accessibility announcements
        StringId.A11Y_CELL,
        StringId.A11Y_CELL_EMPTY_LETTER,
        StringId.A11Y_STATE_FILLED,
        StringId.A11Y_STATE_CORRECT,
        StringId.A11Y_STATE_WRONG_POSITION,
        StringId.A11Y_STATE_ABSENT,
        StringId.A11Y_STATE_EXPIRED,
        StringId.A11Y_STATE_DISCOVERED,
        StringId.A11Y_DISCOVERY_CELL,
    };

    foreach (StringId id in all_ids) {
        string fr = Catalog.get_string(Language.FR, id);
        string en = Catalog.get_string(Language.EN, id);
        assert(fr != null && fr.length > 0);
        assert(en != null && en.length > 0);
    }
}

// Spot-check exact strings from the contract for representative IDs.
void test_spot_check_starting_page() {
    assert(Catalog.get_string(Language.EN, StringId.LANGUAGE_LABEL) == "Language:");
    assert(Catalog.get_string(Language.FR, StringId.LANGUAGE_LABEL) == "Langue :");
    assert(Catalog.get_string(Language.EN, StringId.PLAY) == "Play");
    assert(Catalog.get_string(Language.FR, StringId.PLAY) == "Jouer");
    assert(Catalog.get_string(Language.EN, StringId.QUIT) == "Quit");
    assert(Catalog.get_string(Language.FR, StringId.QUIT) == "Quitter");
    assert(Catalog.get_string(Language.EN, StringId.DIFFICULTY_EASY) == "Easy");
    assert(Catalog.get_string(Language.FR, StringId.DIFFICULTY_EASY) == "Facile");
    assert(Catalog.get_string(Language.EN, StringId.DIFFICULTY_MEDIUM) == "Medium");
    assert(Catalog.get_string(Language.FR, StringId.DIFFICULTY_MEDIUM) == "Moyen");
    assert(Catalog.get_string(Language.EN, StringId.DIFFICULTY_HARD) == "Hard");
    assert(Catalog.get_string(Language.FR, StringId.DIFFICULTY_HARD) == "Difficile");
    assert(Catalog.get_string(Language.EN, StringId.HELP_CHECKBOX) == "Enable automatic help");
    assert(Catalog.get_string(Language.FR, StringId.HELP_CHECKBOX) == "Activer l'aide automatique");
    assert(Catalog.get_string(Language.EN, StringId.WORD_LENGTH_LABEL) == "Word length:");
    assert(Catalog.get_string(Language.FR, StringId.WORD_LENGTH_LABEL) == "Longueur du mot :");
    assert(Catalog.get_string(Language.EN, StringId.DIFFICULTY_LABEL) == "Difficulty:");
    assert(Catalog.get_string(Language.FR, StringId.DIFFICULTY_LABEL) == "Difficulté :");
}

void test_spot_check_game_page() {
    assert(Catalog.get_string(Language.EN, StringId.DISCOVERED_LABEL) == "Discovered letters");
    assert(Catalog.get_string(Language.FR, StringId.DISCOVERED_LABEL) == "Lettres découvertes");
    assert(Catalog.get_string(Language.EN, StringId.DEFINITION_LABEL) == "Definition");
    assert(Catalog.get_string(Language.FR, StringId.DEFINITION_LABEL) == "Définition");
    assert(Catalog.get_string(Language.EN, StringId.ABANDON) == "Abandon");
    assert(Catalog.get_string(Language.FR, StringId.ABANDON) == "Abandonner");
    assert(Catalog.get_string(Language.EN, StringId.REJECT_WRONG_LENGTH) == "Wrong length");
    assert(Catalog.get_string(Language.FR, StringId.REJECT_WRONG_LENGTH) == "Longueur incorrecte");
    assert(Catalog.get_string(Language.EN, StringId.REJECT_NOT_IN_DICTIONARY) == "Not in dictionary");
    assert(Catalog.get_string(Language.FR, StringId.REJECT_NOT_IN_DICTIONARY) == "Mot absent du dictionnaire");
    assert(Catalog.get_string(Language.EN, StringId.REJECT_INVALID_CHARACTERS) == "Invalid characters");
    assert(Catalog.get_string(Language.FR, StringId.REJECT_INVALID_CHARACTERS) == "Caractères invalides");
    assert(Catalog.get_string(Language.EN, StringId.REJECT_ROUND_ENDED) == "Round is over");
    assert(Catalog.get_string(Language.FR, StringId.REJECT_ROUND_ENDED) == "La partie est terminée");
}

void test_spot_check_confirm_dialogs() {
    assert(Catalog.get_string(Language.EN, StringId.QUIT_CONFIRM_HEADING) == "Quit Oxymot?");
    assert(Catalog.get_string(Language.FR, StringId.QUIT_CONFIRM_HEADING) == "Quitter Oxymot ?");
    assert(Catalog.get_string(Language.EN, StringId.QUIT_CONFIRM_BODY) == "The round in progress will be lost.");
    assert(Catalog.get_string(Language.FR, StringId.QUIT_CONFIRM_BODY) == "La partie en cours sera perdue.");
    assert(Catalog.get_string(Language.EN, StringId.ABANDON_CONFIRM_HEADING) == "Abandon round?");
    assert(Catalog.get_string(Language.FR, StringId.ABANDON_CONFIRM_HEADING) == "Abandonner la partie ?");
    assert(Catalog.get_string(Language.EN, StringId.ABANDON_CONFIRM_BODY) == "The current round will end without a win or a loss.");
    assert(Catalog.get_string(Language.FR, StringId.ABANDON_CONFIRM_BODY) == "La partie en cours se terminera sans victoire ni défaite.");
    assert(Catalog.get_string(Language.EN, StringId.CANCEL) == "Cancel");
    assert(Catalog.get_string(Language.FR, StringId.CANCEL) == "Annuler");
}

void test_spot_check_end_round() {
    assert(Catalog.get_string(Language.EN, StringId.WIN_HEADING) == "Congratulations!");
    assert(Catalog.get_string(Language.FR, StringId.WIN_HEADING) == "Félicitations !");
    assert(Catalog.get_string(Language.EN, StringId.LOSS_HEADING) == "Game over");
    assert(Catalog.get_string(Language.FR, StringId.LOSS_HEADING) == "Partie terminée");
    assert(Catalog.get_string(Language.EN, StringId.ABANDONED_HEADING) == "Round abandoned");
    assert(Catalog.get_string(Language.FR, StringId.ABANDONED_HEADING) == "Partie abandonnée");
    assert(Catalog.get_string(Language.EN, StringId.ABANDONED_BODY) == "The round was abandoned. The word stays hidden.");
    assert(Catalog.get_string(Language.FR, StringId.ABANDONED_BODY) == "La partie a été abandonnée. Le mot reste caché.");
    assert(Catalog.get_string(Language.EN, StringId.BACK_TO_START) == "Back to start");
    assert(Catalog.get_string(Language.FR, StringId.BACK_TO_START) == "Retour à l'accueil");
    assert(Catalog.get_string(Language.EN, StringId.PLAY_AGAIN) == "Play again");
    assert(Catalog.get_string(Language.FR, StringId.PLAY_AGAIN) == "Rejouer");
}

void test_spot_check_a11y() {
    assert(Catalog.get_string(Language.EN, StringId.A11Y_CELL_EMPTY_LETTER) == "empty");
    assert(Catalog.get_string(Language.FR, StringId.A11Y_CELL_EMPTY_LETTER) == "vide");
    assert(Catalog.get_string(Language.EN, StringId.A11Y_STATE_FILLED) == "entered");
    assert(Catalog.get_string(Language.FR, StringId.A11Y_STATE_FILLED) == "saisie");
    assert(Catalog.get_string(Language.EN, StringId.A11Y_STATE_CORRECT) == "correct position");
    assert(Catalog.get_string(Language.FR, StringId.A11Y_STATE_CORRECT) == "bonne position");
    assert(Catalog.get_string(Language.EN, StringId.A11Y_STATE_WRONG_POSITION) == "wrong position");
    assert(Catalog.get_string(Language.FR, StringId.A11Y_STATE_WRONG_POSITION) == "mal placée");
    assert(Catalog.get_string(Language.EN, StringId.A11Y_STATE_ABSENT) == "absent");
    assert(Catalog.get_string(Language.FR, StringId.A11Y_STATE_ABSENT) == "absente");
    assert(Catalog.get_string(Language.EN, StringId.A11Y_STATE_EXPIRED) == "expired attempt");
    assert(Catalog.get_string(Language.FR, StringId.A11Y_STATE_EXPIRED) == "essai expiré");
    assert(Catalog.get_string(Language.EN, StringId.A11Y_STATE_DISCOVERED) == "discovered");
    assert(Catalog.get_string(Language.FR, StringId.A11Y_STATE_DISCOVERED) == "découverte");
}

int main(string[] args) {
    Test.init(ref args);
    Test.add_func("/catalog/completeness", test_completeness_all_ids);
    Test.add_func("/catalog/spot-starting-page", test_spot_check_starting_page);
    Test.add_func("/catalog/spot-game-page", test_spot_check_game_page);
    Test.add_func("/catalog/spot-confirm-dialogs", test_spot_check_confirm_dialogs);
    Test.add_func("/catalog/spot-end-round", test_spot_check_end_round);
    Test.add_func("/catalog/spot-a11y", test_spot_check_a11y);
    return Test.run();
}
