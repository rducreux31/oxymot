// GamePage — the play screen (contracts/ui.md GamePage, FR-002…FR-005, FR-013).
// Renders an 8×N grid, accepts A-Z keyboard input (other keys ignored), Enter to
// validate, Backspace to delete, and colors each validated row green/orange/red.
// Above the grid sits the always-visible, read-only discovery row (feature 004):
// it shows each correctly placed letter as soon as it is found, accumulates them
// for the rest of the round, and displays the help letter in the same row.
// A thin renderer: all rules live in the injected Round (liboxymot-core).
using Oxymot.Core;

namespace Oxymot.UI {
    public class GamePage : Gtk.Box {
        public signal void round_ended(Round round);
        public signal void quit_requested();   // T044 (FR-002)
        public signal void abandon_requested(); // T053 (FR-006)

        private Round round;
        private Gtk.Grid grid;
        private Gtk.Grid discovery_grid;
        private Gtk.Label[] discovery_cells;
        private Gtk.Label message_label;
        private Gtk.Label attempts_label;
        private Gtk.Label countdown_label; // T086 (US1): per-attempt remaining time
        private Gtk.Label definition_label; // Feature 008 (FR-012): target definition
        private Gtk.Box button_row;       // T044: Quit (+ Abandon in T053) under the grid
        private Gtk.Button abandon_button; // T053: visible only while IN_PROGRESS (FR-009)
        private Gtk.Label[] cells; // row-major: cells[row * n + col]
        private int n;             // word length (columns)
        private string current_input = "";

        // T086 (US1; data-model.md → UI-state): 60-second budget per attempt,
        // decremented once per second by a GLib.timeout_add source. The current
        // row is DERIVED from round.attempts_used (single source of truth
        // shared with the core); the former current_row counter is removed.
        private const int ATTEMPT_SECONDS = 60;
        private int remaining_seconds = ATTEMPT_SECONDS;
        private uint timer_source_id = 0;

        public GamePage(Round round) {
            Object(orientation: Gtk.Orientation.VERTICAL, spacing: 12);
            this.round = round;
            this.n = round.word_length;
            halign = Gtk.Align.CENTER;
            valign = Gtk.Align.CENTER;
            margin_top = 18;
            margin_bottom = 18;
            margin_start = 12;
            margin_end = 12;
            set_focusable(true);

            // Attempts indicator (FR-005): "Attempt X/8", with the per-attempt
            // countdown label next to it (T086, US1; contracts/ui.md → GamePage
            // countdown). Visible while the round is IN_PROGRESS.
            var top_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12);
            top_row.halign = Gtk.Align.CENTER;
            attempts_label = new Gtk.Label("");
            attempts_label.add_css_class("oxymot-attempts");
            top_row.append(attempts_label);
            countdown_label = new Gtk.Label("");
            countdown_label.add_css_class("oxymot-timer");
            top_row.append(countdown_label);
            append(top_row);
            update_attempts_label();
            update_countdown_label();

            // Feature 008 (FR-012): definition of the target word, displayed
            // throughout the round — the clue from which the player deduces the word.
            // Original script preserved (accents, punctuation).
            definition_label = new Gtk.Label(round.target_definition);
            definition_label.add_css_class("oxymot-definition");
            definition_label.halign = Gtk.Align.CENTER;
            definition_label.justify = Gtk.Justification.CENTER;
            definition_label.wrap = true;
            definition_label.max_width_chars = 60;
            append(definition_label);

            // Discovery row directly above the guess grid (feature 004:
            // data-model.md → discovery-row). Always visible from construction
            // with empty cells; refreshed after each accepted guess. Shows the
            // target letter at each discovered position (player-found greens
            // and the help letter share this one row, uniform `correct` style).
            // Cells are non-focusable Gtk.Labels — read-only by construction.
            discovery_grid = new Gtk.Grid();
            discovery_grid.row_spacing = 4;
            discovery_grid.column_spacing = 4;
            discovery_grid.halign = Gtk.Align.CENTER;
            discovery_cells = new Gtk.Label[n];
            for (int col = 0; col < n; col++) {
                var label = new Gtk.Label("");
                label.add_css_class("cell");
                discovery_grid.attach(label, col, 0, 1, 1);
                discovery_cells[col] = label;
            }
            append(discovery_grid);
            update_discovery_row();

            // 8×N grid (FR-002).
            grid = new Gtk.Grid();
            grid.row_spacing = 4;
            grid.column_spacing = 4;
            grid.halign = Gtk.Align.CENTER;
            cells = new Gtk.Label[Round.MAX_ATTEMPTS * n];
            for (int row = 0; row < Round.MAX_ATTEMPTS; row++) {
                for (int col = 0; col < n; col++) {
                    var label = new Gtk.Label("");
                    label.add_css_class("cell");
                    grid.attach(label, col, row, 1, 1);
                    cells[row * n + col] = label;
                }
            }
            append(grid);

            // Message area for rejections (FR-011, FR-014).
            message_label = new Gtk.Label("");
            message_label.add_css_class("oxymot-message");
            append(message_label);

            // Button row under the grid (T044/T053; contracts/ui.md → GamePage).
            // Abandon is visible only while the round is IN_PROGRESS (FR-006,
            // FR-009); Quit is always available — the window close-request
            // handler applies the mid-round confirmation rule (T046).
            button_row = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12);
            button_row.halign = Gtk.Align.CENTER;
            abandon_button = new Gtk.Button.with_label("Abandon");
            abandon_button.add_css_class("pill");
            // Reclaim keyboard focus on the page so that cancelling the
            // confirmation dialog leaves the round fully playable (G-15/G-23):
            // the dialog returns focus to the widget focused before it opened.
            abandon_button.clicked.connect(() => { grab_focus(); abandon_requested(); });
            button_row.append(abandon_button);
            var quit_button = new Gtk.Button.with_label("Quit");
            quit_button.add_css_class("pill");
            quit_button.clicked.connect(() => { grab_focus(); quit_requested(); });
            button_row.append(quit_button);
            append(button_row);

            // Keyboard input (FR-003, FR-013): A-Z only, Enter validates, Backspace deletes.
            var keys = new Gtk.EventControllerKey();
            keys.key_pressed.connect(on_key_pressed);
            add_controller(keys);
            realize.connect(() => grab_focus());

            // T086 (US1): one-second countdown source. Removed on page destroy;
            // also self-stops on the first tick after the round leaves
            // IN_PROGRESS (covers win, loss, and abandon paths).
            timer_source_id = GLib.Timeout.add(1000, on_tick);
            destroy.connect(() => {
                if (timer_source_id != 0) {
                    GLib.Source.remove(timer_source_id);
                    timer_source_id = 0;
                }
            });
        }

        private void update_countdown_label() {
            countdown_label.set_text("Time left: %ds".printf(remaining_seconds));
        }

        // Budget reset (data-model.md → Remaining seconds): at construction,
        // after each accepted guess, and after each timeout. Rejected guesses
        // never call this (FR-010).
        private void reset_countdown() {
            remaining_seconds = ATTEMPT_SECONDS;
            update_countdown_label();
        }

        private bool on_tick() {
            if (round.status != RoundStatus.IN_PROGRESS) {
                // Round over: stop the source and hide the countdown.
                timer_source_id = 0;
                countdown_label.visible = false;
                return false;
            }
            if (remaining_seconds > 0) {
                remaining_seconds--;
                update_countdown_label();
                if (remaining_seconds == 0) {
                    on_attempt_timeout(); // T088 (US2): budget elapsed
                }
            }
            return true;
        }

        // T088 (US2; contracts/ui.md → GamePage timeout behavior): the
        // 60-second budget elapsed — consume the attempt via the core
        // transition, freeze any partial input on the expired row, and advance.
        private void on_attempt_timeout() {
            int row = round.attempts_used; // row being expired (derived)
            if (!round.expire_current_attempt()) {
                return; // round already over: nothing to consume
            }
            // Partial letters stay visible but frozen; the row cells are
            // tagged with the dimmed `expired` style (FR-007, FR-008). The
            // input lock is structural — input routes only to the current
            // row, which only moves forward — so no guard code is added
            // (constitution VII).
            for (int col = 0; col < n; col++) {
                cells[row * n + col].add_css_class("expired");
            }
            current_input = "";
            message_label.set_text("");
            reset_countdown(); // fresh budget for the next attempt
            update_attempts_label();
            update_discovery_row(); // the timeout may have revealed help
            if (round.status != RoundStatus.IN_PROGRESS) {
                // Last-attempt timeout: the round is lost; the end-of-round
                // dialog reveals the target exactly as with ordinary
                // attempt exhaustion (US3).
                abandon_button.visible = false;
                countdown_label.visible = false;
                round_ended(round);
            }
        }

        private void update_attempts_label() {
            int display = int.min(round.attempts_used + 1, Round.MAX_ATTEMPTS);
            attempts_label.set_text("Attempt %d/%d".printf(display, Round.MAX_ATTEMPTS));
        }

        // Refresh every discovery cell from the round (feature 004;
        // contracts/ui.md → GamePage discovery row). Called once at construction
        // and after each accepted guess. Idempotent: discovery is monotonic, so
        // letters are never removed once shown. Uniform `correct` style for both
        // player-found and help-revealed letters — no separate hint row exists.
        private void update_discovery_row() {
            for (int col = 0; col < n; col++) {
                if (round.is_discovered(col)) {
                    discovery_cells[col].set_text(round.target.letters.substring(col, 1));
                    discovery_cells[col].add_css_class("correct");
                } else {
                    discovery_cells[col].set_text("");
                    discovery_cells[col].remove_css_class("correct");
                }
            }
        }

        private static string state_to_css(LetterState s) {
            switch (s) {
                case LetterState.CORRECT_POSITION: return "correct";
                case LetterState.WRONG_POSITION:   return "wrong";
                default:                           return "absent";
            }
        }

        private void add_letter(string letter) {
            int row = round.attempts_used; // derived current row (T086)
            if (row >= Round.MAX_ATTEMPTS) return;
            if (current_input.length >= n) return; // row full
            current_input = current_input + letter;
            int col = current_input.length - 1;
            var cell = cells[row * n + col];
            cell.set_text(letter);
            cell.add_css_class("filled");
            message_label.set_text("");
        }

        private void delete_last() {
            if (current_input.length == 0) return;
            int row = round.attempts_used; // derived current row (T086)
            int col = current_input.length - 1;
            current_input = current_input.substring(0, current_input.length - 1);
            var cell = cells[row * n + col];
            cell.set_text("");
            cell.remove_css_class("filled");
        }

        private void submit_current() {
            if (current_input.length == 0) return; // empty input: nothing to validate
            int row = round.attempts_used; // row being submitted (derived, T086)
            var res = round.submit_guess(current_input);
            if (!res.accepted) {
                // Rejected: show reason, grid + counter + countdown unchanged
                // (FR-011, FR-014, FR-010).
                message_label.set_text(res.reason.to_message());
                return;
            }
            message_label.set_text("");
            // Color the validated row (FR-004, FR-015).
            Guess? g = res.guess;
            if (g != null) {
                for (int col = 0; col < n; col++) {
                    cells[row * n + col].add_css_class(state_to_css(g.evaluations[col]));
                }
            }
            current_input = "";
            reset_countdown(); // fresh budget for the next attempt (T086)
            update_attempts_label();
            update_discovery_row();
            if (round.status != RoundStatus.IN_PROGRESS) {
                // T053 (FR-009): no Abandon control once the round has ended.
                abandon_button.visible = false;
                countdown_label.visible = false;
                round_ended(round);
            }
        }

        private bool on_key_pressed(uint keyval, uint keycode, Gdk.ModifierType state) {
            if (round.status != RoundStatus.IN_PROGRESS) {
                return true; // round over: ignore further input
            }
            if (keyval == Gdk.Key.Return || keyval == Gdk.Key.KP_Enter) {
                submit_current();
                return true;
            }
            if (keyval == Gdk.Key.BackSpace) {
                delete_last();
                return true;
            }
            // A-Z only (FR-013); digits/symbols/other keys are ignored.
            unichar c = ((unichar) Gdk.keyval_to_unicode(keyval)).toupper();
            if (c >= (unichar)'A' && c <= (unichar)'Z') {
                add_letter(((char)c).to_string());
                return true;
            }
            return false;
        }
    }
}
