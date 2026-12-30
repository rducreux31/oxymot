// oxymot — GTK 4 / libadwaita application navigation shell.
// Thin renderer of liboxymot-core / liboxymot-dict / liboxymot-i18n
// (constitution I): no game rules live here — the UI only renders
// Round/Dictionary/Settings state and forwards input.
// Feature 010: all player-facing strings from the i18n catalog (FR-004…FR-006).
// Feature 012 (T002, research R-03): moved verbatim from main.vala so the UI
// layer can be built as the liboxymot-ui static library linked by both the
// oxymot executable and the GUI test executables (main.vala keeps only
// int main(), which would collide with the test executables' own main()).
using Oxymot.Core;
using Oxymot.Dict;
using Oxymot.I18n;

namespace Oxymot.UI {
    // Cell + layout styles (contracts/ui.md visual conventions). Colors use the
    // libadwaita palette with contrast in both light and dark themes; letters stay
    // visible so color is not the sole information carrier (FR-004).
    public const string APP_CSS = """
        .oxymot-title { font-size: 34px; font-weight: bold; letter-spacing: 6px; }
        .cell {
            min-width: 46px; min-height: 46px;
            font-size: 24px; font-weight: bold;
            border: 2px solid alpha(currentColor, 0.25);
            border-radius: 6px;
            margin: 2px; padding: 4px;
        }
        .cell.filled { border-color: alpha(currentColor, 0.65); }
        .cell.correct { background-color: #2e9e5b; color: #ffffff; border-color: #2e9e5b; }
        .cell.wrong   { background-color: #d9822b; color: #ffffff; border-color: #d9822b; }
        .cell.absent  { background-color: #c94f4f; color: #ffffff; border-color: #c94f4f; }
        .cell.expired { opacity: 0.55; } /* T088: frozen timeout row, dimmed but readable */
        .oxymot-message { color: #c94f4f; min-height: 1.6em; }
        .oxymot-attempts { font-weight: bold; }
        .oxymot-timer { font-weight: bold; min-width: 8.5em; }
        .oxymot-zone-label {
            font-size: 13px;
            font-weight: bold;
            color: alpha(currentColor, 0.55);
            text-transform: uppercase;
            letter-spacing: 1px;
            margin-top: 4px;
        }
        .oxymot-definition {
            font-style: italic;
            color: alpha(currentColor, 0.75);
            margin: 8px 0;
            padding: 8px 12px;
            border-left: 3px solid alpha(currentColor, 0.25);
        }
    """;

    public class OxymotApplication : Adw.Application {
        private Adw.ApplicationWindow? window = null;
        private Dictionary dict_fr;
        private Dictionary dict_en;
        private CuratedDictionary curated_fr;
        private CuratedDictionary curated_en;
        private Oxymot.Core.Settings? settings = null;
        // T046: navigation state for the quit-confirmation rule (data-model.md →
        // UI-layer state). Set in start_round, cleared when leaving the game page.
        private Round? current_round = null;
        // T046: set when the player confirms the mid-round quit dialog; the
        // confirmed close re-enters close-request and must then proceed (R-01).
        private bool quit_confirmed = false;

        public OxymotApplication() {
            Object(application_id: "org.oxymot.App",
                   flags: ApplicationFlags.DEFAULT_FLAGS);
        }

        construct {
            // Load the bundled dictionaries once at startup; shared across rounds.
            // Construction-site structured logging (dictionary.vala stays pure).
            try {
                dict_fr = new Dictionary(Language.FR);
                curated_fr = new CuratedDictionary(Language.FR);
                log_dictionary_loaded(Language.FR, dict_fr.total_count, curated_fr.total_count);
                dict_en = new Dictionary(Language.EN);
                curated_en = new CuratedDictionary(Language.EN);
                log_dictionary_loaded(Language.EN, dict_en.total_count, curated_en.total_count);
            } catch (DictionaryError e) {
                log_dictionary_error(Language.FR, e.message);
                GLib.error("Fatal: cannot load bundled dictionaries: %s", e.message);
            }
            // US2: persisted settings (language + word length). First-launch
            // OS-locale default is applied inside Settings (FR-007).
            try {
                settings = new Oxymot.Core.Settings();
            } catch (SettingsError e) {
                GLib.error("Fatal: cannot initialise settings: %s", e.message);
            }
        }

        protected override void activate() {
            if (window == null) {
                window = new Adw.ApplicationWindow(this);
                window.default_width = 520;
                window.default_height = 720;
                window.title = "Oxymot";
                // US1 (FR-001): explicit window icon, resolved from the icon
                // theme under the application ID (installed by data/meson.build).
                window.set_icon_name("org.oxymot.App");
                var provider = new Gtk.CssProvider();
                provider.load_from_string(APP_CSS);
                Gtk.StyleContext.add_provider_for_display(
                    Gdk.Display.get_default(), provider,
                    Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION);
                // T046 (FR-005, FR-010; research R-01): single choke point for all
                // quit paths — Quit controls and the window X both flow through
                // window.close() → close-request.
                window.close_request.connect(on_close_request);
                show_starting_page();
            }
            window.present();
        }

        // T046: intercept every window close. Mid-round (round IN_PROGRESS), show
        // the quit-variant ConfirmDialog and stop the close until confirmed;
        // cancel leaves the round unchanged. Otherwise close immediately. Every
        // allowed close emits the structured app_quit event (constitution V).
        private bool on_close_request() {
            bool round_active = current_round != null &&
                                current_round.status == RoundStatus.IN_PROGRESS;
            if (round_active && !quit_confirmed) {
                // Feature 010: strings from the catalog in the round's language.
                var lang = current_round.language;
                var dialog = new ConfirmDialog(
                    Catalog.get_string(lang, StringId.QUIT_CONFIRM_HEADING),
                    Catalog.get_string(lang, StringId.QUIT_CONFIRM_BODY),
                    Catalog.get_string(lang, StringId.QUIT),
                    Catalog.get_string(lang, StringId.CANCEL));
                dialog.confirmed.connect(() => {
                    quit_confirmed = true;
                    window.close(); // re-enters close-request; now allowed
                });
                dialog.present(window);
                return true; // stop the close until confirmed
            }
            log_app_quit(round_active);
            return false; // allow the close
        }

        private void show_starting_page() {
            current_round = null; // T046: leaving the game page
            var page = new StartingPage(settings);
            page.play.connect(() => start_round());
            page.quit_requested.connect(() => window.close()); // T043/T046 (FR-001)
            window.set_content(page);
        }

        // T030: read Settings at round creation. Settings are only mutable on the
        // StartingPage, so mid-round writes are impossible by construction (FR-008).
        private void start_round() {
            var lang = settings.language;
            var length = settings.word_length;
            var help_enabled = settings.help_enabled;
            var difficulty = settings.difficulty; // Feature 008 (FR-001)
            var dict = (lang == Language.FR) ? dict_fr : dict_en;
            var curated = (lang == Language.FR) ? curated_fr : curated_en;
            Round round;
            try {
                round = new Round(lang, length, difficulty, curated, dict, help_enabled);
            } catch (RoundError e) {
                GLib.error("Cannot start round: %s", e.message);
                return;
            }
            current_round = round; // T046: track for the quit-confirmation rule
            var page = new GamePage(round);
            page.round_ended.connect((r) => show_end_round(r));
            page.quit_requested.connect(() => window.close()); // T044/T046 (FR-002)
            // T054 (FR-006…FR-010; contracts/ui.md → navigation flow): abandon
            // asks for confirmation; on confirm the round ends as ABANDONED
            // (T051) and the starting page is shown; on cancel nothing changes.
            page.abandon_requested.connect(() => {
                // Feature 010: strings from the catalog in the round's language.
                var dialog = new ConfirmDialog(
                    Catalog.get_string(lang, StringId.ABANDON_CONFIRM_HEADING),
                    Catalog.get_string(lang, StringId.ABANDON_CONFIRM_BODY),
                    Catalog.get_string(lang, StringId.ABANDON),
                    Catalog.get_string(lang, StringId.CANCEL));
                dialog.confirmed.connect(() => {
                    if (current_round != null) {
                        current_round.abandon(); // T051 (FR-007)
                    }
                    show_starting_page(); // FR-008; clears current_round (T046)
                });
                dialog.present(window);
            });
            window.set_content(page);
        }

        private void show_end_round(Round round) {
            var dialog = new EndRoundDialog(round);
            dialog.play_again.connect(() => {
                dialog.close();
                start_round(); // new round, same settings (FR-012)
            });
            dialog.back_to_start.connect(() => {
                dialog.close();
                show_starting_page();
            });
            // T045/T046 (FR-003): immediate exit — the round has ended, so the
            // close-request handler finds no IN_PROGRESS round and closes at once.
            dialog.quit_requested.connect(() => window.close());
            dialog.present(window);
        }
    }
}
