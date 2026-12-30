// test_starting_page — GUI tests for the home page (feature 012, T009; spec
// FR-003, FR-008; contracts/gui-tests.md §2). Page-level: the StartingPage is
// constructed directly with an in-memory Settings and driven through the same
// signals production input produces (property sets for selectors, clicked()
// for buttons). Observation is by widget-tree traversal only.
//
// Constitution V: failure messages never contain target words, letters, or
// guesses — this suite asserts on settings values and catalog strings only.
using Oxymot.Core;
using Oxymot.Dict;
using Oxymot.I18n;
using Oxymot.UI;
using Oxymot.GuiTest;

// T009: language/difficulty/word-length/help controls persist to Settings on
// change (spec FR-003; contracts/gui-tests.md §1: property sets drive the
// production notify handlers).
static void test_controls_persist() {
    var settings = fresh_settings(Language.FR);
    var page = new StartingPage(settings);
    var win = host(page);

    var dropdowns = find_widgets(page, typeof(Gtk.DropDown));
    check(dropdowns.length == 2, "starting-page/controls-persist",
          "two dropdowns (language, difficulty)", "found %d".printf(dropdowns.length));
    var spins = find_widgets(page, typeof(Gtk.SpinButton));
    check(spins.length == 1, "starting-page/controls-persist",
          "one word-length spin button", "found %d".printf(spins.length));
    var checks = find_widgets(page, typeof(Gtk.CheckButton));
    check(checks.length == 1, "starting-page/controls-persist",
          "one help checkbox", "found %d".printf(checks.length));

    // Language dropdown: index 0 = Français, 1 = English (endonyms).
    var lang_dropdown = (Gtk.DropDown) dropdowns[0];
    check(lang_dropdown.selected == 0u, "starting-page/controls-persist",
          "initial language selection FR (index 0)",
          "index %u".printf(lang_dropdown.selected));
    lang_dropdown.selected = 1u;
    check(settings.language == Language.EN, "starting-page/controls-persist",
          "language persisted EN after selecting index 1",
          "settings language is %s".printf(settings.language == Language.FR ? "FR" : "EN"));

    // Live retranslation on language change (feature 010 FR-005).
    var play_en = find_button_by_label(page, Catalog.get_string(Language.EN, StringId.PLAY));
    check(play_en != null, "starting-page/controls-persist",
          "Play button retranslated to English after language change",
          "no button with the English Play label");

    // Word-length spin button persists on change.
    var spin = (Gtk.SpinButton) spins[0];
    spin.value = 9;
    check(settings.word_length == 9, "starting-page/controls-persist",
          "word length persisted 9", "settings word length is %d".printf(settings.word_length));

    // Difficulty dropdown persists on change (feature 008).
    var diff_dropdown = (Gtk.DropDown) dropdowns[1];
    diff_dropdown.selected = 0u; // Easy
    check(settings.difficulty == DifficultyLevel.EASY, "starting-page/controls-persist",
          "difficulty persisted EASY after selecting index 0",
          "settings difficulty is %s".printf(settings.difficulty.to_string()));
    diff_dropdown.selected = 2u; // Hard
    check(settings.difficulty == DifficultyLevel.HARD, "starting-page/controls-persist",
          "difficulty persisted HARD after selecting index 2",
          "settings difficulty is %s".printf(settings.difficulty.to_string()));

    // Help checkbox persists on toggle (opt-in).
    var help = (Gtk.CheckButton) checks[0];
    check(!settings.help_enabled, "starting-page/controls-persist",
          "help disabled by default", "settings help_enabled is true");
    help.active = true;
    check(settings.help_enabled, "starting-page/controls-persist",
          "help persisted enabled after toggle", "settings help_enabled is false");

    destroy_host(win);
}

// T009: Play and Quit buttons emit their public signals.
static void test_play_quit_signals() {
    var settings = fresh_settings(Language.FR);
    var page = new StartingPage(settings);
    var win = host(page);

    int play_count = 0;
    int quit_count = 0;
    page.play.connect(() => { play_count++; });
    page.quit_requested.connect(() => { quit_count++; });

    var play = find_button_by_label(page, Catalog.get_string(Language.FR, StringId.PLAY));
    var quit = find_button_by_label(page, Catalog.get_string(Language.FR, StringId.QUIT));
    check(play != null && quit != null, "starting-page/play-quit-signals",
          "Play and Quit buttons found by their FR labels", "missing button");

    click(play);
    check(play_count == 1, "starting-page/play-quit-signals",
          "play signal emitted once after Play click", "play count is %d".printf(play_count));
    check(quit_count == 0, "starting-page/play-quit-signals",
          "quit not emitted by Play click", "quit count is %d".printf(quit_count));

    click(quit);
    check(quit_count == 1, "starting-page/play-quit-signals",
          "quit_requested emitted once after Quit click", "quit count is %d".printf(quit_count));

    destroy_host(win);
}

// T009: zone labels and logo render; FR player-facing strings (spec FR-008).
// Expected values come from the i18n catalog (contract §2), not hardcoded.
static void test_fr_labels_and_logo() {
    var settings = fresh_settings(Language.FR);
    var page = new StartingPage(settings);
    var win = host(page);
    var lang = Language.FR;

    // Logo: the bundled picture renders (resources are linked into the test
    // executable); the OXYMOT text label is only a fallback.
    var pictures = find_widgets(page, typeof(Gtk.Picture));
    check(pictures.length == 1, "starting-page/fr-labels-and-logo",
          "logo picture rendered from the bundled resource",
          "found %d pictures".printf(pictures.length));

    // Zone labels next to each control, from the catalog.
    assert(label_with_text(page, Catalog.get_string(lang, StringId.LANGUAGE_LABEL)) != null);
    assert(label_with_text(page, Catalog.get_string(lang, StringId.WORD_LENGTH_LABEL)) != null);
    assert(label_with_text(page, Catalog.get_string(lang, StringId.DIFFICULTY_LABEL)) != null);

    var help = (Gtk.CheckButton) find_widgets(page, typeof(Gtk.CheckButton))[0];
    assert(help.label == Catalog.get_string(lang, StringId.HELP_CHECKBOX));

    assert(find_button_by_label(page, Catalog.get_string(lang, StringId.PLAY)) != null);
    assert(find_button_by_label(page, Catalog.get_string(lang, StringId.QUIT)) != null);

    // Difficulty dropdown items are localized (Facile/Moyen/Difficile).
    var diff_dropdown = (Gtk.DropDown) find_widgets(page, typeof(Gtk.DropDown))[1];
    var model = (Gtk.StringList) diff_dropdown.model;
    assert(model.get_string(0) == Catalog.get_string(lang, StringId.DIFFICULTY_EASY));
    assert(model.get_string(1) == Catalog.get_string(lang, StringId.DIFFICULTY_MEDIUM));
    assert(model.get_string(2) == Catalog.get_string(lang, StringId.DIFFICULTY_HARD));

    destroy_host(win);
}

// T009: EN player-facing strings (spec FR-008).
static void test_en_labels() {
    var settings = fresh_settings(Language.EN);
    var page = new StartingPage(settings);
    var win = host(page);
    var lang = Language.EN;

    assert(label_with_text(page, Catalog.get_string(lang, StringId.LANGUAGE_LABEL)) != null);
    assert(label_with_text(page, Catalog.get_string(lang, StringId.WORD_LENGTH_LABEL)) != null);
    assert(label_with_text(page, Catalog.get_string(lang, StringId.DIFFICULTY_LABEL)) != null);

    var help = (Gtk.CheckButton) find_widgets(page, typeof(Gtk.CheckButton))[0];
    assert(help.label == Catalog.get_string(lang, StringId.HELP_CHECKBOX));

    assert(find_button_by_label(page, Catalog.get_string(lang, StringId.PLAY)) != null);
    assert(find_button_by_label(page, Catalog.get_string(lang, StringId.QUIT)) != null);

    var diff_dropdown = (Gtk.DropDown) find_widgets(page, typeof(Gtk.DropDown))[1];
    var model = (Gtk.StringList) diff_dropdown.model;
    assert(model.get_string(0) == Catalog.get_string(lang, StringId.DIFFICULTY_EASY));
    assert(model.get_string(1) == Catalog.get_string(lang, StringId.DIFFICULTY_MEDIUM));
    assert(model.get_string(2) == Catalog.get_string(lang, StringId.DIFFICULTY_HARD));

    // Initial selection follows the persisted language (EN → index 1).
    var lang_dropdown = (Gtk.DropDown) find_widgets(page, typeof(Gtk.DropDown))[0];
    assert(lang_dropdown.selected == 1u);

    destroy_host(win);
}

// Helper: first Gtk.Label descendant whose text matches, or null.
static Gtk.Label? label_with_text(Gtk.Widget root, string text) {
    foreach (var w in find_widgets(root, typeof(Gtk.Label))) {
        var l = (Gtk.Label) w;
        if (l.label == text) {
            return l;
        }
    }
    return null;
}

int main(string[] args) {
    Test.init(ref args);
    init_env();
    Test.add_func("/gui/starting-page/controls-persist", test_controls_persist);
    Test.add_func("/gui/starting-page/play-quit-signals", test_play_quit_signals);
    Test.add_func("/gui/starting-page/fr-labels-and-logo", test_fr_labels_and_logo);
    Test.add_func("/gui/starting-page/en-labels", test_en_labels);
    return Test.run();
}
