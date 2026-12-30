"""RED-first unit tests for wikitext subset extraction and cleaning (task T006).

Covers research R-03 (documented wikitext subset) and R-04 (lemma detection).
Run: python3 -m unittest discover -s scripts/tests -v
"""

import unittest

from modloader import fixture, load_enrich


class TestCleanText(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.enrich = load_enrich()

    def test_templates_links_and_refs_are_cleaned(self):
        raw = "{{figuré|fr}} [[Personne]] qui porte de [[lourd]]s [[fardeau]]x.<ref>Exemple.</ref>"
        self.assertEqual(
            self.enrich.clean_text(raw), "Personne qui porte de lourds fardeaux."
        )

    def test_nested_templates_are_removed(self):
        self.assertEqual(self.enrich.clean_text("{{A|{{B|1}}}} [[mot]]"), "mot")

    def test_italic_markup_is_removed(self):
        self.assertEqual(
            self.enrich.clean_text("''Pluriel de'' [[chameau]]."), "Pluriel de chameau."
        )

    def test_category_links_are_dropped(self):
        self.assertEqual(
            self.enrich.clean_text("[[mot]] [[Catégorie:Nom en français]]"), "mot"
        )

    def test_template_only_cleans_to_empty(self):
        self.assertEqual(self.enrich.clean_text("{{ébauche-déf|fr}}"), "")


class TestExtractSenses(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.enrich = load_enrich()

    def test_lemma_page_yields_cleaned_senses_in_document_order(self):
        senses = self.enrich.extract_senses(fixture("fr_lemma_chameau.wiki"), "fr")
        self.assertEqual(
            senses,
            [
                "Mammifère ongulé de la famille des camélidés, caractérisé par la bosse "
                "qu'il porte sur le dos.",
                "Personne qui porte de lourds fardeaux.",
                "Travailleur acharné.",
            ],
        )

    def test_examples_and_non_definitional_sections_are_skipped(self):
        senses = self.enrich.extract_senses(fixture("fr_lemma_chameau.wiki"), "fr")
        joined = " ".join(senses)
        self.assertNotIn("Les chameaux sont domestiques", joined)  # #* example line
        self.assertNotIn("latin", joined.lower())  # étymologie section
        self.assertNotIn("ka.mə.to", joined)  # pron section

    def test_inflection_lines_are_not_definition_senses(self):
        # The verbe|flexion line is an inflection-of line (handled via lemma, R-04).
        senses = self.enrich.extract_senses(fixture("fr_lemma_chameau.wiki"), "fr")
        self.assertNotIn("indicatif présent", " ".join(senses))
        # The inflected page has only an inflection-of line.
        self.assertEqual(
            self.enrich.extract_senses(fixture("fr_inflected_chameaux.wiki"), "fr"), []
        )

    def test_senses_empty_after_cleaning_are_dropped(self):
        self.assertEqual(
            self.enrich.extract_senses(fixture("fr_empty_senses.wiki"), "fr"), []
        )

    def test_other_language_section_yields_nothing(self):
        self.assertEqual(
            self.enrich.extract_senses(fixture("fr_lemma_chameau.wiki"), "en"), []
        )


class TestExtractLemma(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.enrich = load_enrich()

    def test_text_inflection_line_yields_lemma(self):
        self.assertEqual(
            self.enrich.extract_lemma(fixture("fr_inflected_chameaux.wiki"), "fr"),
            "chameau",
        )

    def test_flexion_section_line_yields_lemma(self):
        # Conjugated forms live under {{S|verbe|fr|flexion}} (R-04).
        self.assertEqual(
            self.enrich.extract_lemma(fixture("fr_lemma_chameau.wiki"), "fr"),
            "chameler",
        )

    def test_template_inflection_yields_lemma(self):
        wikitext = (
            "== {{langue|fr}} ==\n"
            "=== {{S|nom|fr|m}} ===\n"
            "# {{fr-form of|chameau}}\n"
        )
        self.assertEqual(self.enrich.extract_lemma(wikitext, "fr"), "chameau")

    def test_real_definition_pages_yield_no_lemma(self):
        self.assertIsNone(
            self.enrich.extract_lemma(fixture("fr_contains_word_chameau.wiki"), "fr")
        )
        self.assertIsNone(
            self.enrich.extract_lemma(fixture("fr_empty_senses.wiki"), "fr")
        )

    def test_real_world_patterns(self):
        # Patterns observed on live fr.wiktionary.org pages (2026-12-30):
        # sense line without space after '#', anchor links, 'du verbe' lines,
        # and senses wrapped over two lines.
        flex = fixture("fr_flexion_abaissante.wiki")
        self.assertEqual(self.enrich.extract_senses(flex, "fr"), [])
        self.assertEqual(self.enrich.extract_lemma(flex, "fr"), "abaissant")

        verbe = fixture("fr_verbe_abaisses.wiki")
        # 'Pluriel de' and both conjugation lines are inflection-of lines.
        self.assertEqual(self.enrich.extract_senses(verbe, "fr"), [])
        self.assertEqual(self.enrich.extract_lemma(verbe, "fr"), "abaisse")

    def test_anchor_links_are_cleaned(self):
        self.assertEqual(
            self.enrich.clean_text("''Féminin singulier de'' [[abaissant#fr-adj|abaissant]]."),
            "Féminin singulier de abaissant.",
        )

    def test_wrapped_sense_lines_are_merged(self):
        wikitext = (
            "== {{langue|fr}} ==\n"
            "=== {{S|nom|fr|m}} ===\n"
            "# Un [[mammifère]] dont la definition continue\n"
            "sur la [[ligne]] suivante.\n"
        )
        self.assertEqual(
            self.enrich.extract_senses(wikitext, "fr"),
            ["Un mammifère dont la definition continue sur la ligne suivante."],
        )


if __name__ == "__main__":
    unittest.main()
