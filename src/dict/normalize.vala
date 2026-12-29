// Accent normalization (FR-013, research R-04).
// NFD-decompose, strip combining marks, then uppercase. Applied identically to
// dictionary words at prepare time (scripts/prepare-dictionaries) and to player
// input at runtime, so comparisons use identical normalized forms.
//
// Canonical constraint: data-model.md → Word.letters (uppercase A-Z only).
namespace Oxymot.Dict {
    public static string normalize(string input) {
        if (input == null || input.length == 0) {
            return "";
        }
        // Step 1: Unicode NFD decomposition (é -> e + U+0301, ç -> c + U+0327, ...).
        string nfd = input.normalize(-1, GLib.NormalizeMode.NFD);
        // Step 2: drop combining marks, keep base characters.
        var sb = new GLib.StringBuilder();
        int index = 0;
        unichar c;
        while (nfd.get_next_char(ref index, out c)) {
            if (!c.ismark()) {
                sb.append_unichar(c);
            }
        }
        // Step 3: uppercase.
        return sb.str.up();
    }
}
