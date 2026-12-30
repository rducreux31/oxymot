// ConfirmDialog — reusable confirmation dialog (T042; contracts/ui.md → ConfirmDialog,
// FR-010; research R-02). A small Adw.AlertDialog subclass with configurable
// heading/body, a Cancel default response, and a destructive confirm response.
// Escape / dialog-close maps to Cancel (set_close_response("cancel")).
// Two variants are used: quit mid-round (T046) and abandon (T054).
// Feature 010: all strings passed in already localized by the caller via the
// i18n catalog (FR-004…FR-006); dialog behavior unchanged (contracts/ui-accessibility.md §B).
// Stateless UI component: it holds no round data (data-model.md → UI-layer state).
namespace Oxymot.UI {
    public class ConfirmDialog : Adw.AlertDialog {
        public signal void confirmed();
        public signal void cancelled();

        public ConfirmDialog(string heading, string body, string confirm_label,
                             string cancel_label) {
            Object();
            set_heading(heading);
            set_body(body);
            add_response("cancel", cancel_label);
            add_response("confirm", confirm_label);
            // Destructive appearance signals progress loss (GNOME HIG, research R-02).
            set_response_appearance("confirm", Adw.ResponseAppearance.DESTRUCTIVE);
            set_default_response("cancel");
            set_close_response("cancel"); // Escape / dialog close = cancel
            response.connect((id) => {
                if (id == "confirm") {
                    confirmed();
                } else {
                    cancelled();
                }
            });
        }
    }
}
