// test_i18n_ui — cross-cutting FR/EN player-facing string assertions for all
// pages and dialogs (feature 012, T013; spec FR-008). Expected values are
// derived from the i18n catalog (contracts/gui-tests.md §2), so this suite
// verifies that every player-facing string rendered by the UI comes from the
// catalog in the selected language.
using Oxymot.Core;
using Oxymot.Dict;
using Oxymot.I18n;
using Oxymot.UI;
using Oxymot.GuiTest;

static Dictionary dict_fr;
static CuratedDictionary curated_fr;

private const string TARGET = "ABRICOT"; // test input, never logged at runtime

static void load_dicts() {
    try {
        dict_fr = new Dictionary(Language.FR);
        curated_fr = new CuratedDictionary(Language.FR);
    } catch (DictionaryError e) {
        GLib.error("dict load failed: %s", e.message);
    }
}

static Round make_round() {
    try {
        return new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM,
                                      curated_fr, dict_fr, TARGET);
    } catch (RoundError e) {
        GLib.error("round failed: %s", e.message);
    }
}

static Gtk.Label? label_with_text(Gtk.Widget root, string text) {
    foreach (var w in find_widgets(root, typeof(Gtk.Label))) {
        var l = (Gtk.Label) w;
        if (l.label == text) {
            return l;
        }
    }
    return null;
}

// Starting page strings in both languages.
static void test_starting_page_strings(Language lang) {
    var settings = fresh_settings(lang);
    var page = new StartingPage(settings);
    var win = host(page);

    assert(label_with_text(page, Catalog.get_string(lang, StringId.LANGUAGE_LABEL)) != null);
    assert(label_with_text(page, Catalog.get_string(lang, StringId.WORD_LENGTH_LABEL)) != null);
    assert(label_with_text(page, Catalog.get_string(lang, StringId.DIFFICULTY_LABEL)) != null);

    var help = (Gtk.CheckButton) find_widgets(page, typeof(Gtk.CheckButton))[0];
    assert(help.label == Catalog.get_string(lang, StringId.HELP_CHECKBOX));

    var play = find_button_by_label(page, Catalog.get_string(lang, StringId.PLAY));
    var quit = find_button_by_label(page, Catalog.get_string(lang, StringId.QUIT));
    assert(play != null && quit != null);

    var diff_dropdown = (Gtk.DropDown) find_widgets(page, typeof(Gtk.DropDown))[1];
    var model = (Gtk.StringList) diff_dropdown.model;
    assert(model.get_string(0) == Catalog.get_string(lang, StringId.DIFFICULTY_EASY));
    assert(model.get_string(1) == Catalog.get_string(lang, StringId.DIFFICULTY_MEDIUM));
    assert(model.get_string(2) == Catalog.get_string(lang, StringId.DIFFICULTY_HARD));

    destroy_host(win);
}

static void test_starting_page_fr() {
    test_starting_page_strings(Language.FR);
}

static void test_starting_page_en() {
    test_starting_page_strings(Language.EN);
}

// Game page strings in both languages: zone labels, attempts/countdown
// formats, button labels, rejection messages.
static void test_game_page_strings(Language lang) {
    // The round is FR (dictionary constraint); the page renders in the
    // round's language, so build an EN round for the EN case.
    Round round;
    if (lang == Language.FR) {
        round = make_round();
    } else {
        try {
            var dict_en = new Dictionary(Language.EN);
            var curated_en = new CuratedDictionary(Language.EN);
            round = new Round.with_target(Language.EN, 7, DifficultyLevel.MEDIUM,
                                          curated_en, dict_en, "BALLAST");
        } catch (Error e) {
            GLib.error("EN round failed: %s", e.message);
        }
    }
    var page = new GamePage(round);
    var win = host(page);

    // Zone labels.
    assert(label_with_text(page, Catalog.get_string(lang, StringId.DISCOVERED_LABEL)) != null);
    assert(label_with_text(page, Catalog.get_string(lang, StringId.DEFINITION_LABEL)) != null);

    // Attempts + countdown formats.
    var attempts = find_label_by_css(page, "oxymot-attempts");
    var countdown = find_label_by_css(page, "oxymot-timer");
    assert(attempts.label == Catalog.format_attempts(lang, 1, Round.MAX_ATTEMPTS));
    assert(countdown.label == Catalog.format_countdown(lang, 60));

    // Button labels.
    var abandon = find_button_by_label(page, Catalog.get_string(lang, StringId.ABANDON));
    var quit = find_button_by_label(page, Catalog.get_string(lang, StringId.QUIT));
    assert(abandon != null && quit != null);

    // Rejection message in the round's language.
    type_text(page, "ABC");
    press_enter(page);
    var message = find_label_by_css(page, "oxymot-message");
    assert(message.label == Catalog.get_string(lang, StringId.REJECT_WRONG_LENGTH));

    destroy_host(win);
}

static void test_game_page_fr() {
    test_game_page_strings(Language.FR);
}

static void test_game_page_en() {
    test_game_page_strings(Language.EN);
}

// Dialog strings in both languages: confirmation dialogs and end-of-round
// variants (win / loss / abandoned).
static void test_dialog_strings(Language lang) {
    // Confirm dialog (quit variant).
    var confirm = new ConfirmDialog(
        Catalog.get_string(lang, StringId.QUIT_CONFIRM_HEADING),
        Catalog.get_string(lang, StringId.QUIT_CONFIRM_BODY),
        Catalog.get_string(lang, StringId.QUIT),
        Catalog.get_string(lang, StringId.CANCEL));
    assert(confirm.heading == Catalog.get_string(lang, StringId.QUIT_CONFIRM_HEADING));
    assert(confirm.body == Catalog.get_string(lang, StringId.QUIT_CONFIRM_BODY));
    assert(confirm.get_response_label("confirm") == Catalog.get_string(lang, StringId.QUIT));
    assert(confirm.get_response_label("cancel") == Catalog.get_string(lang, StringId.CANCEL));

    // Abandon variant.
    var abandon = new ConfirmDialog(
        Catalog.get_string(lang, StringId.ABANDON_CONFIRM_HEADING),
        Catalog.get_string(lang, StringId.ABANDON_CONFIRM_BODY),
        Catalog.get_string(lang, StringId.ABANDON),
        Catalog.get_string(lang, StringId.CANCEL));
    assert(abandon.heading == Catalog.get_string(lang, StringId.ABANDON_CONFIRM_HEADING));
    assert(abandon.get_response_label("confirm") == Catalog.get_string(lang, StringId.ABANDON));

    // End-of-round dialogs need a round in the dialog's language.
    Round round;
    string target;
    if (lang == Language.FR) {
        round = make_round();
        target = TARGET;
    } else {
        try {
            var dict_en = new Dictionary(Language.EN);
            var curated_en = new CuratedDictionary(Language.EN);
            round = new Round.with_target(Language.EN, 7, DifficultyLevel.MEDIUM,
                                          curated_en, dict_en, "BALLAST");
            target = "BALLAST";
        } catch (Error e) {
            GLib.error("EN round failed: %s", e.message);
        }
    }

    // Win variant.
    round.submit_guess(target);
    var win_dialog = new EndRoundDialog(round);
    assert(win_dialog.heading == Catalog.get_string(lang, StringId.WIN_HEADING));
    assert(win_dialog.body == Catalog.format_win_body(lang, round.attempts_used, target));
    assert(win_dialog.get_response_label("again") == Catalog.get_string(lang, StringId.PLAY_AGAIN));
    assert(win_dialog.get_response_label("back") == Catalog.get_string(lang, StringId.BACK_TO_START));
    assert(win_dialog.get_response_label("quit") == Catalog.get_string(lang, StringId.QUIT));

    // Loss variant.
    Round loss_round;
    if (lang == Language.FR) {
        loss_round = make_round();
    } else {
        try {
            var dict_en = new Dictionary(Language.EN);
            var curated_en = new CuratedDictionary(Language.EN);
            loss_round = new Round.with_target(Language.EN, 7, DifficultyLevel.MEDIUM,
                                               curated_en, dict_en, "BALLAST");
        } catch (Error e) {
            GLib.error("EN round failed: %s", e.message);
        }
    }
    for (int i = 0; i < Round.MAX_ATTEMPTS; i++) {
        loss_round.submit_guess("TABLEAU");
    }
    var loss_dialog = new EndRoundDialog(loss_round);
    assert(loss_dialog.heading == Catalog.get_string(lang, StringId.LOSS_HEADING));
    assert(loss_dialog.body == Catalog.format_loss_body(lang, target));

    // Abandoned variant: localized texts, target never revealed.
    Round ab_round;
    if (lang == Language.FR) {
        ab_round = make_round();
    } else {
        try {
            var dict_en = new Dictionary(Language.EN);
            var curated_en = new CuratedDictionary(Language.EN);
            ab_round = new Round.with_target(Language.EN, 7, DifficultyLevel.MEDIUM,
                                             curated_en, dict_en, "BALLAST");
        } catch (Error e) {
            GLib.error("EN round failed: %s", e.message);
        }
    }
    ab_round.abandon();
    var ab_dialog = new EndRoundDialog(ab_round);
    assert(ab_dialog.heading == Catalog.get_string(lang, StringId.ABANDONED_HEADING));
    assert(ab_dialog.body == Catalog.get_string(lang, StringId.ABANDONED_BODY));
    assert(!ab_dialog.body.contains(target));
}

static void test_dialogs_fr() {
    test_dialog_strings(Language.FR);
}

static void test_dialogs_en() {
    test_dialog_strings(Language.EN);
}

int main(string[] args) {
    Test.init(ref args);
    init_env();
    load_dicts();
    Test.add_func("/gui/i18n/starting-page-fr", test_starting_page_fr);
    Test.add_func("/gui/i18n/starting-page-en", test_starting_page_en);
    Test.add_func("/gui/i18n/game-page-fr", test_game_page_fr);
    Test.add_func("/gui/i18n/game-page-en", test_game_page_en);
    Test.add_func("/gui/i18n/dialogs-fr", test_dialogs_fr);
    Test.add_func("/gui/i18n/dialogs-en", test_dialogs_en);
    return Test.run();
}
