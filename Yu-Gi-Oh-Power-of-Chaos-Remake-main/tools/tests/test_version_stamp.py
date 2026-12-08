"""The CI writes game/build_version.txt; every export preset must ship it.

Without this the file is only a dev artifact and the installed app falls back to the
frozen application/config/version, which is what the title-screen label showed.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PRESETS = ROOT / "game" / "export_presets.cfg"


def test_every_export_preset_ships_the_version_stamp():
    filters = [line for line in PRESETS.read_text(encoding="utf8").splitlines()
               if line.startswith("include_filter=")]
    assert len(filters) == 2, f"expected two export presets, found {len(filters)} filters"
    for line in filters:
        assert "build_version.txt" in line, f"preset filter does not ship the stamp: {line}"
