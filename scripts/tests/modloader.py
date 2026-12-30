"""Shared loader for scripts with hyphens in filenames."""

import importlib.util
from pathlib import Path

SCRIPTS_DIR = Path(__file__).resolve().parent.parent
FIXTURES = Path(__file__).resolve().parent / "fixtures"


def _load(name: str, filename: str):
    spec = importlib.util.spec_from_file_location(name, SCRIPTS_DIR / filename)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def load_enrich():
    return _load("enrich_definitions", "enrich-definitions.py")


def load_expand():
    return _load("expand_curated", "expand-curated.py")


def fixture(name: str) -> str:
    return (FIXTURES / name).read_text(encoding="utf-8")


def fixture_path(name: str) -> Path:
    return FIXTURES / name
