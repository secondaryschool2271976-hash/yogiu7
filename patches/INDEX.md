# patches index

| file | md5 | reproduces | cut from | waiting on | state |
| --- | --- | --- | --- | --- | --- |
| `0001-unlock-all-client-half-156a6efd.patch` | `fc1200a5f89d5c5685977e2606cab35c` | 156a6efd | b58de8d1 tree, re-cut against the tip | the user's approval: the unlock-all revert takes cards back out of his account | HELD - reverted on the branch as b04a9ef7, in history, re-lands with `git am` |
| `40l-peer-record-empty-line.patch` | `963748b0fdeaf760ce362904c4a65eea` | no commit - a patch file only | de650c31, which is **not a commit in this repository**; on our tip the hunk applies clean at offset -14 against pre-image blob `47bcc787` (the tip's blob for the file is `78087fd7`, so the file has moved since that base) | the freeze | **HELD - PRODUCT CODE**, not harness. **STATE: stored, applies by offset on a blob that is not the tip, base unverifiable, awaiting a re-cut** against a commit that exists, with the frames re-rendered from that tree. One condition in `online_hub.gd` `_record_section` (tip :4871): `if rows.is_empty():` becomes `if rows.is_empty() and is_self:`, plus two comment lines; nothing else in the diff. `rows` is `Online.match_log()` only when `is_self` (:4867), so on a peer profile it is `[]` by construction and the line `_t("record_empty")` (:292) printed under any record. MEASURED by the lane with a frame pair plus an owner control: the peer frame read 12 wins / 7 losses and then the empty line; the after frame closes the panel under the chips and moves nothing else; the owner's own profile with a genuinely empty log still carries the line, so it removes a false statement without removing a true one. Frames cited here by name and md5 and deliberately NOT committed (no precedent for image evidence in this tree, and 660 KB of screenshots is a cost git never gives back): `hub_friend_profile_ar-91a94b78.png` 3f224fcc58f38c0f90ca87991be35818, `hub_friend_profile_after-10fb0959.png` f27337a749b6f6eb2c2ecd0a7cc68714, `hub_self_empty_log_after-4fc50339.png` a4e7b336b3567a0fee2fe18ecef5ef48, `friend_record_before_after-89d587d2.png` 5832e0dba9f5f951035237106a117c3b. NOT APPLIED AND NOT RUN here (freeze). **NOT FIXED by this patch, so the row is not complete**: the peer path still drops the draws number, and a peer's profile header shows no avatar, only the offline marker |
| `0003-union-text-route.patch` | `e3902dfaf0f376e6807f61b734616eb3` | no commit - a patch file only | 27f7225f | the freeze | HELD - product code, measured, not shipped |
| `0004-battle-2513-2881-v2.patch` | `c2646d84f47189692c30e958842a4992` | no commit - a patch file only | 0003 | the freeze | HELD - product code, measured, not shipped. RE-CUT: drops 2514, see below |
| `0002-prot-union-battle-2690-2692.patch` | `af0516fbaa33a1e8b7d563e06ac0f126` | no commit - a patch file only | 0003 + 0004 (text-test + battle-v2) | the freeze | HELD - product code, measured, not shipped. This file is the v2 cut; the first cut was against text-test alone and would not apply on a tree carrying the battle fix |
| `0022-harness-activate-field.patch` | `68e2ef327bae2dc2a1bdf25911dc5b2a` | landed in this docs batch | 803c5fae | nothing - harness only | LANDED - adds a NEW op `activate_field` beside `activate` in the st_native step chain: z 0..4, loc 0 instead of loc 5, the same action word 3, and an empty zone refused by name (`st-native-activate-field-empty-zone`). The old op's z 5..9 branch is untouched, so no existing cell can change behaviour. WHAT IT CLOSED: a field monster's ignition is offered to a player (mask bit 0x8, `f570850=1` on Vyon 3612) and until now no harness op could drive it. `hero_vyon_second.json` measures it now, three arms in one file: HP-8 (3218 HERO in the GY) GREEN asserted+2, HP-8C (2556 Bubbleman, also a HERO) GREEN asserted+2, and HP-8N MUST-FAIL (81 Red-Eyes, a monster in no HERO list) GREEN through `expect_fail` - the harness logged both of its claims as "expected (CONTROL, must fail) ... got false", `expect_fail_ran=1`, so the refusal is the measured result and not a silent pass. Together the three separate the HERO lookup from "any monster would do", which the first two arms could not. Census executed=3 judged_passed=3 judged_rejected=0, pre-flight rejected=0, display=X11 |
| `0024-cards-hero-class-filters.patch` | `d54c6c7867cc7c79b8742012edc7b85f` | landed in this docs batch | 050eb5cd | nothing - harness only | LANDED - `hero_class_filters.json`, five cells. MEASURED on this tree (X11, harness 361faf50, pre-flight rejected=0): **3 GREEN** - HF-1 3227 Honest Neos refuses a NON-HERO target, HF-2 3249 Dusk Crow refuses a NON-HERO cost, HF-3 3612 Vyon sends nothing when the Deck monster is not a HERO (asserted+1 each) - and **2 ABSENCE** - HF-4 3660 Goka stays at 2200, HF-5 3262 Brave Neos stays at 2500. The harness labels those two "an absence claim, right when nothing moves ... never counted as unmeasured and never a pass", so the honest reading is three judged passes and two absence claims, NOT five greens. THE FINDING IS COVERAGE: on the three must-fail arms no filter is too wide. The two absence arms' red witnesses were then cut as their own cells, named exactly as the `red_witness` key names them, on the same board shape with 3218 Evil HERO Adusted Gold in the GY: HP-4 (3660 Goka 2200 -> 2300) GREEN and HP-5 (3262 Brave Neos 2500 -> 2600) GREEN, so each absence claim now has a sibling that shows the number moving. Re-measured with all seven cells in one pass: pre-flight rejected=0, CENSUS executed=7 judged_passed=5 judged_rejected=0 absence=2 refused=0 |
| `0027_subset_ja_font-dde00112.patch` | `bdeaad42d224706e8689d732f182464c` | landed in this docs batch | 05c66a11 | nothing - a tools script, outside the build | LANDED as a MOVE, not a duplicate: the file already existed at the repo root (`tools/subset_ja_font.py`, 71 lines, 2,814 bytes, md5 `e33e9754aee948c2e081715f8cb44cf0`, added by 1fa99205 and unchanged since), so the patch's new copy at `Yu-Gi-Oh-Power-of-Chaos-Remake-main/tools/subset_ja_font.py` (145 lines) landed WITH the root copy deleted in the same commit. The lane's "absent at HEAD" was true of the game tree and false of the repository - the same wrong-tree check as the workflow filter an hour earlier. `--check` run here, not carried over: rebuilt from `/usr/share/fonts/truetype/droid/DroidSansFallbackFull.ttf` against the shipped face and printed `rebuilt 6e594c4d6671385e2bbaa7b1b16f73a2 53228 bytes` = the shipped md5, `REPRODUCES the shipped file byte for byte`, rc 0. Known defect in the script as delivered: `--check` compares against a hardcoded `/tmp/orig_built_1fa.ttf` and `GAME` is a hardcoded `/tmp/w1fa/...` path, so on any other machine the shipped face has to be copied there first |
| `0026_ja_ink_probe-5ff8541c.patch` | `d42e7f4fa944ecfe10d4926f7ac7a8eb` | landed in this batch | 05c66a11 | nothing - harness only | LANDED - `game/tests/ja_ink_probe.gd` + `.tscn`, the re-send of the file that went missing. Under `game/tests/`, excluded by both workflows' filters |
| `0028_ja_panel_shot-66fa966a.patch` | `efffadf4d0f4f67c02c7020705d640b7` | landed in this batch | 05c66a11 | nothing - harness only | LANDED - `game/tests/ja_panel_shot.gd` + `.tscn`: opens the real card list, picks the longest kana-bearing Japanese description, forces the reveal, screenshots the viewport and prints the undrawable count. MEASURED on this tree with the shipped face: card 1333, desc_chars=274, nonascii=274, **undrawable=46**, saved /tmp/ja_panel_shipped.png. The widened face has not been measured: its .ttf was not in /downloads |
| `wait-banner-arabic-98c26cf5.patch` | `afec3a36b6c7f4a2e387a23629bde120` | landed in this build | cut on 7737c62c / commit aca06c13; applied clean here on 111a0b2c, no offset, reverse check refused as it should for work not yet in the tree | nothing - product code, one file | LANDED - `duel_wait_label.gd` only, +8/-1. THE BUG, verified in this tree rather than taken from the message: the banner asks for `%s/duel/effect/wait_?.bmp` and `Assets.resolve()` substitutes `?` with `lang`, then falls back to `LANG_FALLBACK` when the variant is missing (`assets.gd:361-365`), so an Arabic build (`lang` defaults to "a", `assets.gd:74`) draws the ENGLISH picture. Only the joey pack ships `wait_e/f/g/i/s` and there is no `wait_a` anywhere in the source tree, so the yugi lookup misses and the joey path plus the English fallback carry every opponent turn. THE FIX: `z_index = 85` moves above the texture lookup (it was after it) and Arabic returns from `setup()` before the lookup, so `_tex` stays null and `_draw` takes the branch it already had at :52-57 - the Arabic line `في انتظار حركة الخصم...` in `Assets.ui_font(700)`, same colour and box as the rest of the HUD. Nothing else reads `_tex`, so no other element changes size or position. WHAT IS NOT MEASURED HERE: the two-client frame is the lane's, not mine - no harness cell covers this file (`grep DuelWaitLabel game/tests/` is empty) and `godot --check-only --script` refuses the file on `Identifier "Assets" not declared`, which is the autoload not loading in that mode, not a syntax verdict, so it proves nothing either way |
| `detail_scroll_step_0183873c.patch` | `659c032445684e6e6ee4fc584be53cae` | no commit yet - applied in the worktree, NOT pushed | origin/release/1.4.1 0183873c, applies clean on 24d456a4 | a version number: pushing it builds and republishes the release with the SAME version_code 97002370 unless the counter is bumped first | LANDED - pushed in a1243d4c, published in the APK built from it (version_code 97008577). The worry in this row was wrong: the version_code comes from the workflow expression, not from build_counter.txt, so the counter never needed bumping. PRODUCT CODE. `_part_step` stops being static and returns `signi(part) * _wheel_step()` for the arrows (17 px in a 143 px box) while the track and thumb keep LINE_STEP 19. Both call sites are instance code, `_wheel_step()` is `maxi(1, floori(_scroll.size.y / 8.0))`. The lane's 99/211 tap counts were NOT reproduced here - my own probe gave 98 taps for both cards because it read the scroll maximum before the label relaid out - so the number in this row is only what I measured myself |
| `god_hide_and_printed_stats-b0eeae62.patch` | `4549e8c776ff198e836676808babdad6` | landed in this build | 3d03a6a8, applies clean on 24d456a4 | nothing | LANDED - supersedes the 18:32 hide patch (md5 d22683dc...), which contains it plus the panel change. `is_holdable` hides the duplicate God rows at `deck_editor._build_trunk` and `card_list._rebuild`, game-scoped, rows still resolvable; `CardDB.printed_stat` returns the PRINTED form for 2501 (`?`) and 2502 (`X000`) and the row's number for everything else, at card_list.gd:1409 and deck_editor.gd:1899. MEASURED on the panel here: 2501 `[ATK/   ? DEF/   ?]`, 2502 `[ATK/X000 DEF/X000]`, 2500 `[ATK/4000 DEF/4000]` |
| `god_ra_printed_atk-d0a85191.patch` | `dd6d22de7468e84e10accca1eda8767f` | landed in this build | 3d03a6a8, applies clean on 24d456a4 | nothing | LANDED - Ra's ATK from the monsters Tributed for ITS summon, read from `last_tribute_ids` before they reach the GY, replacing the last-three-in-GY rule with its 3000 floor; and the engine gap at duel_port_n.gd:26 where `_n_note_tributes(p, desc, 2)` paid the third Tribute without noting it. MEASURED here: `zz_ra_stat.json` RED with the product half reverted (judged_rejected=1) and GREEN with it (asserted+6); `zz_2574_pin_core.json` 2/2 GREEN, the Exodia regression control on the shared tribute note |
| `0025-harness-README-predicate-numbers-of-record-and-keep-the-window.patch` | `b4118827e7e071a813f992ca9629cbe9` | landed in this docs batch | 9d309c20 | nothing - documentation only | LANDED - harness README only, 3,399 -> 3,436 lines, 37 insertions, no deletions, outside the build filter |
| `0026-record-only-can-attack-probe-d5da33d4.patch` | `d5da33d4f52fdd8d2b26638d19f557b1` | landed corrected in this docs batch | the tip | nothing - harness fixtures only | LANDED CORRECTED - the delivered `lane_bucket2_a.json` hunk is REFUSED by the harness (PF28: record_only marker on a cell that still declares `expect: {p0.canatk.1: false}`, "a cell cannot be both judged and record-only"). Landed with the marker DROPPED and the claim KEPT: the `expect_can` key (decoration) is removed in both files, the judged `expect: {p0.canatk.1: false}` in that cell is untouched, and no `record_only` marker was written there. Reason, from the harness itself: "record_only marker on a cell that declares 1 claim(s) - a cell cannot be both judged and record-only: drop the marker (it is a judged cell) or drop the claim (it is record-only) [PF28]". `probe_clause_3188_red.json` landed exactly as delivered and measures record=1, rejected=0 |
| `zz_2505_cells.patch` | `555030cbc50c99b81a86fb6da14dbd14` | landed in this docs batch | 3d03a6a8 | nothing - harness fixtures only | LANDED - adds `zz_2505_summon.json` (handler proof) and `zz_2505_player.json` (player path plus a record-only control). Harness fixtures under `game/tests/duel_harness/`, outside the build filter, so the freeze does not hold them. It is the only proof the Holactie summon condition works at all |
| `zz_bt_2514.json` | `0d5834b3558b7b4b1f6b5cd2fac70e8b` | not a patch - a fixture stored here as a file | n/a | nothing - harness fixture | MAY LAND - 73 lines, two cells: 2514 attacked by 379 DIES, 2513 attacked by the same monster SURVIVES, same run and same reader. It is the proof for the 2514 exclusion in 0004. A harness fixture, NOT product code, so the freeze does not hold it; it lands with 0004 or before it |

Chain: `27f7225f` -> 0003 (union text route) -> 0004 (battle, 2513/2881) -> 0002 (clause, 2690/2692). Apply in that order.

Nothing else is unpushed product work right now. The 2985 and 2916 card fixes are already in the tree via 12b1d7cb, so
the patches that arrived for them were re-cuts of landed work and are not held here.

## The measured stack, for every row above

text-test + battle-v2 (0004) + clause-v2 (0002), with `custom_duel_ops.gd` at md5 `9a571b0866a20c9eca107b4c7e59ddce`:

- `zz_bt.json` 4/4 GREEN - 2513, 2881, 2554, 3685.
- `zz_u1.json` GREEN, `field={0:"2555@1000"} gy=[2690]`.
- The must-fail control, `zz_bt_2514.json`, two cells in one run on the same reader: 2514 attacked by 379 DIES
  (`field={}`, `gy=[2514]`, lp 3500, `last_destroyed=2514/0/true`) and 2513 attacked by the same monster SURVIVES
  (`field={0:"2513@0"}`, no destruction). That control is the reason 2514 is out of the list.

## 0004 - why 2514 was dropped, and it is the trap in the old id list

2514 is Armityle the Chaos Phantasm - Phantom of Fury, ATK 0 / DEF 0, and its own loaded row's text has no
battle-destruction clause anywhere in it, nor in the other six descriptions. The first cut gave a 0/0 monster an immunity
it does not print, which is a card that can never be attacked down. The control above is what caught it: the same monster
kills 2514 and cannot kill 2513, on the same reader, in one run.

## 0003 - the union text route

Product code, held by the freeze. Measured on its own: 2690 equipped, Raigeki resolves, the host survives and the union
dies - GREEN. And 2914 on the same fixture now DIES to Raigeki, GREEN, where it was RED before. It is the baseline both
battle reds were taken against, which is why it has to exist before 0004 or 0002 mean anything.

## 0002 - the union battle substitution

`UNION_BATTLE_SUBSTITUTE_IDS [2690, 2692]` with each card's printed text quoted beside it, `union_battle_substitute()`
walking the equip links and destroying the union, and `battle_indestructible` ending with `return union_battle_substitute()`.
Measured red before and green after on the same cell: `field={} gy=[2555,2690]` -> `field={0:"2555@1000"} gy=[2690]`, with a
no-union control that still kills 795.

It does not apply to the tip on its own: it needs 0003 and 0004 under it, so a failure on the tip says nothing about the
patch. The first cut was against the text-test patch alone and is gone - it would not apply on a tree carrying the battle
fix, because both edit the tail of `battle_indestructible` and conflict at line 3514.

## Dead on arrival - never stored in this directory

Three patches were cut on 2026-12-09 and checked against the tip on 2026-12-11. None of them is in this
directory, in the tree, or in any ref; the only copies sit in the lane's scratch downloads. Recorded here so
nobody re-cuts from that list.

| file | md5 | why it is dead |
| --- | --- | --- |
| `ar_ec_3288_hero_kid_name.patch` | `84e5296f88699ae5feb362a786bcb942` | the tip already reads the corrected name and the residue row is closed |
| `ar_ec_3666_english_materials.patch` | `761cdb80caec4f7e85d7a69f6f44bdec` | the tip's English column already opens with the materials |
| `ar_ec14_fixes.patch` | `ee1cad5d495a099943380abad96cb5d2` | dead in all fourteen hunks: twelve are present verbatim at the tip, and 3695, 3701 and 3235 have moved to better text than the patch carries |

### 3235 is the hazard, and the mechanism is not what it looks like

The hunk at `internal_id` 3235 removes one description line and adds another, and **both lines carry** `ظل الموت`.
The only difference between them is the parenthetical the patch drops. It does not swap `نيكروشيد` for `ظل الموت`: it was
cut against the older `translations/arabic-cards.json` text, which still says `ظل الموت` for 3235.

The patch's removed line:

    "ara": "\"القلب الشرس، بطل العناصر\" + \"ظل الموت، بطل العناصر\"\n(تعامل هذه البطاقة دائما كبطاقة \"رويد\".)\nيجب استدعاؤه بالدمج ولا يمكن استدعاؤه بأية طرق أخرى. عندما تُستدعى هذه البطاقة بشكل خاص: استهدف وحش 1 يتحكم به خصمك؛ دمّر ذلك الهدف، ثمّ استدعِ وحش 1 بشكل خاص من مقبرة خصمك إلى جانبه من الملعب."

The patch's added line:

    "ara": "\"القلب الشرس، بطل العناصر\" + \"ظل الموت، بطل العناصر\"\nيجب استدعاؤه بالدمج ولا يمكن استدعاؤه بأية طرق أخرى. عندما تُستدعى هذه البطاقة بشكل خاص: استهدف وحش 1 يتحكم به خصمك؛ دمّر ذلك الهدف، ثمّ استدعِ وحش 1 بشكل خاص من مقبرة خصمك إلى جانبه من الملعب."

The tip's `extra_cards.json` row says:

    "القلب الشرس، بطل العناصر" + "نيكروشيد، بطل العناصر" / يجب استدعاؤه بالدمج ولا يمكن استدعاؤه بأية طرق أخرى. عندما تُستدعى هذه البطاقة بشكل خاص: استهدف وحش 1 يتحكم به خصمك؛ دمّر ذلك الهدف، ثمّ استدعِ وحش 1 بشكل خاص من مقبرة خصمك إلى جانبه من الملعب.

which is right against its own English ("Elemental HERO Wildheart" + "Elemental HERO Necroshade"). In `extra_cards.json`, `نيكروشيد` appears 3 times and `ظل الموت` 0 times;
in `translations/arabic-cards.json`, `ظل الموت` still appears in the 3184 and 3235 descriptions, which is where this
patch's context came from.

So the hunk cannot apply to the tip (its context is not there), and a forced or re-cut version would put a
name the EC pack no longer carries back into a row that is currently correct. Do not apply it, and do not
re-cut from this list.
