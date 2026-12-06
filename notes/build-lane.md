# Build lane notes

Append-only running log for the build/release + measurement lane. One commit per run that learned something.
Newest entries at the bottom. Distilled rules live in the harness README; this file is the record of how we
found out.

## 2026-12-06

**The shipped package version was never what we called it.**
Believed: the .94 APK was v0.1.0-Abdo.94.
True: its own AndroidManifest.xml reads versionName=0.48.394-custom-android, versionCode=96555296. "0.1.0-Abdo.94"
is project.godot config/version, the game's own string, which is why it is the one everyone was reading.
Evidence: manifest parsed out of /downloads/PowerOfChaos-Android.apk; the build workflow rewrites version/name
with "0.48.$GITHUB_RUN_NUMBER-custom-android" at build time.

**A workflow file cannot be pushed from this lane.**
Believed: the version could be fixed by editing build-android.yml.
True: GitHub rejects the push - "refusing to allow a Personal Access Token to create or update workflow
.github/workflows/build-android.yml without workflow scope". The token has no workflow scope. Any workflow fix
needs a credential that has it.
Evidence: rejected push on 2026-12-06, commit 4addab6 abandoned and re-cut as de74e61 without the workflow file.

**Elemental HERO census: 76, not 77.**
Believed: 77 rows (5 normal / 24 effect / 48 fusion).
True: 76 (5 / 24 / 47) by "English name starts with Elemental HERO". The 77 was a contains-match that swept in
3183 "Wake Up Your Elemental HERO", which is a Spell. Both the .94 and .95 APKs read 800 rows / 76, with identical
id sets and no renames, so nothing was lost between builds.
Evidence: packaged assets/assets/cards/extra_cards.json in both APKs.

**The harness setup pass pays costs, not only ATK effects.**
Believed: the setup's standby pass only mattered for ATK-gain effects.
True: it also charges upkeep. Infernalqueen Archfiend (2990) alone reads P0 lp=7500 before any act; a cell that
forces from_phase=1 then enters the Standby Phase again and charges a second 500. Empty board and a 2000-only
board read 8000 -> 8000, so the charge follows the card.
Evidence: /tmp/bis_empty.log, /tmp/bis_2000.log, /tmp/bis_2990.log; upkeep branch custom_effects_monsters_2.gd:1997-2002.

**2990's +1000 is free and forced.**
Believed: the +1000 cost 500 and was optional.
True: custom_effects_monsters_2.gd:2022-2025 never calls optional_effect, never asks, never charges. Accept and
decline branches give identical results (ATK 2900, LP 7000 from the upkeep alone).
Evidence: tests/duel_harness/infernalqueen_2990_choice.json, RED on both branches, commit c79514c.

**The carried 3017 fixture was red by construction.**
Believed: "expected p0.field.0 == 2000, got 0" meant the fix did not work.
True: Falling Down destroys itself unless you control an Archfiend, so with an empty p0 field the monster goes
back to its owner. Probe cell: p0.field.0 0, p1.field.0 2000, p0.field.5 0. The fixture was corrected.
Evidence: /tmp/sl40_fdprobe.log, /tmp/sl41_fd_fixed.log, commit b03ebc4.

**A guessed file path silently wrote two empty files.**
Believed: the ritual pair's ui_ritual.gd/tscn lived at game/scenes/duel/.
True: they live at game/tests/duel_harness/. The guessed path produced two 0-byte files; the load check caught
them as two parse errors on ui_ritual.tscn:1. Also: ui_ritual.gd is a test driver, not a player scene, and nothing
in the tree references it.
Evidence: load log /tmp/pl_rit.log (2 errors) vs /tmp/pl_rit2.log (0), commit 7cf4961.

**The ritual-pair zip re-cut had to keep an entry the source commit removed.**
Believed: the zip could be taken as the source branch had it.
True: 9fbca77's zip drops ad_16625614.webp, the Dark Sanctuary art this line carries. The re-cut adds only
ad_55761792.webp; all 1,528 pre-existing entries are byte-identical, 0 differ.
Evidence: entry-by-entry md5 comparison in commit 7cf4961.

## 2026-12-06 (second run)

**The red-before cell was measuring an inflated baseline.**
Believed: 2990's ATK entered the standby cell at 1900, so accept should read 2900.
True: the card's real base ATK is 900. The old handler applied a free +1000 during the setup pass, so the entry
line already read 1900 - the defect was in the instrument as well as the card. Corrected expectations: accept
900 -> 1900, decline 900.
Evidence: /tmp/sl47_2990.log (before: 2990@900 after the fix) vs /tmp/sl46_2990.log (before: 2990@1900 before it).

**2990's +1000 is fixed, both branches green.**
Believed: the gain was unconditional.
True: it is an optional 500 LP cost, once per turn, until end of turn. Shape used: can_opt + can_pay_lp gate, then
optional_effect(cid, body), and inside the body re-check can_opt, mark_opt, pay_lp, add_stat_mod(..., true).
Declining runs nothing. The upkeep at :1997-2002 is separate and untouched.
Evidence: /tmp/sl48_2990.log, accept ATK 900 -> 1900 and LP 7500 -> 6500, decline ATK 900 and LP 7500 -> 7000;
commit e0bbb4f.
