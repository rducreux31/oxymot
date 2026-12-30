"""Shared loader for scripts/enrich-definitions.py (filename contains a hyphen)."""

import importlib.util
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "enrich-definitions.py"
FIXTURES = Path(__file__).resolve().parent / "fixtures"


def load_enrich():
    spec = importlib.util.spec_from_file_location("enrich_definitions", SCRIPT)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def fixture(name: str) -> str:
    return (FIXTURES / name).read_text(encoding="utf-8")
