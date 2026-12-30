// T005 — Unit tests for Catalog format helpers (V-I18N-2, V-I18N-3).
// Variable substitution and singular/plural selection.
// Canonical contract: contracts/i18n-catalog.md → Format helpers.
// Red-green: written BEFORE src/i18n/ implementation (T008/T009).

using Oxymot.Dict;
using Oxymot.I18n;

// V-I18N-2: format_attempts substitutes current and max.
void test_format_attempts() {
    assert(Catalog.format_attempts(Language.EN, 1, 8) == "Attempt 1/8");
    assert(Catalog.format_attempts(Language.EN, 3, 8) == "Attempt 3/8");
    assert(Catalog.format_attempts(Language.FR, 1, 8) == "Essai 1/8");
    assert(Catalog.format_attempts(Language.FR, 5, 8) == "Essai 5/8");
}

// V-I18N-2: format_countdown substitutes seconds.
void test_format_countdown() {
    assert(Catalog.format_countdown(Language.EN, 60) == "Time left: 60s");
    assert(Catalog.format_countdown(Language.EN, 0) == "Time left: 0s");
    assert(Catalog.format_countdown(Language.FR, 60) == "Temps restant : 60s");
    assert(Catalog.format_countdown(Language.FR, 42) == "Temps restant : 42s");
}

// V-I18N-3: format_win_body selects singular for 1, plural for >=2, both languages.
// Word is appended after a blank line.
void test_format_win_body_singular() {
    assert(Catalog.format_win_body(Language.EN, 1, "ABRICOT") ==
           "You found the word in 1 attempt.\n\nABRICOT");
    assert(Catalog.format_win_body(Language.FR, 1, "ABRICOT") ==
           "Vous avez trouvé le mot en 1 essai.\n\nABRICOT");
}

void test_format_win_body_plural() {
    assert(Catalog.format_win_body(Language.EN, 2, "ABRICOT") ==
           "You found the word in 2 attempts.\n\nABRICOT");
    assert(Catalog.format_win_body(Language.EN, 5, "ABRICOT") ==
           "You found the word in 5 attempts.\n\nABRICOT");
    assert(Catalog.format_win_body(Language.FR, 2, "ABRICOT") ==
           "Vous avez trouvé le mot en 2 essais.\n\nABRICOT");
    assert(Catalog.format_win_body(Language.FR, 8, "ABRICOT") ==
           "Vous avez trouvé le mot en 8 essais.\n\nABRICOT");
}

// V-I18N-2: format_loss_body substitutes the word.
void test_format_loss_body() {
    assert(Catalog.format_loss_body(Language.EN, "ABRICOT") == "The word was ABRICOT.");
    assert(Catalog.format_loss_body(Language.FR, "ABRICOT") == "Le mot était ABRICOT.");
}

// V-I18N-2: format_cell_announcement substitutes row, column, letter, state.
void test_format_cell_announcement() {
    // Empty cell
    assert(Catalog.format_cell_announcement(Language.EN, 1, 1, "", CellAnnounceState.EMPTY) ==
           "Row 1, column 1: empty, empty");
    assert(Catalog.format_cell_announcement(Language.FR, 1, 1, "", CellAnnounceState.EMPTY) ==
           "Ligne 1, colonne 1 : vide, vide");
    // Filled cell (current input)
    assert(Catalog.format_cell_announcement(Language.EN, 2, 3, "A", CellAnnounceState.FILLED) ==
           "Row 2, column 3: A, entered");
    assert(Catalog.format_cell_announcement(Language.FR, 2, 3, "A", CellAnnounceState.FILLED) ==
           "Ligne 2, colonne 3 : A, saisie");
    // Evaluated states
    assert(Catalog.format_cell_announcement(Language.EN, 1, 2, "B", CellAnnounceState.CORRECT) ==
           "Row 1, column 2: B, correct position");
    assert(Catalog.format_cell_announcement(Language.FR, 1, 2, "B", CellAnnounceState.CORRECT) ==
           "Ligne 1, colonne 2 : B, bonne position");
    assert(Catalog.format_cell_announcement(Language.EN, 3, 1, "C", CellAnnounceState.WRONG_POSITION) ==
           "Row 3, column 1: C, wrong position");
    assert(Catalog.format_cell_announcement(Language.FR, 3, 1, "C", CellAnnounceState.WRONG_POSITION) ==
           "Ligne 3, colonne 1 : C, mal placée");
    assert(Catalog.format_cell_announcement(Language.EN, 4, 4, "D", CellAnnounceState.ABSENT) ==
           "Row 4, column 4: D, absent");
    assert(Catalog.format_cell_announcement(Language.FR, 4, 4, "D", CellAnnounceState.ABSENT) ==
           "Ligne 4, colonne 4 : D, absente");
    // Expired row
    assert(Catalog.format_cell_announcement(Language.EN, 5, 1, "E", CellAnnounceState.EXPIRED) ==
           "Row 5, column 1: E, expired attempt");
    assert(Catalog.format_cell_announcement(Language.FR, 5, 1, "E", CellAnnounceState.EXPIRED) ==
           "Ligne 5, colonne 1 : E, essai expiré");
}

// V-I18N-2: format_discovery_announcement substitutes column, letter, state.
void test_format_discovery_announcement() {
    // Empty (not discovered)
    assert(Catalog.format_discovery_announcement(Language.EN, 1, "", false) ==
           "Column 1: empty, empty");
    assert(Catalog.format_discovery_announcement(Language.FR, 1, "", false) ==
           "Colonne 1 : vide, vide");
    // Discovered
    assert(Catalog.format_discovery_announcement(Language.EN, 2, "A", true) ==
           "Column 2: A, discovered");
    assert(Catalog.format_discovery_announcement(Language.FR, 2, "A", true) ==
           "Colonne 2 : A, découverte");
    assert(Catalog.format_discovery_announcement(Language.EN, 7, "Z", true) ==
           "Column 7: Z, discovered");
    assert(Catalog.format_discovery_announcement(Language.FR, 7, "Z", true) ==
           "Colonne 7 : Z, découverte");
}

int main(string[] args) {
    Test.init(ref args);
    Test.add_func("/format/attempts", test_format_attempts);
    Test.add_func("/format/countdown", test_format_countdown);
    Test.add_func("/format/win-body-singular", test_format_win_body_singular);
    Test.add_func("/format/win-body-plural", test_format_win_body_plural);
    Test.add_func("/format/loss-body", test_format_loss_body);
    Test.add_func("/format/cell-announcement", test_format_cell_announcement);
    Test.add_func("/format/discovery-announcement", test_format_discovery_announcement);
    return Test.run();
}
