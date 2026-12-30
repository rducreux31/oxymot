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

    // Feature 011: dropdown index mapping (GTK-free; contracts/ui.md → Library
    // contract; data-model.md → "Dropdown index mapping").

    // DifficultyLevel → dropdown index. Total: EASY→0, MEDIUM→1, HARD→2.
    public static uint difficulty_to_index(DifficultyLevel level) {
        switch (level) {
            case DifficultyLevel.EASY:   return 0u;
            case DifficultyLevel.MEDIUM: return 1u;
            case DifficultyLevel.HARD:   return 2u;
            default:                     return 1u;
        }
    }

    // Dropdown index → DifficultyLevel. Partial: only 0/1/2 are valid; any
    // other value (including uint.MAX, the GTK "no selection" sentinel) throws.
    public static DifficultyLevel difficulty_from_index(uint index) throws DifficultyError {
        switch (index) {
            case 0u: return DifficultyLevel.EASY;
            case 1u: return DifficultyLevel.MEDIUM;
            case 2u: return DifficultyLevel.HARD;
            default:
                throw new DifficultyError.UNKNOWN_VALUE(
                    "Unknown difficulty dropdown index: %u".printf(index));
        }
    }

    // Resolve the dropdown selection: keep `current` when it is a valid index
    // (< 3), otherwise fall back to the index of the persisted `stored` level.
    // Total; never returns an invalid index when `stored` is a valid level.
    public static uint resolve_selected_index(uint current, DifficultyLevel stored) {
        if (current < 3u) {
            return current;
        }
        return difficulty_to_index(stored);
    }
}
