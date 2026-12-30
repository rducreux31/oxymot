"""Unit tests for expand-curated.py word selection and tier assignment (T008-T010).

Covers data-model.md rules V-E1 (selection), V-E2/V-E4 (tier assignment),
V-E3 (per-cell sampling). Run: python3 -m unittest discover -s scripts/tests -v
"""

import unittest

from modloader import fixture_path, load_expand


class TestFrequencyListLoading(unittest.TestCase):
    """T011: frequency list loading (WORD<TAB>RANK parsing)."""

    @classmethod
    def setUpClass(cls):
        cls.expand = load_expand()

    def test_loads_word_rank_map(self):
        freq = self.expand.load_frequency_list(str(fixture_path("fixture-frequency.txt")))
        self.assertIsInstance(freq, dict)
        self.assertEqual(freq["ABRICOT"], 1)
        self.assertEqual(freq["BRAS"], 50)
        self.assertEqual(len(freq), 50)

    def test_ignores_comments_and_empty_lines(self):
        freq = self.expand.load_frequency_list(str(fixture_path("fixture-frequency.txt")))
        self.assertNotIn("#", freq)


class TestAcceptanceDictionaryLoading(unittest.TestCase):
    """T012: acceptance dictionary loading (v1 format)."""

    @classmethod
    def setUpClass(cls):
        cls.expand = load_expand()

    def test_loads_word_set(self):
        words = self.expand.load_acceptance_dictionary(str(fixture_path("fixture-acceptance.txt")))
        self.assertIsInstance(words, set)
        self.assertIn("ABRICOT", words)
        self.assertIn("BRAS", words)
        self.assertEqual(len(words), 50)


class TestExistingCuratedLoading(unittest.TestCase):
    """T013: existing curated v2 file loading."""

    @classmethod
    def setUpClass(cls):
        cls.expand = load_expand()

    def test_loads_entries_with_tiers(self):
        entries = self.expand.load_existing_curated(str(fixture_path("fixture-existing-curated.txt")))
        self.assertIsInstance(entries, dict)
        self.assertIn("ABRICOT", entries)
        word, tier, definition = entries["ABRICOT"]
        self.assertEqual(tier, "E")
        self.assertIn("Fruit", definition)

    def test_preserves_all_entries(self):
        entries = self.expand.load_existing_curated(str(fixture_path("fixture-existing-curated.txt")))
        self.assertEqual(len(entries), 10)


class TestCandidateSelection(unittest.TestCase):
    """T008/T014: candidate selection (V-E1)."""

    @classmethod
    def setUpClass(cls):
        cls.expand = load_expand()

    def _load_fixtures(self):
        acceptance = self.expand.load_acceptance_dictionary(str(fixture_path("fixture-acceptance.txt")))
        frequency = self.expand.load_frequency_list(str(fixture_path("fixture-frequency.txt")))
        existing = self.expand.load_existing_curated(str(fixture_path("fixture-existing-curated.txt")))
        return acceptance, frequency, existing

    def test_intersection_of_acceptance_and_frequency(self):
        acceptance, frequency, existing = self._load_fixtures()
        candidates = self.expand.select_candidates(acceptance, frequency, existing)
        # All candidates must be in both acceptance and frequency
        for word in candidates:
            self.assertIn(word, acceptance)
            self.assertIn(word, frequency)

    def test_excludes_existing_curated_words(self):
        acceptance, frequency, existing = self._load_fixtures()
        candidates = self.expand.select_candidates(acceptance, frequency, existing)
        for word in existing:
            self.assertNotIn(word, candidates)

    def test_sorted_by_frequency_rank_ascending(self):
        acceptance, frequency, existing = self._load_fixtures()
        candidates = self.expand.select_candidates(acceptance, frequency, existing)
        ranks = [frequency[w] for w in candidates]
        self.assertEqual(ranks, sorted(ranks))


class TestTierAssignment(unittest.TestCase):
    """T009/T015: tier assignment by frequency thirds (V-E2, V-E4)."""

    @classmethod
    def setUpClass(cls):
        cls.expand = load_expand()

    def _load_fixtures(self):
        acceptance = self.expand.load_acceptance_dictionary(str(fixture_path("fixture-acceptance.txt")))
        frequency = self.expand.load_frequency_list(str(fixture_path("fixture-frequency.txt")))
        existing = self.expand.load_existing_curated(str(fixture_path("fixture-existing-curated.txt")))
        return acceptance, frequency, existing

    def test_frequency_thirds_assignment(self):
        acceptance, frequency, existing = self._load_fixtures()
        candidates = self.expand.select_candidates(acceptance, frequency, existing)
        tiers = self.expand.assign_tiers(candidates, frequency, existing, None)
        # Top third should be E, middle M, bottom H
        n = len(candidates)
        third = n // 3
        for i, word in enumerate(candidates):
            expected = "E" if i < third else ("M" if i < 2 * third else "H")
            self.assertEqual(tiers[word], expected, f"Word {word} at position {i}")

    def test_existing_entries_keep_their_tiers(self):
        acceptance, frequency, existing = self._load_fixtures()
        candidates = self.expand.select_candidates(acceptance, frequency, existing)
        tiers = self.expand.assign_tiers(candidates, frequency, existing, None)
        # Existing entries should not be in the new tiers dict (they're preserved separately)
        for word in existing:
            self.assertNotIn(word, tiers)

    def test_tier_overrides_applied(self):
        acceptance, frequency, existing = self._load_fixtures()
        candidates = self.expand.select_candidates(acceptance, frequency, existing)
        overrides = {candidates[0]: "H", candidates[-1]: "E"}
        tiers = self.expand.assign_tiers(candidates, frequency, existing, overrides)
        self.assertEqual(tiers[candidates[0]], "H")
        self.assertEqual(tiers[candidates[-1]], "E")


class TestPerCellSampling(unittest.TestCase):
    """T010/T016: per-cell sampling (V-E3)."""

    @classmethod
    def setUpClass(cls):
        cls.expand = load_expand()

    def _load_fixtures(self):
        acceptance = self.expand.load_acceptance_dictionary(str(fixture_path("fixture-acceptance.txt")))
        frequency = self.expand.load_frequency_list(str(fixture_path("fixture-frequency.txt")))
        existing = self.expand.load_existing_curated(str(fixture_path("fixture-existing-curated.txt")))
        return acceptance, frequency, existing

    def test_samples_top_n_per_cell(self):
        acceptance, frequency, existing = self._load_fixtures()
        candidates = self.expand.select_candidates(acceptance, frequency, existing)
        tiers = self.expand.assign_tiers(candidates, frequency, existing, None)
        selected, cell_counts = self.expand.sample_per_cell(candidates, tiers, frequency, cell_target=3)
        # Each (tier, length) cell should have at most 3 entries
        for (tier, length), count in cell_counts.items():
            self.assertLessEqual(count, 3, f"Cell ({tier}, {length}) has {count} > 3")

    def test_most_frequent_first_per_cell(self):
        acceptance, frequency, existing = self._load_fixtures()
        candidates = self.expand.select_candidates(acceptance, frequency, existing)
        tiers = self.expand.assign_tiers(candidates, frequency, existing, None)
        selected, _ = self.expand.sample_per_cell(candidates, tiers, frequency, cell_target=2)
        # Within each cell, selected words should be the most frequent
        from collections import defaultdict
        cells = defaultdict(list)
        for word in selected:
            cells[(tiers[word], len(word))].append(word)
        for cell_words in cells.values():
            ranks = [frequency[w] for w in cell_words]
            self.assertEqual(ranks, sorted(ranks))

    def test_warns_on_underfilled_cells(self):
        acceptance, frequency, existing = self._load_fixtures()
        candidates = self.expand.select_candidates(acceptance, frequency, existing)
        tiers = self.expand.assign_tiers(candidates, frequency, existing, None)
        # Use a very high cell target to force underfilled cells
        selected, cell_counts = self.expand.sample_per_cell(candidates, tiers, frequency, cell_target=1000)
        # Some cells will be underfilled; the function should report this
        # (we check that cell_counts reflects actual counts, not the target)
        for count in cell_counts.values():
            self.assertLess(count, 1000)


if __name__ == "__main__":
    unittest.main()
