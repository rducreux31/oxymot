"""Unit tests for cache behavior and offline/refresh modes (task T016).

Covers research R-05 and data-model.md rules E-03/E-04/E-05.
Run: python3 -m unittest discover -s scripts/tests -v
"""

import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from modloader import load_enrich


class TestCacheBehavior(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.enrich = load_enrich()

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.cache_dir = self.tmp.name

    def tearDown(self):
        self.tmp.cleanup()

    def _write_cache(self, word, wikitext):
        path = Path(self.cache_dir) / "fr" / f"{word}.wiki.json"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(
            json.dumps(
                {
                    "word": word,
                    "lang": "fr",
                    "wikitext": wikitext,
                    "fetched_at": "2026-12-30T00:00:00+00:00",
                    "revision_id": 1,
                }
            ),
            encoding="utf-8",
        )

    def test_cache_hit_avoids_network(self):
        self._write_cache("CHAMEAU", "== {{langue|fr}} ==\nwiki")
        with mock.patch.object(
            self.enrich, "fetch_wikitext", side_effect=AssertionError("network!")
        ):
            wt = self.enrich.get_page("fr", "CHAMEAU", self.cache_dir, False, False)
        self.assertEqual(wt, "== {{langue|fr}} ==\nwiki")

    def test_offline_cache_miss_returns_none_without_network(self):
        with mock.patch.object(
            self.enrich, "fetch_wikitext", side_effect=AssertionError("network!")
        ):
            wt = self.enrich.get_page("fr", "INCONNU", self.cache_dir, True, False)
        self.assertIsNone(wt)

    def test_refresh_ignores_cache(self):
        self._write_cache("CHAMEAU", "old")
        with mock.patch.object(
            self.enrich, "fetch_wikitext", return_value=("new", 2)
        ) as fetch:
            wt = self.enrich.get_page("fr", "CHAMEAU", self.cache_dir, False, True)
        self.assertEqual(wt, "new")
        fetch.assert_called_once()

    def test_fetch_populates_cache(self):
        with mock.patch.object(
            self.enrich, "fetch_wikitext", return_value=("wiki", 42)
        ):
            wt = self.enrich.get_page("fr", "CHAMEAU", self.cache_dir, False, False)
        self.assertEqual(wt, "wiki")
        record = json.loads(
            (Path(self.cache_dir) / "fr" / "CHAMEAU.wiki.json").read_text(
                encoding="utf-8"
            )
        )
        self.assertEqual(record["wikitext"], "wiki")
        self.assertEqual(record["revision_id"], 42)
        self.assertEqual(record["word"], "CHAMEAU")
        self.assertEqual(record["lang"], "fr")
        self.assertIn("fetched_at", record)

    def test_corrupted_cache_entry_triggers_refetch(self):
        path = Path(self.cache_dir) / "fr" / "CHAMEAU.wiki.json"
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("not json{", encoding="utf-8")
        with mock.patch.object(
            self.enrich, "fetch_wikitext", return_value=("fresh", 3)
        ):
            wt = self.enrich.get_page("fr", "CHAMEAU", self.cache_dir, False, False)
        self.assertEqual(wt, "fresh")

    def test_offline_and_refresh_are_mutually_exclusive(self):
        with self.assertRaises(SystemExit) as ctx:
            self.enrich.main(
                [
                    "--lang", "fr",
                    "--input", "x",
                    "--out", "y",
                    "--offline",
                    "--refresh",
                ]
            )
        self.assertEqual(ctx.exception.code, 1)


class TestOfflinePipelineFallback(unittest.TestCase):
    """E-03/E-04: offline cache miss keeps the current definition."""

    @classmethod
    def setUpClass(cls):
        cls.enrich = load_enrich()

    def test_fetch_failure_keeps_current_definition(self):
        with tempfile.TemporaryDirectory() as cache_dir:
            entries = [("CHAMEAU", "M", "Mot courant.")]
            results, counts = self.enrich.enrich_entries(
                entries, "fr", cache_dir, offline=True, refresh=False
            )
        self.assertEqual(results[0][2], "Mot courant.")
        self.assertEqual(results[0][3], "fetch_failed")
        self.assertEqual(counts["fetch_failed"], 1)


if __name__ == "__main__":
    unittest.main()
