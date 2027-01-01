"""Build the tablet APK using the existing Spanish/WebP/OGG data copy.

PC and Android share main: run from PortTesting with python tools/android/build_apk.py.
The staged project gets the Android-only project settings; the PC project is unchanged.
The original PC data is never converted or changed by this command.
"""
import argparse
import hashlib
import json
import os
import re
from pathlib import Path
import shutil
import subprocess
import sys
import threading
import zipfile

# Windows CI stdout is cp1252. A version label the player chose can carry characters it cannot
# encode, and a diagnostic print must never be able to fail a build (runs 472 and 474 both died
# inside a print). Force UTF-8 on both streams before anything is written.
for _stream in (sys.stdout, sys.stderr):
    if hasattr(_stream, "reconfigure"):
        _stream.reconfigure(encoding="utf-8", errors="backslashreplace")

ROOT = Path(__file__).resolve().parents[2]
# Certificate of every public APK since the first release; installed apps only accept updates
# signed with it. CI signs with this key (repository secret) and --release enforces it.
PUBLIC_SIGNING_CERTIFICATE = "3ecec96acce26569c77445296b10dd182413957d794f9c84239748ff650015f6"


def release_version(root=ROOT):
    """Release tag this APK belongs to: the CI stamp when it exists, else application/config/version.

    The CI writes game/build_version.txt (0.48.<run>-custom-android) before the export, and the
    export preset ships it so the app can show its own version. Reading that file here keeps
    build_info.json on the same string as the on-screen label; project.godot is only the
    fallback for a local build with no stamp, and it is frozen at 0.1.0-Abdo.135.
    """
    stamp = root / "game/build_version.txt"
    if stamp.is_file():
        stamped = stamp.read_text(encoding="utf8").strip()
        if stamped:
            return "v" + stamped
    text = (root / "game/project.godot").read_text(encoding="utf8")
    return "v" + re.search(r'config/version="([^"]+)"', text).group(1)


def android_version_code(root=ROOT):
    """versionCode of the Android Tablet export preset."""
    text = (root / "game/export_presets.cfg").read_text(encoding="utf8").split('name="Android Tablet"', 1)[1]
    return int(re.search(r"^version/code=(\d+)$", text, re.M).group(1))


def android_package_name(root=ROOT):
    """package/unique_name of the Android Tablet export preset."""
    text = (root / "game/export_presets.cfg").read_text(encoding="utf8").split('name="Android Tablet"', 1)[1]
    match = re.search(r'^package/unique_name="([^"]+)"$', text, re.M)
    return match.group(1) if match else "com.powerofchaos.arabic.edition"


def ci_version_name():
    """The CI's own version string, or "" outside CI (GitHub Actions sets GITHUB_RUN_NUMBER).

    The string is decoded from game/tools/build_counter.txt by tools/build_android.py, which
    runs in the unsanitized checkout and passes it down as BUILD_VERSION_NAME: this file is
    copied into the sanitized source snapshot, which does not carry game/tools/. It is never
    taken from the run number, because GITHUB_RUN_NUMBER is shared by every workflow in the
    repository and once labelled a release with another workflow's run.
    """
    run = os.environ.get("GITHUB_RUN_NUMBER", "").strip()
    if not run.isdigit():
        return ""
    # Empty when the caller did not pass it; main() refuses to build in that case. Raising here
    # would break every importer of this module, and prepare_android_public.py imports it.
    return os.environ.get("BUILD_VERSION_NAME", "").strip()


CI_VERSION = ci_version_name()
def verify_version_stamp(apk, ci_version=None, tag=None):
    """Refuse an APK whose own version stamp is missing or disagrees with its metadata.

    A build whose label lies must not replace the one already published, so this raises
    instead of warning: the caller turns that into a failed job and the publish step never
    runs. Outside CI (no GITHUB_RUN_NUMBER) it only warns, because a local build has no
    stamp and is never published.
    """
    ci_version = CI_VERSION if ci_version is None else ci_version
    tag = TAG if tag is None else tag
    with zipfile.ZipFile(apk) as archive:
        stamps = [n for n in archive.namelist() if n.endswith("build_version.txt")]
        if not ci_version:
            if not stamps:
                print("WARNING: no GITHUB_RUN_NUMBER and no stamp in the APK - this build carries no version", flush=True)
            return
        if not stamps:
            raise RuntimeError("APK has no build_version.txt - refusing to ship a build whose label would lie")
        stamped = archive.read(stamps[0]).decode("utf8").strip()
        if stamped != ci_version:
            raise RuntimeError(f"APK build_version.txt {stamped!r} != {ci_version!r} - refusing to ship")
        shipped = json.loads(archive.read("assets/build_info.json").decode("utf8"))
        if shipped.get("version") != tag:
            raise RuntimeError(f"APK build_info.json version {shipped.get('version')!r} != {tag!r} - refusing to ship")
    print(f"Version gate: {stamps[0]}={stamped!r} build_info.json version={shipped.get('version')!r}", flush=True)


TAG = "v" + CI_VERSION if CI_VERSION else release_version()


def apk_file_name(tag=None):
    """PowerOfChaos-v<x.y.z>.apk from the same string the label shows (same rule as version_scheme.apk_name).

    The public release asset keeps its fixed name PowerOfChaos-Android.apk: the update feed and the
    download links point at it.
    """
    match = re.match(r"v?(\d+(?:\.\d+)+)", tag or TAG)
    return f"PowerOfChaos-v{match.group(1)}.apk" if match else f"PowerOfChaos-tablet-v{CODE}.apk"
CODE = android_version_code()
PACKAGE = android_package_name()
# Optimized data, previous APKs and build evidence are unversioned; until main has its own
# store they stay in the former Android checkout next to it.
OUT = ROOT / "artifacts/android"
if not (OUT / "spanish-data").is_dir() and (ROOT.parent / "PortTesting-Android/artifacts/android/spanish-data").is_dir():
    OUT = ROOT.parent / "PortTesting-Android/artifacts/android"
STAGE = OUT / f"v{CODE}-project"
DATA = OUT / "spanish-data"


# ERROR lines that are expected and harmless, matched on the message and never on a path: the
# diagnostics name temp directories that change every build. An entry applies only when every
# fragment of it appears in the line, and every line it lets through is printed as ALLOWED, so a
# suppression is never silent and a new unexpected ERROR still stops the build.
BENIGN_ERRORS = {
    "missing audio table: this run boots without game data on purpose": (
        "ERROR: audio: ",
        "is missing; the native audio table stays empty",
    ),
}


def allowed_error(line):
    """Name of the BENIGN_ERRORS entry this log line matches, or None."""
    for name, fragments in BENIGN_ERRORS.items():
        if all(fragment in line for fragment in fragments):
            return name
    return None


def log_problems(text):
    """ERROR / SCRIPT ERROR lines in a run log, minus the ones BENIGN_ERRORS lets through."""
    problems = []
    for line in text.splitlines():
        if "SCRIPT ERROR" not in line and "ERROR:" not in line:
            continue
        name = allowed_error(line)
        if name:
            print(f"ALLOWED: {line.strip()} - known benign, {name}", flush=True)
        else:
            problems.append(line)
    return problems


def run(command, log, cwd=None, bootstrap=False):
    """Run one build command, streaming its output into the log AS IT HAPPENS.

    WHY IT STREAMS (2027-01-01). Run 53180101238 spent 27 minutes inside one export and the job
    hit its 30-minute limit with nothing in the log after "PASS v98827977-import.log" - the old
    shape captured stdout and wrote the file only when the process exited, so a slow or hung
    gradle build was indistinguishable from a silent one. A build log that only appears at the
    end cannot say where the build is, which is the one thing it is for on the first gradle run
    this repository has ever done.
    """
    chunks = []
    with (OUT / log).open("w", encoding="utf8", newline="\n") as handle:
        process = subprocess.Popen(command, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        # READ IN A THREAD, WAIT ON THE PROCESS (2027-01-01). Run 53185284314's gradle build FAILED
        # at 19:11:00 and the job still ran to its 75-minute limit, because the gradle DAEMON
        # inherits the pipe and keeps it open after gradle exits: reading stdout to EOF waits for a
        # process that is no longer the one we are building. The reader thread drains the pipe; the
        # wait is on the child we actually started, so a failed build returns when it fails.
        def pump():
            for raw in process.stdout:
                try:
                    line = raw.decode("utf8")
                except UnicodeDecodeError:
                    line = raw.decode("cp1252")
                chunks.append(line)
                handle.write(line)
                handle.flush()
                print(line, end="", flush=True)
        reader = threading.Thread(target=pump, daemon=True)
        reader.start()
        process.wait()
        reader.join(15)
        try:
            process.stdout.close()
        except OSError:
            pass
    text = "".join(chunks)
    problems = [] if bootstrap else log_problems(text)
    if process.returncode or problems:
        detail = "".join(f"{line}\n" for line in problems[-20:])
        raise RuntimeError(f"{log}: {detail}{text[-5000:]}")
    print("PASS", log, flush=True)
    return text


def check_pool_indices():
    """Card rows the duel engine cannot see are worse than a missing card: they ship as a filler
    Trap while the collection screen still lists them. game/tests/check_pool_indices.py asserts the
    pool against CardTables.MAX_INDEX and index uniqueness.

    Duplicate internal_ids are fatal too, with no exception passed: build-100's pool has none, so a
    duplicate is a real defect and has to stop the build rather than print and pass. A check that
    ships with its own carve-out is how the carve-out becomes permanent.
    """
    script = ROOT / "game/tests/check_pool_indices.py"
    result = subprocess.run([sys.executable, str(script)],
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    text = result.stdout.decode("utf8", "replace").strip()
    print(text, flush=True)
    if result.returncode:
        raise RuntimeError("card pool indices are invalid, the engine would drop rows:\n" + text)


def android_project(text):
    """Project settings that only the Android export needs (ETC2/ASTC import, landscape)."""
    additions = {"rendering": "textures/vram_compression/import_etc2_astc=true",
                 "display": "window/handheld/orientation=4"}
    lines = text.splitlines()
    for section, setting in additions.items():
        if setting in lines:
            continue
        if f"[{section}]" in lines:
            lines.insert(lines.index(f"[{section}]") + 2, setting)
        else:
            lines += ["", f"[{section}]", "", setting]
    return "\n".join(lines) + "\n"


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def signer_certificate(text):
    """Certificate SHA-256 of the only signer in `apksigner verify --print-certs` output.

    build-tools 35 prints "Signer #1 certificate ...", 36 prints "V3.0 Signer: certificate ...".
    """
    text = "\n".join(text.splitlines())  # apksigner.bat output on Windows ends lines with CRLF.
    if re.search(r"^Number of signers: (?!1$)", text, re.M):
        raise RuntimeError("The APK must have exactly one signer")
    digests = set(re.findall(r"^(?:Signer #1|V[\d.]+ Signer:) certificate SHA-256 digest: ([0-9a-f]{64})$", text, re.M))
    if len(digests) != 1:
        raise RuntimeError("Could not read a single signing certificate from apksigner")
    return digests.pop()


def verify_signing_key(tools, previous_apk, keystore):
    previous = run([str(tools / "apksigner.bat"), "verify", "--print-certs",
                    str(previous_apk.resolve())], f"v{CODE}-previous-signature.log", cwd=OUT)
    expected = signer_certificate(previous)
    if signing_key_digest(keystore) != expected:
        raise RuntimeError("Keystore differs from the installed APK certificate; use --debug-keystore")
    return expected


def signing_key_digest(keystore):
    exported = subprocess.run(["keytool", "-exportcert", "-keystore", str(keystore),
                               "-storepass", "android", "-alias", "androiddebugkey"],
                              stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True)
    return hashlib.sha256(exported.stdout).hexdigest()


def engine_config_version(godot: str) -> str:
    """The engine's VERSION_FULL_CONFIG, as `godot --version` reports it ("4.7.2.stable").

    Godot refuses to export from a gradle build template unless res://android/build/.build_version
    holds exactly this string: "Trying to build from a gradle built template, but no version info
    for it exists. Please reinstall from the 'Project' menu" (run 53171566922). The editor writes
    that file when a human installs the template; unpacking the template ourselves means we write
    it, and it is derived from the engine doing the export rather than typed here, so a bump of
    GODOT_VERSION cannot leave a stale stamp behind.
    """
    result = subprocess.run([godot, "--version"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    text = result.stdout.decode("utf8", "replace").strip()
    first = text.splitlines()[0].strip() if text else ""
    # "4.7.2.stable.official.ed1daf0bf" -> "4.7.2.stable": the leading numeric components are the
    # version, the first non-numeric one is the status. Splitting on dots and taking [0] and [1]
    # gives "4.7", which the export refuses with the same message - measured here before pushing.
    parts = first.split(".")
    numeric = []
    index = 0
    while index < len(parts) and parts[index].isdigit():
        numeric.append(parts[index])
        index += 1
    status = parts[index] if index < len(parts) else "stable"
    if result.returncode or not numeric:
        raise RuntimeError(f"could not read the engine version from {godot}: {first!r}")
    return ".".join(numeric) + "." + status


def install_ads_plugin(stage: Path, template: Path, godot: str) -> None:
    """Unpack Godot's Android gradle build template and install the rewarded-ads plugin in it.

    WHY A GRADLE BUILD AT ALL (2027-01-01). A Godot 4 Android plugin is native code (Java or
    Kotlin), and only the gradle export path can carry it: the prebuilt-template path this
    project used until now ships a finished APK and has nowhere to put a class. The preset's
    gradle_build/use_gradle_build is true for that reason, and this function is the other half.

    THE TEMPLATE COMES FROM THE ENGINE ARCHIVE, NOT FROM GIT. It is Godot's own android_source.zip
    (what the editor's "Install Android Build Template" copies into res://android/build), pulled
    from the same export-templates archive whose SHA-512 install_engine already verifies. It is
    214 MB, most of it the two godot-lib .aar files, and a copy in the repo would be a second thing
    to keep in step with the engine.

    WHAT IS ADDED, and nothing else:
      * game/android/ads/java/**.java  -> build/src/main/java/  (the plugin class)
      * game/android/ads/manifest_ads.xml -> inserted before </application> (the AdMob app id and
        the plugin's v2 meta-data; an .aar plugin would carry these in its own manifest, and Java
        source in the app module needs them written in)
      * game/android/ads/build_gradle_ads.gradle -> appended to build.gradle (the SDK dependencies)
    """
    presets = (stage / "export_presets.cfg").read_text(encoding="utf8")
    if "gradle_build/use_gradle_build=true" not in presets:
        raise RuntimeError("the Android preset does not enable the gradle build, so an installed "
                           "plugin would never be compiled into the APK")
    if template is None:
        raise RuntimeError("--android-template is required: the Android export runs a gradle build now and "
                           "needs Godot's android_source.zip, which tools/build_android.py passes from the engine cache")
    if not template.is_file():
        raise RuntimeError(f"missing Android build template: {template}")
    build = stage / "android/build"
    if build.exists():
        raise RuntimeError(f"{build} already exists: the template is unpacked once per build")
    with zipfile.ZipFile(template) as archive:
        archive.extractall(build)
    # TWO FILES THE EDITOR WOULD HAVE WRITTEN, and the export refuses without the first.
    # Godot 4.7.2 checks res://android/.build_version - the PARENT of the build directory, not the
    # build directory itself (export_plugin.cpp: "gradle_build_directory.get_base_dir().path_join(
    # \".build_version\")"), and compares it with GODOT_VERSION_FULL_CONFIG, or with the source
    # template's path and md5 when one is configured. Measured the hard way in run 53176141800:
    # the file was written inside android/build and the export failed with the same "no version
    # info" error. The second is the empty .gdignore the editor drops in android/build so the
    # project scan skips 214 MB of gradle template.
    (stage / "android/.build_version").write_text(engine_config_version(godot) + "\n", encoding="utf8", newline="\n")
    (build / ".gdignore").write_text("", encoding="utf8", newline="\n")
    ads = stage / "android/ads"
    shutil.copytree(ads / "java", build / "src/main/java", dirs_exist_ok=True)
    manifest = build / "src/main/AndroidManifest.xml"
    text = manifest.read_text(encoding="utf8")
    closing = "    </application>"
    if text.count(closing) != 1:
        raise RuntimeError("the build template's manifest has no single </application> to insert the ads entries before")
    if "com.google.android.gms.ads.APPLICATION_ID" in text:
        raise RuntimeError("the build template's manifest already carries an AdMob app id; refusing to write a second one")
    extra = (ads / "manifest_ads.xml").read_text(encoding="utf8")
    manifest.write_text(text.replace(closing, extra + closing), encoding="utf8", newline="\n")
    gradle = build / "build.gradle"
    gradle.write_text(gradle.read_text(encoding="utf8").rstrip() + "\n"
                      + (ads / "build_gradle_ads.gradle").read_text(encoding="utf8"),
                      encoding="utf8", newline="\n")
    # NO GRADLE DAEMON (2027-01-01). The daemon outlives the build and inherits its stdout pipe, and
    # Godot reads that pipe to EOF: run 53185284314 and run 53195934709 both had gradle fail in under
    # a minute and the job then sat until its time limit, because the pipe never closed. One build per
    # run does not benefit from a warm daemon anyway.
    properties = build / "gradle.properties"
    properties.write_text(properties.read_text(encoding="utf8").rstrip() + "\n"
                          + "org.gradle.daemon=false\n", encoding="utf8", newline="\n")
    # NO local.properties ON PURPOSE. AGP counts it as a third SDK path, and a third path that
    # disagrees with the environment is the same failure in a new place. One variable, or Godot's
    # own editor setting, is enough.
    print("Rewarded ads: plugin class, manifest entries and SDK dependencies installed in "
          + str(build), flush=True)


def main():
    global STAGE
    if os.environ.get("GITHUB_RUN_NUMBER", "").strip().isdigit() and not CI_VERSION:
        raise RuntimeError(
            "BUILD_VERSION_NAME is empty: tools/build_android.py must pass the version decoded "
            "from game/tools/build_counter.txt, so a CI build cannot ship an unlabelled APK")
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=shutil.which("godot_console") or "godot_console")
    parser.add_argument("--sdk", type=Path, default=Path(os.environ.get("ANDROID_HOME") or Path(os.environ["LOCALAPPDATA"]) / "Android/Sdk"))
    # Codex de Microsoft Store conserva el certificado establecido en Roaming virtualizado.
    established_key = Path(os.environ["LOCALAPPDATA"]) / "Packages/OpenAI.Codex_2p2nqsd0c76g0/LocalCache/Roaming/Godot/keystores/debug.keystore"
    parser.add_argument("--debug-keystore", type=Path, default=established_key if established_key.is_file()
                        else Path(os.environ["APPDATA"]) / "Godot/keystores/debug.keystore")
    parser.add_argument("--previous-apk", type=Path, default=OUT / f"PowerOfChaos-tablet-v{CODE - 1}.apk")
    parser.add_argument("--data", type=Path, default=DATA)
    parser.add_argument("--work", type=Path, help="directorio nuevo para proyecto y evidencias")
    parser.add_argument("--output", type=Path, default=OUT / apk_file_name())
    parser.add_argument("--first-build", action="store_true", help="primera instalación con tu propia firma, sin APK previo")
    parser.add_argument("--release", action="store_true", help="APK público: exige el certificado publicado, sin APK previo")
    parser.add_argument("--engine-only", action="store_true", help="public APK without original game content")
    parser.add_argument("--android-template", type=Path,
                        help="Godot's android_source.zip from the verified export templates; unpacked into the "
                             "staged project as res://android/build, with the rewarded-ads plugin installed in it")
    parser.add_argument("--content-only", action="store_true", help="export private content PCK, without building/signing an APK")
    parser.add_argument("--content-output", type=Path)
    args = parser.parse_args()
    # ONE SDK PATH (2027-01-01). The windows-latest image sets ANDROID_HOME and ANDROID_SDK_ROOT to
    # two different directories, and AGP refuses to configure the build when they disagree:
    #   "Several environment variables and/or system properties contain different paths to the SDK.
    #    ANDROID_HOME: C:\Program Files (x86)\Android\android-sdk
    #    ANDROID_SDK_ROOT: C:\Android\android-sdk"
    # (run 53185284314). The SDK this build resolved with --sdk is the one that must win, so both
    # variables are pinned to it before anything spawns gradle. Godot passes its own SDK through as
    # well, and the editor settings this script's caller writes already point at the same one.
    # ONE variable, not two that agree: run 53195934709 proved Godot rewrites ANDROID_HOME from its
    # own editor setting during the export, so pinning both only moves the disagreement. AGP only
    # complains when it is given more than one path, so ANDROID_SDK_ROOT is removed outright and
    # ANDROID_HOME is left as the single source.
    os.environ.pop("ANDROID_SDK_ROOT", None)
    os.environ["ANDROID_HOME"] = str(args.sdk)
    # Los valores históricos siguen siendo los predeterminados del flujo Android.
    data = args.data.resolve()
    work = args.work.resolve() if args.work else OUT
    STAGE = work / "project" if args.work else STAGE
    apk = args.output.resolve()
    apk.parent.mkdir(parents=True, exist_ok=True)
    if args.work:
        if work.exists():
            raise RuntimeError(f"El directorio de compilación debe ser nuevo: {work}")
        work.mkdir(parents=True)
    # run() conserva todos los registros dentro de esta compilación.
    globals()["OUT"] = work
    if apk.resolve() == args.previous_apk.resolve():
        raise RuntimeError("Output APK must differ from the previous APK")
    if apk.exists():
        raise RuntimeError(f"Inspect the existing APK before replacing {apk}")
    if args.content_only:
        if not args.content_output or args.content_output.exists():
            raise RuntimeError("Use a new --content-output path")
        if not (data / "inventory.json").is_file():
            raise RuntimeError("Missing game inventory")
        globals()["OUT"] = work
        pack_project = work / "pack-project"
        pack_project.mkdir(parents=True)
        (pack_project / "project.godot").write_text('config_version=5\n[autoload]\nPaths="*res://paths.gd"\n', encoding='utf8')
        (pack_project / "paths.gd").write_text('extends Node\nvar data_dir := cmdline_value("data")\nstatic func cmdline_value(key: String) -> String:\n\tfor arg in OS.get_cmdline_user_args():\n\t\tif arg.begins_with("--"+key+"="): return arg.substr(key.length()+3)\n\treturn ""\n', encoding='utf8')
        args.content_output.parent.mkdir(parents=True, exist_ok=True)
        run([args.godot, "--headless", "--path", str(pack_project), "--script", str(ROOT / "tools/android/pack_data.gd"), "--", "--data="+str(data), "--pack-output="+str(args.content_output)], f"v{CODE}-content-pack.log")
        report = dict(content_pack=str(args.content_output), sha256=digest(args.content_output), original_game_data_included=True)
        (work / f'v{CODE}-build-manifest.json').write_text(json.dumps(report, indent=2), encoding='utf8')
        return
    assert args.debug_keystore.is_file(), "Missing established Android debug keystore"
    if not args.first_build and not args.release:
        assert args.previous_apk.is_file(), "Missing previous APK for certificate comparison"
    if not args.engine_only:
        assert (data / "inventory.json").is_file(), "Missing optimized data"
        check_pool_indices()
    if STAGE.exists():
        raise RuntimeError(f"Inspect the previous build before replacing {STAGE}")
    OUT.mkdir(parents=True, exist_ok=True)
    tools = sorted((p for p in (args.sdk / "build-tools").iterdir() if re.fullmatch(r"\d+(\.\d+)*", p.name)),
                   key=lambda p: tuple(map(int, p.name.split('.'))))[-1]
    if args.release:
        signing_certificate = signing_key_digest(args.debug_keystore)
        if signing_certificate != PUBLIC_SIGNING_CERTIFICATE:
            raise RuntimeError("Keystore differs from the published APK certificate; installed apps could not update")
    else:
        signing_certificate = (signing_key_digest(args.debug_keystore) if args.first_build else
                               verify_signing_key(tools, args.previous_apk, args.debug_keystore))
    shutil.copytree(ROOT / "game", STAGE, ignore=shutil.ignore_patterns(
        ".godot", "tests", "temp", "artifacts", "unused", "*.uid", "share_smoke.gd"))
    # The rewarded-ads plugin needs the gradle path, so the template goes in before the export.
    install_ads_plugin(STAGE, args.android_template, args.godot)
    if os.environ.get("CARD_FACES", "").strip() == "1":
        # Opt-in: split the card faces out of arabic_cards.zip into assets/cards/faces/*.webpbin.
        # OFF by default so the normal APK path builds exactly what it built before. On is the
        # release that ships the split; see docs/card-faces.md for the gate that must pass first.
        faces = subprocess.run([sys.executable, str(ROOT / "game/tools/build_card_faces.py"),
                                "--zip", str(STAGE / "assets/cards/arabic_cards.zip"),
                                "--out", str(STAGE / "assets/cards/faces")],
                               capture_output=True, text=True)
        print(faces.stdout.strip() or faces.stderr.strip(), flush=True)
        if faces.returncode != 0:
            raise RuntimeError("CARD_FACES=1 but splitting the faces failed")
    if CI_VERSION:
        # core/build_info.gd reads this for the on-screen label, and the export preset ships
        # it. Written here rather than by the workflow so it cannot drift from TAG above.
        (STAGE / "build_version.txt").write_text(CI_VERSION, encoding="utf8", newline="\n")
        print("Version stamp " + str(STAGE / "build_version.txt") + " = "
              + CI_VERSION.encode("ascii", "backslashreplace").decode("ascii"), flush=True)
    validation = OUT / f"v{CODE}-validation"
    validation.mkdir(exist_ok=True)
    # El empaquetado solo necesita Paths, sin arrancar los autoloads del juego.
    # Permite compilar recursos nuevos incluso sin una importación previa local.
    project = STAGE / "project.godot"
    project.write_text(android_project((ROOT / "game/project.godot").read_text(encoding="utf8")), encoding="utf8", newline="\n")
    original_project = project.read_bytes()
    if not args.engine_only:
        project.write_text('config_version=5\n[autoload]\nPaths="*res://autoload/paths.gd"\n', encoding='utf8')
    (STAGE / "build_info.json").write_text(json.dumps({"version": TAG, "android_version_code": CODE, "android_package": PACKAGE, "android_signing_sha256": signing_certificate}), encoding="utf8")
    if not args.engine_only:
        try:
            run([args.godot, "--headless", "--path", str(STAGE), "--script",
                 str(ROOT / "tools/android/pack_data.gd"), "--", f"--data={data.as_posix()}",
                 f"--pack-output={(STAGE / 'bundled_data.pck').as_posix()}",
                 f"--save={(validation / 'pack-save').as_posix()}"], f"v{CODE}-pack.log")
        finally:
            project.write_bytes(original_project)
    run([args.godot, "--headless", "--path", str(STAGE), "--editor", "--import"], f"v{CODE}-bootstrap.log", bootstrap=True)
    run([args.godot, "--headless", "--path", str(STAGE), "--editor", "--import"], f"v{CODE}-import.log")
    if not args.engine_only:
        (STAGE / "bundled_data.sha256").write_text(digest(STAGE / "bundled_data.pck"), encoding="ascii")
    presets_path = STAGE / "export_presets.cfg"
    original_presets = presets_path.read_bytes()
    presets_text = original_presets.decode("utf8")
    marker = "[preset.1.options]"
    if marker in presets_text:
        head, tail = presets_text.split(marker, 1)
        ks_value = json.dumps(args.debug_keystore.resolve().as_posix())
        ks_entries = {
            "keystore/debug": ks_value,
            "keystore/debug_user": '"androiddebugkey"',
            "keystore/debug_password": '"android"',
            "keystore/release": ks_value,
            "keystore/release_user": '"androiddebugkey"',
            "keystore/release_password": '"android"',
        }
        p_lines = [line for line in tail.splitlines() if not any(line.startswith(f"{k}=") for k in ks_entries)]
        while p_lines and p_lines[-1] == "":
            p_lines.pop()
        for k, v in ks_entries.items():
            p_lines.append(f"{k}={v}")
        presets_path.write_text(head + marker + "\n".join(p_lines) + "\n", encoding="utf8", newline="\n")
    try:
        run([args.godot, "--headless", "--path", str(STAGE), "--export-release", "Android Tablet", str(apk)], f"v{CODE}-export.log")
    finally:
        presets_path.write_bytes(original_presets)
    run([args.godot, "--headless", "--path", str(STAGE), "--script",
         str(ROOT / ("game/tests/android_engine_bundle_test.gd" if args.engine_only else "game/tests/android_bundle_test.gd")), "--",
         f"--save={(validation / 'bundle-save').as_posix()}",
         f"--storage={(validation / 'bundle-save').as_posix()}",
         f"--report={(validation / 'bundle.json').as_posix()}", "--platform=android"], f"v{CODE}-bundle.log")
    # Conservar el certificado existente aunque cambie el Godot instalado.
    run([str(tools / "apksigner.bat"), "sign", "--ks", str(args.debug_keystore.resolve()),
         "--ks-key-alias", "androiddebugkey", "--ks-pass", "pass:android",
         "--key-pass", "pass:android", str(apk)], f"v{CODE}-sign.log", cwd=OUT)
    signed = run([str(tools / "apksigner.bat"), "verify", "--verbose", "--print-certs", str(apk)], f"v{CODE}-signature.log", cwd=OUT)
    previous = "" if args.first_build or args.release else run([str(tools / "apksigner.bat"), "verify", "--print-certs", str(args.previous_apk.resolve())], f"v{CODE}-previous-signature.log", cwd=OUT)
    assert signer_certificate(signed) == signing_certificate, "Unexpected signing certificate"
    if previous:
        assert signer_certificate(signed) == signer_certificate(previous), "Certificate changed; update would require uninstalling"
    run([str(tools / "zipalign.exe"), "-c", "-P", "16", "-v", "4", str(apk)], f"v{CODE}-alignment.log")
    badging = run([str(tools / "aapt.exe"), "dump", "badging", str(apk)], f"v{CODE}-package.log", cwd=OUT)
    with zipfile.ZipFile(apk) as archive:
        assert archive.testzip() is None
        verify_version_stamp(apk)
        if args.engine_only:
            assert not any("bundled_data.pck" in n or n.startswith("assets/data/") for n in archive.namelist())
        else:
            with archive.open("assets/bundled_data.pck") as stream:
                assert hashlib.file_digest(stream, "sha256").hexdigest() == digest(STAGE / "bundled_data.pck")
    # THE ARTIFACT'S OWN NUMBERS ARE CHECKED AGAINST THE PRESET'S (2026-12-28). Measured: CODE is read
    # out of export_presets.cfg and every published number - ANDROID_RELEASE.json, build_info.json -
    # is that same value echoed back, so nothing ever read the versionCode out of the APK itself. A
    # build could therefore ship a manifest versionCode that no metadata mentions and nothing would go
    # red. The row that found this could not say whether the tree, the export or the artifact was
    # authoritative; the artifact is, so the artifact is what gets compared. Raised rather than warned:
    # the caller turns this into a failed job and the publish step never runs.
    stamped = re.search(r"versionCode='(\d+)'", badging)
    if not stamped:
        raise RuntimeError(f"aapt badging carries no versionCode; see v{CODE}-package.log")
    # The exported tree puts it at assets/build_info.json (a Godot export maps res:// onto assets/);
    # the root name is accepted too so a change of export layout does not turn this into a false alarm.
    with zipfile.ZipFile(apk) as archive:
        names = archive.namelist()
        stamped_path = next((n for n in ("assets/build_info.json", "build_info.json") if n in names), "")
        if not stamped_path:
            raise RuntimeError("the APK carries no build_info.json (looked for assets/build_info.json and "
                               "build_info.json), so its own version code cannot be read back")
        packaged = json.loads(archive.read(stamped_path).decode("utf8"))
    manifest_code = int(stamped.group(1))
    build_info_code = int(packaged.get("android_version_code", -1))
    if manifest_code != CODE:
        raise RuntimeError(f"the APK's manifest versionCode is {manifest_code}, the export preset wrote {CODE}")
    if build_info_code != CODE:
        raise RuntimeError(f"the APK's build_info.json says android_version_code {build_info_code}, the export preset wrote {CODE}")
    print(f"PASS version code: preset {CODE} = manifest {manifest_code} = {stamped_path} {build_info_code}", flush=True)

    source_hashes = {}
    for path in sorted(STAGE.rglob('*')):
        relative = path.relative_to(STAGE)
        # THE GRADLE TEMPLATE IS GENERATED, NOT SOURCE (2027-01-02). install_ads_plugin unpacks
        # Godot's android_source.zip into android/build, and that tree carries files of its own -
        # icon.svg among them - with no counterpart in the repository. This check exists to catch a
        # STALE COPY OF A GAME SOURCE, so the generated template is skipped: comparing it against a
        # tree it never came from failed the build in run 53205988950 after the APK had already been
        # built, signed, aligned and verified.
        if relative.parts and relative.parts[0] == "android":
            continue
        if path.is_file() and '.godot' not in relative.parts and path.suffix in ['.gd', '.cfg', '.godot', '.svg']:
            source = ROOT / 'game' / relative
            if source.name == "project.godot" and source.parent == ROOT / "game":
                expected = hashlib.sha256(android_project(source.read_text(encoding="utf8")).encode("utf8")).hexdigest()
            else:
                expected = digest(source)
            assert digest(path) == expected, f"Stale source: {path}"
            source_hashes[source.relative_to(ROOT).as_posix()] = digest(path)
    data_files = [] if args.engine_only else [p for p in data.rglob('*') if p.is_file()]
    report = dict(version=CODE, engine_only=args.engine_only, original_game_data_included=not args.engine_only, apk=apk.as_posix(), bytes=apk.stat().st_size,
                  sha256=digest(apk), optimized_data_files=len(data_files),
                  optimized_data_bytes=sum(p.stat().st_size for p in data_files),
                  data_format='Selected local games; lossless WebP, OGG and short WAV',
                  source_sha256=source_hashes, signature_verified=True, same_signing_certificate_as_previous=True if previous or args.release else None, alignment_16kb_verified=True,
                  signing_certificate_sha256=signing_certificate, device_tested=False)
    (OUT / f'v{CODE}-build-manifest.json').write_text(json.dumps(report, indent=2), encoding='utf8')
    apk.with_suffix('.apk.sha256').write_text(digest(apk)+"  "+apk.name+"\n", encoding='ascii')
    if args.engine_only:
        metadata = dict(package=PACKAGE, apk='PowerOfChaos-Android.apk', version=TAG, version_code=CODE, sha256=digest(apk), signing_certificate_sha256=signing_certificate, original_game_data_included=False, content_format=1)
        (OUT / 'ANDROID_RELEASE.json').write_text(json.dumps(metadata, indent=2), encoding='utf8')
    for temporary in [validation / 'pack-save', validation / 'bundle-save']:
        assert temporary.resolve().parent == validation.resolve()
        if temporary.exists():
            shutil.rmtree(temporary)
    print(json.dumps({key: value for key, value in report.items() if key != 'source_sha256'}, indent=2), flush=True)


if __name__ == '__main__':
    main()
