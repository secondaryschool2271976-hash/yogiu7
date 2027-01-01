"""Build the public, engine-only Android APK from this checkout (run by CI).

The APK is built from the Android source snapshot that the Windows launcher embeds, so
both always come from the same commit. With --keystore the APK is signed with the
published certificate (--release in build_apk.py); without it a throwaway key is used
and the result is only a build check, never a release.
"""
from __future__ import annotations
import argparse
import importlib.util
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
from build_windows import GODOT_VERSION, install_engine
from prepare_android_public import prepare_android
from prepare_public import ROOT

# Windows CI stdout is cp1252. A version label the player chose can carry characters it cannot
# encode, and a diagnostic print must never be able to fail a build (runs 472 and 474 both died
# inside a print). Force UTF-8 on both streams before anything is written.
for _stream in (sys.stdout, sys.stderr):
    if hasattr(_stream, "reconfigure"):
        _stream.reconfigure(encoding="utf-8", errors="backslashreplace")


def java_home() -> Path:
    for name in ("JAVA_HOME_21_X64", "JAVA_HOME_17_X64", "JAVA_HOME"):
        if os.environ.get(name) and (Path(os.environ[name]) / "bin/keytool.exe").is_file():
            return Path(os.environ[name])
    raise ValueError("Se requiere un JDK 17 o 21 (JAVA_HOME)")


def android_sdk() -> Path:
    for name in ("ANDROID_HOME", "ANDROID_SDK_ROOT"):
        if os.environ.get(name) and (Path(os.environ[name]) / "build-tools").is_dir():
            return Path(os.environ[name])
    raise ValueError("Se requiere el SDK Android (ANDROID_HOME)")


def portable_editor(engine: Path, cache: Path, work: Path, java: Path, sdk: Path, keystore: Path) -> Path:
    """Self-contained Godot copy: its settings and templates never touch the user profile."""
    editor = work / "godot"
    editor.mkdir()
    for name in (engine.name, engine.name.replace("_console", "")):
        shutil.copyfile(engine.parent / name, editor / name)
    (editor / "_sc_").touch()
    templates = editor / f"editor_data/export_templates/{GODOT_VERSION}.stable"
    templates.mkdir(parents=True)
    for name in ("android_debug.apk", "android_release.apk"):
        shutil.copyfile(cache / name, templates / name)
    def gd(path: Path) -> str:
        return json.dumps(path.resolve().as_posix())
    (editor / "editor_data/editor_settings-4.7.tres").write_text(
        '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n'
        f'export/android/java_sdk_path = {gd(java)}\n'
        f'export/android/android_sdk_path = {gd(sdk)}\n'
        f'export/android/debug_keystore = {gd(keystore)}\n'
        'export/android/debug_keystore_user = "androiddebugkey"\n'
        'export/android/debug_keystore_pass = "android"\n', encoding="utf-8")
    return editor / engine.name


def build(cache: Path, out: Path, keystore: Path | None, custom_key: bool = False) -> dict:
    out = out.resolve()
    if out.exists():
        raise ValueError("El destino debe ser nuevo")
    if keystore is None or not keystore.is_file():
        raise RuntimeError("Missing fixed Android signing keystore (--keystore); refusing to generate a throwaway key.")
    out.mkdir(parents=True)
    work = out / "work"
    work.mkdir()
    java, sdk = java_home(), android_sdk()
    env = dict(os.environ, JAVA_HOME=str(java), PATH=str(java / "bin") + os.pathsep + os.environ["PATH"])
    # The label comes from the counter in this checkout, not from GITHUB_RUN_NUMBER: the run
    # number is shared by every workflow in the repository. It is decoded here because the
    # source snapshot handed to build_apk.py is the sanitized one, which does not carry
    # game/tools/ (the publication allowlist keeps it private).
    scheme_path = ROOT / "game/tools/version_scheme.py"
    if not scheme_path.is_file():
        raise RuntimeError(f"missing {scheme_path}: the build has no version to stamp")
    scheme_spec = importlib.util.spec_from_file_location("version_scheme", scheme_path)
    scheme = importlib.util.module_from_spec(scheme_spec)
    scheme_spec.loader.exec_module(scheme)
    env["BUILD_VERSION_NAME"] = scheme.version_name(scheme.read_counter())
    # A diagnostic line must never be able to fail a build. On a Windows runner stdout is
    # cp1252, and the version label can carry characters it cannot encode (run 472 died here).
    print("Version from counter: " + env["BUILD_VERSION_NAME"].encode("ascii", "backslashreplace").decode("ascii"),
          flush=True)
    enforce_upstream_cert = not custom_key
    resolved_keystore = keystore.resolve()
    engine = install_engine(cache, android=True)
    godot = portable_editor(engine, cache, work, java, sdk, resolved_keystore)
    # Gate: a res:// file the shipping code reads but the publication allowlist drops never
    # reaches a phone, and an APK that builds without it looks like a good build.
    gate = subprocess.run([sys.executable, str(ROOT / "tools/ship_check.py"), "--root", str(ROOT)],
                          check=False)
    if gate.returncode != 0:
        raise RuntimeError("Ship check failed: a referenced res:// file is not in the publication allowlist")
    source = out / "source"
    prepare_android(ROOT, source)
    apk = out / "PowerOfChaos-Android.apk"
    # The gradle build template that the ads plugin is installed into (build_apk.py unpacks it).
    android_template = cache / "android_source.zip"
    if not android_template.is_file():
        raise RuntimeError(f"missing {android_template}: install_engine must extract it from the export templates")
    subprocess.run([sys.executable, str(source / "tools/android/build_apk.py"), "--engine-only",
                    "--release" if enforce_upstream_cert else "--first-build", "--godot", str(godot), "--sdk", str(sdk),
                    "--debug-keystore", str(resolved_keystore), "--work", str(work / "build"),
                    "--android-template", str(android_template),
                    "--output", str(apk)], check=True, env=env)
    shutil.copyfile(work / "build/ANDROID_RELEASE.json", out / "ANDROID_RELEASE.json")
    info = json.loads((out / "ANDROID_RELEASE.json").read_text(encoding="utf-8"))
    info["release_signed"] = True
    print(json.dumps(info, indent=2), flush=True)
    return info


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--engine-cache", type=Path, required=True)
    parser.add_argument("--keystore", type=Path, required=True, help="clave de firma permanente (obligatoria)")
    parser.add_argument("--custom-key", action="store_true", help="permite firmar con la clave propia del fork en lugar del certificado oficial")
    parser.add_argument("--out", type=Path, required=True, help="directorio nuevo fuera del repositorio")
    args = parser.parse_args()
    build(args.engine_cache, args.out, args.keystore, custom_key=args.custom_key)
