// Catalog — GTK-free, stateless string lookup service (feature 010).
// Canonical contract: contracts/i18n-catalog.md.
// Depends only on liboxymot-dict (for the Language enum).
// All player-facing strings live here as compiled-in Vala source — no runtime
// data files, no gettext toolchain (research R-01). Strings are never logged
// (constitution V).
// Format strings use GLib printf-style specifiers (%d, %s) since Vala's
// string.printf() is a wrapper around GLib's g_strdup_printf.
using Oxymot.Dict;

namespace Oxymot.I18n {
    public class Catalog : GLib.Object {
        // Returns the string variant for the requested language.
        // Pure function of (lang, id). V-I18N-1: every id has non-empty FR+EN.
        // Strings with variables use %d/%s placeholders (substituted positionally
        // by the format_* helpers below).
        public static string get_string(Language lang, StringId id) {
            bool fr = (lang == Language.FR);
            switch (id) {
                // Starting page
                case StringId.LANGUAGE_LABEL:          return fr ? "Langue :" : "Language:";
                case StringId.WORD_LENGTH_LABEL:       return fr ? "Longueur du mot :" : "Word length:";
                case StringId.DIFFICULTY_LABEL:        return fr ? "Difficulté :" : "Difficulty:";
                case StringId.DIFFICULTY_EASY:         return fr ? "Facile" : "Easy";
                case StringId.DIFFICULTY_MEDIUM:       return fr ? "Moyen" : "Medium";
                case StringId.DIFFICULTY_HARD:         return fr ? "Difficile" : "Hard";
                case StringId.HELP_CHECKBOX:           return fr ? "Activer l'aide automatique" : "Enable automatic help";
                case StringId.PLAY:                    return fr ? "Jouer" : "Play";
                case StringId.QUIT:                    return fr ? "Quitter" : "Quit";
                // Game page
                case StringId.ATTEMPTS:                return fr ? "Essai %d/%d" : "Attempt %d/%d";
                case StringId.TIME_LEFT:               return fr ? "Temps restant : %ds" : "Time left: %ds";
                case StringId.DISCOVERED_LABEL:        return fr ? "Lettres découvertes" : "Discovered letters";
                case StringId.DEFINITION_LABEL:        return fr ? "Définition" : "Definition";
                case StringId.ABANDON:                 return fr ? "Abandonner" : "Abandon";
                case StringId.REJECT_WRONG_LENGTH:     return fr ? "Longueur incorrecte" : "Wrong length";
                case StringId.REJECT_NOT_IN_DICTIONARY: return fr ? "Mot absent du dictionnaire" : "Not in dictionary";
                case StringId.REJECT_INVALID_CHARACTERS: return fr ? "Caractères invalides" : "Invalid characters";
                case StringId.REJECT_ROUND_ENDED:      return fr ? "La partie est terminée" : "Round is over";
                // Confirmation dialogs
                case StringId.QUIT_CONFIRM_HEADING:    return fr ? "Quitter Oxymot ?" : "Quit Oxymot?";
                case StringId.QUIT_CONFIRM_BODY:       return fr ? "La partie en cours sera perdue." : "The round in progress will be lost.";
                case StringId.ABANDON_CONFIRM_HEADING: return fr ? "Abandonner la partie ?" : "Abandon round?";
                case StringId.ABANDON_CONFIRM_BODY:    return fr ? "La partie en cours se terminera sans victoire ni défaite." : "The current round will end without a win or a loss.";
                case StringId.CANCEL:                  return fr ? "Annuler" : "Cancel";
                // End-of-round dialog
                case StringId.WIN_HEADING:             return fr ? "Félicitations !" : "Congratulations!";
                case StringId.WIN_BODY:                return fr ? "Vous avez trouvé le mot en %d essai%s." : "You found the word in %d attempt%s.";
                case StringId.LOSS_HEADING:            return fr ? "Partie terminée" : "Game over";
                case StringId.LOSS_BODY:               return fr ? "Le mot était %s." : "The word was %s.";
                case StringId.ABANDONED_HEADING:       return fr ? "Partie abandonnée" : "Round abandoned";
                case StringId.ABANDONED_BODY:          return fr ? "La partie a été abandonnée. Le mot reste caché." : "The round was abandoned. The word stays hidden.";
                case StringId.BACK_TO_START:           return fr ? "Retour à l'accueil" : "Back to start";
                case StringId.PLAY_AGAIN:              return fr ? "Rejouer" : "Play again";
                // Accessibility announcements
                case StringId.A11Y_CELL:               return fr ? "Ligne %d, colonne %d : %s, %s" : "Row %d, column %d: %s, %s";
                case StringId.A11Y_CELL_EMPTY_LETTER:  return fr ? "vide" : "empty";
                case StringId.A11Y_STATE_FILLED:       return fr ? "saisie" : "entered";
                case StringId.A11Y_STATE_CORRECT:      return fr ? "bonne position" : "correct position";
                case StringId.A11Y_STATE_WRONG_POSITION: return fr ? "mal placée" : "wrong position";
                case StringId.A11Y_STATE_ABSENT:       return fr ? "absente" : "absent";
                case StringId.A11Y_STATE_EXPIRED:      return fr ? "essai expiré" : "expired attempt";
                case StringId.A11Y_STATE_DISCOVERED:   return fr ? "découverte" : "discovered";
                case StringId.A11Y_DISCOVERY_CELL:     return fr ? "Colonne %d : %s, %s" : "Column %d: %s, %s";
                default:                               return "";
            }
        }

        // V-I18N-2: format_attempts substitutes current and max.
        public static string format_attempts(Language lang, int current, int max) {
            return get_string(lang, StringId.ATTEMPTS).printf(current, max);
        }

        // V-I18N-2: format_countdown substitutes seconds.
        public static string format_countdown(Language lang, int seconds) {
            return get_string(lang, StringId.TIME_LEFT).printf(seconds);
        }

        // V-I18N-3: format_win_body selects singular for 1, plural for >=2.
        // Word is appended after a blank line (existing layout, unchanged).
        public static string format_win_body(Language lang, int attempts, string word) {
            bool fr = (lang == Language.FR);
            string plural_suffix = (attempts == 1) ? "" : "s";
            string sentence = get_string(lang, StringId.WIN_BODY).printf(attempts, plural_suffix);
            return sentence + "\n\n" + word;
        }

        // V-I18N-2: format_loss_body substitutes the revealed target word.
        // The word is only ever passed here at round end (win/loss), never on
        // abandon (constitution V; data-model.md V-I18N-4).
        public static string format_loss_body(Language lang, string word) {
            return get_string(lang, StringId.LOSS_BODY).printf(word);
        }

        // V-I18N-2: format_cell_announcement substitutes row, column, letter, state.
        // row/col are passed as display values (1-based) by the caller.
        public static string format_cell_announcement(Language lang, int row, int col,
                                                       string letter_or_empty,
                                                       CellAnnounceState state) {
            string letter = (letter_or_empty.length == 0)
                ? get_string(lang, StringId.A11Y_CELL_EMPTY_LETTER)
                : letter_or_empty;
            string state_word = state_to_string(lang, state);
            return get_string(lang, StringId.A11Y_CELL).printf(row, col, letter, state_word);
        }

        // V-I18N-2: format_discovery_announcement substitutes column, letter, state.
        // col is passed as a display value (1-based) by the caller.
        public static string format_discovery_announcement(Language lang, int col,
                                                            string letter_or_empty,
                                                            bool discovered) {
            string letter = (letter_or_empty.length == 0)
                ? get_string(lang, StringId.A11Y_CELL_EMPTY_LETTER)
                : letter_or_empty;
            string state_word = discovered
                ? get_string(lang, StringId.A11Y_STATE_DISCOVERED)
                : get_string(lang, StringId.A11Y_CELL_EMPTY_LETTER);
            return get_string(lang, StringId.A11Y_DISCOVERY_CELL).printf(col, letter, state_word);
        }

        // Maps a CellAnnounceState to its localized state word.
        private static string state_to_string(Language lang, CellAnnounceState state) {
            switch (state) {
                case CellAnnounceState.EMPTY:          return get_string(lang, StringId.A11Y_CELL_EMPTY_LETTER);
                case CellAnnounceState.FILLED:         return get_string(lang, StringId.A11Y_STATE_FILLED);
                case CellAnnounceState.CORRECT:        return get_string(lang, StringId.A11Y_STATE_CORRECT);
                case CellAnnounceState.WRONG_POSITION: return get_string(lang, StringId.A11Y_STATE_WRONG_POSITION);
                case CellAnnounceState.ABSENT:         return get_string(lang, StringId.A11Y_STATE_ABSENT);
                case CellAnnounceState.EXPIRED:        return get_string(lang, StringId.A11Y_STATE_EXPIRED);
                default:                               return get_string(lang, StringId.A11Y_CELL_EMPTY_LETTER);
            }
        }
    }
}
