"""End-to-end pipeline and failure-safety tests (tasks T019/T020).

Covers data-model.md rules E-01..E-05 and the contract in
contracts/enrich-script.md. Uses fixture wikitext pages and a throwaway cache;
no network. Run: python3 -m unittest discover -s scripts/tests -v
"""

import contextlib
import io
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from modloader import FIXTURES, load_enrich

REPO_ROOT = Path(__file__).resolve().parent.parent.parent

SAMPLE_CURATED = """# oxymot-dictionary-format: 2
CHAMEAU\tM\tMot courant.
CHAMEAUX\tM\tMot courant.
BIDULET\tE\tMot courant.
XYZZYXX\tH\tMot courant.
"""

BIDULET_WIKITEXT = (
    "== {{langue|fr}} ==\n"
    "=== {{S|nom|fr|m}} ===\n"
    "# Un '''bidulet''' que l'on ne sait pas nommer.\n"
)


def _write_cache(cache_dir: Path, key: str, wikitext: str):
    path = cache_dir / "fr" / f"{key}.wiki.json"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(
        json.dumps(
            {
                "word": key,
                "lang": "fr",
                "wikitext": wikitext,
                "fetched_at": "2026-12-30T00:00:00+00:00",
                "revision_id": 1,
            }
        ),
        encoding="utf-8",
    )


class PipelineCase(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.enrich = load_enrich()

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        root = Path(self.tmp.name)
        self.cache_dir = root / "cache"
        self.input_path = root / "input.txt"
        self.out_path = root / "out.tsv"
        self.input_path.write_text(SAMPLE_CURATED, encoding="utf-8")
        lemma = (FIXTURES / "fr_lemma_chameau.wiki").read_text(encoding="utf-8")
        _write_cache(self.cache_dir, "CHAMEAU", lemma)
        _write_cache(self.cache_dir, "chameau", lemma)  # lemma key (R-04)
        _write_cache(
            self.cache_dir,
            "CHAMEAUX",
            (FIXTURES / "fr_inflected_chameaux.wiki").read_text(encoding="utf-8"),
        )
        _write_cache(self.cache_dir, "BIDULET", BIDULET_WIKITEXT)
        # XYZZYXX intentionally absent from the cache.

    def tearDown(self):
        self.tmp.cleanup()

    def _run(self, *extra):
        stderr = io.StringIO()
        with contextlib.redirect_stderr(stderr):
            code = self.enrich.main(
                [
                    "--lang", "fr",
                    "--input", str(self.input_path),
                    "--out", str(self.out_path),
                    "--cache-dir", str(self.cache_dir),
                    "--offline",
                    *extra,
                ]
            )
        return code, stderr.getvalue()

    def _rows(self):
        rows = {}
        for line in self.out_path.read_text(encoding="utf-8").splitlines():
            if line.startswith("#"):
                continue
            word, tier, definition = line.split("\t")
            rows[word] = (tier, definition)
        return rows


class TestEndToEndPipeline(PipelineCase):
    """T019: fixture cache -> TSV -> prepare-curated.py validation."""

    def test_pipeline_and_validator(self):
        code, report = self._run()
        self.assertEqual(code, 0, report)
        self.assertIn("Fetch failed:             1", report)
        rows = self._rows()

        # E-01: WORD and TIER preserved exactly.
        self.assertEqual(set(rows), {"CHAMEAU", "CHAMEAUX", "BIDULET", "XYZZYXX"})
        self.assertEqual(rows["CHAMEAU"][0], "M")
        self.assertEqual(rows["CHAMEAUX"][0], "M")
        self.assertEqual(rows["BIDULET"][0], "E")
        self.assertEqual(rows["XYZZYXX"][0], "H")

        # Own-page sense selected for CHAMEAU.
        self.assertEqual(
            rows["CHAMEAU"][1],
            "Mammifère ongulé de la famille des camélidés, caractérisé par la "
            "bosse qu'il porte sur le dos.",
        )
        # Lemma fallback for the inflected form CHAMEAUX (R-04).
        self.assertEqual(rows["CHAMEAUX"][1], rows["CHAMEAU"][1])
        # Sense containing the target word rejected -> current definition kept.
        self.assertEqual(rows["BIDULET"][1], "Mot courant.")
        # Offline cache miss -> current definition kept (E-03/E-04).
        self.assertEqual(rows["XYZZYXX"][1], "Mot courant.")

        # E-02: no emitted definition contains its target word (V-D4 rule).
        for word, (_tier, definition) in rows.items():
            self.assertNotIn(
                self.enrich.normalize(word),
                self.enrich.tokenize(definition),
                f"{word} contained in its definition",
            )

        # The existing validator accepts the TSV (sole validator/writer).
        validated = self.out_path.parent / "validated.txt"
        proc = subprocess.run(
            [
                sys.executable,
                str(REPO_ROOT / "scripts" / "prepare-curated.py"),
                "--lang", "fr",
                "--input", str(self.out_path),
                "--out", str(validated),
            ],
            capture_output=True,
            text=True,
        )
        self.assertEqual(proc.returncode, 0, proc.stderr)
        self.assertTrue(validated.exists())

    def test_repeated_runs_are_byte_identical(self):
        """E-05: same cache contents -> byte-identical output."""
        code1, _ = self._run()
        first = self.out_path.read_bytes()
        code2, _ = self._run()
        second = self.out_path.read_bytes()
        self.assertEqual((code1, code2), (0, 0))
        self.assertEqual(first, second)


class TestFailureSafety(PipelineCase):
    """T020: failures never corrupt existing files (E-03/E-04)."""

    def test_empty_cache_keeps_all_current_definitions(self):
        empty = Path(self.tmp.name) / "empty-cache"
        stderr = io.StringIO()
        with contextlib.redirect_stderr(stderr):
            code = self.enrich.main(
                [
                    "--lang", "fr",
                    "--input", str(self.input_path),
                    "--out", str(self.out_path),
                    "--cache-dir", str(empty),
                    "--offline",
                ]
            )
        self.assertEqual(code, 0)
        self.assertIn("Fetch failed:             4", stderr.getvalue())
        rows = self._rows()
        for word in rows:
            self.assertEqual(rows[word][1], "Mot courant.")

    def test_invalid_input_format_exits_2_without_output(self):
        bad = Path(self.tmp.name) / "bad.txt"
        bad.write_text("not a curated file\n", encoding="utf-8")
        stderr = io.StringIO()
        with contextlib.redirect_stderr(stderr):
            code = self.enrich.main(
                [
                    "--lang", "fr",
                    "--input", str(bad),
                    "--out", str(self.out_path),
                    "--cache-dir", str(self.cache_dir),
                    "--offline",
                ]
            )
        self.assertEqual(code, 2)
        self.assertFalse(self.out_path.exists())

    def test_unreadable_input_exits_1_without_output(self):
        stderr = io.StringIO()
        with contextlib.redirect_stderr(stderr):
            code = self.enrich.main(
                [
                    "--lang", "fr",
                    "--input", str(Path(self.tmp.name) / "missing.txt"),
                    "--out", str(self.out_path),
                    "--cache-dir", str(self.cache_dir),
                    "--offline",
                ]
            )
        self.assertEqual(code, 1)
        self.assertFalse(self.out_path.exists())


if __name__ == "__main__":
    unittest.main()
