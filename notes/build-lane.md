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

## 2026-12-06 (third run)

**The pack was public the whole time.**
Believed: the game data lived only in the sandboxes of the lanes that had been running engines, so five fresh
lanes could not be provisioned.
True: the repo's own README links it (MediaFire, YU_GI_OH_DATA.pck) and docs/online-duel-testing.md writes the
whole setup out, extractor included. Fetched twice from the page's direct link, 307,552,788 bytes both times,
md5 25c970ccefa30bb49e661e3e05916ecd - the same pack every number today came from. The repo's
game/tests/duel_harness/extract_data_pack.gd reproduces the tree byte for byte (card_id.bin and cards.json md5s
match mine), so --data is rebuildable from public.
Evidence: /tmp/mf.html, the second download's md5, /tmp/extract_repo.log, /home/sandbox/data2.

**A validator that refuses null is right; the fixtures were wrong.**
Believed: `expect_cancel_offered: null` might mean "not declared", making the load-time check too strict.
True: the null rule is generic (any expect* key set to null refuses the file) and the consumer gates on
sc.has() then coerces bool(null) to false, so a null that got through would assert "Cancel NOT offered" and be
counted as an assertion. The repair belongs in the fixture: delete the key, or write the literal false if that
was the claim - which the author has to say, because the two are not the same thing.
Evidence: duel_harness.gd _validate_expect_fields (the `if v == null` branch), consumers at 3011 / 3095 /
3160-3164, prompt-shaped detection at 2315.

**3217 was missing a zone in the harness, not a special case in the card.**
Believed: an activated Spell resolved from the hand needed a product-side "put myself in a free S/T zone" branch.
True: the engine moves the card before the effect resolves, so the harness now does too (_activate_place_staying,
Field Zone 10 for a Field Spell, a free S/T zone otherwise, loc = FIELD_ST at that zone). With that in place the
two cells read 4500 with Fallen Paradise up and 2500 without, executed=2 asserted=4 failed=0 guards=0 - and no
declared guard is needed to reach the claim any more.
Evidence: /tmp/v66_3217.log, branch card-fix-3217-harness-placement 32053c6, patch md5 56210e1ef1024559fa41cb747b9c6a42.

**Declaring No in rev_hand narrows the cell instead of falsifying it.**
Believed: adding act.answers [0] would just stop the prompt from stalling the cell.
True: it exercises the decline branch, and the cell's two claims (Ra not in GY, card not on the field) are decline
claims. The accept branch has no working cell at all: rev_faceup is its only claimant and it is RED with a PUMP
GAP on e393845 as well as on the patched tree, so nothing measured the accept path before or after.
Evidence: /tmp/v55_polyrev.log (unpatched) and /tmp/v66_polyrev.log, identical trailers.

**An unexported token looks exactly like a dead one.**
Believed: the vault-delivered GitHub token had expired when the first push failed with "Invalid username or token".
True: the credential helper is a shell function run by git's child process, so the token has to be exported;
without `export` it expanded to nothing and GitHub rejected an empty password.
Evidence: the failed push, then the same command with `export TOKEN=$(cat ~/.vault/github-token-yogiu7-87748d/password)`.

## 2026-12-06 (fourth run)

**The validator and the consumer disagree in both directions, and the consumer decides.**
Believed: an `expect` written as an array was a fixture defect, since the load-time check wants an object.
True: the runtime parser already reads that array form (splits on "==", maps query -> literal), so those cells
would have asserted exactly what they meant and only the validator stopped them; converting them was neutral.
The inverse case is the dangerous one: expect_text is refused as an array, but its only consumer ITERATES it
("una por entrada"), so writing it as a string would make the loop walk characters and match almost any prompt.
Rule: before repairing a fixture, read the consumer of that key. If the consumer handles the shape, the
validator is the defect; if the consumer would misread it, the fixture is.
Evidence: duel_harness.gd _check_expect (array parse), 5507 (expect_text loop), 444-445 (str_keys).

**An unknown act sub-key is a silent no-op, and the driver already knows that is wrong for scenario keys.**
Believed: `"via": "chain"` in two net_spell acts was a stale driver key.
True: it was never a driver key (no history, not in KNOWN_KEYS, no reader), so the cells never selected a chain
route and their intent is unrecorded. Scenario-level unknown keys are refused with "no code reads it"; act
sub-keys are not checked at all. Same hole as a malformed expect, and it needs the same load-time refusal.
Evidence: leg_net.json (the only file with the key), duel_harness.gd:1796 vs the net_spell branch at 3524.

**1520's route is a Yes/No dialog, not the summon menu.**
Believed: a hand card that special summons itself would be offered in the Summon menu.
True: the engine's op 19 dispatches f53e180, which for the human opens a Yes/No box (message 0xe plus the card
name) and stores the answer in 0xa13428; the duel UI renders engine dialogs through normal_duel.gd:_show_dialog.
The menu (Special Attack / Summon / Set) is a different door. A rig that looks for a menu entry will never see it.
Evidence: duel_port_f.gd:1095, 1198-1207; normal_duel.gd:961.

**The nine Horus cards are granted, not dropped.**
Believed: "not in the pack" meant a player might not be able to get them.
True: the pack field is a bitfield and all nine are 7 (yugi|kaiba|joey), USABLE_BITS is all bits for every game,
and SaveData._grant_extra_cards gives 3 copies of every playable extra card once per save, so they sit in the
trunk and the deck editor without a drop, a shop entry or a starter deck.
Evidence: extra_cards.json rows 3400-3408, card_db.gd:39-41, save_data.gd:137-196.

## 2026-12-06 (fifth run)

**1520's door was already built; the search for it was looking at two other functions.**
Believed: nothing on the hand special-summon route enters the card's script, so a control had to be added.
True: f56e6e0 (duel_port_l.gd:1335) places the card and then posts its effect record through f53baa0 -> f53b960 for
exactly 0x5f0, gated on the action id being 10/11 and three opponent-side conditions. The "nothing queues it" finding
was about f53bae0 (the net copy, duel_port_f.gd:1036) and the Joey path f57edd0 - two similar names and one different
engine. Lesson: before adding a door, grep the card id and the effect poster, not the function someone named.
Evidence: duel_port_l.gd:1394-1404, duel_port_b.gd:140-164.

**f56e660 is three conditions behind one boolean, and one of them looks at both players.**
Believed: gate 3 was a player flag bit (0x10) or f542f30(p, 0x592).
True: it also fails when f542f30(0, 0x5e6) / f542f30(1, 0x5e6) or the same pair for 0x5f6 is non-zero - a card on
the summoner's own side closes it too. A print of the derived boolean would have hidden that.
Evidence: duel_port_l.gd:1238-1249; diagnostic branch card-1520-diagnostic cb7d016.

**No fixture in the corpus mentions 1520.**
Believed: the 1520 route had been measured in the harness.
True: grep over all 411 fixtures returns zero hits for 1520, so the offline cell the harness lane is writing is the
first one, and no existing cell can produce the gate numbers.
Evidence: grep -rl 1520 tests/duel_harness/*.json (empty).

**A commit that carries two changes under one message gets re-cut, not rewritten.**
Believed: my first driver commit held only the validator change.
True: git add -A swept the README edit into it, so the message described half the diff. Force-pushing is off the
table, so the pair was re-cut cleanly on a new branch (driver-post-sweep-2 c839870) and the mislabeled one was left
in place as superseded.
Evidence: d1114c6 (both files, validator message) vs 791ad88 + c839870 (one file each).
