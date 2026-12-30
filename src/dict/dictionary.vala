// Dictionary — the bundled word list for one language (FR-009, FR-010, FR-011).
// Canonical constraints: data-model.md → Dictionary.format_version,
// Dictionary.words_by_length, Dictionary.lookup_set; contracts/dictionary-format.md v1.
//
// Loaded from GResource at startup (research R-05/R-07). Membership is O(1) via a
// hash set; target selection uses per-length lists for uniform random pick.
//
// LAYERING NOTE: this library (liboxymot-dict) is the base layer — liboxymot-core
// depends on it (Word uses Language/normalize), so it must NOT import core. It
// therefore stays a pure loader: it throws DictionaryError on failure and exposes
// total_count/malformed_count; the construction site (core/UI) emits the
// structured log events via the core logging helper (avoids a circular dependency).
namespace Oxymot.Dict {
    public errordomain DictionaryError {
        LOAD_FAILED,
        BAD_FORMAT,
        NO_WORDS_FOR_LENGTH,
        NO_WORDS_FOR_LENGTH_TIER
    }

    public class Dictionary : GLib.Object {
        private const string FORMAT_PREFIX = "# oxymot-dictionary-format:";
        private const int SUPPORTED_FORMAT_VERSION = 1;

        public Language language { get; private set; }
        public int format_version { get; private set; }
        public int total_count { get; private set; }
        public int malformed_count { get; private set; }

        private GLib.HashTable<string, void?> lookup_set;
        private GLib.HashTable<int, GLib.GenericArray<string>> words_by_length;

        public Dictionary(Language lang) throws DictionaryError {
            this.language = lang;
            this.lookup_set = new GLib.HashTable<string, void?>(GLib.str_hash, GLib.str_equal);
            this.words_by_length = new GLib.HashTable<int, GLib.GenericArray<string>>(GLib.direct_hash, GLib.direct_equal);
            this.format_version = 0;
            this.total_count = 0;
            this.malformed_count = 0;
            load();
        }

        private void load() throws DictionaryError {
            string path = language_resource_path(language);
            GLib.InputStream stream;
            try {
                stream = GLib.resources_open_stream(path, GLib.ResourceLookupFlags.NONE);
            } catch (GLib.Error e) {
                throw new DictionaryError.LOAD_FAILED(
                    "Cannot open dictionary resource '%s': %s".printf(path, e.message));
            }

            var dis = new GLib.DataInputStream(stream);
            try {
                string? line;
                while ((line = dis.read_line(null, null)) != null) {
                    parse_line(line);
                }
            } catch (GLib.IOError e) {
                throw new DictionaryError.LOAD_FAILED(
                    "Error reading dictionary '%s': %s".printf(path, e.message));
            }

            // V-D1/contract: a missing or unsupported format header is fatal.
            if (format_version != SUPPORTED_FORMAT_VERSION) {
                throw new DictionaryError.BAD_FORMAT(
                    "Dictionary '%s' format version %d (expected %d)".printf(
                        path, format_version, SUPPORTED_FORMAT_VERSION));
            }
        }

        private void parse_line(string line) {
            if (line.length == 0) {
                return;
            }
            if (line.has_prefix("#")) {
                if (line.has_prefix(FORMAT_PREFIX)) {
                    format_version = int.parse(line.substring(FORMAT_PREFIX.length).strip());
                }
                return; // comments ignored
            }
            if (!is_valid_word_line(line)) {
                malformed_count++; // skipped; construction site logs a summary warning
                return;
            }
            // Valid normalized word: membership set + per-length list.
            // .dup() so the set and the list each own their copy (the loop's `line`
            // buffer is reused by read_line).
            lookup_set.add(line.dup());
            int len = line.length;
            var arr = words_by_length.lookup(len);
            if (arr == null) {
                arr = new GLib.GenericArray<string>();
                words_by_length.insert(len, arr);
            }
            arr.add(line.dup());
            total_count++;
        }

        // Contract: every word line is uppercase A-Z (contracts/dictionary-format.md).
        private static bool is_valid_word_line(string line) {
            if (line.length == 0) {
                return false;
            }
            int i = 0;
            unichar c;
            while (line.get_next_char(ref i, out c)) {
                if (c < (unichar)'A' || c > (unichar)'Z') {
                    return false;
                }
            }
            return true;
        }

        // FR-011 membership. V-D2: normalize input with the same function used at
        // prepare time (FR-013) so comparison uses identical forms.
        public bool contains(string word) {
            return lookup_set.contains(normalize(word));
        }

        // FR-010 / V-D3: uniform random target of the requested length.
        // Empty list -> error (no round can start).
        public string pick_target(int length) throws DictionaryError {
            var arr = words_by_length.lookup(length);
            if (arr == null || arr.length == 0) {
                throw new DictionaryError.NO_WORDS_FOR_LENGTH(
                    "No words of length %d for language '%s'".printf(length, language_to_code(language)));
            }
            uint idx = (uint) GLib.Random.int_range(0, (int) arr.length);
            return arr.get(idx).dup();
        }

        public int count_for_length(int length) {
            var arr = words_by_length.lookup(length);
            return arr == null ? 0 : (int) arr.length;
        }
    }
}
