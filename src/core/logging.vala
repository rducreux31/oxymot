// Structured logging helper (constitution V — Observability).
// Uses GLib structured logging (g_log_variant) with an a{sv} field map so events
// are machine-parseable (journald-style). Log levels via GLib.LogLevelFlags.
//
// PRIVACY: no player-identifiable data is logged. Only round metadata (language,
// word length, attempt index, outcome, dictionary word counts) is emitted — never
// the target word, its letters, the revealed position, or the player's guesses
// (data-model.md → Round observability).
namespace Oxymot.Core {
    private const string LOG_DOMAIN = "oxymot";

    private static GLib.VariantBuilder new_fields() {
        return new GLib.VariantBuilder(new GLib.VariantType("a{sv}"));
    }

    // Emit one structured event. `fields` carries the event-specific key/values;
    // the MESSAGE field is added here so the default writer always has text.
    private static void emit(GLib.LogLevelFlags level, string message, GLib.VariantBuilder fields) {
        fields.add("{sv}", "MESSAGE", new GLib.Variant.string(message));
        GLib.log_variant(LOG_DOMAIN, level, fields.end());
    }

    // Round lifecycle (data-model.md → Round observability).
    // Feature 008 (R-09): difficulty level name added; no word/definition content.
    public static void log_round_start(Oxymot.Dict.Language lang, int length,
                                       Oxymot.Dict.DifficultyLevel difficulty) {
        var b = new_fields();
        b.add("{sv}", "LANGUAGE", new GLib.Variant.string(Oxymot.Dict.language_to_code(lang)));
        b.add("{sv}", "WORD_LENGTH", new GLib.Variant.int32(length));
        b.add("{sv}", "DIFFICULTY", new GLib.Variant.string(difficulty.to_string()));
        emit(GLib.LogLevelFlags.LEVEL_INFO, "round_start", b);
    }

    public static void log_guess_accepted(int attempt_index, int word_length) {
        var b = new_fields();
        b.add("{sv}", "ATTEMPT_INDEX", new GLib.Variant.int32(attempt_index));
        b.add("{sv}", "WORD_LENGTH", new GLib.Variant.int32(word_length));
        emit(GLib.LogLevelFlags.LEVEL_INFO, "guess_accepted", b);
    }

    // Attempt consumed by timeout (feature 005, T087; data-model.md →
    // Observability). Fields: attempt index (1-based row number) and word
    // length only — never target, letters, positions, guesses, or partial
    // input (constitution V).
    public static void log_attempt_expired(int attempt_index, int word_length) {
        var b = new_fields();
        b.add("{sv}", "ATTEMPT_INDEX", new GLib.Variant.int32(attempt_index));
        b.add("{sv}", "WORD_LENGTH", new GLib.Variant.int32(word_length));
        emit(GLib.LogLevelFlags.LEVEL_INFO, "attempt_expired", b);
    }

    public static void log_help_revealed(int attempts_used, int word_length) {
        var b = new_fields();
        b.add("{sv}", "ATTEMPTS_USED", new GLib.Variant.int32(attempts_used));
        b.add("{sv}", "WORD_LENGTH", new GLib.Variant.int32(word_length));
        emit(GLib.LogLevelFlags.LEVEL_INFO, "help_revealed", b);
    }

    // `status` is the RoundStatus name ("WON" / "LOST"); kept as a string so this
    // helper does not depend on round.vala.
    public static void log_round_end(string status, int attempts_used) {
        var b = new_fields();
        b.add("{sv}", "STATUS", new GLib.Variant.string(status));
        b.add("{sv}", "ATTEMPTS_USED", new GLib.Variant.int32(attempts_used));
        emit(GLib.LogLevelFlags.LEVEL_INFO, "round_end", b);
    }

    // Application exit (T046; data-model.md → Observability, research R-06).
    // Emitted by the UI layer (OxymotApplication) on every application exit.
    // ROUND_ACTIVE is true when a round was in progress at exit. Privacy: no
    // target word, no guesses, no player data.
    public static void log_app_quit(bool round_active) {
        var b = new_fields();
        b.add("{sv}", "ROUND_ACTIVE", new GLib.Variant.boolean(round_active));
        emit(GLib.LogLevelFlags.LEVEL_INFO, "app_quit", b);
    }

    // Dictionary loading (data-model.md → Dictionary loading rules / constitution V).
    // Feature 008 (R-09): reports acceptance-word and curated-entry counts separately.
    public static void log_dictionary_loaded(Oxymot.Dict.Language lang, int word_count,
                                             int curated_count = -1) {
        var b = new_fields();
        b.add("{sv}", "LANGUAGE", new GLib.Variant.string(Oxymot.Dict.language_to_code(lang)));
        b.add("{sv}", "WORD_COUNT", new GLib.Variant.int32(word_count));
        if (curated_count >= 0) {
            b.add("{sv}", "CURATED_COUNT", new GLib.Variant.int32(curated_count));
        }
        emit(GLib.LogLevelFlags.LEVEL_INFO, "dictionary_loaded", b);
    }

    // NOTE: LEVEL_CRITICAL (not LEVEL_ERROR) — GLib's LEVEL_ERROR is always fatal and
    // would abort the process inside the logger. The caller decides how to handle
    // the failure; the logger only records the event.
    public static void log_dictionary_error(Oxymot.Dict.Language lang, string error_message) {
        var b = new_fields();
        b.add("{sv}", "LANGUAGE", new GLib.Variant.string(Oxymot.Dict.language_to_code(lang)));
        b.add("{sv}", "ERROR", new GLib.Variant.string(error_message));
        emit(GLib.LogLevelFlags.LEVEL_CRITICAL, "dictionary_load_failed", b);
    }
}
