// test_dialogs — GUI tests for ConfirmDialog and EndRoundDialog (feature 012,
// T011; spec FR-006, FR-007, FR-008). Dialogs are constructed directly (not
// presented) and driven through their `response` signal — the exact signal a
// user clicking a dialog button produces — which fires the dialogs' public
// signals via their internal wiring.
//
// Constitution V: the abandon variant must never reveal the target; failure
// messages never print target material (plain assert() prints expressions
// only; check() carries structural descriptions only).
using Oxymot.Core;
using Oxymot.Dict;
using Oxymot.I18n;
using Oxymot.UI;
using Oxymot.GuiTest;

static Dictionary dict_fr;
static Dictionary dict_en;
static CuratedDictionary curated_fr;
static CuratedDictionary curated_en;

// Deterministic targets per language (test inputs, never logged at runtime):
// FR « ABRICOT » and EN « BALLAST », both 7 letters / MEDIUM tier.
private const string TARGET_FR = "ABRICOT";
private const string TARGET_EN = "BALLAST";

static void load_dicts() {
    try {
        dict_fr = new Dictionary(Language.FR);
        curated_fr = new CuratedDictionary(Language.FR);
        dict_en = new Dictionary(Language.EN);
        curated_en = new CuratedDictionary(Language.EN);
    } catch (DictionaryError e) {
        GLib.error("dict load failed: %s", e.message);
    }
}

static Round make_round(Language lang, RoundStatus end_status) {
    try {
        var curated = (lang == Language.FR) ? curated_fr : curated_en;
        var dict = (lang == Language.FR) ? dict_fr : dict_en;
        var target = (lang == Language.FR) ? TARGET_FR : TARGET_EN;
        var round = new Round.with_target(lang, 7, DifficultyLevel.MEDIUM,
                                          curated, dict, target);
        switch (end_status) {
            case RoundStatus.WON:
                round.submit_guess(target);
                break;
            case RoundStatus.LOST:
                for (int i = 0; i < Round.MAX_ATTEMPTS; i++) {
                    round.submit_guess("TABLEAU"); // accepted in both dictionaries
                }
                break;
            case RoundStatus.ABANDONED:
                round.abandon();
                break;
            default:
                break;
        }
        return round;
    } catch (RoundError e) {
        GLib.error("round failed: %s", e.message);
    }
}

// T011: ConfirmDialog texts and button signals, FR and EN (spec FR-006/FR-008).
static void test_confirm_dialog_fr() {
    var lang = Language.FR;
    var dialog = new ConfirmDialog(
        Catalog.get_string(lang, StringId.QUIT_CONFIRM_HEADING),
        Catalog.get_string(lang, StringId.QUIT_CONFIRM_BODY),
        Catalog.get_string(lang, StringId.QUIT),
        Catalog.get_string(lang, StringId.CANCEL));

    assert(dialog.heading == Catalog.get_string(lang, StringId.QUIT_CONFIRM_HEADING));
    assert(dialog.body == Catalog.get_string(lang, StringId.QUIT_CONFIRM_BODY));
    assert(dialog.get_response_label("confirm") == Catalog.get_string(lang, StringId.QUIT));
    assert(dialog.get_response_label("cancel") == Catalog.get_string(lang, StringId.CANCEL));
    // Destructive confirm appearance, cancel default and close response.
    assert(dialog.get_response_appearance("confirm") == Adw.ResponseAppearance.DESTRUCTIVE);
    assert(dialog.get_default_response() == "cancel");
    assert(dialog.get_close_response() == "cancel");

    int confirmed = 0;
    int cancelled = 0;
    dialog.confirmed.connect(() => { confirmed++; });
    dialog.cancelled.connect(() => { cancelled++; });

    emit_dialog_response(dialog, "confirm");
    assert(confirmed == 1 && cancelled == 0);
    emit_dialog_response(dialog, "cancel");
    assert(confirmed == 1 && cancelled == 1);
}

static void test_confirm_dialog_en() {
    var lang = Language.EN;
    var dialog = new ConfirmDialog(
        Catalog.get_string(lang, StringId.ABANDON_CONFIRM_HEADING),
        Catalog.get_string(lang, StringId.ABANDON_CONFIRM_BODY),
        Catalog.get_string(lang, StringId.ABANDON),
        Catalog.get_string(lang, StringId.CANCEL));

    assert(dialog.heading == Catalog.get_string(lang, StringId.ABANDON_CONFIRM_HEADING));
    assert(dialog.body == Catalog.get_string(lang, StringId.ABANDON_CONFIRM_BODY));
    assert(dialog.get_response_label("confirm") == Catalog.get_string(lang, StringId.ABANDON));
    assert(dialog.get_response_label("cancel") == Catalog.get_string(lang, StringId.CANCEL));

    int cancelled = 0;
    dialog.cancelled.connect(() => { cancelled++; });
    emit_dialog_response(dialog, "cancel");
    assert(cancelled == 1);
}

// T011: end-of-round dialog reveals target + definition context on win and
// loss, in FR and EN (spec FR-007, FR-008).
static void test_end_round_win_fr() {
    var lang = Language.FR;
    var round = make_round(lang, RoundStatus.WON);
    var dialog = new EndRoundDialog(round);

    assert(dialog.heading == Catalog.get_string(lang, StringId.WIN_HEADING));
    assert(dialog.body == Catalog.format_win_body(lang, round.attempts_used, (lang == Language.FR) ? TARGET_FR : TARGET_EN));
    assert(dialog.get_response_label("again") == Catalog.get_string(lang, StringId.PLAY_AGAIN));
    assert(dialog.get_response_label("back") == Catalog.get_string(lang, StringId.BACK_TO_START));
    assert(dialog.get_response_label("quit") == Catalog.get_string(lang, StringId.QUIT));
}

static void test_end_round_loss_fr() {
    var lang = Language.FR;
    var round = make_round(lang, RoundStatus.LOST);
    var dialog = new EndRoundDialog(round);

    assert(dialog.heading == Catalog.get_string(lang, StringId.LOSS_HEADING));
    assert(dialog.body == Catalog.format_loss_body(lang, (lang == Language.FR) ? TARGET_FR : TARGET_EN));
}

static void test_end_round_win_en() {
    var lang = Language.EN;
    var round = make_round(lang, RoundStatus.WON);
    var dialog = new EndRoundDialog(round);

    assert(dialog.heading == Catalog.get_string(lang, StringId.WIN_HEADING));
    assert(dialog.body == Catalog.format_win_body(lang, round.attempts_used, (lang == Language.FR) ? TARGET_FR : TARGET_EN));
    assert(dialog.get_response_label("again") == Catalog.get_string(lang, StringId.PLAY_AGAIN));
}

static void test_end_round_loss_en() {
    var lang = Language.EN;
    var round = make_round(lang, RoundStatus.LOST);
    var dialog = new EndRoundDialog(round);

    assert(dialog.heading == Catalog.get_string(lang, StringId.LOSS_HEADING));
    assert(dialog.body == Catalog.format_loss_body(lang, (lang == Language.FR) ? TARGET_FR : TARGET_EN));
}

// T011: the abandon path never reveals the target (spec FR-006; constitution V).
static void test_end_round_abandoned_never_reveals() {
    var lang = Language.FR;
    var round = make_round(lang, RoundStatus.ABANDONED);
    var dialog = new EndRoundDialog(round);

    assert(dialog.heading == Catalog.get_string(lang, StringId.ABANDONED_HEADING));
    assert(dialog.body == Catalog.get_string(lang, StringId.ABANDONED_BODY));
    // The target word must not appear anywhere in the dialog texts.
    assert(!dialog.body.contains(TARGET_FR));
    assert(!dialog.heading.contains(TARGET_FR));
    assert(!dialog.get_response_label("again").contains(TARGET_FR));
    assert(!dialog.get_response_label("back").contains(TARGET_FR));
    assert(!dialog.get_response_label("quit").contains(TARGET_FR));
}

// T011: end-of-round button signals (play again / back to start / quit).
static void test_end_round_signals() {
    var round = make_round(Language.FR, RoundStatus.WON);
    var dialog = new EndRoundDialog(round);

    int again = 0;
    int back = 0;
    int quit = 0;
    dialog.play_again.connect(() => { again++; });
    dialog.back_to_start.connect(() => { back++; });
    dialog.quit_requested.connect(() => { quit++; });

    emit_dialog_response(dialog, "again");
    assert(again == 1 && back == 0 && quit == 0);
    emit_dialog_response(dialog, "back");
    assert(again == 1 && back == 1 && quit == 0);
    emit_dialog_response(dialog, "quit");
    assert(again == 1 && back == 1 && quit == 1);
}

int main(string[] args) {
    Test.init(ref args);
    init_env();
    load_dicts();
    Test.add_func("/gui/dialogs/confirm-fr", test_confirm_dialog_fr);
    Test.add_func("/gui/dialogs/confirm-en", test_confirm_dialog_en);
    Test.add_func("/gui/dialogs/end-round-win-fr", test_end_round_win_fr);
    Test.add_func("/gui/dialogs/end-round-loss-fr", test_end_round_loss_fr);
    Test.add_func("/gui/dialogs/end-round-win-en", test_end_round_win_en);
    Test.add_func("/gui/dialogs/end-round-loss-en", test_end_round_loss_en);
    Test.add_func("/gui/dialogs/end-round-abandoned-never-reveals",
                  test_end_round_abandoned_never_reveals);
    Test.add_func("/gui/dialogs/end-round-signals", test_end_round_signals);
    return Test.run();
}
