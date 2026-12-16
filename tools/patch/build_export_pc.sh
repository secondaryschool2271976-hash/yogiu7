#!/bin/bash
# build_export_pc.sh <worktree> <fixed-build-path> <out-dir> <version-name> <pc-version-code> [<tag>]
#
# The PC side of build_export.sh: stages the game out of a worktree, imports it and exports the
# WINDOWS preset as a .pck, with a build_info.json that says platform pc and carries pc_version_code.
#
# THE BUILD PATH IS AN ARGUMENT AND MUST BE THE SAME FOR BOTH SIDES OF A PATCH, for the reason
# written in build_export.sh: the export embeds the build path in five bookkeeping files. Measured
# 2026-12-16 on the PC route: two exports of the same tree at one path, 1010 files each, those five
# identical and exactly one changed file in the diff.
#
# NO CARD-FACE SPLIT HERE, ON PURPOSE. The Android script splits arabic_cards.zip into loose
# .webpbin faces because the APK ships them that way. The PC pack comes from the Windows build, so
# the target must match THAT layout, and the honest check is the patch step itself: make_patch.py
# refuses a pair where the target is missing files the base ships, so a layout mismatch fails loudly
# instead of shipping a patch that deletes faces.
set -e
WT="$1"; FIXED="$2"; OUT="$3"; VNAME="$4"; VCODE="$5"; TAG="${6:-shipping}"
GODOT=${GODOT:-/tmp/dl/Godot_v4.7.2-stable_linux.x86_64}
GAME="$WT/Yu-Gi-Oh-Power-of-Chaos-Remake-main/game"
mkdir -p "$OUT"

rm -rf "$FIXED"
python3 - "$GAME" "$FIXED" "$VNAME" "$VCODE" "$TAG" <<'PY'
import json, os, shutil, sys
src, dst, vname, vcode, tag = sys.argv[1:6]
ignore = shutil.ignore_patterns(".godot", "temp", "artifacts", "unused", "*.uid", "share_smoke.gd")
shutil.copytree(src, dst, ignore=ignore, dirs_exist_ok=True)
# THE IDENTITY OF A PC BUILD. pc_version_code is what patch_fetch compares a manifest against on PC,
# and it comes from the same counter that numbers the versions - a space of its own, not the
# Android time-based code.
open(os.path.join(dst, "build_version.txt"), "w", encoding="utf8").write(vname + "\n")
json.dump({"version": "v" + vname, "platform": "pc", "pc_version_code": int(vcode)},
          open(os.path.join(dst, "build_info.json"), "w", encoding="utf8"), indent=2)
if tag == "proof":
    presets = os.path.join(dst, "export_presets.cfg")
    text = open(presets, encoding="utf8").read()
    text = text.replace('exclude_filter="tests/*,temp/*,artifacts/*"', 'exclude_filter="temp/*,artifacts/*"')
    open(presets, "w", encoding="utf8", newline="\n").write(text)
print("staged", dst, "tag", tag)
PY

cd "$FIXED"
"$GODOT" --headless --path "$FIXED" --editor --import > "$OUT/import-pc.log" 2>&1
"$GODOT" --headless --path "$FIXED" --editor --import > "$OUT/import-pc2.log" 2>&1
"$GODOT" --headless --path "$FIXED" --export-pack "Windows Launcher" "$OUT/$(basename "$FIXED")-pc-$TAG.pck" > "$OUT/export-pc.log" 2>&1
PCK="$OUT/$(basename "$FIXED")-pc-$TAG.pck"
echo "PCK $PCK $(stat -c%s "$PCK") bytes sha256=$(sha256sum "$PCK" | cut -d' ' -f1)"
grep -c "ERROR" "$OUT/import-pc.log" "$OUT/export-pc.log" || true
