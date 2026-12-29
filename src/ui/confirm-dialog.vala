// ConfirmDialog — reusable confirmation dialog (T042; contracts/ui.md → ConfirmDialog,
// FR-010; research R-02). A small Adw.AlertDialog subclass with configurable
// heading/body, a Cancel default response, and a destructive confirm response.
// Escape / dialog-close maps to Cancel (set_close_response("cancel")).
// Two variants are used: quit mid-round (T046) and abandon (T054).
// Stateless UI component: it holds no round data (data-model.md → UI-layer state).
namespace Oxymot.UI {
    public class ConfirmDialog : Adw.AlertDialog {
        public signal void confirmed();
        public signal void cancelled();

        public ConfirmDialog(string heading, string body, string confirm_label) {
            Object();
            set_heading(heading);
            set_body(body);
            add_response("cancel", "Cancel");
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
