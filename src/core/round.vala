// Round state machine (FR-005, FR-006, FR-011, FR-014; feature 008: FR-001…FR-004, FR-008, FR-011, FR-012).
// Canonical constraints: data-model.md → Round (fields + state transitions table),
// Guess.attempt_index.
//
// A Round is created with an injected CuratedDictionary (target source, format v2)
// and Dictionary (guess acceptance, format v1) — dependency injection so both are
// loaded once and shared across rounds. The constructor picks a random target from
// the curated (language, length, difficulty) cell (FR-011); submit_guess enforces
// V-G1 (length) and V-G2 (v1 acceptance dictionary, FR-008) BEFORE consuming an
// attempt — rejections consume no attempt (FR-011, FR-014).
using Oxymot.Dict;

namespace Oxymot.Core {
    public enum RoundStatus {
        IN_PROGRESS,
        WON,
        LOST,
        ABANDONED; // T051 (FR-007): player ended the round by decision; target stays hidden (FR-011)

        public string to_string() {
            switch (this) {
                case RoundStatus.WON:       return "WON";
                case RoundStatus.LOST:      return "LOST";
                case RoundStatus.ABANDONED: return "ABANDONED";
                default:                    return "IN_PROGRESS";
            }
        }
    }

    // Per-row attempt state (feature 005; data-model.md → AttemptState).
    // PENDING must stay the zero value: arrays are zero-initialized.
    public enum AttemptState {
        PENDING,
        ACTIVE,
        COMPLETED,
        EXPIRED;
    }

    public enum RejectReason {
        NONE,
        WRONG_LENGTH,
        NOT_IN_DICTIONARY,
        INVALID_CHARACTERS,
        ROUND_ENDED;

        // Human-readable message for the UI message area (contracts/ui.md GamePage).
        public string to_message() {
            switch (this) {
                case RejectReason.WRONG_LENGTH:       return "wrong length";
                case RejectReason.NOT_IN_DICTIONARY:  return "not in dictionary";
                case RejectReason.INVALID_CHARACTERS: return "invalid characters";
                case RejectReason.ROUND_ENDED:        return "round is over";
                default:                              return "";
            }
        }
    }

    public class Guess : GLib.Object {
        public Word word { get; private set; }
        public LetterState[] evaluations { get; private set; }
        public int attempt_index { get; private set; } // 1-based

        public Guess(Word w, LetterState[] e, int idx) {
            this.word = w;
            this.evaluations = e;
            this.attempt_index = idx;
        }
    }

    public class SubmitResult : GLib.Object {
        public bool accepted { get; private set; }
        public RejectReason reason { get; private set; }
        public Guess? guess { get; private set; }
        public RoundStatus status { get; private set; }

        public SubmitResult(bool accepted, RejectReason reason, Guess? guess, RoundStatus status) {
            this.accepted = accepted;
            this.reason = reason;
            this.guess = guess;
            this.status = status;
        }
    }

    public errordomain RoundError {
        INVALID_LENGTH,
        NO_TARGET,
        INVALID_TARGET
    }

    public class Round : GLib.Object {
        public const int MAX_ATTEMPTS = 8; // FR-005

        public Word target { get; private set; }
        public int word_length { get; private set; }
        public Oxymot.Dict.Language language { get; private set; }
        public DifficultyLevel difficulty { get; private set; } // Feature 008 (FR-001)
        public int attempts_used { get; private set; }
        public RoundStatus status { get; private set; }
        public bool help_enabled { get; private set; }
        public int help_position { get; private set; }

        // FR-012: definition of the target word, exposed from round start.
        public string target_definition { get; private set; }

        // Private backing field: Vala does not allow += on a public array property.
        private Guess[] _guesses;
        public Guess[] guesses {
            get { return _guesses; }
        }

        private Oxymot.Dict.Dictionary dictionary;        // v1 acceptance list (FR-008)
        private Oxymot.Dict.CuratedDictionary curated;    // v2 curated (target source)

        // Per-row attempt states (feature 005; data-model.md → Round). Size is
        // fixed at MAX_ATTEMPTS; row 0 starts ACTIVE, all others PENDING.
        private AttemptState[] _attempt_states;

        // Pick a random target from the curated (language, length, difficulty) cell.
        // The help preference and difficulty are captured once at construction.
        // DEBUG: OXYMOT_DEBUG_TARGET env var forces a specific target word.
        public Round(Oxymot.Dict.Language lang, int length, DifficultyLevel difficulty,
                     Oxymot.Dict.CuratedDictionary curated_dict,
                     Oxymot.Dict.Dictionary acceptance_dict,
                     bool help_enabled = false) throws RoundError {
            validate_round_length(length);
            initialize_round(lang, length, difficulty, curated_dict, acceptance_dict, help_enabled);
            try {
                string tw;
                string? debug_target = GLib.Environment.get_variable("OXYMOT_DEBUG_TARGET");
                if (debug_target != null && debug_target.length > 0) {
                    tw = Oxymot.Dict.normalize(debug_target);
                    if (!curated_dict.contains(tw)) {
                        throw new RoundError.NO_TARGET(
                            "Debug target '%s' not in curated dictionary".printf(tw));
                    }
                } else {
                    tw = curated_dict.pick_target(length, difficulty);
                }
                this.target = new Word(tw, lang);
                this.target_definition = curated_dict.definition_of(tw);
            } catch (GLib.Error e) {
                throw new RoundError.NO_TARGET(
                    "No target available for length %d, difficulty %s: %s".printf(
                        length, difficulty.to_string(), e.message));
            }
            log_round_start(lang, length, difficulty);
        }

        // Test-only deterministic library constructor; not a player interface.
        // Validates the target against the curated (language, length, difficulty) cell.
        public Round.with_target(Oxymot.Dict.Language lang, int length,
                                 DifficultyLevel difficulty,
                                 Oxymot.Dict.CuratedDictionary curated_dict,
                                 Oxymot.Dict.Dictionary acceptance_dict,
                                 string target_word,
                                 bool help_enabled = false) throws RoundError {
            validate_round_length(length);
            initialize_round(lang, length, difficulty, curated_dict, acceptance_dict, help_enabled);
            try {
                var candidate = new Word(target_word, lang);
                if (candidate.length != length) {
                    throw new RoundError.INVALID_TARGET(
                        "Deterministic target length must be %d, got %d".printf(
                            length, candidate.length));
                }
                // Feature 008: target must be a curated entry for (language, length, difficulty)
                if (!curated_dict.contains(candidate.letters)) {
                    throw new RoundError.INVALID_TARGET(
                        "Deterministic target is not in the curated dictionary");
                }
                if (curated_dict.tier_of(candidate.letters) != difficulty) {
                    throw new RoundError.INVALID_TARGET(
                        "Deterministic target tier %s does not match round difficulty %s".printf(
                            curated_dict.tier_of(candidate.letters).to_string(),
                            difficulty.to_string()));
                }
                this.target = candidate;
                this.target_definition = curated_dict.definition_of(candidate.letters);
            } catch (WordError e) {
                throw new RoundError.INVALID_TARGET(
                    "Invalid deterministic target: %s".printf(e.message));
            } catch (DictionaryError e) {
                throw new RoundError.INVALID_TARGET(
                    "Deterministic target lookup failed: %s".printf(e.message));
            }
            log_round_start(lang, length, difficulty);
        }

        private static void validate_round_length(int length) throws RoundError {
            if (!Word.is_valid_game_length(length)) {
                throw new RoundError.INVALID_LENGTH(
                    "Round word length must be %d-%d, got %d".printf(
                        Word.MIN_GAME_LENGTH, Word.MAX_GAME_LENGTH, length));
            }
        }

        private void initialize_round(Oxymot.Dict.Language lang, int length,
                                      DifficultyLevel difficulty,
                                      Oxymot.Dict.CuratedDictionary curated_dict,
                                      Oxymot.Dict.Dictionary acceptance_dict,
                                      bool help_enabled) {
            this.language = lang;
            this.word_length = length;
            this.difficulty = difficulty;
            this.curated = curated_dict;
            this.dictionary = acceptance_dict;
            this.help_enabled = help_enabled;
            this.help_position = -1;
            this.attempts_used = 0;
            this.status = RoundStatus.IN_PROGRESS;
            this.target_definition = "";
            this._guesses = new Guess[0];
            // Round start transition: row 0 ACTIVE, all other rows PENDING
            // (PENDING is the AttemptState zero value).
            this._attempt_states = new AttemptState[MAX_ATTEMPTS];
            this._attempt_states[0] = AttemptState.ACTIVE;
        }

        public SubmitResult submit_guess(string input) {
            // State machine: any submit when not IN_PROGRESS is rejected (no change).
            if (status != RoundStatus.IN_PROGRESS) {
                return new SubmitResult(false, RejectReason.ROUND_ENDED, null, status);
            }

            // Normalize + validate characters (V-W1). Invalid -> reject, no attempt.
            Word guess_word;
            try {
                guess_word = new Word(input, language);
            } catch (WordError e) {
                return new SubmitResult(false, RejectReason.INVALID_CHARACTERS, null, status);
            }

            // V-G1: length must match the round's word length (FR-014). No attempt.
            if (guess_word.length != word_length) {
                return new SubmitResult(false, RejectReason.WRONG_LENGTH, null, status);
            }

            // V-G2: must exist in the active dictionary (FR-011). No attempt.
            if (!dictionary.contains(guess_word.letters)) {
                return new SubmitResult(false, RejectReason.NOT_IN_DICTIONARY, null, status);
            }

            // Valid guess: evaluate and consume an attempt.
            LetterState[] evals;
            try {
                evals = evaluate(target.letters, guess_word.letters);
            } catch (ScoringError e) {
                // Lengths were checked equal above, so this is unreachable.
                return new SubmitResult(false, RejectReason.INVALID_CHARACTERS, null, status);
            }

            attempts_used++;
            _attempt_states[attempts_used - 1] = AttemptState.COMPLETED;
            var guess = new Guess(guess_word, evals, attempts_used);
            _guesses += guess;

            // Observability (T024): log each accepted guess (attempt index only —
            // never the word itself; no player-identifiable data).
            log_guess_accepted(attempts_used, word_length);

            // Win/loss transitions (FR-006).
            RoundStatus previous = status;
            if (guess_word.letters == target.letters) {
                status = RoundStatus.WON;
            } else if (attempts_used >= MAX_ATTEMPTS) {
                status = RoundStatus.LOST;
            }
            if (status != previous) {
                log_round_end(status.to_string(), attempts_used);
            }

            // Round invariant (data-model.md): while IN_PROGRESS, exactly one
            // row is ACTIVE and its 0-based index == attempts_used. The next
            // row activates only if the round continues (no ACTIVE row after
            // a win or a loss).
            if (status == RoundStatus.IN_PROGRESS) {
                _attempt_states[attempts_used] = AttemptState.ACTIVE;
            }

            // Help is evaluated only after scoring and win/loss transitions.
            maybe_reveal_help();

            return new SubmitResult(true, RejectReason.NONE, guess, status);
        }

        // Read-only query (feature 005; data-model.md → Round.attempt_state):
        // returns the row's attempt state; out-of-range rows return PENDING.
        // No side effects.
        public AttemptState attempt_state(int row) {
            if (row < 0 || row >= MAX_ATTEMPTS) {
                return AttemptState.PENDING;
            }
            return _attempt_states[row];
        }

        // Derived read-only query (feature 004; data-model.md → Round.is_discovered):
        // true when the position is in [0, word_length - 1] AND (green in at least
        // one accepted guess OR equals help_position when help_position >= 0).
        // No new stored state — derived from existing `guesses` and `help_position`.
        // Monotonic within a round (accepted guesses are append-only; help_position
        // is set at most once). Out-of-range returns false. No side effects (FR-009).
        public bool is_discovered(int position) {
            if (position < 0 || position >= word_length) {
                return false;
            }
            if (help_position >= 0 && position == help_position) {
                return true;
            }
            return is_green_in_any_guess(position);
        }

        // Number of discovered positions (feature 004 refactor): counts positions
        // where is_discovered(p) holds. Observable behavior unchanged — spec-003
        // FR-006/FR-007 thresholds still apply — but the count and the displayed
        // discovery row now share one rule instead of a duplicated private union.
        public int correctly_placed_count() {
            int count = 0;
            for (int p = 0; p < word_length; p++) {
                if (is_discovered(p)) {
                    count++;
                }
            }
            return count;
        }

        // Private guess-based helper kept for help eligibility in
        // maybe_reveal_help() (spec-003 FR-008: leftmost position not green in
        // any accepted guess). Deliberately NOT is_discovered(): help eligibility
        // must remain based on green-in-guesses only.
        private bool is_green_in_any_guess(int position) {
            foreach (Guess guess in _guesses) {
                if (guess.evaluations[position] == LetterState.CORRECT_POSITION) {
                    return true;
                }
            }
            return false;
        }

        private void maybe_reveal_help() {
            if (!help_enabled || status != RoundStatus.IN_PROGRESS ||
                attempts_used != MAX_ATTEMPTS - 3 || help_position != -1) {
                return;
            }
            if (2 * correctly_placed_count() >= word_length) {
                return;
            }

            // Eligibility is position-based: a duplicate letter green elsewhere
            // does not exclude this position. Select the leftmost eligible one.
            for (int position = 0; position < word_length; position++) {
                if (!is_green_in_any_guess(position)) {
                    help_position = position;
                    log_help_revealed(attempts_used, word_length);
                    return;
                }
            }
        }

        // T087 — Consume the current attempt by timeout (feature 005, US2;
        // data-model.md → Round transition "expire_current_attempt()").
        // Guard: only from IN_PROGRESS, otherwise a no-op returning false.
        // Effect: current row EXPIRED, attempts_used++, structured
        // attempt_expired log (attempt index and word length only); loss on
        // the last attempt, otherwise the next row becomes ACTIVE; the amended
        // help trigger (consumed attempts including timeouts) is evaluated
        // exactly as on the accepted-guess path. Returns true when an attempt
        // was consumed.
        public bool expire_current_attempt() {
            if (status != RoundStatus.IN_PROGRESS) {
                return false;
            }
            _attempt_states[attempts_used] = AttemptState.EXPIRED;
            attempts_used++;
            log_attempt_expired(attempts_used, word_length);
            if (attempts_used >= MAX_ATTEMPTS) {
                status = RoundStatus.LOST;
                log_round_end(status.to_string(), attempts_used);
            } else {
                _attempt_states[attempts_used] = AttemptState.ACTIVE;
            }
            maybe_reveal_help();
            return true;
        }

        // T051 — Abandon the round (FR-007, FR-009, FR-011; data-model.md →
        // Round.abandon()). Guard: only from IN_PROGRESS, otherwise a no-op
        // returning false. Effect: status = ABANDONED; attempts_used and guesses
        // untouched (no attempt consumed); structured round_end log emitted with
        // status ABANDONED. The target word is not exposed by any new API and
        // stays hidden (FR-011) — abandon is neither a win nor a loss.
        public bool abandon() {
            if (status != RoundStatus.IN_PROGRESS) {
                return false; // FR-009 guard: no-op outside IN_PROGRESS
            }
            status = RoundStatus.ABANDONED;
            log_round_end(RoundStatus.ABANDONED.to_string(), attempts_used);
            return true;
        }
    }
}
