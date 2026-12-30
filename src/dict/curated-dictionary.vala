// CuratedDictionary — format v2 loader for curated words with definitions and tiers.
// Canonical constraints: data-model.md → CuratedDictionary, DictionaryEntry;
// contracts/dictionary-format.md → format v2 specification.
//
// Loaded from GResource at startup (production) or from a file path (testing).
// Membership is O(1) via a hash table; target selection uses per-(length,tier)
// lists for uniform random pick. Definitions are stored in original script.
//
// LAYERING NOTE: this library (liboxymot-dict) is the base layer — it must NOT
// import core. It throws DictionaryError on failure; the construction site
// (core/UI) emits structured log events via the core logging helper.
namespace Oxymot.Dict {
    // One curated word with its definition and tier.
    public class DictionaryEntry : GLib.Object {
        public string word { get; private set; }
        public Language language { get; private set; }
        public DifficultyLevel tier { get; private set; }
        public string definition { get; private set; }

        // Derived from word (data-model.md → DictionaryEntry.length).
        public int length {
            get { return word.length; }
        }

        public DictionaryEntry(string w, Language lang, DifficultyLevel t, string def) {
            this.word = w;
            this.language = lang;
            this.tier = t;
            this.definition = def;
        }
    }

    public class CuratedDictionary : GLib.Object {
        private const string FORMAT_PREFIX = "# oxymot-dictionary-format:";
        private const int SUPPORTED_FORMAT_VERSION = 2;

        public Language language { get; private set; }
        public int format_version { get; private set; }
        public int total_count { get; private set; }
        public int malformed_count { get; private set; }

        // word → DictionaryEntry
        private GLib.HashTable<string, DictionaryEntry> entries;
        // (length, tier) → word list. Key: length * 8 + tier (tier is 0/1/2).
        private GLib.HashTable<int, GLib.GenericArray<string>> by_length_tier;

        // Production constructor: loads from GResource.
        public CuratedDictionary(Language lang) throws DictionaryError {
            this.language = lang;
            initialize();
            string path = curated_resource_path(lang);
            GLib.InputStream stream;
            try {
                stream = GLib.resources_open_stream(path, GLib.ResourceLookupFlags.NONE);
            } catch (GLib.Error e) {
                throw new DictionaryError.LOAD_FAILED(
                    "Cannot open curated dictionary resource '%s': %s".printf(path, e.message));
            }
            load_from_stream(stream, path);
        }

        // Test constructor: loads from a file path.
        public CuratedDictionary.from_file(Language lang, string path) throws DictionaryError {
            this.language = lang;
            initialize();
            GLib.File file = GLib.File.new_for_path(path);
            GLib.InputStream stream;
            try {
                stream = file.read(null);
            } catch (GLib.Error e) {
                throw new DictionaryError.LOAD_FAILED(
                    "Cannot open curated dictionary file '%s': %s".printf(path, e.message));
            }
            load_from_stream(stream, path);
        }

        private void initialize() {
            this.entries = new GLib.HashTable<string, DictionaryEntry>(GLib.str_hash, GLib.str_equal);
            this.by_length_tier = new GLib.HashTable<int, GLib.GenericArray<string>>(GLib.direct_hash, GLib.direct_equal);
            this.format_version = 0;
            this.total_count = 0;
            this.malformed_count = 0;
        }

        private void load_from_stream(GLib.InputStream stream, string source) throws DictionaryError {
            var dis = new GLib.DataInputStream(stream);
            try {
                string? line;
                while ((line = dis.read_line(null, null)) != null) {
                    parse_line(line);
                }
            } catch (GLib.IOError e) {
                throw new DictionaryError.LOAD_FAILED(
                    "Error reading curated dictionary '%s': %s".printf(source, e.message));
            }

            if (format_version != SUPPORTED_FORMAT_VERSION) {
                throw new DictionaryError.BAD_FORMAT(
                    "Curated dictionary '%s' format version %d (expected %d)".printf(
                        source, format_version, SUPPORTED_FORMAT_VERSION));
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

            // Format v2: exactly three tab-separated fields: WORD<TAB>TIER<TAB>definition
            string[] fields = line.split("\t");
            if (fields.length != 3) {
                malformed_count++;
                return;
            }

            string word = fields[0];
            string tier_code = fields[1];
            string definition = fields[2];

            // V-D2: word must be uppercase A-Z, 7-10 letters.
            if (!is_valid_word(word)) {
                malformed_count++;
                return;
            }

            // V-D1: tier code must be E, M, or H.
            DifficultyLevel tier;
            try {
                tier = difficulty_from_file_code(tier_code);
            } catch (DifficultyError e) {
                malformed_count++;
                return;
            }

            // V-D3: definition must be non-empty.
            if (definition.strip().length == 0) {
                malformed_count++;
                return;
            }

            // Valid entry: store in entries map and by_length_tier index.
            var entry = new DictionaryEntry(word, language, tier, definition);
            entries.set(word, entry);

            int key = cell_key(word.length, tier);
            var arr = by_length_tier.lookup(key);
            if (arr == null) {
                arr = new GLib.GenericArray<string>();
                by_length_tier.insert(key, arr);
            }
            arr.add(word);
            total_count++;
        }

        // V-D2: uppercase A-Z only, 7-10 letters.
        private static bool is_valid_word(string word) {
            if (word.length < 7 || word.length > 10) {
                return false;
            }
            int i = 0;
            unichar c;
            while (word.get_next_char(ref i, out c)) {
                if (c < (unichar)'A' || c > (unichar)'Z') {
                    return false;
                }
            }
            return true;
        }

        // Composite key for (length, tier) cells. tier enum values are 0/1/2.
        private static int cell_key(int length, DifficultyLevel tier) {
            return length * 8 + (int) tier;
        }

        // FR-011 membership in the curated set.
        public bool contains(string word) {
            return entries.contains(normalize(word));
        }

        // Get the tier of a curated word. Throws if not curated.
        public DifficultyLevel tier_of(string word) throws DictionaryError {
            var entry = entries.lookup(normalize(word));
            if (entry == null) {
                throw new DictionaryError.LOAD_FAILED(
                    "Word not in curated dictionary: '%s'".printf(word));
            }
            return entry.tier;
        }

        // Get the length of a curated word. Throws if not curated.
        public int length_of(string word) throws DictionaryError {
            var entry = entries.lookup(normalize(word));
            if (entry == null) {
                throw new DictionaryError.LOAD_FAILED(
                    "Word not in curated dictionary: '%s'".printf(word));
            }
            return entry.length;
        }

        // FR-012: get the definition of a curated word. Throws if not curated.
        public string definition_of(string word) throws DictionaryError {
            var entry = entries.lookup(normalize(word));
            if (entry == null) {
                throw new DictionaryError.LOAD_FAILED(
                    "Word not in curated dictionary: '%s'".printf(word));
            }
            return entry.definition;
        }

        // FR-011: uniform random target from the (length, tier) cell.
        // Throws NO_WORDS_FOR_LENGTH_TIER if the cell is empty.
        public string pick_target(int length, DifficultyLevel tier) throws DictionaryError {
            int key = cell_key(length, tier);
            var arr = by_length_tier.lookup(key);
            if (arr == null || arr.length == 0) {
                throw new DictionaryError.NO_WORDS_FOR_LENGTH_TIER(
                    "No curated words of length %d, tier %s for language '%s'".printf(
                        length, tier.to_string(), language_to_code(language)));
            }
            uint idx = (uint) GLib.Random.int_range(0, (int) arr.length);
            return arr.get(idx);
        }

        public int count_for_length_tier(int length, DifficultyLevel tier) {
            int key = cell_key(length, tier);
            var arr = by_length_tier.lookup(key);
            return arr == null ? 0 : (int) arr.length;
        }
    }
}
