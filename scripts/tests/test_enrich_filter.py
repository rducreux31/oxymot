"""RED-first unit tests for candidate filtering and fallback (task T007).

Covers data-model.md rules E-02 (CandidateSense.qualifies) and E-03
(EnrichmentInput.current_definition fallback), implementing the V-D4
whole-word non-containment rule.
Run: python3 -m unittest discover -s scripts/tests -v
"""

import unittest

from modloader import load_enrich


class TestSenseQualifies(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.enrich = load_enrich()

    def test_sense_containing_target_word_is_rejected(self):
        self.assertFalse(
            self.enrich.sense_qualifies(
                "Grand mammifère appelé chameau dans les déserts.", "CHAMEAU"
            )
        )

    def test_containment_is_case_and_accent_insensitive(self):
        self.assertFalse(
            self.enrich.sense_qualifies("Un élève studieux.", "ÉLÈVE")
        )
        self.assertFalse(
            self.enrich.sense_qualifies("Le CHAMEAU du désert.", "chameau")
        )

    def test_non_containing_sense_qualifies(self):
        self.assertTrue(
            self.enrich.sense_qualifies(
                "Mammifère ongulé de la famille des camélidés.", "CHAMEAU"
            )
        )

    def test_whole_word_rule_inflected_form_is_not_containment(self):
        # V-D4 is whole-word: CHAMEAU does not equal CHAMEAUX.
        self.assertTrue(
            self.enrich.sense_qualifies("Pluriel de chameau.", "CHAMEAUX")
        )

    def test_empty_sense_is_rejected(self):
        self.assertFalse(self.enrich.sense_qualifies("", "CHAMEAU"))
        self.assertFalse(self.enrich.sense_qualifies("   ", "CHAMEAU"))

    def test_substring_containment_is_rejected(self):
        # The runtime integration test (test_difficulty_flow.vala, FR-007)
        # asserts !normalized_def.contains(target): substring containment must
        # be rejected, not only whole-word (e.g., ABRICOT in "abricotier").
        self.assertFalse(
            self.enrich.sense_qualifies("Fruit de l'abricotier.", "ABRICOT")
        )
        # Plural forms: whole-word allows CHAMEAU in "chameaux", substring
        # containment (runtime rule) rejects it.
        self.assertFalse(
            self.enrich.sense_qualifies("Les chameaux sont domestiques.", "CHAMEAU")
        )


class TestSelectDefinition(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.enrich = load_enrich()

    def test_first_qualifying_sense_is_selected_in_order(self):
        definition, source = self.enrich.select_definition(
            ["Grand mammifère appelé chameau.", "Mammifère ongulé."],
            "CHAMEAU",
            "Mot courant.",
        )
        self.assertEqual(definition, "Mammifère ongulé.")
        self.assertEqual(source, "sense")

    def test_fallback_to_current_definition_when_none_qualify(self):
        definition, source = self.enrich.select_definition(
            ["Grand mammifère appelé chameau."], "CHAMEAU", "Mot courant."
        )
        self.assertEqual(definition, "Mot courant.")
        self.assertEqual(source, "fallback")

    def test_fallback_when_no_candidates(self):
        definition, source = self.enrich.select_definition(
            [], "CHAMEAU", "Mot courant."
        )
        self.assertEqual(definition, "Mot courant.")
        self.assertEqual(source, "fallback")


class TestOverrides(unittest.TestCase):
    """Maintainer overrides: applied after selection, still rule-checked."""

    @classmethod
    def setUpClass(cls):
        cls.enrich = load_enrich()

    def _entries(self):
        return [("CHAMEAU", "M", "Mot courant.")]

    def test_override_applied_when_qualifying(self):
        import tempfile
        with tempfile.TemporaryDirectory() as cache_dir:
            # Empty cache + offline -> would be fetch_failed without override.
            results, counts = self.enrich.enrich_entries(
                self._entries(), "fr", cache_dir, True, False,
                overrides={"CHAMEAU": "Mammifère à bosse."},
            )
        self.assertEqual(results[0][2], "Mammifère à bosse.")
        self.assertEqual(results[0][3], "override")
        self.assertEqual(counts["override"], 1)

    def test_override_rejected_when_containing_target(self):
        import tempfile
        with tempfile.TemporaryDirectory() as cache_dir:
            results, counts = self.enrich.enrich_entries(
                self._entries(), "fr", cache_dir, True, False,
                overrides={"CHAMEAU": "Un chameau du désert."},
            )
        # Rejected -> falls back to the fetch_failed path (current definition).
        self.assertEqual(results[0][2], "Mot courant.")
        self.assertEqual(counts["override"], 0)


if __name__ == "__main__":
    unittest.main()
