// StringId — stable identifier for every player-facing string (feature 010).
// Canonical inventory: contracts/i18n-catalog.md.
// One enum value per distinct meaning — never per conjugated fragment — so
// translations control word order, agreements, and plurals.
// Validation rules: data-model.md → StringId (V-I18N-1…V-I18N-4).
namespace Oxymot.I18n {
    public enum StringId {
        // Starting page
        LANGUAGE_LABEL,
        WORD_LENGTH_LABEL,
        DIFFICULTY_LABEL,
        DIFFICULTY_EASY,
        DIFFICULTY_MEDIUM,
        DIFFICULTY_HARD,
        HELP_CHECKBOX,
        PLAY,
        QUIT,
        // Game page
        ATTEMPTS,
        TIME_LEFT,
        DISCOVERED_LABEL,
        DEFINITION_LABEL,
        ABANDON,
        REJECT_WRONG_LENGTH,
        REJECT_NOT_IN_DICTIONARY,
        REJECT_INVALID_CHARACTERS,
        REJECT_ROUND_ENDED,
        // Confirmation dialogs
        QUIT_CONFIRM_HEADING,
        QUIT_CONFIRM_BODY,
        ABANDON_CONFIRM_HEADING,
        ABANDON_CONFIRM_BODY,
        CANCEL,
        // End-of-round dialog
        WIN_HEADING,
        WIN_BODY,
        LOSS_HEADING,
        LOSS_BODY,
        ABANDONED_HEADING,
        ABANDONED_BODY,
        BACK_TO_START,
        PLAY_AGAIN,
        // Accessibility announcements
        A11Y_CELL,
        A11Y_CELL_EMPTY_LETTER,
        A11Y_STATE_FILLED,
        A11Y_STATE_CORRECT,
        A11Y_STATE_WRONG_POSITION,
        A11Y_STATE_ABSENT,
        A11Y_STATE_EXPIRED,
        A11Y_STATE_DISCOVERED,
        A11Y_DISCOVERY_CELL,
    }

    // Cell announcement state for accessibility (data-model.md → AccessibleCell).
    // Maps visual cell state to a localized state word via the catalog.
    public enum CellAnnounceState {
        EMPTY,
        FILLED,
        CORRECT,
        WRONG_POSITION,
        ABSENT,
        EXPIRED,
    }
}
