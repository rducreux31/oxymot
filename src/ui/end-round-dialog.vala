// EndRoundDialog — shown when a round ends (contracts/ui.md, FR-006).
// Win variant: congratulations + attempts used + target word.
// Loss variant: reveals the target word.
// Both offer "Play again" (new round, same settings), "Back to start", and
// "Quit" (T045, FR-003 — immediate exit, no confirmation; the round has ended).
// Abandoned variant (defensive, FR-011, R-08): the target word stays hidden.
// NOTE (user feedback 2026-12-30): definition NOT shown in end dialog — it was
// already visible during the round on the game page. Showing it again here
// would be redundant.
using Oxymot.Core;

namespace Oxymot.UI {
    public class EndRoundDialog : Adw.AlertDialog {
        public signal void play_again();
        public signal void back_to_start();
        public signal void quit_requested(); // T045 (FR-003)

        public EndRoundDialog(Round round) {
            Object();
            if (round.status == RoundStatus.WON) {
                set_heading("Congratulations!");
                set_body("You found the word in %d attempt%s.\n\n%s".printf(
                    round.attempts_used, round.attempts_used == 1 ? "" : "s",
                    round.target.letters));
            } else if (round.status == RoundStatus.LOST) {
                // Loss: reveal the target word (FR-006).
                set_heading("Game over");
                set_body("The word was %s.".printf(round.target.letters));
            } else {
                // ABANDONED (defensive, R-08): never reveal the target word
                // (FR-011).
                set_heading("Round abandoned");
                set_body("The round was abandoned. The word stays hidden.");
            }

            add_response("back", "Back to start");
            add_response("again", "Play again");
            add_response("quit", "Quit"); // T045 (FR-003)
            set_response_appearance("again", Adw.ResponseAppearance.SUGGESTED);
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
