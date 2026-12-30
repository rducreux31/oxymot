// StartingPage — shown at launch and between rounds (contracts/ui.md).
// US2 (T029): full settings page — language selector (Français/English) and
// word-length selector (7-10), both persisted via GSettings on change. This is the
// ONLY place settings can be changed (FR-008); the GamePage exposes no settings.
// Feature 010: all player-facing strings rendered from the i18n catalog (FR-004…FR-006);
// live retranslation on language-dropdown change (research R-07); Play button focus
// on realize for Enter-to-play (FR-008, research R-04); accessible names on all
// controls (FR-009, contracts/ui-accessibility.md §D).
using Oxymot.Core;
using Oxymot.Dict;
using Oxymot.I18n;

namespace Oxymot.UI {
    public class StartingPage : Gtk.Box {
        public signal void play();
        public signal void quit_requested(); // T043 (FR-001): immediate exit, no confirmation

        private Oxymot.Core.Settings settings;
        private Gtk.DropDown language_dropdown;
        private Gtk.SpinButton length_spin;
        private Gtk.DropDown difficulty_dropdown; // Feature 008 (FR-001)
        // Feature 011: guards the difficulty notify handler while retranslate()
        // rebuilds the dropdown model — set_model() emits transient notify["selected"]
        // signals (e.g. index 0) that must never be persisted (found in manual
        // validation: fresh profile showed Easy because the rebuild wrote it).
        private bool rebuilding_diff_model = false;
        private Gtk.CheckButton help_checkbox;
        private Gtk.Label language_label;
        private Gtk.Label length_label;
        private Gtk.Label difficulty_label;
        private Gtk.Button play_button;
        private Gtk.Button quit_button;

        public StartingPage(Oxymot.Core.Settings settings) {
            Object(orientation: Gtk.Orientation.VERTICAL, spacing: 18);
            this.settings = settings;
            halign = Gtk.Align.CENTER;
            valign = Gtk.Align.CENTER;
            margin_top = 24;
            margin_bottom = 24;
            margin_start = 24;
            margin_end = 24;

            // US2 (T007, FR-003…FR-005): the Oxymot logo replaces the plain text title
            // when it loads; the "OXYMOT" label is kept in code and shown only as
            // fallback if the picture cannot be created (never both at once).
            Gtk.Picture? logo = null;
            try {
                var logo_bytes = GLib.resources_lookup_data(
                    "/org/oxymot/images/oxymot-logo.png",
                    GLib.ResourceLookupFlags.NONE);
                var logo_texture = Gdk.Texture.from_bytes(logo_bytes);
                logo = new Gtk.Picture.for_paintable(logo_texture);
                logo.content_fit = Gtk.ContentFit.CONTAIN;
                logo.can_shrink = true;
                logo.halign = Gtk.Align.CENTER;
                append(logo);
            } catch (Error e) {
                logo = null; // fallback below
            }
            if (logo == null) {
                var title = new Gtk.Label("OXYMOT");
                title.add_css_class("oxymot-title");
                append(title);
            }

            // Language selector (FR-007, FR-009): Français / English, persisted on change.
            // Endonyms never translate (contracts/i18n-catalog.md).
            var lang_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12);
            lang_box.halign = Gtk.Align.CENTER;
            language_label = new Gtk.Label("");
            lang_box.append(language_label);
            var lang_model = new Gtk.StringList(new string[] { "Français", "English" });
            var expr = new Gtk.PropertyExpression(typeof(Gtk.StringObject), null, "string");
            language_dropdown = new Gtk.DropDown(lang_model, expr);
            // Set the initial selection BEFORE connecting so showing the page does
            // not itself write to settings.
            language_dropdown.selected = (settings.language == Language.FR) ? 0u : 1u;
            language_dropdown.notify["selected"].connect(() => {
                settings.language = (language_dropdown.selected == 0u) ? Language.FR : Language.EN;
                retranslate(); // Feature 010 (FR-005): live update on language change
            });
            lang_box.append(language_dropdown);
            append(lang_box);

            // Word-length selector (FR-001): integer choice 7-10, persisted on change.
            var length_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12);
            length_box.halign = Gtk.Align.CENTER;
            length_label = new Gtk.Label("");
            length_box.append(length_label);
            length_spin = new Gtk.SpinButton.with_range(Word.MIN_GAME_LENGTH,
                                                        Word.MAX_GAME_LENGTH, 1);
            length_spin.value = settings.word_length;
            length_spin.numeric = true;
            length_spin.value_changed.connect(() => {
                settings.try_set_word_length(length_spin.get_value_as_int());
            });
            length_box.append(length_spin);
            append(length_box);

            // Difficulty selector (Feature 008, FR-001…FR-004): Easy / Medium / Hard,
            // persisted on change. Localized labels per active language.
            // Feature 011 (research R-01/R-02): the model is built at construction
            // time (same pattern as the language dropdown) so the initial selection
            // is never clamped to GTK_INVALID_LIST_POSITION.
            var diff_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12);
            diff_box.halign = Gtk.Align.CENTER;
            difficulty_label = new Gtk.Label("");
            diff_box.append(difficulty_label);
            var lang = settings.language;
            string[] diff_labels = {
                Catalog.get_string(lang, StringId.DIFFICULTY_EASY),
                Catalog.get_string(lang, StringId.DIFFICULTY_MEDIUM),
                Catalog.get_string(lang, StringId.DIFFICULTY_HARD),
            };
            var diff_model = new Gtk.StringList(diff_labels);
            var diff_expr = new Gtk.PropertyExpression(typeof(Gtk.StringObject), null, "string");
            difficulty_dropdown = new Gtk.DropDown(diff_model, diff_expr);
            // Set initial selection BEFORE connecting (same pattern as language).
            difficulty_dropdown.selected = Oxymot.Dict.difficulty_to_index(settings.difficulty);
            difficulty_dropdown.notify["selected"].connect(() => {
                if (rebuilding_diff_model) {
                    return; // model rebuild in retranslate(): never persist
                }
                try {
                    settings.difficulty = Oxymot.Dict.difficulty_from_index(difficulty_dropdown.selected);
                } catch (Oxymot.Dict.DifficultyError e) {
                    // Defensive: ignore invalid indices (e.g. transient no-selection
                    // states while the model is rebuilt); never persist garbage.
                }
            });
            diff_box.append(difficulty_dropdown);
            append(diff_box);

            // Opt-in help is configurable only here, before a round starts.
            help_checkbox = new Gtk.CheckButton();
            help_checkbox.halign = Gtk.Align.CENTER;
            help_checkbox.active = settings.help_enabled;
            help_checkbox.toggled.connect(() => {
                settings.help_enabled = help_checkbox.active;
            });
            append(help_checkbox);

            // Play + Quit buttons side by side (T043, FR-001; contracts/ui.md →
            // StartingPage). Quit exits immediately — no round can be in progress
            // on this screen, so no confirmation (FR-010).
            var buttons = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12);
            buttons.halign = Gtk.Align.CENTER;
            play_button = new Gtk.Button();
            play_button.add_css_class("suggested-action");
            play_button.add_css_class("pill");
            play_button.clicked.connect(() => play());
            buttons.append(play_button);
            quit_button = new Gtk.Button();
            quit_button.add_css_class("pill");
            quit_button.clicked.connect(() => quit_requested());
            buttons.append(quit_button);
            append(buttons);

            // Feature 010 (FR-004…FR-006, research R-07): apply catalog strings at
            // construction, then on every language change via retranslate().
            retranslate();

            // Feature 010 (FR-008, research R-04): grab keyboard focus on the Play
            // button when the page is realized — native GTK 4 Enter/Space activation
            // gives Enter-to-play without a custom key controller.
            realize.connect(() => { play_button.grab_focus(); });
        }

        // Feature 010 (research R-07): re-apply all catalog strings for the current
        // settings.language. Runs at construction and on every language-dropdown
        // change. Rebuilds the difficulty dropdown model preserving selection.
        // Also refreshes accessible names (FR-009, contracts/ui-accessibility.md §D).
        private void retranslate() {
            var lang = settings.language;

            language_label.set_text(Catalog.get_string(lang, StringId.LANGUAGE_LABEL));
            length_label.set_text(Catalog.get_string(lang, StringId.WORD_LENGTH_LABEL));
            difficulty_label.set_text(Catalog.get_string(lang, StringId.DIFFICULTY_LABEL));
            help_checkbox.set_label(Catalog.get_string(lang, StringId.HELP_CHECKBOX));
            play_button.set_label(Catalog.get_string(lang, StringId.PLAY));
            quit_button.set_label(Catalog.get_string(lang, StringId.QUIT));

            // Rebuild difficulty dropdown items in the current language. The
            // selection is resolved BEFORE the model swap (an invalid selection
            // falls back to the persisted difficulty — feature 011, research
            // R-03; FR-004, FR-006), then re-applied under the rebuilding guard
            // so the transient notify["selected"] signals emitted by set_model()
            // are never persisted (FR-007: only user changes write settings).
            uint target_selection = Oxymot.Dict.resolve_selected_index(
                difficulty_dropdown.selected, settings.difficulty);
            string[] diff_labels = {
                Catalog.get_string(lang, StringId.DIFFICULTY_EASY),
                Catalog.get_string(lang, StringId.DIFFICULTY_MEDIUM),
                Catalog.get_string(lang, StringId.DIFFICULTY_HARD),
            };
            var diff_model = new Gtk.StringList(diff_labels);
            var diff_expr = new Gtk.PropertyExpression(typeof(Gtk.StringObject), null, "string");
            rebuilding_diff_model = true;
            difficulty_dropdown.set_model(diff_model);
            difficulty_dropdown.set_expression(diff_expr);
            difficulty_dropdown.selected = target_selection;
            rebuilding_diff_model = false;

            // Accessible names (FR-009; contracts/ui-accessibility.md §D).
            update_accessible(language_dropdown, Catalog.get_string(lang, StringId.LANGUAGE_LABEL));
            update_accessible(length_spin, Catalog.get_string(lang, StringId.WORD_LENGTH_LABEL));
            update_accessible(difficulty_dropdown, Catalog.get_string(lang, StringId.DIFFICULTY_LABEL));
            update_accessible(help_checkbox, Catalog.get_string(lang, StringId.HELP_CHECKBOX));
            update_accessible(play_button, Catalog.get_string(lang, StringId.PLAY));
            update_accessible(quit_button, Catalog.get_string(lang, StringId.QUIT));
        }

        // Helper: set the accessible label property on a widget (FR-009).
        private static void update_accessible(Gtk.Widget w, string label) {
            w.update_property(Gtk.AccessibleProperty.LABEL, label);
        }
    }
}
