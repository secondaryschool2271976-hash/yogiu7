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


def test_the_label_comes_from_the_counter_and_not_from_the_run_number(monkeypatch):
    # The run number is shared by every workflow in the repository, and it once labelled a
    # release with a number that belonged to a different workflow's run. tools/build_android.py
    # decodes game/tools/build_counter.txt in the checkout and passes the string down.
    monkeypatch.setenv("GITHUB_RUN_NUMBER", "451")
    monkeypatch.setenv("BUILD_VERSION_NAME", "1.3.5-\u0282\u0126\u03b1dow-android")
    assert build_apk.ci_version_name() == "1.3.5-\u0282\u0126\u03b1dow-android"


def test_a_ci_build_with_no_counter_string_is_refused(monkeypatch):
    # Silently falling back to the run number is what this replaces: an unlabelled CI build
    # must fail loudly instead of shipping a label nobody chose. The refusal lives in main()
    # because prepare_android_public.py imports this module and an import-time raise breaks it.
    monkeypatch.setenv("GITHUB_RUN_NUMBER", "451")
    monkeypatch.delenv("BUILD_VERSION_NAME", raising=False)
    monkeypatch.setattr(build_apk, "CI_VERSION", "")
    assert build_apk.ci_version_name() == ""
    with pytest.raises(RuntimeError, match="BUILD_VERSION_NAME is empty"):
        build_apk.main()


def test_outside_ci_there_is_no_label(monkeypatch):
    monkeypatch.delenv("GITHUB_RUN_NUMBER", raising=False)
    assert build_apk.ci_version_name() == ""


def test_the_counter_selftest_passes():
    import importlib.util
    spec = importlib.util.spec_from_file_location("version_scheme", ROOT / "game" / "tools" / "version_scheme.py")
    scheme = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(scheme)
    assert scheme.selftest() == 0


def _scheme():
    import importlib.util
    spec = importlib.util.spec_from_file_location("version_scheme", ROOT / "game" / "tools" / "version_scheme.py")
    scheme = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(scheme)
    return scheme


def test_project_and_preset_carry_the_version_the_counter_says():
    scheme = _scheme()
    assert scheme.sync(scheme.read_counter(), write=False) == []


def test_the_apk_file_name_comes_from_the_counter_and_both_builders_agree():
    scheme = _scheme()
    assert scheme.apk_name(2) == "PowerOfChaos-v1.3.6.apk"
    assert scheme.apk_name(6) == "PowerOfChaos-v1.3.10.apk"
    assert scheme.apk_name(7) == "PowerOfChaos-v1.4.1.apk"
    for counter in (1, 2, 6, 7, 76, 77, 977):
        tag = scheme.tag_name(counter) + "-" + scheme.SUFFIX
        assert build_apk.apk_file_name(tag) == scheme.apk_name(counter)
