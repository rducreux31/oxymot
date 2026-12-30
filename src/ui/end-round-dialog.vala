// EndRoundDialog — shown when a round ends (contracts/ui.md, FR-006).
// Win variant: congratulations + attempts used + target word.
// Loss variant: reveals the target word.
// Both offer "Play again" (new round, same settings), "Back to start", and
// "Quit" (T045, FR-003 — immediate exit, no confirmation; the round has ended).
// Abandoned variant (defensive, FR-011, R-08): the target word stays hidden.
// Feature 010: all strings from the i18n catalog in the round's language
// (FR-004…FR-006), including singular/plural handling for the win body.
// NOTE (user feedback 2026-12-30): definition NOT shown in end dialog — it was
// already visible during the round on the game page. Showing it again here
// would be redundant.
using Oxymot.Core;
using Oxymot.Dict;
using Oxymot.I18n;

namespace Oxymot.UI {
    public class EndRoundDialog : Adw.AlertDialog {
        public signal void play_again();
        public signal void back_to_start();
        public signal void quit_requested(); // T045 (FR-003)

        public EndRoundDialog(Round round) {
            Object();
            var lang = round.language; // Feature 010 (FR-005): round's language
            if (round.status == RoundStatus.WON) {
                set_heading(Catalog.get_string(lang, StringId.WIN_HEADING));
                set_body(Catalog.format_win_body(lang, round.attempts_used,
                                                  round.target.letters));
            } else if (round.status == RoundStatus.LOST) {
                // Loss: reveal the target word (FR-006).
                set_heading(Catalog.get_string(lang, StringId.LOSS_HEADING));
                set_body(Catalog.format_loss_body(lang, round.target.letters));
            } else {
                // ABANDONED (defensive, R-08): never reveal the target word
                // (FR-011).
                set_heading(Catalog.get_string(lang, StringId.ABANDONED_HEADING));
                set_body(Catalog.get_string(lang, StringId.ABANDONED_BODY));
            }

            // Adw.AlertDialog displays responses in REVERSE order of add_response()
            // calls. To display [Play again] [Back to start] [Quit] left-to-right,
            // we add them in reverse: quit first, again last.
            add_response("quit", Catalog.get_string(lang, StringId.QUIT)); // T045 (FR-003)
            add_response("back", Catalog.get_string(lang, StringId.BACK_TO_START));
            add_response("again", Catalog.get_string(lang, StringId.PLAY_AGAIN));
            set_response_appearance("again", Adw.ResponseAppearance.SUGGESTED);
            set_response_appearance("quit", Adw.ResponseAppearance.DESTRUCTIVE);
            set_default_response("again");
            set_close_response("back");

            response.connect((id) => {
                if (id == "again") {
                    play_again();
                } else if (id == "quit") {
                    quit_requested();
                } else {
                    back_to_start();
                }
            });
        }
    }
}
