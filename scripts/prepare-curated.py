#!/usr/bin/env python3
"""Prepare and validate Oxymot curated dictionary files (format v2).

Pipeline (build-time, maintainer-only — the app only READS the derived files):
    input TSV (WORD<TAB>TIER<TAB>definition)
      -> V-D1: header + 3-tab-field + tier-code checks
      -> V-D2: word normalization (NFD, strip marks, uppercase, A-Z, 7-10) + dedupe
      -> V-D3: non-empty definition
      -> V-D4: whole-word non-containment of word in normalized definition
      -> V-D5: coverage floor >=50 entries per (language, tier, length) cell
      -> V-D6: every curated word exists in the v1 acceptance list
      -> emit <lang>-curated.txt with the format v2 header

Usage:
    scripts/prepare-curated.py --lang fr --input raw.tsv --out data/dictionaries/fr-curated.txt \
        [--acceptance data/dictionaries/fr.txt] [--strict]

Validation rules (data-model.md V-D1...V-D6):
    V-D1 (format):    header '# oxymot-dictionary-format: 2'; every non-comment
                      line has exactly 3 tab-separated fields; tier in {E,M,H}.
    V-D2 (word):      normalized form is pure A-Z, 7-10 letters; no duplicates.
    V-D3 (definition): non-empty.
    V-D4 (non-containment): no whole-word token of the normalized definition
                      equals the normalized word. Inflected-form near-misses
                      are reported as warnings.
    V-D5 (coverage):  >=10 entries per (language, tier, length) cell — 24 cells,
                      >=240 total. Without --strict: warning. With --strict: error.
                      (Reduced from 50/cell per user decision 2026-12-30.)
    V-D6 (acceptance): every curated word MUST exist in the v1 acceptance list.
"""

import argparse
import sys
import unicodedata
from collections import defaultdict

FORMAT_HEADER = "# oxymot-dictionary-format: 2"
MIN_LEN = 7
MAX_LEN = 10
TIER_CODES = {"E", "M", "H"}
COVERAGE_FLOOR = 10  # Reduced from 50 per user decision 2026-12-30

TIER_NAMES = {"E": "EASY", "M": "MEDIUM", "H": "HARD"}


def normalize(text: str) -> str:
    """NFD-decompose, strip combining marks, uppercase (mirrors src/dict/normalize.vala)."""
    decomposed = unicodedata.normalize("NFD", text)
    stripped = "".join(c for c in decomposed if not unicodedata.combining(c))
    return stripped.upper()


def tokenize(text: str) -> list[str]:
    """Split normalized text into A-Z tokens (research R-02)."""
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


def load_acceptance_list(path: str) -> set[str]:
    """Load a v1 acceptance list into a set of normalized words."""
    words = set()
    with open(path, "r", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            words.add(line)
    return words


def validate_and_build(input_path: str, out_path: str, lang: str,
                       acceptance_path: str | None, strict: bool) -> int:
    errors: list[str] = []
    warnings: list[str] = []
    entries: dict[str, tuple[str, str]] = {}  # word -> (tier_code, definition)
    cell_counts: dict[tuple[str, int], int] = defaultdict(int)

    acceptance_words: set[str] | None = None
    if acceptance_path:
        acceptance_words = load_acceptance_list(acceptance_path)

    with open(input_path, "r", encoding="utf-8") as f:
        line_num = 0
        header_seen = False
        for raw_line in f:
            line_num += 1
            line = raw_line.rstrip("\n\r")

            if not line:
                continue

            if line.startswith("#"):
                if line.startswith("# oxymot-dictionary-format:"):
                    header_seen = True
                    version = line.split(":", 1)[1].strip()
                    if version != "2":
                        errors.append(f"Line {line_num}: format version '{version}' != 2 (V-D1)")
                continue

            if not header_seen:
                errors.append(f"Line {line_num}: missing format header before first entry (V-D1)")
                header_seen = True  # only report once

            # V-D1: exactly 3 tab-separated fields
            fields = line.split("\t")
            if len(fields) != 3:
                errors.append(
                    f"Line {line_num}: expected 3 tab-separated fields, got {len(fields)} (V-D1)")
                continue

            raw_word, tier_code, definition = fields

            # V-D1: tier code valid
            if tier_code not in TIER_CODES:
                errors.append(
                    f"Line {line_num}: invalid tier code '{tier_code}' (V-D1)")
                continue

            # V-D2: word normalization
            word = normalize(raw_word)
            if not word or not word.isascii() or not word.isalpha():
                errors.append(
                    f"Line {line_num}: word '{raw_word}' not pure A-Z after normalization (V-D2)")
                continue
            if not (MIN_LEN <= len(word) <= MAX_LEN):
                errors.append(
                    f"Line {line_num}: word '{word}' length {len(word)} outside {MIN_LEN}-{MAX_LEN} (V-D2)")
                continue
            if word in entries:
                errors.append(
                    f"Line {line_num}: duplicate word '{word}' (V-D2)")
                continue

            # V-D3: non-empty definition
            if not definition.strip():
                errors.append(
                    f"Line {line_num}: empty definition for '{word}' (V-D3)")
                continue

            # V-D4: whole-word non-containment
            def_tokens = tokenize(definition)
            if word in def_tokens:
                errors.append(
                    f"Line {line_num}: definition contains the word '{word}' as a whole word (V-D4/FR-007)")
                continue

            # V-D4 warnings: inflected-form near-misses (word is a prefix of a token)
            for token in def_tokens:
                if token != word and (token.startswith(word) or word.startswith(token)):
                    warnings.append(
                        f"Line {line_num}: possible inflected form — word '{word}' vs token '{token}' in definition (V-D4 warning)")

            # V-D6: acceptance cross-check
            if acceptance_words is not None and word not in acceptance_words:
                errors.append(
                    f"Line {line_num}: word '{word}' not in v1 acceptance list (V-D6)")
                continue

            entries[word] = (tier_code, definition)
            cell_counts[(tier_code, len(word))] += 1

    # V-D5: coverage floor per (tier, length) cell
    for tier_code in TIER_CODES:
        for length in range(MIN_LEN, MAX_LEN + 1):
            count = cell_counts.get((tier_code, length), 0)
            if count < COVERAGE_FLOOR:
                msg = (f"Cell ({TIER_NAMES[tier_code]}, {length} letters): "
                       f"{count} entries < {COVERAGE_FLOOR} floor (V-D5/SC-003)")
                if strict:
                    errors.append(msg)
                else:
                    warnings.append(msg)

    # Report
    total = len(entries)
    print(f"\n=== Validation Report: {lang} ===", file=sys.stderr)
    print(f"Total valid entries: {total}", file=sys.stderr)
    print(f"\nCoverage per (tier, length) cell:", file=sys.stderr)
    for tier_code in ["E", "M", "H"]:
        for length in range(MIN_LEN, MAX_LEN + 1):
            count = cell_counts.get((tier_code, length), 0)
            flag = "OK" if count >= COVERAGE_FLOOR else ("ERROR" if strict else "WARN")
            print(f"  {TIER_NAMES[tier_code]:6s} {length:2d} letters: {count:4d}  [{flag}]",
                  file=sys.stderr)

    if warnings:
        print(f"\n{len(warnings)} warning(s):", file=sys.stderr)
        for w in warnings:
            print(f"  WARN: {w}", file=sys.stderr)

    if errors:
        print(f"\n{len(errors)} error(s):", file=sys.stderr)
        for e in errors:
            print(f"  ERROR: {e}", file=sys.stderr)
        return 1

    # Write output file (sorted by word, byte order)
    if total > 0:
        with open(out_path, "w", encoding="utf-8", newline="\n") as o:
            o.write(FORMAT_HEADER + "\n")
            o.write(f"# {lang} curated dictionary — see NOTICE.md for attribution\n")
            o.write("# Format: WORD<TAB>TIER<TAB>definition (E/M/H)\n")
            for word in sorted(entries.keys()):
                tier_code, definition = entries[word]
                o.write(f"{word}\t{tier_code}\t{definition}\n")
        print(f"\nWrote {total} entries to {out_path}", file=sys.stderr)

    return 0 if total > 0 else 1


def main() -> int:
    p = argparse.ArgumentParser(
        description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--lang", required=True, help="language code, e.g. fr / en")
    p.add_argument("--input", required=True,
                   help="input TSV file (WORD<TAB>TIER<TAB>definition per line)")
    p.add_argument("--out", required=True, help="output curated dictionary file")
    p.add_argument("--acceptance", default=None,
                   help="v1 acceptance list for V-D6 cross-check")
    p.add_argument("--strict", action="store_true",
                   help="treat coverage floor violations as errors (V-D5)")
    args = p.parse_args()

    return validate_and_build(args.input, args.out, args.lang,
                              args.acceptance, args.strict)


if __name__ == "__main__":
    sys.exit(main())
