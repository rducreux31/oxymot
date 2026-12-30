#!/usr/bin/env python3
"""Enrich Oxymot curated dictionary definitions from Wiktionary/Wiktionnaire.

Maintainer build-time tool (not a player interface — constitution II).
Pipeline (feature 009, spec specs/009-enrich-definitions/):
    existing curated v2 file (WORD<TAB>TIER<TAB>definition)
      -> fetch wikitext (MediaWiki Action API, sequential, cached)
      -> extract candidate senses (documented wikitext subset, research R-03)
      -> lemma fallback for inflected forms (research R-04)
      -> select first sense passing the V-D4 non-containment token rule (E-02)
      -> fallback: keep current definition (E-03)
      -> emit raw TSV for scripts/prepare-curated.py (sole validator/writer)

See specs/009-enrich-definitions/contracts/enrich-script.md for the CLI contract.

Usage:
    scripts/enrich-definitions.py --lang fr --input data/dictionaries/fr-curated.txt \
        --out /tmp/fr-enriched.tsv [--cache-dir scripts/.wiktionary-cache] \
        [--offline | --refresh]
"""

import argparse
import json
import os
import re
import sys
import tempfile
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timezone
from pathlib import Path

# ---------------------------------------------------------------------------
# Text normalization (mirrors scripts/prepare-curated.py and
# src/dict/normalize.vala exactly — do not diverge).
# ---------------------------------------------------------------------------


def normalize(text: str) -> str:
    """NFD-decompose, strip combining marks, uppercase."""
    decomposed = unicodedata.normalize("NFD", text)
    stripped = "".join(c for c in decomposed if not unicodedata.combining(c))
    return stripped.upper()


def tokenize(text: str) -> list[str]:
    """Split normalized text into A-Z tokens (research R-02 / V-D4 rule)."""
    normalized = normalize(text)
    tokens = []
    current = []
    for c in normalized:
        if "A" <= c <= "Z":
            current.append(c)
        else:
            if current:
                tokens.append("".join(current))
                current = []
    if current:
        tokens.append("".join(current))
    return tokens


# ---------------------------------------------------------------------------
# Wikitext cleaning subset (research R-03).
# ---------------------------------------------------------------------------

_COMMENT_RE = re.compile(r"<!--.*?-->", re.S)
_REF_RE = re.compile(r"<ref[^>]*?/>|<ref[^>]*>.*?</ref>", re.S)
_CATEGORY_RE = re.compile(r"\[\[(?:Catégorie|Category):[^\]]*\]\]", re.I)
_EXTERNAL_RE = re.compile(
    r"\[(?:https?|ftp)://[^\s\]]+\s+([^\]]*)\]|\[(?:https?|ftp)://[^\s\]]+\]"
)


def _strip_templates(text: str) -> str:
    """Remove {{...}} templates, counting nested braces."""
    out = []
    i = 0
    n = len(text)
    while i < n:
        if text.startswith("{{", i):
            depth = 1
            i += 2
            while i < n and depth:
                if text.startswith("{{", i):
                    depth += 1
                    i += 2
                elif text.startswith("}}", i):
                    depth -= 1
                    i += 2
                else:
                    i += 1
        else:
            out.append(text[i])
            i += 1
    return "".join(out)


_LINK_RE = re.compile(r"\[\[([^\]|#]*)(?:#[^\]|]*)?(?:\|([^\]]*))?\]\]")


def _convert_links(text: str) -> str:
    """[[a|b]] -> b ; [[a]] -> a ; anchors [[a#x|b]] -> b (iterated)."""
    prev = None
    while prev != text:
        prev = text
        text = _LINK_RE.sub(
            lambda m: m.group(2) if m.group(2) is not None else m.group(1), text
        )
    return text


def clean_text(text: str) -> str:
    """Clean one sense line's content to plain display text (R-03 subset)."""
    text = _COMMENT_RE.sub("", text)
    text = _REF_RE.sub("", text)
    text = _CATEGORY_RE.sub("", text)
    text = _strip_templates(text)
    text = _convert_links(text)
    text = _EXTERNAL_RE.sub(lambda m: m.group(1) or "", text)
    text = text.replace("'''", "").replace("''", "")
    text = re.sub(r"\s+", " ", text)
    return text.strip()


# ---------------------------------------------------------------------------
# Section parsing and sense extraction (research R-03/R-04).
# ---------------------------------------------------------------------------

_L2_RE = re.compile(r"^==\s*(.*?)\s*==\s*$")
_L3_RE = re.compile(r"^===\s*(.*?)\s*===\s*$")
_S_RE = re.compile(r"\{\{\s*S\s*\|\s*([^}|]+)", re.I)
_SENSE_RE = re.compile(r"^(#+)(.*)$")
_BLOCK_MARKERS = ("#", "*", ":", ";", "=", "{", "|")

# Level-3 section POS codes that never carry definitions.
NON_DEFINITIONAL_POS = {
    "pron", "prononciation", "étymologie", "anagrammes", "références",
    "synonymes", "antonymes", "dérivés", "homophones", "paronymes",
    "vocabulaire", "expressions", "traductions", "voir", "annexes",
}

LANG_CONFIGS = {
    "fr": {
        "domain": "fr.wiktionary.org",
        "section_re": re.compile(r"\{\{\s*langue\s*\|\s*fr\s*\}\}", re.I),
    },
    "en": {
        "domain": "en.wiktionary.org",
        "section_re": re.compile(r"^english$", re.I),
    },
}

# Inflection-of detection (research R-04). Strong keywords only: generic words
# like "personne" or "présent" appear in real definitions and must not trigger.
_INFLECTION_KEYWORDS = (
    "pluriel", "singulier", "participe", "indicatif", "subjonctif",
    "impératif", "infinitif", "gérondif", "conditionnel",
    "masculin de", "féminin de", "du verbe",
)
_TEMPLATE_LEMMA_RE = re.compile(
    r"\{\{\s*[\w\- ]*?(?:form of|feminine of|masculine of|plural of"
    r"|pluriel|singulier|flexion|conjugaison)[\w\- ]*?"
    r"\|\s*(?:[a-z]{2,3}\|\s*)?([^}|]+)",
    re.I,
)
_TEXT_LEMMA_RE = re.compile(
    r"\b(?:de|du)\s+(?:l['’]\s*)?(?:verbe\s+)?([a-zà-ÿ][a-zà-ÿ\-]*)\s*\.?$", re.I
)


def _inflection_lemma(raw_content: str) -> str | None:
    """Return the lemma if the sense line is an inflection-of line, else None."""
    m = _TEMPLATE_LEMMA_RE.search(raw_content)
    if m:
        return m.group(1).strip()
    cleaned = clean_text(raw_content)
    low = cleaned.lower()
    if not any(k in low for k in _INFLECTION_KEYWORDS):
        return None
    m = _TEXT_LEMMA_RE.search(cleaned)
    if m:
        return m.group(1).strip()
    return None


def _iter_pos_sections(wikitext: str, lang: str) -> list:
    """Return [(header, pos, lines)] for each level-3 section of the language part."""
    section_re = LANG_CONFIGS[lang]["section_re"]
    sections = []
    in_lang = False
    current = None
    for line in wikitext.splitlines():
        if line.startswith("===="):
            if current is not None:
                current[2].append(line)
            continue
        if line.startswith("==="):
            m = _L3_RE.match(line)
            if m and in_lang:
                header = m.group(1)
                pm = _S_RE.search(header)
                pos = pm.group(1).strip().lower() if pm else None
                current = (header, pos, [])
                sections.append(current)
            else:
                current = None
            continue
        if line.startswith("=="):
            m = _L2_RE.match(line)
            in_lang = bool(m and section_re.search(m.group(1)))
            current = None
            continue
        if current is not None:
            current[2].append(line)
    return sections


def _iter_sense_contents(lines: list[str]):
    """Yield raw sense contents of a section, merging wrapped lines.

    Handles live Wiktionnaire formats: '# sense', '#sense' (no space),
    '## subsense'; skips '#*', '#:', '#;' lines; merges continuation lines
    that do not start a new block.
    """
    pending = None
    for line in lines:
        if not line.strip():
            if pending is not None:
                yield pending
                pending = None
            continue
        if line.startswith(_BLOCK_MARKERS):
            if line.startswith("#"):
                m = _SENSE_RE.match(line)
                if m:
                    if pending is not None:
                        yield pending
                    rest = m.group(2)
                    if rest[:1] in ("*", ":", ";", "#"):
                        pending = None
                        continue
                    pending = rest.strip()
                    continue
            if pending is not None:
                yield pending
                pending = None
            continue
        if pending is not None:
            pending = pending + " " + line.strip()
    if pending is not None:
        yield pending


def extract_senses(wikitext: str, lang: str) -> list[str]:
    """Cleaned candidate definitions, in document order (R-03).

    Inflection-of lines are excluded (they are handled via lemma, R-04);
    non-definitional sections (pron, étymologie, ...) are skipped.
    """
    senses = []
    for _header, pos, lines in _iter_pos_sections(wikitext, lang):
        if pos and pos in NON_DEFINITIONAL_POS:
            continue
        for content in _iter_sense_contents(lines):
            if _inflection_lemma(content):
                continue
            cleaned = clean_text(content)
            if cleaned:
                senses.append(cleaned)
    return senses


def extract_lemma(wikitext: str, lang: str) -> str | None:
    """First lemma referenced by an inflection-of line, else None (R-04)."""
    for _header, pos, lines in _iter_pos_sections(wikitext, lang):
        if pos and pos in NON_DEFINITIONAL_POS:
            continue
        for content in _iter_sense_contents(lines):
            lemma = _inflection_lemma(content)
            if lemma:
                return lemma
    return None


# ---------------------------------------------------------------------------
# Filtering and selection (data-model.md rules E-02 / E-03, V-D4 token rule).
# ---------------------------------------------------------------------------


def sense_qualifies(sense: str, target_word: str) -> bool:
    """E-02: non-empty, and the target word appears neither as a whole token
    (V-D4) nor as a substring of the normalized sense.

    The substring rule mirrors the runtime integration test
    (tests/integration/test_difficulty_flow.vala, FR-007:
    !normalized_def.contains(target)) — a definition like "Fruit de
    l'abricotier." must be rejected for ABRICOT.
    """
    if not sense or not sense.strip():
        return False
    norm_word = normalize(target_word)
    if norm_word in tokenize(sense):
        return False
    if norm_word in normalize(sense):
        return False
    return True


def select_definition(
    candidates: list[str], target_word: str, current_definition: str
) -> tuple[str, str]:
    """First qualifying candidate, else the current definition (E-03).

    Returns (definition, source) with source in {"sense", "fallback"}.
    """
    for candidate in candidates:
        if sense_qualifies(candidate, target_word):
            return candidate, "sense"
    return current_definition, "fallback"


# ---------------------------------------------------------------------------
# Curated v2 input / raw TSV output (rules E-01, E-04).
# ---------------------------------------------------------------------------

FORMAT_HEADER = "# oxymot-dictionary-format: 2"


class FormatError(Exception):
    """The input curated file is not a valid format v2 file."""


def read_curated(path: str) -> list[tuple[str, str, str]]:
    """Read a curated v2 file; returns [(word, tier, definition), ...]."""
    entries = []
    header_seen = False
    with open(path, encoding="utf-8") as f:
        for line_num, raw in enumerate(f, 1):
            line = raw.rstrip("\n\r")
            if not line:
                continue
            if line.startswith("#"):
                if line.startswith("# oxymot-dictionary-format:"):
                    header_seen = True
                    version = line.split(":", 1)[1].strip()
                    if version != "2":
                        raise FormatError(
                            f"line {line_num}: format version '{version}' != 2"
                        )
                continue
            fields = line.split("\t")
            if len(fields) != 3:
                raise FormatError(
                    f"line {line_num}: expected 3 tab-separated fields, "
                    f"got {len(fields)}"
                )
            entries.append((fields[0], fields[1], fields[2]))
    if not header_seen:
        raise FormatError("missing '# oxymot-dictionary-format: 2' header")
    return entries


def write_tsv(out_path: str, results: list[tuple[str, str, str, str]]) -> None:
    """All-or-nothing write of the raw TSV (E-04): temp file + atomic rename.

    The format v2 header is emitted so the file can be fed directly to
    scripts/prepare-curated.py (which validates it as V-D1).
    """
    out = Path(out_path)
    out.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=str(out.parent), suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as f:
            f.write(FORMAT_HEADER + "\n")
            f.write("# enriched from Wiktionary — see NOTICE.md for attribution\n")
            for word, tier, definition, _source in results:
                f.write(f"{word}\t{tier}\t{definition}\n")
        os.replace(tmp, out)
    except BaseException:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


# ---------------------------------------------------------------------------
# Fetch + cache (research R-01 / R-05; data-model.md CachedPage.*).
# ---------------------------------------------------------------------------

USER_AGENT = (
    "OxymotDictEnrich/1.5 (https://github.com/rducreux/oxymot; "
    "maintainer build-time dictionary tool)"
)


def _api_get(domain: str, params: dict, retries: int = 3) -> dict | None:
    """GET the Action API with a descriptive User-Agent; None on failure."""
    url = f"https://{domain}/w/api.php?" + urllib.parse.urlencode(params)
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=30) as resp:
                return json.loads(resp.read().decode("utf-8"))
        except urllib.error.HTTPError as e:
            if e.code == 429 and attempt < retries - 1:
                retry_after = int(e.headers.get("Retry-After", "5") or 5)
                time.sleep(retry_after)
                continue
            return None
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError):
            if attempt < retries - 1:
                time.sleep(2 ** attempt)
                continue
            return None
    return None


def _fetch_title(domain: str, title: str) -> tuple[str | None, int | None]:
    data = _api_get(
        domain,
        {
            "action": "parse",
            "page": title,
            "prop": "wikitext",
            "format": "json",
            "formatversion": "2",
            "redirects": "1",
            "maxlag": "5",
        },
    )
    if data and "parse" in data:
        return data["parse"]["wikitext"], data["parse"].get("revid")
    return None, None


def fetch_wikitext(lang: str, word: str) -> tuple[str | None, int | None]:
    """Fetch a page's wikitext; search fallback when the title is missing or
    has no section for the target language.

    Curated words are normalized (uppercase, accents stripped), so the exact
    title may not exist or may be a homograph page without a French section
    (e.g., BEARNAISE -> béarnaise): fall back to search hits that do.
    """
    domain = LANG_CONFIGS[lang]["domain"]
    section_re = LANG_CONFIGS[lang]["section_re"]
    title = word.lower() if word.isupper() else word
    wikitext, revid = _fetch_title(domain, title)
    if wikitext is not None and section_re.search(wikitext):
        return wikitext, revid
    search = _api_get(
        domain,
        {
            "action": "query",
            "list": "search",
            "srsearch": title,
            "format": "json",
            "formatversion": "2",
            "srlimit": "3",
        },
    )
    for hit in (search or {}).get("query", {}).get("search", []):
        if hit["title"] == title:
            continue
        w2, r2 = _fetch_title(domain, hit["title"])
        if w2 is not None and section_re.search(w2):
            return w2, r2
    return wikitext, revid


def _cache_path(cache_dir: str, lang: str, word: str) -> Path:
    return Path(cache_dir) / lang / f"{word}.wiki.json"


def get_page(
    lang: str, word: str, cache_dir: str, offline: bool, refresh: bool
) -> str | None:
    """Return the page wikitext from cache or API; None on failure/miss."""
    path = _cache_path(cache_dir, lang, word)
    if not refresh and path.exists():
        try:
            record = json.loads(path.read_text(encoding="utf-8"))
            return record["wikitext"]
        except (json.JSONDecodeError, KeyError, OSError):
            pass  # corrupted cache entry -> refetch
    if offline:
        return None
    wikitext, revid = fetch_wikitext(lang, word)
    if wikitext is not None:
        path.parent.mkdir(parents=True, exist_ok=True)
        record = {
            "word": word,
            "lang": lang,
            "wikitext": wikitext,
            "fetched_at": datetime.now(timezone.utc).isoformat(),
            "revision_id": revid,
        }
        path.write_text(
            json.dumps(record, ensure_ascii=False, indent=2), encoding="utf-8"
        )
    return wikitext


# ---------------------------------------------------------------------------
# Pipeline (data-model.md EnrichmentReport.*; rules E-01..E-05).
# ---------------------------------------------------------------------------


def load_overrides(path: str | None) -> dict[str, str]:
    """Read a maintainer override file (WORD<TAB>definition, '#' comments).

    Overrides are project-owned definitions applied after sense selection;
    they must still satisfy the non-containment rules (E-02).
    """
    overrides = {}
    if not path:
        return overrides
    with open(path, encoding="utf-8") as f:
        for line_num, raw in enumerate(f, 1):
            line = raw.rstrip("\n\r")
            if not line or line.startswith("#"):
                continue
            fields = line.split("\t")
            if len(fields) != 2:
                raise FormatError(
                    f"overrides line {line_num}: expected WORD<TAB>definition"
                )
            overrides[fields[0]] = fields[1]
    return overrides


def enrich_entries(
    entries: list[tuple[str, str, str]],
    lang: str,
    cache_dir: str,
    offline: bool,
    refresh: bool,
    overrides: dict[str, str] | None = None,
) -> tuple[list[tuple[str, str, str, str]], dict]:
    """Enrich each entry; WORD and TIER are preserved exactly (E-01)."""
    overrides = overrides or {}
    results = []
    counts = {"sense": 0, "lemma": 0, "fallback": 0, "fetch_failed": 0, "override": 0}
    for word, tier, current in entries:
        if word in overrides:
            override = overrides[word]
            if sense_qualifies(override, word):
                counts["override"] += 1
                results.append((word, tier, override, "override"))
                continue
            print(
                f"warning: override for {word} rejected (containment rule)",
                file=sys.stderr,
            )
        wikitext = get_page(lang, word, cache_dir, offline, refresh)
        if wikitext is None:
            counts["fetch_failed"] += 1
            results.append((word, tier, current, "fetch_failed"))
            continue
        candidates = extract_senses(wikitext, lang)
        definition, source = select_definition(candidates, word, current)
        if source == "fallback":
            lemma = extract_lemma(wikitext, lang)
            if lemma and normalize(lemma) != normalize(word):
                lemma_wikitext = get_page(lang, lemma, cache_dir, offline, refresh)
                if lemma_wikitext is not None:
                    definition2, source2 = select_definition(
                        extract_senses(lemma_wikitext, lang), word, current
                    )
                    if source2 == "sense":
                        definition, source = definition2, "lemma"
        counts[source] += 1
        results.append((word, tier, definition, source))
    return results, counts


def build_report(lang: str, total: int, counts: dict) -> str:
    enriched = counts["sense"] + counts["lemma"] + counts.get("override", 0)
    ratio = 100.0 * enriched / total if total else 0.0
    return "\n".join(
        [
            f"=== Enrichment Report: {lang} ===",
            f"Entries processed:        {total}",
            f"Enriched (own page):      {counts['sense']}",
            f"Enriched via lemma:       {counts['lemma']}",
            f"Overrides applied:        {counts.get('override', 0)}",
            f"Kept current definition:  {counts['fallback']}",
            f"Fetch failed:             {counts['fetch_failed']}",
            f"Word-specific ratio:      {enriched}/{total} ({ratio:.1f}%)",
        ]
    )


# ---------------------------------------------------------------------------
# CLI (contracts/enrich-script.md).
# ---------------------------------------------------------------------------


class _Parser(argparse.ArgumentParser):
    def error(self, message):
        self.print_usage(sys.stderr)
        print(f"error: {message}", file=sys.stderr)
        sys.exit(1)  # contract: usage error -> exit 1


def main(argv=None) -> int:
    parser = _Parser(
        description="Enrich curated dictionary definitions from Wiktionary."
    )
    parser.add_argument("--lang", required=True, choices=sorted(LANG_CONFIGS))
    parser.add_argument("--input", required=True, help="curated v2 input file")
    parser.add_argument("--out", required=True, help="raw TSV output path")
    parser.add_argument(
        "--cache-dir",
        default=str(Path(__file__).resolve().parent / ".wiktionary-cache"),
    )
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--offline", action="store_true", help="cache only")
    group.add_argument("--refresh", action="store_true", help="refetch everything")
    parser.add_argument(
        "--overrides",
        default=None,
        help="maintainer override file (WORD<TAB>definition, '#' comments)",
    )
    args = parser.parse_args(argv)

    try:
        entries = read_curated(args.input)
        overrides = load_overrides(args.overrides)
    except FormatError as e:
        print(f"error: invalid input format: {e}", file=sys.stderr)
        return 2
    except OSError as e:
        print(f"error: cannot read input: {e}", file=sys.stderr)
        return 1

    results, counts = enrich_entries(
        entries, args.lang, args.cache_dir, args.offline, args.refresh, overrides
    )

    try:
        write_tsv(args.out, results)
    except OSError as e:
        print(f"error: cannot write output: {e}", file=sys.stderr)
        return 1

    print(build_report(args.lang, len(entries), counts), file=sys.stderr)
    return 0


if __name__ == "__main__":
    sys.exit(main())
