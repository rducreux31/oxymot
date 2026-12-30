// Settings — player preferences persisted via GSettings (contracts/settings.md,
// FR-001, FR-007, FR-008).
//
// LAYERING NOTE: data-model.md places Settings in the UI layer, but the
// read/write + first-launch locale logic is GTK-free (GSettings is GIO). It lives
// here in liboxymot-core so it is independently testable headlessly (constitution I)
// and the UI stays a thin consumer. The mid-round mutation LOCK (FR-008) is a UI
// concern enforced by not exposing settings controls during a round.
//
// First launch: when no user value is stored for `language`, the OS-locale default
// (FR-007, English fallback) is applied once and persisted, so later launches are
// stable even if the OS locale changes.
using Oxymot.Dict;

namespace Oxymot.Core {
    public errordomain SettingsError {
        SCHEMA_NOT_FOUND
    }

    public class Settings : GLib.Object {
        public const string SCHEMA_ID = "org.oxymot";

        private GLib.Settings gsettings;

        public Settings() throws SettingsError {
            // Look the schema up explicitly so a missing schema is a clear,
            // catchable error rather than an abort inside GLib.Settings.
            var source = GLib.SettingsSchemaSource.get_default();
            if (source == null) {
                throw new SettingsError.SCHEMA_NOT_FOUND("No GSettings schema source available");
            }
            var schema = source.lookup(SCHEMA_ID, true);
            if (schema == null) {
                throw new SettingsError.SCHEMA_NOT_FOUND(
                    "GSettings schema '%s' not found (is it installed/compiled?)".printf(SCHEMA_ID));
            }
            gsettings = new GLib.Settings.full(schema, null, null);
            apply_first_launch_default();
        }

        // FR-007: on first launch (no stored user value), apply the OS-locale
        // default and persist it.
        private void apply_first_launch_default() {
            if (gsettings.get_user_value("language") == null) {
                gsettings.set_string("language",
                    language_to_code(language_from_os()));
            }
        }

        public Language language {
            get { return language_from_code(gsettings.get_string("language")); }
            set { gsettings.set_string("language", language_to_code(value)); }
        }

        public int word_length {
            get { return gsettings.get_int("word-length"); }
            set { gsettings.set_int("word-length", value); }
        }

        public bool help_enabled {
            get { return gsettings.get_boolean("help-enabled"); }
            set { gsettings.set_boolean("help-enabled", value); }
        }

        // Feature 008 (FR-001, FR-002): difficulty level, persisted via GSettings.
        // Default "medium" per contracts/settings.md. Unknown stored string → error.
        public DifficultyLevel difficulty {
            get {
                string s = gsettings.get_string("difficulty");
                try {
                    return difficulty_from_gsettings_string(s);
                } catch (DifficultyError e) {
                    // Schema <choices> prevents invalid values; this is defensive.
                    return DifficultyLevel.MEDIUM;
                }
            }
            set {
                gsettings.set_string("difficulty", difficulty_to_gsettings_string(value));
            }
        }

        // Set word_length only if it is a valid game length (7-10). Returns false
        // when rejected (the schema <range> also enforces this at the GSettings level).
        public bool try_set_word_length(int value) {
            if (!Word.is_valid_game_length(value)) {
                return false;
            }
            return gsettings.set_int("word-length", value);
        }

        // Clear all keys back to schema defaults (removes user values). Used by
        // tests to isolate cases that share the in-memory GSettings backend.
        public void reset_all() {
            gsettings.reset("language");
            gsettings.reset("word-length");
            gsettings.reset("help-enabled");
            gsettings.reset("difficulty");
        }
    }
}
