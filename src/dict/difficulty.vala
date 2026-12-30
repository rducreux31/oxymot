// DifficultyLevel enum + GSettings/file-code mappings (feature 008, FR-001…FR-004).
// Canonical constraints: data-model.md → DifficultyLevel,
// contracts/settings.md → difficulty key mapping,
// contracts/dictionary-format.md → tier codes E/M/H.
//
// Semantics (FR-003): EASY = most frequent words; MEDIUM = less frequent;
// HARD = sustained, rare words. Assigned at preparation time; runtime only reads.
namespace Oxymot.Dict {
    public errordomain DifficultyError {
        UNKNOWN_VALUE
    }

    public enum DifficultyLevel {
        EASY,
        MEDIUM,
        HARD;

        public string to_string() {
            switch (this) {
                case DifficultyLevel.EASY:   return "EASY";
                case DifficultyLevel.MEDIUM: return "MEDIUM";
                case DifficultyLevel.HARD:   return "HARD";
                default:                     return "UNKNOWN";
            }
        }
    }

    // GSettings string → DifficultyLevel. Unknown string → error (never silent fallback).
    public static DifficultyLevel difficulty_from_gsettings_string(string s) throws DifficultyError {
        switch (s) {
            case "easy":   return DifficultyLevel.EASY;
            case "medium": return DifficultyLevel.MEDIUM;
            case "hard":   return DifficultyLevel.HARD;
            default:
                throw new DifficultyError.UNKNOWN_VALUE(
                    "Unknown difficulty GSettings string: '%s'".printf(s));
        }
    }

    // DifficultyLevel → GSettings string.
    public static string difficulty_to_gsettings_string(DifficultyLevel level) {
        switch (level) {
            case DifficultyLevel.EASY:   return "easy";
            case DifficultyLevel.MEDIUM: return "medium";
            case DifficultyLevel.HARD:   return "hard";
            default:                     return "medium";
        }
    }

    // File code (format v2) → DifficultyLevel. Unknown code → error.
    public static DifficultyLevel difficulty_from_file_code(string code) throws DifficultyError {
        switch (code) {
            case "E": return DifficultyLevel.EASY;
            case "M": return DifficultyLevel.MEDIUM;
            case "H": return DifficultyLevel.HARD;
            default:
                throw new DifficultyError.UNKNOWN_VALUE(
                    "Unknown difficulty file code: '%s'".printf(code));
        }
    }

    // DifficultyLevel → file code (format v2).
    public static string difficulty_to_file_code(DifficultyLevel level) {
        switch (level) {
            case DifficultyLevel.EASY:   return "E";
            case DifficultyLevel.MEDIUM: return "M";
            case DifficultyLevel.HARD:   return "H";
            default:                     return "M";
        }
    }
}
