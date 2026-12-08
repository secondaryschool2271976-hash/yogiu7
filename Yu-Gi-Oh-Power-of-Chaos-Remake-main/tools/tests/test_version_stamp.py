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


# The APK side of the same fact: a published build must carry the stamp it claims, and
# build_info.json must name the same string. This is the gate that stops a lying label
# from replacing the build already on the release page.
import json
import sys
import zipfile
from pathlib import Path

import pytest

sys.path.insert(0, str(ROOT / "tools" / "android"))
import build_apk  # noqa: E402


def make_apk(path: Path, stamp=None, info_version="v0.48.451-custom-android"):
    with zipfile.ZipFile(path, "w") as archive:
        if stamp is not None:
            archive.writestr("assets/build_version.txt", stamp)
        archive.writestr("assets/build_info.json", json.dumps({"version": info_version}))
    return path


def test_gate_accepts_an_apk_that_names_its_own_version(tmp_path):
    apk = make_apk(tmp_path / "a.apk", stamp="0.48.451-custom-android\n")
    build_apk.verify_version_stamp(apk, ci_version="0.48.451-custom-android", tag="v0.48.451-custom-android")


def test_gate_refuses_an_apk_with_no_stamp(tmp_path):
    apk = make_apk(tmp_path / "b.apk", stamp=None)
    with pytest.raises(RuntimeError, match="no build_version.txt"):
        build_apk.verify_version_stamp(apk, ci_version="0.48.451-custom-android", tag="v0.48.451-custom-android")


def test_gate_refuses_a_stamp_that_disagrees_with_the_run(tmp_path):
    apk = make_apk(tmp_path / "c.apk", stamp="0.1.0-Abdo.135")
    with pytest.raises(RuntimeError, match="refusing to ship"):
        build_apk.verify_version_stamp(apk, ci_version="0.48.451-custom-android", tag="v0.48.451-custom-android")


def test_gate_refuses_metadata_that_names_another_version(tmp_path):
    apk = make_apk(tmp_path / "d.apk", stamp="0.48.451-custom-android", info_version="v0.1.0-Abdo.135")
    with pytest.raises(RuntimeError, match="build_info.json version"):
        build_apk.verify_version_stamp(apk, ci_version="0.48.451-custom-android", tag="v0.48.451-custom-android")


def test_gate_only_warns_outside_ci(tmp_path):
    apk = make_apk(tmp_path / "e.apk", stamp=None)
    build_apk.verify_version_stamp(apk, ci_version="", tag="v0.1.0-Abdo.135")


def test_tag_prefers_the_ci_run_number(monkeypatch):
    monkeypatch.setenv("GITHUB_RUN_NUMBER", "451")
    assert build_apk.ci_version_name() == "0.48.451-custom-android"
    monkeypatch.delenv("GITHUB_RUN_NUMBER")
    assert build_apk.ci_version_name() == ""
