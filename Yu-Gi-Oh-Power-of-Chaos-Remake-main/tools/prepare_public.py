"""Build a new source-only publication directory without copying Git history."""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import shutil
import zipfile

ROOT = Path(__file__).resolve().parents[1]
TOP = {"docs/ANDROID_UPDATES.md", "docs/PRIVACY.md","RELEASE_NOTES.md", "README.md", "README.es.md", "Jugar demo.bat", "THIRD_PARTY_NOTICES.md", ".gitattributes", "docs/LAUNCHER_SETTINGS.md", "docs/REDDIT_POST.en.md", "docs/CARD_TRANSLATIONS.md", "game/translations/spanish-card-catalog.json", "game/translations/arabic-cards.json", "game/assets/cards/extra_cards.json", "game/assets/cards/card_art_b64.json", "game/assets/decks/new_ladder.json"}
TOOL_TOP = {"tools/pyproject.toml", "tools/prepare_public.py", "tools/build_windows.py", "tools/importer_entry.py", "tools/trace_logo_contours.py",
            "tools/tests/test_public_import.py", "tools/tests/test_media_import.py",
            "tools/tests/test_compact_import.py", "tools/configure_android_builder.py", "tools/tests/test_android_builder.py", "tools/tests/test_android_toolchain.py", "tools/tests/test_updater.py", "tools/tests/test_card_translations.py", "tools/tests/test_reviewed_card_pack.py", "tools/tests/test_ygojson_and_extra_effects.py",
            "tools/prepare_android_public.py", "tools/ship_check.py", "tools/public_android/README.md", "tools/public_android/README.es.md",
            ".github/workflows/build-windows.yml", ".github/workflows/build-android.yml", "game/export_presets.cfg",
            # CI builds the APK from the Android snapshot of this same tree (build_android.py).
            # The tool that derives the shipped Japanese face from Droid Sans Fallback. It is the provenance of
            # a derived asset THIRD_PARTY_NOTICES.md already documents, and it was moved into this tree from the
            # outer repository, where it was never subject to this policy.
            "tools/subset_ja_font.py",
            "tools/build_android.py", "tools/android/build_apk.py", "tools/android/pack_data.gd",
            "game/tests/android_bundle_test.gd", "game/tests/android_engine_bundle_test.gd",
            "game/tests/online_turn_timer_test.gd", "game/tests/hot_seat_test.gd",
            "game/tests/version_gate_test.gd", "game/tests/unlock_revert_test.gd",
            "game/tests/card_search_engine_test.gd",
            "game/assets/icons/launcher-adaptive-foreground.svg", "game/assets/icons/launcher-adaptive-background.svg",
            "game/assets/icons/launcher-adaptive-monochrome.svg",
            # Added 2026-12-11: a rig note documenting the copier work, and a headless gate that reads
            # res://duel for unconverted wire player bytes. Both are published on purpose - the note is
            # provenance for a fix that shipped, and the gate is a tool anyone reading this tree can run.
            "docs/rig-notes/2026-12-11-copier-scope.md", "game/tests/net_seat_check.gd"}
OWN_ASSETS = {"game/assets/music/launcher_theme.mp3",
              "game/assets/backgrounds/yugi_duel.jpg",
              "game/assets/backgrounds/joey_duel.png",
              "game/assets/backgrounds/kaiba_duel.png",
              "game/assets/card_backs/anime_classic.jpg",
              "game/assets/card_backs/ember_burst.jpg",
              "game/assets/card_backs/ocg_crimson_portal.jpg",
              "game/assets/card_backs/shadow_obsidian.jpg",
              "game/assets/card_backs/crimson_abyss.jpg",
              "game/assets/card_backs/crimson_dragon.jpg",
              "game/assets/card_backs/arcane_gold_violet.jpg",
              "game/assets/fonts/DejaVuSans.ttf",
              "game/assets/fonts/DejaVuSans-Bold.ttf",
              "game/assets/fonts/DroidSansFallback-ja-subset.ttf",
              # Added 2026-12-12: Arabic is bundled instead of borrowed from the device, because a
              # fallback with no Arabic drew every Arabic string blank. Both weights are referenced from
              # assets.gd, and the licence text travels with them. Named here or the ship check refuses
              # the build: the fonts exist, every source test is green, and they are absent on the phone.
              "game/assets/fonts/NotoNaskhArabic-Regular.ttf",
              "game/assets/fonts/NotoNaskhArabic-Bold.ttf",
              "game/assets/fonts/NotoNaskhArabic-OFL.txt",
              "game/assets/cards/arabic_cards.zip",
              "game/assets/cards/face_text_stale.json"}
LAUNCHER_ART = {"game/assets/icons/launcher.svg", "game/assets/icons/launcher.png", "game/assets/icons/launcher.ico", "game/assets/icons/launcher-adaptive-foreground.png", "game/assets/icons/report.png"}

# Only the 31 reviewed duel emotes and their static thumbnail atlas. The committed
# import sidecars preserve WebP q0.90 across both clean publication builds.
# thumbnails.png AND its .import: every sticker-NN ships with both, and a PNG whose descriptor is
# dropped is a preload the engine cannot resolve (the same failure as duel_emotes.gd:5 in the
# Windows probe). The set named the PNG alone, which is the one asymmetry this list had.
DUEL_EMOTE_ASSETS = {
    "game/assets/duel_emotes/thumbnails.png",
    "game/assets/duel_emotes/thumbnails.png.import",
} | {
    f"game/assets/duel_emotes/sticker-{number:02d}.{ext}"
    for number in range(1, 32) for ext in ("png", "png.import", "ogg")
}

# The Arabic dub (the user's own recordings), the custom Field Spell backgrounds and
# the duel response lines are loaded at runtime from res://, so they have to travel in
# the published snapshot. Explicit paths, never a wildcard: the allowlist stays a list
# of assets someone chose. Added when the dub turned out to be missing from every APK.
OWN_ASSETS |= {
    "game/assets/voice_ar/joey/voice/a/internal/joey_01.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_02.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_03.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_04.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_05.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_06.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_07.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_08.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_09.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_10.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_11.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_12.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_13.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_14.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_15.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_16.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_17.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_18.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_19.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_20.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_21.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_22.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_23.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_25.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_26.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_27.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_28.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_29.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_30.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_31.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_32.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_33.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_34.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_35.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_36.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_37.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_39.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_40.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_41.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_42.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_43.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_44.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_45.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_46.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_47.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_48.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_49.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_50.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_52.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_54.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_55.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_56.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_57.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_58.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_59.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_61.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_62.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_63.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_64.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_65.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_66.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_67.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_68.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_69.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_70.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_71.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_72.dubogg",
    "game/assets/voice_ar/joey/voice/a/internal/joey_74.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka01.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka02.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka03.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka04.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka05.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka06.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka07.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka08.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka10.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka11.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka12.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka13.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka14.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka15.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka16.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka17.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka18.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka19.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka20.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka21.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka22.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka23.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka24.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka25.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka26.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka27.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka28.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka29.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka30.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka31.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka33.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka34.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka35.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka36.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka37.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka38.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka39.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka40.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka42.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka43.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka44.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka45.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka46.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka47.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka48.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka49.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka50.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka51.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka52.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka53.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka54.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka55.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka56.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka57.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka58.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka59.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka61.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka62.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka63.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka64.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka65.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka66.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka67.dubogg",
    "game/assets/voice_ar/kaiba/voice/a/internal/ka68.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_01.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_02.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_03.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_04.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_05.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_06.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_07.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_08.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_09.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_10.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_11.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_12.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_13.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_14.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_15.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_16.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_17.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_19.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_20.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_21.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_22.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_23.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_24.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_25.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_26.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_27.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_29.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_30.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_31.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_32.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_33.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_34.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_35.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_36.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_37.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_38.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_39.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_40.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_41.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_42.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_43.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_44.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_45.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_46.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_47.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_48.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_50.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_51.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_52.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_53.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_54.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_55.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_56.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_57.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_58.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_59.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_60.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_65.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_67.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_70.dubogg",
    "game/assets/voice_ar/yugi/voice/a/internal/yugi_72.dubogg",
    "game/assets/field_art/CREDITS.md",
    "game/assets/field_art/fie_custom_2576.jpg",
    "game/assets/field_art/fie_custom_2577.jpg",
    "game/assets/field_art/fie_custom_2619.jpg",
    "game/assets/field_art/fie_custom_2645.jpg",
    "game/assets/field_art/fie_custom_2646.jpg",
    "game/assets/field_art/fie_custom_2680.jpg",
    "game/assets/field_art/fie_custom_2697.jpg",
    "game/assets/field_art/fie_custom_2760.jpg",
    "game/assets/field_art/fie_custom_2846.jpg",
    "game/assets/field_art/fie_custom_3078.jpg",
    "game/assets/field_art/fie_custom_3915.jpg",
    "game/assets/field_art/fie_custom_3292.jpg",
    "game/assets/field_art/fie_custom_3254.jpg",
    "game/assets/field_art/fie_custom_3610.jpg",
    "game/assets/field_art/fie_custom_3797.jpg",
    "game/assets/field_art/fie_custom_3798.jpg",
    "game/assets/audio/response/joey.mp3",
    "game/assets/audio/response/kaiba.mp3",
    "game/assets/audio/response/yugi.mp3",
    # The match-found cue (1357cfc6) plays two port-owned lines out of res:// in audio.gd, and the
    # allowlist did not name them, so ship_check refused the tip. Named one by one like the response
    # lines above: the allowlist stays a list of assets someone chose, never a wildcard.
    "game/assets/audio/match_found/yugi.mp3",
    "game/assets/audio/match_found/kaiba.mp3",
}


README_SCREENSHOTS = {"docs/images/launcher-library-en.png", "docs/images/launcher-import-en.png"}


def allowed(relative: Path) -> bool:
    path = relative.as_posix()
    if path in TOP or path in TOOL_TOP or path in OWN_ASSETS or path in DUEL_EMOTE_ASSETS or path in LAUNCHER_ART or path in README_SCREENSHOTS:
        return True
    if path == "game/share_smoke.gd":
        return False
    # EXCLUDED BY EXACT PATH: game/duel_harness.gd, the duel harness copied to the game root instead of
    # living under game/tests/duel_harness/. Nothing matches this loosely - not duel_harness_*.gd, not a
    # directory rule - because a rule wide enough to catch a real file is how a feature disappears from a
    # build and nobody notices for six weeks.
    # WHY: allowed() admits any game/*.gd with no assets/tests part, and export_presets.cfg does not match a
    # file at the game root either, so a committed copy would go into the game data AND into the public tree,
    # at a path no pre-flight validates. The harness is a dev tool that imports editor-only paths; shipped, it
    # is a file no player can reach and that can only be a liability. Same accident as share_smoke above.
    # IF THIS LINE IS REMOVED: a harness committed at the game root ships silently. Checked at the time it was
    # added - the allowed() file list is 2,126 files and 69,115,722 bytes with and without this line, so it
    # removes nothing that exists today and cannot shrink a pack unexpectedly.
    # THIS IS A PATCH, NOT A FIX: the general question (any harness or probe file at any depth) is open.
    if path == "game/duel_harness.gd":
        return False
    # THE NOTIFICATION PAYLOAD SHIPS (2026-12-14). The bell reads res://notifications/messages.json, and the
    # generic game/ rule below admits only .gd/.tscn/.godot/.gdshader, so that file would be referenced by
    # shipping code and absent on the device - the exact class ship_check.py exists to catch, and it caught
    # it on the 1.9.6 build. The rule is this directory and .json only: no other data file becomes shippable
    # by this line, and a fixture or a note dropped in here still does not ship.
    if path.startswith("game/notifications/") and relative.suffix == ".json":
        return True
    # CARD FACES SHIP AS LOOSE FILES (2026-12-14). assets.gd looks for
    # res://assets/cards/faces/<stem>.webpbin before it opens arabic_cards.zip, and the reference is
    # built with a format string, so ship_check reports it as dynamic and cannot fail on it: if this
    # rule is missing the faces are silently dropped from the published tree, the APK builds green,
    # and the split does nothing - or, once the zip is gone, the cards render blank. The rule is this
    # directory and this extension only, so no other data file becomes shippable by this line.
    if path.startswith("game/assets/cards/faces/") and relative.suffix == ".webpbin":
        return True
    # THE FACE SPLITTER MUST REACH THE STAGED TREE (2026-12-15). build_apk.py runs
    # game/tools/build_card_faces.py from inside the published source, so when this file is not in the
    # snapshot the CARD_FACES=1 build dies with "can't open file ... build_card_faces.py" - measured in
    # run 49455062946, the first dispatch of 1.10.5. It is a build helper with no user data in it, and
    # game/tools/extract_cards.gd is already shipped for the same reason. Exact path, not a directory
    # rule: no other generator under game/tools/ becomes shippable by this line.
    if path == "game/tools/build_card_faces.py":
        return True
    if path.startswith("game/tests/duel_harness/"):
        return relative.suffix in {".gd", ".tscn", ".json", ".md"}
    # REWARDED ADS SHIP AS SOURCE (2027-01-01). The AdMob plugin is Java plus two text files, and
    # the Android export only carries it if it reaches the sanitized snapshot the CI builds from:
    # build_apk.py unpacks Godot's gradle template into the staged project and copies these in.
    # Without this rule the APK builds green with no plugin in it and every ads call is a no-op -
    # the same silent drop ship_check.py exists to catch, except these are not res:// files and no
    # other check would notice. Exact directory, exact extensions: nothing else under game/android/
    # becomes shippable by this line.
    if path.startswith("game/android/ads/") and relative.suffix in {".java", ".xml", ".gradle"}:
        return True
    if path.startswith("game/"):
        if any(part in {".godot", "assets", "tests", "artifacts", "temp", "scenarios"} for part in relative.parts):
            return False
        return relative.suffix in {".gd", ".tscn", ".godot", ".gdshader", ".gdshaderinc"}
    if path.startswith("tools/pocx/") and len(relative.parts) == 3:
        return relative.suffix == ".py" or relative.name == "color_key_overrides.json"
    return False


## Binarios que el allowlist deja pasar y que NO son texto. Se leen como bytes y se comprueba su
## contenedor, en vez de decodificarlos como utf-8. Medido 2026-12-19: game/assets/cards/faces/*.webpbin
## (un WebP dentro de la extension que nombra CARD_FACE_EXTS) tumbaba prepare() y con el la build de
## Windows entera, con UnicodeDecodeError en el primer byte que no es utf-8.
BINARY_ASSETS = {".webpbin": (b"RIFF", b"WEBP")}


def prepare(output: Path) -> dict:
    output = output.resolve()
    if output == ROOT or output.is_relative_to(ROOT):
        raise ValueError("El destino debe estar fuera del repositorio privado")
    if output.exists():
        raise ValueError("El destino debe ser nuevo; no se sobrescriben archivos")
    selected = sorted(p for p in ROOT.rglob("*") if p.is_file() and allowed(p.relative_to(ROOT)))
    # Reject links before copying to avoid following private content outside this tree.
    for source in selected:
        if source.is_symlink() or not source.resolve().is_relative_to(ROOT):
            raise ValueError(f"Enlace no permitido: {source.relative_to(ROOT)}")
        if source.relative_to(ROOT).as_posix() not in OWN_ASSETS | DUEL_EMOTE_ASSETS | LAUNCHER_ART | README_SCREENSHOTS:
            if source.suffix in BINARY_ASSETS:
                head = source.read_bytes()[:16]
                if not all(marker in head for marker in BINARY_ASSETS[source.suffix]):
                    raise ValueError(f"Recurso binario con contenedor desconocido: {source.relative_to(ROOT)}")
            else:
                source.read_text(encoding="utf-8-sig") # source text or explicitly approved own assets
    output.mkdir(parents=True)
    manifest = {}
    for source in selected:
        relative = source.relative_to(ROOT)
        dest = output / relative
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, dest)
        if relative.as_posix() not in OWN_ASSETS | DUEL_EMOTE_ASSETS | LAUNCHER_ART | README_SCREENSHOTS and relative.suffix not in BINARY_ASSETS:
            dest.write_bytes(dest.read_bytes().replace(b"\r\n", b"\n"))
        manifest[relative.as_posix()] = hashlib.sha256(dest.read_bytes()).hexdigest()
    ignore = ("# Solo fuentes; los recursos y configuraciones privadas nunca se publican\n"
              "data/\nextracted/\nsamples/\nsaves/\nimports/\nartifacts/\nre/\n"
              ".godot/\n__pycache__/\n*.pyc\n*.uid\n*.iso\n*.exe\n*.dat\n*.bin\n"
              "*.pck\n*.apk\n*.keystore\n*.jks\n.env*\n.venv/\n*.egg-info/\n"
              "build/\ndist/\ncontent.cfg\nPoC Data/\nandroid-builder.json\n*.import\n!game/assets/duel_emotes/sticker-*.png.import\n")
    (output / ".gitignore").write_text(ignore, encoding="utf-8", newline="\n")
    manifest[".gitignore"] = hashlib.sha256((output / ".gitignore").read_bytes()).hexdigest()
    (output / ".gitattributes").write_bytes(b"* text=auto eol=lf\n")
    manifest[".gitattributes"] = hashlib.sha256((output / ".gitattributes").read_bytes()).hexdigest()
    report = {"format": 1, "files": manifest, "git_history_included": False,
              "policy": "source and explicit remake asset allowlist; approved launcher screenshots for documentation; no standalone original game assets or native fixtures",
              "documentation_screenshots_requested_by_user": sorted(README_SCREENSHOTS),
              "remake_assets_confirmed_by_user": sorted(OWN_ASSETS),
              "supplied_duel_emote_files": sorted(DUEL_EMOTE_ASSETS),
              "original_launcher_art_created_for_project": sorted(LAUNCHER_ART),
              "derived_logo_outline_geometry_requested_by_user": "game/scenes/launcher/logo_contours.gd",
              "legal_clearance": False}
    (output / "PUBLICATION_MANIFEST.json").write_text(json.dumps(report, indent=2), encoding="utf-8", newline="\n")
    return report


def package(output: Path, report: dict) -> Path:
    """Package exactly the reviewed manifest, excluding editor caches and new files."""
    output = output.resolve()
    archive = output.with_name(output.name + ".zip")
    if archive.exists():
        raise ValueError("El ZIP ya existe; no se sobrescribe")
    for name, expected in report["files"].items():
        if hashlib.sha256((output / name).read_bytes()).hexdigest() != expected:
            raise ValueError(f"Archivo modificado después de preparar la copia: {name}")
    with zipfile.ZipFile(archive, "x", compression=zipfile.ZIP_DEFLATED) as zipped:
        for name in sorted(report["files"]):
            zipped.write(output / name, name)
        zipped.write(output / "PUBLICATION_MANIFEST.json", "PUBLICATION_MANIFEST.json")
    archive.with_name(archive.name + ".sha256").write_text(
        hashlib.sha256(archive.read_bytes()).hexdigest() + "  " + archive.name + "\n", encoding="utf-8")
    return archive


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--zip", action="store_true", help="crea además un ZIP solo con archivos del manifiesto")
    args = parser.parse_args()
    report = prepare(args.out)
    print(f"Preparados {len(report['files'])} archivos de fuentes en {args.out.resolve()}")
    if args.zip:
        print(package(args.out, report))
