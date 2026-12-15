#!/bin/bash
# build_export.sh <worktree> <fixed-build-path> <out-dir> <version-name> <version-code> [<tag>]
#
# Stages the game out of a worktree, imports it and exports the Android preset as a .pck, the way
# tools/android/build_apk.py does it (same ignore list, same Android-only project settings, same
# build_info.json written into the tree).
#
# THE BUILD PATH IS AN ARGUMENT AND MUST BE THE SAME FOR BOTH SIDES OF A PATCH: the export embeds
# the build path in 5 bookkeeping files (4 .godot/exported/*.scn node ids and uid_cache.bin), so
# two builds at different paths differ in those 5 and a patch diff between them carries noise that
# is not a product change. Measured 2026-12-14: same tree, same path -> byte-identical .pck
# (sha256 ec146b93...); same tree, different path -> those 5 files differ.
#
# <tag> "shipping" (default) keeps the preset exactly as it ships (tests/ excluded).
# <tag> "proof" exports with tests/ included, ONLY so a test scene can run out of the pack.
set -e
WT="$1"; FIXED="$2"; OUT="$3"; VNAME="$4"; VCODE="$5"; TAG="${6:-shipping}"
GODOT=${GODOT:-/tmp/dl/Godot_v4.7.2-stable_linux.x86_64}
GAME="$WT/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game"
mkdir -p "$OUT"

rm -rf "$FIXED"
python3 - "$GAME" "$FIXED" "$VNAME" "$VCODE" "$TAG" <<'PY'
import json, os, re, shutil, sys
src, dst, vname, vcode, tag = sys.argv[1:6]
ignore = shutil.ignore_patterns(".godot", "temp", "artifacts", "unused", "*.uid", "share_smoke.gd")
shutil.copytree(src, dst, ignore=ignore, dirs_exist_ok=True)
p = os.path.join(dst, "project.godot")
text = open(p, encoding="utf8").read()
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
open(p, "w", encoding="utf8", newline="\n").write("\n".join(lines) + "\n")
# build_apk.py writes these into the staged tree and the preset ships them; the client reads
# build_info.json to know which APK it is (that is the number a patch has to match).
open(os.path.join(dst, "build_version.txt"), "w", encoding="utf8").write(vname + "\n")
json.dump({"version": "v" + vname, "android_version_code": int(vcode),
           "android_package": "com.powerofchaos.arabic.edition",
           "android_signing_sha256": "5e1946afaf90157db432e0733e9ae37f9d0424b112f52d03de66e889b992ee60"},
          open(os.path.join(dst, "build_info.json"), "w", encoding="utf8"), indent=2)
if tag == "proof":
    presets = os.path.join(dst, "export_presets.cfg")
    text = open(presets, encoding="utf8").read()
    text = text.replace('exclude_filter="tests/*,temp/*,artifacts/*"', 'exclude_filter="temp/*,artifacts/*"')
    open(presets, "w", encoding="utf8", newline="\n").write(text)
print("staged", dst, "tag", tag)
PY

# THE FACES SPLIT, or the patch cannot be built at all. The Android build runs
# game/tools/build_card_faces.py when CARD_FACES=1, so the APK ships 2005 loose
# assets/cards/faces/*.webpbin and the preset's include_filter drops arabic_cards.zip. An export that
# skips the split ships the zip and no faces, and make_patch.py then refuses the pair outright:
# "target is missing files the base ships, and a mounted pack cannot delete a file" - 2005 faces.
# Measured 2026-12-15 on the first real patch: run 49487221220 failed exactly there. Same script,
# same zip, same output directory as the APK build, so both sides of a patch have the same layout.
if [ -f "$FIXED/assets/cards/arabic_cards.zip" ]; then
  python3 "$FIXED/tools/build_card_faces.py" \
    --zip "$FIXED/assets/cards/arabic_cards.zip" \
    --out "$FIXED/assets/cards/faces" > "$OUT/card_faces.log" 2>&1 || {
      echo "card faces split failed; a patch built without it cannot match the APK layout" >&2
      tail -20 "$OUT/card_faces.log" >&2
      exit 1
    }
  echo "card faces: $(ls "$FIXED/assets/cards/faces" | wc -l) files"
fi

cd "$FIXED"
"$GODOT" --headless --path "$FIXED" --editor --import > "$OUT/import.log" 2>&1
"$GODOT" --headless --path "$FIXED" --editor --import > "$OUT/import2.log" 2>&1
"$GODOT" --headless --path "$FIXED" --export-pack "Android Tablet" "$OUT/$(basename "$FIXED")-$TAG.pck" > "$OUT/export-$TAG.log" 2>&1
PCK="$OUT/$(basename "$FIXED")-$TAG.pck"
echo "PCK $PCK $(stat -c%s "$PCK") bytes sha256=$(sha256sum "$PCK" | cut -d' ' -f1)"
grep -c "ERROR" "$OUT/import.log" "$OUT/export-$TAG.log" || true
