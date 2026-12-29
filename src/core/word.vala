// Word entity — a target or guess word in normalized form.
// Canonical constraints: data-model.md → Word.letters, Word.length.
//   V-W1: only characters A-Z after normalization (FR-013).
//   V-W2: game-level words have length 7-10 (FR-001, FR-014); library level 1-10.
namespace Oxymot.Core {
    public errordomain WordError {
        INVALID_CHARACTERS,
        INVALID_LENGTH
    }

    public class Word : GLib.Object {
        public const int MIN_LIBRARY_LENGTH = 1;
        public const int MAX_LIBRARY_LENGTH = 10;
        public const int MIN_GAME_LENGTH = 7;
        public const int MAX_GAME_LENGTH = 10;

        public string letters { get; private set; }
        public Oxymot.Dict.Language language { get; private set; }

        // Derived from letters (data-model.md → Word.length).
        public int length {
            get { return letters.length; }
        }

        public Word(string input, Oxymot.Dict.Language lang) throws WordError {
            // Normalize with the same function used for dictionary preparation
            // (FR-013) so comparisons use identical forms.
            string normalized = Oxymot.Dict.normalize(input);
            // V-W1: only A-Z after normalization.
            if (!is_all_a_to_z(normalized)) {
                throw new WordError.INVALID_CHARACTERS(
                    "Word must contain only A-Z after normalization: '%s'".printf(input));
            }
            // Library-level length bound (1-10).
            if (normalized.length < MIN_LIBRARY_LENGTH || normalized.length > MAX_LIBRARY_LENGTH) {
                throw new WordError.INVALID_LENGTH(
                    "Word length must be %d-%d at library level".printf(MIN_LIBRARY_LENGTH, MAX_LIBRARY_LENGTH));
            }
            this.letters = normalized;
            this.language = lang;
        }

        // True if every character is uppercase A-Z (empty string is vacuously true;
        // the length check catches empty separately).
        private static bool is_all_a_to_z(string s) {
            int i = 0;
            unichar c;
            while (s.get_next_char(ref i, out c)) {
                if (c < (unichar)'A' || c > (unichar)'Z') {
                    return false;
                }
            }
            return true;
        }

        // V-W2: game-level word length is 7-10 inclusive (FR-001, FR-014).
        public static bool is_valid_game_length(int len) {
            return len >= MIN_GAME_LENGTH && len <= MAX_GAME_LENGTH;
        }
    }
}
