// Two-pass scoring algorithm (FR-004, FR-015; research R-11).
// Canonical constraints: data-model.md → LetterState, Guess.evaluations.
//
// Pass 1 (green): exact-position matches; each consumed target occurrence is marked.
// Pass 2 (orange/red): for each remaining guess letter, match an unconsumed target
// occurrence (orange) else absent (red). This enforces "each target letter matched at
// most once" (FR-015) — surplus occurrences are red.
//
// Input: two normalized uppercase A-Z strings of equal length (see Word).
// Runs in O(n) with n <= 10 (plan.md performance goal: guess evaluation < 50 ms).
namespace Oxymot.Core {
    public enum LetterState {
        CORRECT_POSITION,  // green  — letter in target at same position
        WRONG_POSITION,    // orange — letter in target at a different position
        ABSENT;            // red    — letter not in target (or surplus occurrence)

        public string to_text() {
            switch (this) {
                case LetterState.CORRECT_POSITION: return "CORRECT_POSITION";
                case LetterState.WRONG_POSITION:   return "WRONG_POSITION";
                default:                           return "ABSENT";
            }
        }

        public string to_json() {
            switch (this) {
                case LetterState.CORRECT_POSITION: return "correct_position";
                case LetterState.WRONG_POSITION:   return "wrong_position";
                default:                           return "absent";
            }
        }
    }

    public errordomain ScoringError {
        LENGTH_MISMATCH
    }

    public static LetterState[] evaluate(string target, string guess) throws ScoringError {
        if (target.length != guess.length) {
            throw new ScoringError.LENGTH_MISMATCH(
                "target length %d != guess length %d".printf(target.length, guess.length));
        }
        int n = target.length;
        var result = new LetterState[n];
        var green = new bool[n];     // position matched exactly in pass 1
        var consumed = new bool[n];  // target occurrence already matched

        // Pass 1: exact-position matches (green) consume their target occurrence.
        for (int i = 0; i < n; i++) {
            if (guess[i] == target[i]) {
                green[i] = true;
                consumed[i] = true;
                result[i] = LetterState.CORRECT_POSITION;
            }
        }

        // Pass 2: for each non-green guess letter, consume an unmatched target
        // occurrence (orange) if one remains, else absent (red).
        for (int i = 0; i < n; i++) {
            if (green[i]) {
                continue;
            }
            bool matched = false;
            for (int j = 0; j < n; j++) {
                if (!consumed[j] && target[j] == guess[i]) {
                    consumed[j] = true;
                    matched = true;
                    break;
                }
            }
            result[i] = matched ? LetterState.WRONG_POSITION : LetterState.ABSENT;
        }

        return result;
    }
}
