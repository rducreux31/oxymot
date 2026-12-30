// test_app_flow — end-to-end navigation tests through OxymotApplication
// (feature 012, T012; spec FR-003…FR-007; data-model.md → Isolation Rules;
// contracts/gui-tests.md §3). Each scenario constructs a fresh, uniquely-named
// application (helpers TestApp1…TestApp10) so no state is shared between
// scenarios: fresh in-memory settings, fresh window, fresh quit-confirmation
// state. The deterministic target comes from the OXYMOT_DEBUG_TARGET seam
// (research R-04), set per scenario and unset afterwards.
//
// Driving notes (validated against GTK 4.22 / libadwaita 1.9):
// - After any action that swaps the window content (Play, dialog responses),
//   settle() lets the new content finish realizing; presenting UI while the
//   content is still realizing leaves libadwaita dialog hosts half-registered.
// - A window.close() nested inside a dialog signal emission is eaten by GTK's
//   close-request reentrancy guard; deliver_close() issues the close the
//   application handler requested, from outside the emission.
//
// Constitution V: failure messages never contain target words, letters, or
// guesses; dialog bodies that reveal the target are compared with plain
// assert() (expressions only), never printed.
using Oxymot.Core;
using Oxymot.Dict;
using Oxymot.I18n;
using Oxymot.UI;
using Oxymot.GuiTest;

// Test input, never logged at runtime (FR / 7 / MEDIUM curated word).
private const string TARGET = "ABRICOT";
private const string WRONG_GUESS = "TABLEAU"; // accepted, never wins vs TARGET

// Scenario setup: fresh in-memory settings (FR) + deterministic target.
static void scenario_setup() {
    fresh_settings(Language.FR);
    set_debug_target(TARGET);
}

static void scenario_teardown() {
    clear_debug_target();
}

static Adw.ApplicationWindow start_round(OxymotApplication app, out Gtk.Widget content) {
    var win = find_app_window(app);
    assert(win != null);
    content = app_content(win);
    assert(content is StartingPage);
    var play = find_button_by_label(content,
        Catalog.get_string(Language.FR, StringId.PLAY));
    assert(play != null);
    click(play);
    pump_main_loop(5000, "after play");
    settle(400, 5000, "post-play settle");
    content = app_content(win);
    assert(content is GamePage);
    return win;
}

static void win_round(GamePage page) {
    type_text(page, TARGET);
    press_enter(page);
    pump_main_loop(5000, "after winning guess");
    settle(400, 5000, "post-win settle");
}

// FR-003: starting page → Play → game page displayed.
static void test_navigation_play() {
    scenario_setup();
    var app = activate_app(new TestApp1());
    Gtk.Widget content;
    var win = start_round(app, out content);
    check(win != null, "app-flow/navigation-play", "window present", "no window");
    scenario_teardown();
}

// FR-007: win → end-of-round dialog reveals the target → Play again starts a
// new round on the game page.
static void test_win_play_again() {
    scenario_setup();
    var app = activate_app(new TestApp2());
    Gtk.Widget content;
    var win = start_round(app, out content);
    win_round((GamePage) content);

    var alert = find_presented_alert();
    check(alert != null, "app-flow/win-play-again",
          "end-of-round dialog presented after win", "no dialog found");
    assert(alert is EndRoundDialog);
    assert(alert.heading == Catalog.get_string(Language.FR, StringId.WIN_HEADING));
    assert(alert.body.contains(TARGET)); // target revealed on win

    emit_dialog_response(alert, "again");
    content = app_content(win);
    check(content is GamePage, "app-flow/win-play-again",
          "Play again shows a fresh game page", "content is %s".printf(content.get_type().name()));
    scenario_teardown();
}

// FR-007: win → Back to start returns to the home page.
static void test_win_back_to_start() {
    scenario_setup();
    var app = activate_app(new TestApp3());
    Gtk.Widget content;
    var win = start_round(app, out content);
    win_round((GamePage) content);

    var alert = find_presented_alert();
    assert(alert != null);
    emit_dialog_response(alert, "back");
    content = app_content(win);
    check(content is StartingPage, "app-flow/win-back-to-start",
          "Back to start shows the home page", "content is %s".printf(content.get_type().name()));
    scenario_teardown();
}

// FR-007: loss (8 wrong guesses) → end-of-round dialog reveals the target.
static void test_loss_reveals_target() {
    scenario_setup();
    var app = activate_app(new TestApp4());
    Gtk.Widget content;
    var win = start_round(app, out content);
    var page = (GamePage) content;

    for (int i = 0; i < Round.MAX_ATTEMPTS; i++) {
        type_text(page, WRONG_GUESS);
        press_enter(page);
    }
    pump_main_loop(5000, "after losing guesses");
    settle(400, 5000, "post-loss settle");

    var alert = find_presented_alert();
    check(alert != null, "app-flow/loss-reveals-target",
          "end-of-round dialog presented after loss", "no dialog found");
    assert(alert.heading == Catalog.get_string(Language.FR, StringId.LOSS_HEADING));
    assert(alert.body.contains(TARGET)); // target revealed on loss

    emit_dialog_response(alert, "back");
    content = app_content(win);
    assert(content is StartingPage);
    scenario_teardown();
}

// FR-006: abandon asks for confirmation; cancel leaves the round unchanged,
// confirm returns to the home page and never reveals the target.
static void test_abandon_cancel_confirm() {
    scenario_setup();
    var app = activate_app(new TestApp5());
    Gtk.Widget content;
    var win = start_round(app, out content);
    var page = (GamePage) content;

    var abandon = find_button_by_label(page,
        Catalog.get_string(Language.FR, StringId.ABANDON));
    assert(abandon != null);

    // Cancel: round unchanged.
    click(abandon);
    pump_main_loop(5000, "after abandon click");
    settle(400, 5000, "post-abandon-click settle");
    var alert = find_presented_alert();
    check(alert != null, "app-flow/abandon-cancel-confirm",
          "abandon confirmation dialog presented", "no dialog found");
    assert(alert is ConfirmDialog);
    assert(alert.heading == Catalog.get_string(Language.FR, StringId.ABANDON_CONFIRM_HEADING));
    emit_dialog_response(alert, "cancel");
    content = app_content(win);
    check(content is GamePage, "app-flow/abandon-cancel-confirm",
          "cancel leaves the round unchanged (game page still shown)",
          "content is %s".printf(content.get_type().name()));
    check(window_alive(win), "app-flow/abandon-cancel-confirm",
          "window still alive after cancel", "window closed");

    // Confirm: back to the home page, target never revealed.
    abandon = find_button_by_label(content,
        Catalog.get_string(Language.FR, StringId.ABANDON));
    click(abandon);
    pump_main_loop(5000, "after second abandon click");
    settle(400, 5000, "post-abandon-click-2 settle");
    alert = find_presented_alert();
    assert(alert != null);
    emit_dialog_response(alert, "confirm");
    content = app_content(win);
    check(content is StartingPage, "app-flow/abandon-cancel-confirm",
          "confirm returns to the home page", "content is %s".printf(content.get_type().name()));
    check(find_presented_alert() == null, "app-flow/abandon-cancel-confirm",
          "no end-of-round dialog (target never revealed) on abandon",
          "a dialog is still presented");
    scenario_teardown();
}

// FR-006: mid-round window close is intercepted by the quit confirmation;
// cancel continues the round unchanged.
static void test_close_cancel() {
    scenario_setup();
    var app = activate_app(new TestApp6());
    Gtk.Widget content;
    var win = start_round(app, out content);

    win.close();
    pump_main_loop(5000, "after close request");
    settle(400, 5000, "post-close settle");
    var alert = find_presented_alert();
    check(alert != null, "app-flow/close-cancel",
          "quit confirmation dialog presented on mid-round close", "no dialog found");
    assert(alert is ConfirmDialog);
    assert(alert.heading == Catalog.get_string(Language.FR, StringId.QUIT_CONFIRM_HEADING));
    check(window_alive(win), "app-flow/close-cancel",
          "window still alive while the dialog is open", "window closed");

    emit_dialog_response(alert, "cancel");
    check(window_alive(win), "app-flow/close-cancel",
          "window still alive after cancel", "window closed");
    content = app_content(win);
    check(content is GamePage, "app-flow/close-cancel",
          "round unchanged after cancel (game page still shown)",
          "content is %s".printf(content.get_type().name()));
    scenario_teardown();
}

// FR-006: mid-round window close → confirm exits the application (no new
// dialog, window destroyed).
static void test_close_confirm() {
    scenario_setup();
    var app = activate_app(new TestApp7());
    Gtk.Widget content;
    var win = start_round(app, out content);

    win.close();
    pump_main_loop(5000, "after close request");
    settle(400, 5000, "post-close settle");
    var alert = find_presented_alert();
    assert(alert != null);
    emit_dialog_response(alert, "confirm");
    // The app's confirmed handler requests window.close() from inside the
    // dialog emission; GTK's reentrancy guard eats that nested close, so the
    // test delivers it (see file header).
    deliver_close(win);
    check(!window_alive(win), "app-flow/close-confirm",
          "window destroyed after confirmed quit", "window still alive");
    check(find_presented_alert() == null, "app-flow/close-confirm",
          "no further dialog after confirmed quit", "a dialog is still presented");
    scenario_teardown();
}

// FR-006: quit from the starting page is immediate — no confirmation dialog.
static void test_starting_page_quit() {
    scenario_setup();
    var app = activate_app(new TestApp8());
    var win = find_app_window(app);
    assert(win != null);
    var content = app_content(win);
    assert(content is StartingPage);

    var quit = find_button_by_label(content,
        Catalog.get_string(Language.FR, StringId.QUIT));
    assert(quit != null);
    click(quit);
    pump_main_loop(5000, "after starting-page quit");
    settle(400, 5000, "post-quit settle");
    deliver_close(win);
    check(!window_alive(win), "app-flow/starting-page-quit",
          "window destroyed immediately on quit from the home page",
          "window still alive");
    check(find_presented_alert() == null, "app-flow/starting-page-quit",
          "no confirmation dialog on quit from the home page",
          "a dialog was presented");
    scenario_teardown();
}

// FR-007: quit from the end-of-round dialog exits immediately (round over,
// no confirmation).
static void test_end_dialog_quit() {
    scenario_setup();
    var app = activate_app(new TestApp9());
    Gtk.Widget content;
    var win = start_round(app, out content);
    win_round((GamePage) content);

    var alert = find_presented_alert();
    assert(alert != null);
    emit_dialog_response(alert, "quit");
    deliver_close(win);
    check(!window_alive(win), "app-flow/end-dialog-quit",
          "window destroyed on quit from the end-of-round dialog",
          "window still alive");
    scenario_teardown();
}

int main(string[] args) {
    Test.init(ref args);
    init_env();
    Test.add_func("/gui/app-flow/navigation-play", test_navigation_play);
    Test.add_func("/gui/app-flow/win-play-again", test_win_play_again);
    Test.add_func("/gui/app-flow/win-back-to-start", test_win_back_to_start);
    Test.add_func("/gui/app-flow/loss-reveals-target", test_loss_reveals_target);
    Test.add_func("/gui/app-flow/abandon-cancel-confirm", test_abandon_cancel_confirm);
    Test.add_func("/gui/app-flow/close-cancel", test_close_cancel);
    Test.add_func("/gui/app-flow/close-confirm", test_close_confirm);
    Test.add_func("/gui/app-flow/starting-page-quit", test_starting_page_quit);
    Test.add_func("/gui/app-flow/end-dialog-quit", test_end_dialog_quit);
    return Test.run();
}
