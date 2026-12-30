#!/usr/bin/env python3
"""Expand Oxymot curated dictionaries from full acceptance lists (feature 013).

Maintainer build-time tool (not a player interface — constitution II).
Pipeline (specs/013-expand-curated-dictionaries/):
    full acceptance dictionary (fr.txt / en.txt, ~200K words)
      -> load frequency list (WORD<TAB>RANK)
      -> select candidates: intersection of acceptance + frequency, excluding existing
      -> assign tiers by frequency rank thirds (E=top, M=middle, H=bottom)
      -> apply tier overrides, preserve existing entry tiers
      -> sample top-N per (tier, length) cell (default 50/cell -> 600 new entries)
      -> fetch definitions from Wiktionary/Wiktionnaire (reusing enrich-definitions.py)
      -> emit raw TSV (WORD<TAB>TIER<TAB>definition) + stats report
    -> prepare-curated.py (unchanged) validates V-D1..V-D6 and writes the curated file

Usage:
    scripts/expand-curated.py --lang fr \
        --acceptance data/dictionaries/fr.txt \
        --frequency scripts/frequency-lists/fr-lexique383.txt \
        --existing data/dictionaries/fr-curated.txt \
        --cell-target 50 \
        --out /tmp/fr-expanded.tsv

See specs/013-expand-curated-dictionaries/contracts/expand-script.md for the CLI contract.
"""

import argparse
import importlib.util
import sys
import tempfile
import os
from collections import defaultdict
from pathlib import Path

# Import extraction pipeline from enrich-definitions.py
_ENRICH_PATH = Path(__file__).resolve().parent / "enrich-definitions.py"
_spec = importlib.util.spec_from_file_location("enrich_definitions", _ENRICH_PATH)
enrich = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(enrich)

# Re-export commonly used functions
normalize = enrich.normalize
tokenize = enrich.tokenize
extract_senses = enrich.extract_senses
extract_lemma = enrich.extract_lemma
sense_qualifies = enrich.sense_qualifies
select_definition = enrich.select_definition
get_page = enrich.get_page
read_curated = enrich.read_curated
LANG_CONFIGS = enrich.LANG_CONFIGS
FORMAT_HEADER = enrich.FORMAT_HEADER

MIN_LEN = 7
MAX_LEN = 10
TIER_CODES = {"E", "M", "H"}
DEFAULT_CELL_TARGET = 50

# Tier-based placeholder definitions (used when --placeholder is set and
# definition fetch fails). These mirror the pattern used in the original
# en-curated.txt (feature 008). They must pass V-D4 (no target word containment).
PLACEHOLDER_DEFINITIONS = {
    "fr": {
        "E": "Mot courant.",
        "M": "Mot d’usage courant.",
        "H": "Mot formel ou rare.",
    },
    "en": {
        "E": "Common word.",
        "M": "Everyday word.",
        "H": "Formal or rare word.",
    },
}


# ---------------------------------------------------------------------------
# Loading functions (T011, T012, T013)
# ---------------------------------------------------------------------------


def load_frequency_list(path: str) -> dict[str, int]:
    """Load a frequency list file (WORD<TAB>RANK per line) into word->rank map."""
    freq = {}
    with open(path, encoding="utf-8") as f:
        for line_num, raw in enumerate(f, 1):
            line = raw.rstrip("\n\r")
            if not line or line.startswith("#"):
                continue
            fields = line.split("\t")
            if len(fields) != 2:
                raise ValueError(
                    f"frequency list line {line_num}: expected WORD<TAB>RANK, got {len(fields)} fields"
                )
            word, rank_str = fields
            try:
                rank = int(rank_str)
            except ValueError:
                raise ValueError(
                    f"frequency list line {line_num}: invalid rank '{rank_str}'"
                )
            freq[word] = rank
    return freq


def load_acceptance_dictionary(path: str) -> set[str]:
    """Load a v1 acceptance dictionary (one normalized word per line, '#' comments)."""
    words = set()
    with open(path, encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            words.add(line)
    return words


def load_existing_curated(path: str) -> dict[str, tuple[str, str, str]]:
    """Load existing curated v2 file; returns {word: (word, tier, definition)}."""
    entries_list = read_curated(path)
    return {word: (word, tier, definition) for word, tier, definition in entries_list}


def load_tier_overrides(path: str | None) -> dict[str, str]:
    """Load tier overrides file (WORD<TAB>TIER, '#' comments)."""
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
                raise ValueError(
                    f"tier overrides line {line_num}: expected WORD<TAB>TIER"
                )
            word, tier = fields
            if tier not in TIER_CODES:
                raise ValueError(
                    f"tier overrides line {line_num}: invalid tier '{tier}'"
                )
            overrides[word] = tier
    return overrides


# ---------------------------------------------------------------------------
# Selection and tier assignment (T014, T015, T016)
# ---------------------------------------------------------------------------


def select_candidates(
    acceptance: set[str],
    frequency: dict[str, int],
    existing: dict[str, tuple[str, str, str]],
) -> list[str]:
    """Select candidate words: intersection of acceptance + frequency, excluding existing.

    Returns words sorted by frequency rank ascending (most frequent first).
    Data-model.md rule V-E1.
    """
    candidates = []
    for word in acceptance:
        if word in frequency and word not in existing:
            if MIN_LEN <= len(word) <= MAX_LEN:
                candidates.append(word)
    # Sort by frequency rank ascending
    candidates.sort(key=lambda w: frequency[w])
    return candidates


def assign_tiers(
    candidates: list[str],
    frequency: dict[str, int],
    existing: dict[str, tuple[str, str, str]],
    overrides: dict[str, str] | None,
) -> dict[str, str]:
    """Assign tiers to candidates by frequency rank thirds.

    Top third -> E, middle third -> M, bottom third -> H.
    Apply tier overrides. Existing entries are NOT included (preserved separately).
    Data-model.md rules V-E2, V-E4.
    """
    overrides = overrides or {}
    tiers = {}
    n = len(candidates)
    if n == 0:
        return tiers
    third = n // 3
    for i, word in enumerate(candidates):
        if word in overrides:
            tiers[word] = overrides[word]
        elif i < third:
            tiers[word] = "E"
        elif i < 2 * third:
            tiers[word] = "M"
        else:
            tiers[word] = "H"
    return tiers


def sample_per_cell(
    candidates: list[str],
    tiers: dict[str, str],
    frequency: dict[str, int],
    cell_target: int = DEFAULT_CELL_TARGET,
) -> tuple[list[str], dict[tuple[str, int], int]]:
    """Sample top-N most frequent words per (tier, length) cell.

    Returns (selected_words, cell_counts).
    Data-model.md rule V-E3.
    """
    # Group candidates by (tier, length)
    cells: dict[tuple[str, int], list[str]] = defaultdict(list)
    for word in candidates:
        tier = tiers[word]
        length = len(word)
        cells[(tier, length)].append(word)

    selected = []
    cell_counts = {}
    for key in sorted(cells.keys()):
        tier, length = key
        cell_words = cells[key]
        # Already sorted by frequency rank (from select_candidates)
        take = cell_words[:cell_target]
        selected.extend(take)
        cell_counts[key] = len(take)

    return selected, cell_counts


# ---------------------------------------------------------------------------
# Definition fetching (T017)
# ---------------------------------------------------------------------------


def fetch_definitions(
    words: list[str],
    lang: str,
    cache_dir: str,
    offline: bool,
    refresh: bool,
    existing: dict[str, tuple[str, str, str]],
    tiers: dict[str, str],
    use_placeholder: bool = False,
) -> tuple[dict[str, str], dict]:
    """Fetch definitions for new words; existing words keep current definitions.

    Returns (word->definition map, stats dict).
    Data-model.md rule V-E5 (V-D4 pre-filter via sense_qualifies).
    When use_placeholder is True, fetch failures fall back to tier-based
    placeholder definitions instead of empty strings.
    """
    definitions = {}
    stats = {
        "sense": 0,
        "lemma": 0,
        "fallback": 0,
        "fetch_failed": 0,
        "kept_current": 0,
        "placeholder": 0,
    }
    placeholders = PLACEHOLDER_DEFINITIONS.get(lang, PLACEHOLDER_DEFINITIONS["en"])

    for word in words:
        if word in existing:
            # Existing word: keep current definition
            definitions[word] = existing[word][2]
            stats["kept_current"] += 1
            continue

        wikitext = get_page(lang, word, cache_dir, offline, refresh)
        if wikitext is None:
            stats["fetch_failed"] += 1
            if use_placeholder:
                tier = tiers.get(word, "M")
                definitions[word] = placeholders[tier]
                stats["placeholder"] += 1
            else:
                definitions[word] = ""
            continue

        candidates_list = extract_senses(wikitext, lang)
        # Use empty string as current definition for new words
        definition, source = select_definition(candidates_list, word, "")
        if source == "fallback":
            lemma = extract_lemma(wikitext, lang)
            if lemma and normalize(lemma) != normalize(word):
                lemma_wikitext = get_page(lang, lemma, cache_dir, offline, refresh)
                if lemma_wikitext is not None:
                    definition2, source2 = select_definition(
                        extract_senses(lemma_wikitext, lang), word, ""
                    )
                    if source2 == "sense":
                        definition, source = definition2, "lemma"
        if not definition and use_placeholder:
            tier = tiers.get(word, "M")
            definition = placeholders[tier]
            source = "placeholder"
        stats[source] = stats.get(source, 0) + 1
        definitions[word] = definition

    return definitions, stats


# ---------------------------------------------------------------------------
# Output (T018)
# ---------------------------------------------------------------------------


def write_raw_tsv(
    out_path: str,
    entries: list[tuple[str, str, str]],
) -> None:
    """Write raw TSV (WORD<TAB>TIER<TAB>definition) sorted by word, byte order.

    All-or-nothing write: temp file + atomic rename.
    """
    out = Path(out_path)
    out.parent.mkdir(parents=True, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=str(out.parent), suffix=".tmp")
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="\n") as f:
            f.write(FORMAT_HEADER + "\n")
            f.write("# expanded from frequency lists + Wiktionary — see NOTICE.md for attribution\n")
            for word, tier, definition in sorted(entries, key=lambda e: e[0]):
                f.write(f"{word}\t{tier}\t{definition}\n")
        os.replace(tmp, out)
    except BaseException:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def build_stats_report(
    lang: str,
    existing_count: int,
    new_count: int,
    def_stats: dict,
    cell_counts: dict[tuple[str, int], int],
    cell_target: int,
) -> str:
    """Build the stats report for stderr."""
    lines = [
        f"=== Expansion Report: {lang} ===",
        f"Existing entries preserved: {existing_count}",
        f"New entries added:          {new_count}",
        f"Total entries:              {existing_count + new_count}",
        "",
        "Definition stats (new words):",
        f"  Enriched (own page):      {def_stats['sense']}",
        f"  Enriched via lemma:       {def_stats['lemma']}",
        f"  Kept current/fallback:    {def_stats['fallback']}",
        f"  Placeholder:              {def_stats.get('placeholder', 0)}",
        f"  Fetch failed:             {def_stats['fetch_failed']}",
        "",
        "Per-cell fill counts (target: {cell_target}/cell):".format(cell_target=cell_target),
    ]
    for tier in ["E", "M", "H"]:
        for length in range(MIN_LEN, MAX_LEN + 1):
            count = cell_counts.get((tier, length), 0)
            flag = "OK" if count >= cell_target else ("WARN" if count > 0 else "EMPTY")
            lines.append(f"  {tier} {length:2d} letters: {count:4d}  [{flag}]")
    return "\n".join(lines)


# ---------------------------------------------------------------------------
# CLI (T019)
# ---------------------------------------------------------------------------


class _Parser(argparse.ArgumentParser):
    def error(self, message):
        self.print_usage(sys.stderr)
        print(f"error: {message}", file=sys.stderr)
        sys.exit(1)


def main(argv=None) -> int:
    parser = _Parser(
        description="Expand curated dictionaries from full acceptance lists."
    )
    parser.add_argument("--lang", required=True, choices=sorted(LANG_CONFIGS))
    parser.add_argument("--acceptance", required=True, help="v1 acceptance dictionary")
    parser.add_argument("--frequency", required=True, help="frequency list (WORD<TAB>RANK)")
    parser.add_argument("--existing", required=True, help="existing curated v2 file")
    parser.add_argument("--out", required=True, help="raw TSV output path")
    parser.add_argument("--tier-overrides", default=None, help="tier overrides (WORD<TAB>TIER)")
    parser.add_argument(
        "--cache-dir",
        default=str(Path(__file__).resolve().parent / ".wiktionary-cache"),
    )
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--offline", action="store_true", help="cache only")
    group.add_argument("--refresh", action="store_true", help="refetch everything")
    parser.add_argument(
        "--cell-target",
        type=int,
        default=DEFAULT_CELL_TARGET,
        help=f"target entries per (tier, length) cell (default: {DEFAULT_CELL_TARGET})",
    )
    parser.add_argument(
        "--placeholder",
        action="store_true",
        help="use tier-based placeholder definitions when fetch fails (offline development)",
    )
    args = parser.parse_args(argv)

    try:
        # Load inputs
        acceptance = load_acceptance_dictionary(args.acceptance)
        frequency = load_frequency_list(args.frequency)
        existing = load_existing_curated(args.existing)
        overrides = load_tier_overrides(args.tier_overrides)
    except (OSError, ValueError) as e:
        print(f"error: cannot load inputs: {e}", file=sys.stderr)
        return 1

    # Select candidates (V-E1)
    candidates = select_candidates(acceptance, frequency, existing)

    # Assign tiers (V-E2, V-E4)
    tiers = assign_tiers(candidates, frequency, existing, overrides)

    # Sample per cell (V-E3)
    selected, cell_counts = sample_per_cell(candidates, tiers, frequency, args.cell_target)

    # Fetch definitions for selected new words
    definitions, def_stats = fetch_definitions(
        selected, args.lang, args.cache_dir, args.offline, args.refresh, existing,
        tiers, use_placeholder=args.placeholder
    )

    # Build output entries: existing + new
    entries = []
    # Existing entries (preserved with their tiers and definitions)
    for word, (w, tier, definition) in existing.items():
        entries.append((word, tier, definition))
    # New entries
    fetch_failed = 0
    for word in selected:
        tier = tiers[word]
        definition = definitions.get(word, "")
        if not definition:
            fetch_failed += 1
            continue  # Skip words without definitions
        entries.append((word, tier, definition))

    # Write output
    try:
        write_raw_tsv(args.out, entries)
    except OSError as e:
        print(f"error: cannot write output: {e}", file=sys.stderr)
        return 1

    # Stats report
    report = build_stats_report(
        args.lang, len(existing), len(selected) - fetch_failed, def_stats, cell_counts, args.cell_target
    )
    print(report, file=sys.stderr)

    # Exit code: 2 if some definitions could not be fetched (and no placeholder used)
    if not args.placeholder and (fetch_failed > 0 or def_stats["fetch_failed"] > 0):
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
