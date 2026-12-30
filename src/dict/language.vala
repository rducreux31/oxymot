// Language enum + OS-locale default (FR-007, FR-009).
// Canonical constraint: data-model.md → Language.
namespace Oxymot.Dict {
    public enum Language {
        FR,
        EN
    }

    // Map an OS locale string to a Language. fr* -> FR; en* and ANY other
    // locale -> EN (FR-007 English fallback). Case-insensitive.
    public static Language language_from_locale(string? locale) {
        if (locale == null || locale.length == 0) {
            return Language.EN;
        }
        string loc = locale.down();
        if (loc.has_prefix("fr")) {
            return Language.FR;
        }
        return Language.EN;
    }

    public static string language_to_code(Language lang) {
        return lang == Language.FR ? "fr" : "en";
    }

    public static Language language_from_code(string code) {
        return code.down() == "fr" ? Language.FR : Language.EN;
    }

    // GResource path for the language's bundled dictionary (data-model.md).
    public static string language_resource_path(Language lang) {
        return "/org/oxymot/dictionaries/%s.txt".printf(language_to_code(lang));
    }

    // GResource path for the language's bundled curated dictionary (format v2).
    public static string curated_resource_path(Language lang) {
        return "/org/oxymot/dictionaries/%s-curated.txt".printf(language_to_code(lang));
    }

    // OS locale string (LC_ALL > LC_MESSAGES > LANG), "" if none set.
    public static string get_os_locale() {
        foreach (string name in new string[] { "LC_ALL", "LC_MESSAGES", "LANG" }) {
            string? v = GLib.Environment.get_variable(name);
            if (v != null && v.length > 0) {
                return v;
            }
        }
        return "";
    }

    // Language for the current OS locale (FR-007 default with English fallback).
    public static Language language_from_os() {
        return language_from_locale(get_os_locale());
    }
}
