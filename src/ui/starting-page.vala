// StartingPage — shown at launch and between rounds (contracts/ui.md).
// US2 (T029): full settings page — language selector (Français/English) and
// word-length selector (7-10), both persisted via GSettings on change. This is the
// ONLY place settings can be changed (FR-008); the GamePage exposes no settings.
using Oxymot.Core;
using Oxymot.Dict;

namespace Oxymot.UI {
    public class StartingPage : Gtk.Box {
        public signal void play();
        public signal void quit_requested(); // T043 (FR-001): immediate exit, no confirmation

        private Oxymot.Core.Settings settings;
        private Gtk.DropDown language_dropdown;
        private Gtk.SpinButton length_spin;
        private Gtk.DropDown difficulty_dropdown; // Feature 008 (FR-001)
        private Gtk.CheckButton help_checkbox;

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
            // Lookup and texture decoding both throw on failure, unlike
            // Gtk.Picture.for_resource(), whose missing-resource path cannot be
            // caught reliably here.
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
            var lang_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12);
            lang_box.halign = Gtk.Align.CENTER;
            lang_box.append(new Gtk.Label("Language:"));
            var lang_model = new Gtk.StringList(new string[] { "Français", "English" });
            var expr = new Gtk.PropertyExpression(typeof(Gtk.StringObject), null, "string");
            language_dropdown = new Gtk.DropDown(lang_model, expr);
            // Set the initial selection BEFORE connecting so showing the page does
            // not itself write to settings.
            language_dropdown.selected = (settings.language == Language.FR) ? 0u : 1u;
            language_dropdown.notify["selected"].connect(() => {
                settings.language = (language_dropdown.selected == 0u) ? Language.FR : Language.EN;
            });
            lang_box.append(language_dropdown);
            append(lang_box);

            // Word-length selector (FR-001): integer choice 7-10, persisted on change.
            var length_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12);
            length_box.halign = Gtk.Align.CENTER;
            length_box.append(new Gtk.Label("Word length:"));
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
            var diff_box = new Gtk.Box(Gtk.Orientation.HORIZONTAL, 12);
            diff_box.halign = Gtk.Align.CENTER;
            diff_box.append(new Gtk.Label("Difficulty:"));
            string[] diff_labels;
            if (settings.language == Language.FR) {
                diff_labels = new string[] { "Facile", "Moyen", "Difficile" };
            } else {
                diff_labels = new string[] { "Easy", "Medium", "Hard" };
            }
            var diff_model = new Gtk.StringList(diff_labels);
            var diff_expr = new Gtk.PropertyExpression(typeof(Gtk.StringObject), null, "string");
            difficulty_dropdown = new Gtk.DropDown(diff_model, diff_expr);
            // Set initial selection BEFORE connecting (same pattern as language).
            switch (settings.difficulty) {
                case DifficultyLevel.EASY:   difficulty_dropdown.selected = 0u; break;
                case DifficultyLevel.MEDIUM: difficulty_dropdown.selected = 1u; break;
                case DifficultyLevel.HARD:   difficulty_dropdown.selected = 2u; break;
            }
            difficulty_dropdown.notify["selected"].connect(() => {
                switch (difficulty_dropdown.selected) {
                    case 0u: settings.difficulty = DifficultyLevel.EASY; break;
                    case 1u: settings.difficulty = DifficultyLevel.MEDIUM; break;
                    case 2u: settings.difficulty = DifficultyLevel.HARD; break;
                }
            });
            diff_box.append(difficulty_dropdown);
            append(diff_box);

            // Opt-in help is configurable only here, before a round starts.
            help_checkbox = new Gtk.CheckButton.with_label("Enable automatic help");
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
            var play_button = new Gtk.Button.with_label("Play");
            play_button.add_css_class("suggested-action");
            play_button.add_css_class("pill");
            play_button.clicked.connect(() => play());
            buttons.append(play_button);
            var quit_button = new Gtk.Button.with_label("Quit");
            quit_button.add_css_class("pill");
            quit_button.clicked.connect(() => quit_requested());
            buttons.append(quit_button);
            append(buttons);
        }
    }
}
