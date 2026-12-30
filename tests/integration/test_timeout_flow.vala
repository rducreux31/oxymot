// T084 — RED integration tests for the per-attempt timer (feature 005,
// constitution IV): full rounds played through the public Round API with the
// real bundled dictionary, mixing accepted guesses and
// Round.expire_current_attempt() calls. After every transition, each row's
// Round.attempt_state(row) is asserted against an independently computed
// expectation (FlowModel below), not against the core's own bookkeeping.
// Red-green: written BEFORE the implementation (T085/T087); constitution III
// requires user approval and a recorded RED run before implementing.

using Oxymot.Core;
using Oxymot.Dict;

static Dictionary dict_fr;
static CuratedDictionary curated_fr;

static Dictionary load_or_abort(Language lang) {
    try {
        return new Dictionary(lang);
    } catch (DictionaryError e) {
        GLib.error("dict load failed: %s", e.message);
    }
}

static CuratedDictionary load_curated_or_abort(Language lang) {
    try {
        return new CuratedDictionary(lang);
    } catch (DictionaryError e) {
        GLib.error("curated dict load failed: %s", e.message);
    }
}

static Round make_round(int length, bool help_enabled = false) {
    try {
        return new Round(Language.FR, length, DifficultyLevel.MEDIUM, curated_fr, dict_fr, help_enabled);
    } catch (RoundError e) {
        GLib.error("make_round(%d) threw: %s", length, e.message);
    }
}

static Round make_deterministic_round(string target, bool help_enabled = false) {
    try {
        return new Round.with_target(Language.FR, target.length, DifficultyLevel.MEDIUM,
                                      curated_fr, dict_fr, target, help_enabled);
    } catch (RoundError e) {
        GLib.error("make_deterministic_round(%s) threw: %s", target, e.message);
    }
}

// A valid dictionary word of `length` that is NOT the target (robust for any
// length); never wins, so scripted flows stay deterministic in outcome.
static string valid_not_target(Dictionary dict, int length, string target) {
    for (int attempt = 0; attempt < 200; attempt++) {
        try {
            string w = dict.pick_target(length);
            if (w != target) {
                return w;
            }
        } catch (DictionaryError e) {
            GLib.error("pick_target(%d) failed: %s", length, e.message);
        }
    }
    GLib.error("could not find a non-target word of length %d", length);
    return "";
}

// Independent expectation model (specs/005-attempt-timer/data-model.md →
// Round transitions): tracks what every row state, attempts_used, and status
// MUST be after each transition, computed without consulting the Round under
// test. PENDING is the AttemptState zero value, so a fresh array is all
// PENDING except row 0.
class FlowModel {
    public AttemptState[] states;
    public int current = 0;
    public int consumed = 0;
    public RoundStatus status = RoundStatus.IN_PROGRESS;

    public FlowModel() {
        states = new AttemptState[Round.MAX_ATTEMPTS];
        states[0] = AttemptState.ACTIVE;
    }

    public void accepted_guess(string word, string target) {
        states[current] = AttemptState.COMPLETED;
        consumed++;
        if (word == target) {
            status = RoundStatus.WON;
        } else if (consumed >= Round.MAX_ATTEMPTS) {
            status = RoundStatus.LOST;
        } else {
            current++;
            states[current] = AttemptState.ACTIVE;
        }
    }

    public void expired() {
        states[current] = AttemptState.EXPIRED;
        consumed++;
        if (consumed >= Round.MAX_ATTEMPTS) {
            status = RoundStatus.LOST;
        } else {
            current++;
            states[current] = AttemptState.ACTIVE;
        }
    }

    public void check(Round round, string context) {
        if (round.attempts_used != consumed) {
            GLib.error("%s: attempts_used expected %d, got %d",
                       context, consumed, round.attempts_used);
        }
        if (round.status != status) {
            GLib.error("%s: status expected %s, got %s",
                       context, status.to_string(), round.status.to_string());
        }
        for (int row = 0; row < Round.MAX_ATTEMPTS; row++) {
            if (round.attempt_state(row) != states[row]) {
                GLib.error("%s: row %d expected state %d, got %d",
                           context, row, (int) states[row], (int) round.attempt_state(row));
            }
        }
    }
}

static void do_guess(Round round, FlowModel model, string word, string context) {
    var res = round.submit_guess(word);
    if (!res.accepted) {
        GLib.error("%s: expected accepted guess %s (reason: %s)",
                   context, word, res.reason.to_message());
    }
    model.accepted_guess(word, round.target.letters);
    model.check(round, context);
}

static void do_expire(Round round, FlowModel model, string context) {
    if (!round.expire_current_attempt()) {
        GLib.error("%s: expected expire_current_attempt() to consume an attempt", context);
    }
    model.expired();
    model.check(round, context);
}

static void do_reject(Round round, FlowModel model, string word, string context) {
    var res = round.submit_guess(word);
    if (res.accepted) {
        GLib.error("%s: expected rejected guess %s", context, word);
    }
    // A rejection changes nothing: the model is not updated.
    model.check(round, context);
}

void test_flow_mixed_guesses_and_timeouts() {
    var round = make_round(7);
    var model = new FlowModel();
    model.check(round, "mixed start");
    string target = round.target.letters;

    // Rejections interleaved at the start change nothing.
    do_reject(round, model, "ZZZZZZZ", "mixed rejection not-in-dictionary");
    do_reject(round, model, "ABC", "mixed rejection wrong-length");

    // Eight consumed attempts alternating guesses and timeouts -> loss.
    for (int i = 0; i < Round.MAX_ATTEMPTS; i++) {
        if (i % 2 == 0) {
            do_guess(round, model, valid_not_target(dict_fr, 7, target),
                     "mixed guess %d".printf(i));
        } else {
            do_expire(round, model, "mixed expire %d".printf(i));
        }
    }
    assert(round.status == RoundStatus.LOST);
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, Round.MAX_ATTEMPTS);

    // Round over: further transitions are no-ops and change nothing.
    assert_false(round.expire_current_attempt());
    var extra = round.submit_guess(valid_not_target(dict_fr, 7, target));
    assert_false(extra.accepted);
    assert(extra.reason == RejectReason.ROUND_ENDED);
    model.check(round, "mixed after round end");
}

void test_flow_win_after_timeouts() {
    var round = make_deterministic_round("ABRICOT");
    var model = new FlowModel();
    do_expire(round, model, "win flow expire 1");
    do_expire(round, model, "win flow expire 2");
    do_guess(round, model, "ABRICOT", "win flow winning guess");
    assert(round.status == RoundStatus.WON);
    assert_cmpint(round.attempts_used, GLib.CompareOperator.EQ, 3);
    assert_false(round.expire_current_attempt());
    model.check(round, "win flow after end");
}

void test_flow_loss_by_repeated_timeouts() {
    var round = make_round(7);
    var model = new FlowModel();
    for (int i = 1; i <= Round.MAX_ATTEMPTS; i++) {
        do_expire(round, model, "timeout loss %d".printf(i));
        if (i < Round.MAX_ATTEMPTS) {
            assert(round.status == RoundStatus.IN_PROGRESS);
        }
    }
    assert(round.status == RoundStatus.LOST);
    assert_cmpint(round.guesses.length, GLib.CompareOperator.EQ, 0); // no guesses at all
    assert_false(round.expire_current_attempt());
    model.check(round, "timeout loss after end");
}

void test_flow_help_via_timeout_discovered() {
    var round = make_deterministic_round("ABRICOT", true);
    var model = new FlowModel();
    foreach (string word in new string[] {"BALLAST", "TABLEAU", "FROMAGE", "SOUHAIT"}) {
        do_guess(round, model, word, "help flow guess " + word);
    }
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, -1);
    // The timeout consumes the fifth attempt -> amended help trigger fires.
    do_expire(round, model, "help flow fifth consumed timeout");
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
    assert_true(round.is_discovered(round.help_position));
    assert_cmpstr(round.target.letters.substring(round.help_position, 1),
                  GLib.CompareOperator.EQ, "A");
    assert_cmpint(round.correctly_placed_count(), GLib.CompareOperator.EQ, 2); // green {6} + help {0}
    // Discovery persists for the rest of the round.
    do_expire(round, model, "help flow later timeout");
    assert_true(round.is_discovered(0));
    assert_cmpint(round.help_position, GLib.CompareOperator.EQ, 0);
}

void test_flow_without_timeouts_unchanged() {
    // Loss path: eight accepted guesses, no timeouts — identical behavior to
    // pre-feature rounds (constitution VI regression at integration level).
    var loss_round = make_round(7);
    var loss_model = new FlowModel();
    string target = loss_round.target.letters;
    for (int i = 1; i <= Round.MAX_ATTEMPTS; i++) {
        do_guess(loss_round, loss_model, valid_not_target(dict_fr, 7, target),
                 "no-timeout loss %d".printf(i));
    }
    assert(loss_round.status == RoundStatus.LOST);
    assert_cmpint(loss_round.guesses.length, GLib.CompareOperator.EQ, Round.MAX_ATTEMPTS);

    // Win path: first-try win.
    var win_round = make_round(7);
    var win_model = new FlowModel();
    do_guess(win_round, win_model, win_round.target.letters, "no-timeout win");
    assert(win_round.status == RoundStatus.WON);
    assert_cmpint(win_round.attempts_used, GLib.CompareOperator.EQ, 1);
    assert_cmpint(win_round.guesses.length, GLib.CompareOperator.EQ, 1);
}

void main(string[] args) {
    GLib.Test.init(ref args);
    dict_fr = load_or_abort(Language.FR);
    curated_fr = load_curated_or_abort(Language.FR);

    GLib.Test.add_func("/timeout-flow/mixed-guesses-and-timeouts", test_flow_mixed_guesses_and_timeouts);
    GLib.Test.add_func("/timeout-flow/win-after-timeouts", test_flow_win_after_timeouts);
    GLib.Test.add_func("/timeout-flow/loss-by-repeated-timeouts", test_flow_loss_by_repeated_timeouts);
    GLib.Test.add_func("/timeout-flow/help-via-timeout-discovered", test_flow_help_via_timeout_discovered);
    GLib.Test.add_func("/timeout-flow/without-timeouts-unchanged", test_flow_without_timeouts_unchanged);

    GLib.Test.run();
}
