// test_game_page — GUI tests for the play screen (feature 012, T010; spec
// FR-004, FR-005, FR-010; data-model.md → State Transitions Covered by the
// Suite). Page-level: GamePage is constructed with a deterministic Round
// (Round.with_target seam, research R-04) and driven via key-pressed emissions
// on its Gtk.EventControllerKey plus the countdown tick seam (research R-05).
//
// Constitution V: failure messages never contain target words, letters, or
// guesses. Letter/cell content is compared with plain assert() (GLib prints
// only the expression text on failure, never runtime values); check() is used
// only with structural descriptions.
using Oxymot.Core;
using Oxymot.Dict;
using Oxymot.I18n;
using Oxymot.UI;
using Oxymot.GuiTest;

static Dictionary dict_fr;
static CuratedDictionary curated_fr;

// Deterministic target for all scenarios: FR / 7 letters / MEDIUM tier.
// (Test input, like the existing integration suites; never logged at runtime.)
private const string TARGET = "ABRICOT";
// Accepted FR dictionary words that are not the target (verified against
// data/dictionaries/fr.txt): used for scripted guesses.
private const string GUESS_A = "BALLAST";  // greens position 6 vs TARGET
private const string GUESS_B = "TABLEAU"; // no greens vs TARGET
private const string GUESS_C = "FROMAGE"; // no greens vs TARGET

static void load_dicts() {
    try {
        dict_fr = new Dictionary(Language.FR);
        curated_fr = new CuratedDictionary(Language.FR);
    } catch (DictionaryError e) {
        GLib.error("dict load failed: %s", e.message);
    }
}

static Round make_round(bool help_enabled = false) {
    try {
        return new Round.with_target(Language.FR, 7, DifficultyLevel.MEDIUM,
                                      curated_fr, dict_fr, TARGET, help_enabled);
    } catch (RoundError e) {
        GLib.error("round failed: %s", e.message);
    }
}

static GamePage make_page(Round round, out Gtk.Window win) {
    var page = new GamePage(round);
    win = host(page);
    return page;
}

// T010: zone order — attempts/countdown row, discovery zone label, discovery
// row, definition zone label, definition, guess grid, message area, buttons.
static void test_zone_order() {
    var round = make_round();
    Gtk.Window win;
    var page = make_page(round, out win);

    var kids = direct_children(page);
    check(kids.length == 8, "game-page/zone-order",
          "8 direct children (top row, 2 zone labels, 2 grids, definition, message, buttons)",
          "found %d".printf(kids.length));
    assert(kids[0] is Gtk.Box);                    // attempts + countdown row
    assert(kids[1] is Gtk.Label);                  // discovery zone label
    assert(kids[2] is Gtk.Grid);                   // discovery row
    assert(kids[3] is Gtk.Label);                  // definition zone label
    assert(kids[4] is Gtk.Label);                  // definition text
    assert(kids[5] is Gtk.Grid);                   // 8×N guess grid
    assert(kids[6] is Gtk.Label);                  // message area
    assert(kids[7] is Gtk.Box);                    // button row

    var lang = Language.FR;
    assert(((Gtk.Label) kids[1]).label == Catalog.get_string(lang, StringId.DISCOVERED_LABEL));
    assert(((Gtk.Label) kids[3]).label == Catalog.get_string(lang, StringId.DEFINITION_LABEL));
    // Definition of the target shown from round start (FR-012 feature 008).
    assert(((Gtk.Label) kids[4]).label == round.target_definition);

    var attempts = find_label_by_css(page, "oxymot-attempts");
    var countdown = find_label_by_css(page, "oxymot-timer");
    assert(attempts != null && countdown != null);
    assert(attempts.label == Catalog.format_attempts(lang, 1, Round.MAX_ATTEMPTS));
    assert(countdown.label == Catalog.format_countdown(lang, 60));
    assert(countdown.visible);

    // Grids: first is the discovery row (n cells), second the 8×N guess grid.
    var grids = find_grids(page);
    check(grids.length == 2, "game-page/zone-order",
          "two grids (discovery row + guess grid)", "found %d".printf(grids.length));
    for (int col = 0; col < 7; col++) {
        assert(grid_cell(grids[0], col, 0) != null);
    }
    for (int row = 0; row < Round.MAX_ATTEMPTS; row++) {
        for (int col = 0; col < 7; col++) {
            assert(grid_cell(grids[1], col, row) != null);
        }
    }

    destroy_host(win);
}

// T010: letter input via emitted key-pressed, Enter submits, row coloring,
// discovery row update, attempts label, countdown reset (spec FR-004).
static void test_accepted_guess() {
    var round = make_round();
    Gtk.Window win;
    var page = make_page(round, out win);
    var lang = Language.FR;
    var grids = find_grids(page);
    var attempts = find_label_by_css(page, "oxymot-attempts");
    var countdown = find_label_by_css(page, "oxymot-timer");
    var message = find_label_by_css(page, "oxymot-message");

    type_text(page, GUESS_A);
    // Partial input renders in row 0 with the filled style.
    for (int col = 0; col < 7; col++) {
        var cell = grid_cell(grids[1], col, 0);
        assert(cell.label.length == 1);
        assert(cell.has_css_class("filled"));
    }
    assert(message.label == "");

    press_enter(page);
    assert(round.attempts_used == 1);
    assert(attempts.label == Catalog.format_attempts(lang, 2, Round.MAX_ATTEMPTS));
    assert(message.label == "");
    // Countdown reset to full budget after an accepted guess.
    assert(countdown.label == Catalog.format_countdown(lang, 60));

    // Row 0 colored per evaluation; GUESS_A greens position 6 vs TARGET.
    for (int col = 0; col < 7; col++) {
        var cell = grid_cell(grids[1], col, 0);
        assert(cell.has_css_class("correct") || cell.has_css_class("wrong")
               || cell.has_css_class("absent"));
    }
    assert(grid_cell(grids[1], 6, 0).has_css_class("correct"));

    // Discovery row updated: exactly the discovered positions show a letter
    // with the correct style, consistent with the round's public state.
    for (int col = 0; col < 7; col++) {
        var dcell = grid_cell(grids[0], col, 0);
        if (round.is_discovered(col)) {
            assert(dcell.label.length == 1);
            assert(dcell.has_css_class("correct"));
        } else {
            assert(dcell.label == "");
            assert(!dcell.has_css_class("correct"));
        }
    }
    assert(round.is_discovered(6));

    destroy_host(win);
}

// T010: rejected guesses show catalog messages without consuming attempts,
// without touching grid/counter/countdown (spec FR-004, FR-014).
static void test_rejected_guesses() {
    var round = make_round();
    Gtk.Window win;
    var page = make_page(round, out win);
    var lang = Language.FR;
    var attempts = find_label_by_css(page, "oxymot-attempts");
    var countdown = find_label_by_css(page, "oxymot-timer");
    var message = find_label_by_css(page, "oxymot-message");

    // Wrong length.
    type_text(page, "ABC");
    press_enter(page);
    assert(round.attempts_used == 0);
    assert(message.label == Catalog.get_string(lang, StringId.REJECT_WRONG_LENGTH));
    assert(attempts.label == Catalog.format_attempts(lang, 1, Round.MAX_ATTEMPTS));
    assert(countdown.label == Catalog.format_countdown(lang, 60));

    // Backspace edits the partial input (FR-003).
    press_backspace(page);
    press_backspace(page);
    press_backspace(page);
    var grids = find_grids(page);
    for (int col = 0; col < 7; col++) {
        assert(grid_cell(grids[1], col, 0).label == "");
    }

    // Not in dictionary (7 letters, absent from fr.txt).
    type_text(page, "ZZZZZZZ");
    press_enter(page);
    assert(round.attempts_used == 0);
    assert(message.label == Catalog.get_string(lang, StringId.REJECT_NOT_IN_DICTIONARY));
    assert(attempts.label == Catalog.format_attempts(lang, 1, Round.MAX_ATTEMPTS));

    // A rejected guess leaves the partial input in place; clearing it and
    // submitting a valid guess still works.
    for (int i = 0; i < 7; i++) {
        press_backspace(page);
    }
    type_text(page, GUESS_B);
    press_enter(page);
    assert(round.attempts_used == 1);
    assert(message.label == "");

    destroy_host(win);
}

// T010: countdown tick seam — one-second advance, then the 60-tick timeout:
// expired row styling, frozen partial input, next row active (spec FR-005,
// FR-010; contracts/gui-tests.md §1).
static void test_countdown_timeout() {
    var round = make_round();
    Gtk.Window win;
    var page = make_page(round, out win);
    var lang = Language.FR;
    var grids = find_grids(page);
    var attempts = find_label_by_css(page, "oxymot-attempts");
    var countdown = find_label_by_css(page, "oxymot-timer");
    var message = find_label_by_css(page, "oxymot-message");

    // Partial input on row 0 before the timeout.
    type_text(page, "AB");

    tick(page);
    assert(countdown.label == Catalog.format_countdown(lang, 59));

    tick_n(page, 59); // 60 ticks total → attempt expires
    assert(round.attempts_used == 1);
    assert(attempts.label == Catalog.format_attempts(lang, 2, Round.MAX_ATTEMPTS));
    // Fresh budget for the next attempt.
    assert(countdown.label == Catalog.format_countdown(lang, 60));
    assert(message.label == "");

    // Expired row: partial letters kept but frozen with the expired style.
    for (int col = 0; col < 7; col++) {
        assert(grid_cell(grids[1], col, 0).has_css_class("expired"));
    }
    assert(grid_cell(grids[1], 0, 0).label.length == 1);
    assert(grid_cell(grids[1], 1, 0).label.length == 1);

    // Next row is active: new input lands on row 1.
    type_text(page, "C");
    assert(grid_cell(grids[1], 0, 1).label.length == 1);
    assert(grid_cell(grids[1], 0, 1).has_css_class("filled"));

    destroy_host(win);
}

// T010: last-attempt timeout loses the round — end signal, abandon hidden,
// countdown hidden (data-model.md → State Transitions; spec FR-005/FR-007).
static void test_timeout_last_attempt_loss() {
    var round = make_round();
    Gtk.Window win;
    var page = make_page(round, out win);

    int ended = 0;
    page.round_ended.connect((r) => { ended++; });

    tick_n(page, 60 * Round.MAX_ATTEMPTS);
    assert(round.status == RoundStatus.LOST);
    assert(ended == 1);

    var abandon = find_button_by_css(page, "destructive-action");
    assert(abandon != null);
    assert(!abandon.visible);
    var countdown = find_label_by_css(page, "oxymot-timer");
    assert(!countdown.visible);

    destroy_host(win);
}

// T010: help letter reveal — after MAX_ATTEMPTS-3 consumed attempts with few
// greens, exactly one help letter appears in the discovery row (spec FR-005).
static void test_help_reveal() {
    var round = make_round(true); // help enabled
    Gtk.Window win;
    var page = make_page(round, out win);
    var grids = find_grids(page);

    // Five accepted guesses with at most one green → help triggers at
    // attempts_used == MAX_ATTEMPTS - 3 == 5 (core rule, asserted via the
    // round's public state and the discovery row rendering).
    string[] guesses = { GUESS_A, GUESS_B, GUESS_C, GUESS_B, GUESS_C };
    foreach (var g in guesses) {
        type_text(page, g);
        press_enter(page);
    }
    assert(round.attempts_used == 5);
    assert(round.help_position >= 0);

    // The discovery row shows a letter exactly at each discovered position,
    // including the help position.
    int letters = 0;
    for (int col = 0; col < 7; col++) {
        var dcell = grid_cell(grids[0], col, 0);
        if (round.is_discovered(col)) {
            assert(dcell.label.length == 1);
            assert(dcell.has_css_class("correct"));
            letters++;
        } else {
            assert(dcell.label == "");
        }
    }
    assert(letters == round.correctly_placed_count());
    assert(grid_cell(grids[0], round.help_position, 0).label.length == 1);

    destroy_host(win);
}

// T010: abandon button visible only while the round is in progress, with
// destructive-action styling; hidden when the round ends (spec FR-006/FR-009).
static void test_abandon_button_visibility() {
    var round = make_round();
    Gtk.Window win;
    var page = make_page(round, out win);

    int ended = 0;
    page.round_ended.connect((r) => { ended++; });

    var abandon = find_button_by_css(page, "destructive-action");
    assert(abandon != null);
    assert(abandon.visible);
    assert(abandon.label == Catalog.get_string(Language.FR, StringId.ABANDON));

    // Win the round → round_ended fires, abandon and countdown hide.
    type_text(page, TARGET);
    press_enter(page);
    assert(round.status == RoundStatus.WON);
    assert(ended == 1);
    assert(!abandon.visible);
    assert(!find_label_by_css(page, "oxymot-timer").visible);

    destroy_host(win);
}

int main(string[] args) {
    Test.init(ref args);
    init_env();
    load_dicts();
    Test.add_func("/gui/game-page/zone-order", test_zone_order);
    Test.add_func("/gui/game-page/accepted-guess", test_accepted_guess);
    Test.add_func("/gui/game-page/rejected-guesses", test_rejected_guesses);
    Test.add_func("/gui/game-page/countdown-timeout", test_countdown_timeout);
    Test.add_func("/gui/game-page/timeout-last-attempt-loss", test_timeout_last_attempt_loss);
    Test.add_func("/gui/game-page/help-reveal", test_help_reveal);
    Test.add_func("/gui/game-page/abandon-button-visibility", test_abandon_button_visibility);
    return Test.run();
}
