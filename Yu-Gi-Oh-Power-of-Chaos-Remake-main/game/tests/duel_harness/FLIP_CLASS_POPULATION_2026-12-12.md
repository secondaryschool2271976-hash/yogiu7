# FLIP class population, 2026-12-12

Census of every card in the pool that is a Flip Effect monster, with three facts per card: does an arm exist, does a cell exist, and does the cell measure the FLIP or only the set/event.

## Method

- Pool = the data pack `common/db/cards.json` (1,114 rows) + `game/assets/cards/extra_cards.json` (901 rows). 2,015 distinct ids.
- Flip predicate = the DB predicate in `game/autoload/card_db.gd:464` (`is_flip_monster`): category monster AND (`abilities` contains `flip` OR the eng/spa text starts `FLIP`/`VOLTEO`, or the Arabic text starts `انقلاب`/`قلب`).
- Result: **62 cards** - 40 base-pack (39..1524) and 22 extra (2728..3259). This matches `docs/lane-flip-2-2026-12-09.md`, rebuilt independently.
- Arms: source scan of `game/duel/**/*.gd` for a cid selector (decimal or hex) inside a function that handles `flip_summon`/`flipped`.
- Cells: scan of all 1,429 fixtures in `game/tests/duel_harness/*.json` for a scenario whose act flips that card (`native_flip`, `native_flip_summon`, `direct_flip_body`, `joey_flip`, `card_action` on a face-down card, or `ai_battle` with the card face-down on defence), then whether its `expect` asserts that card own effect.

### The text filter has three traps, and a "starts with FLIP:" list misses them

- 38 base cards print `FLIP:` with no space; **585 Greenkappa and 729 Dark-Eyes Illusionist print `FLIP :`** with a space before the colon.
- **2728 Shadow Tamer** prints a parenthetical `(This card is always treated as an "Archfiend" card.)` before `FLIP:`, so an anchored regex misses it; its `abilities` carries `flip`, which is how the DB finds it.
- A strict `startswith("FLIP:")` on the English text therefore returns **59 of the 62**, and one of the three it drops (2728) is a card the engine implements. Use the DB predicate, not the text.

## The population

Arm column: `custom` = a GDScript arm in `on_summon_or_flip` (site given); `none` = no custom arm. For base-pack cards the effect may still run in the ported engine row, but this pass did not prove that per card - only a cell does. Cell column: best fixture and scenario index, or NO CELL. Measurement: `FLIP+effect` = a flip-driving act plus an assertion about that card own effect; `event only` = the flip is driven and only the flip itself (or another card effect) is asserted; `none` = no cell.

| id | card | arm | cell | measures | note |
| --- | --- | --- | --- | --- | --- |
| 39 | Dragon Piper | none | `flip_piper.json#0` (native_flip) | FLIP+effect |  |
| 82 | Castle of Dark Illusions | none | NO CELL | none | Predecessor measured 1600->1800 on 2026-12-07; that cell is not in the repo. Only lane_deadcards_nocell_nine.json records it as UNMEASURED. |
| 83 | Reaper of the Cards | none | `ctl_0022_answer_now.json#0` (native_flip) | FLIP+effect |  |
| 101 | Mask of Darkness | none | `flip_classic_own_side.json#2` (native_flip) | FLIP+effect |  |
| 170 | Big Eye | none | NO CELL | none | No fixture mentions 170 at all. |
| 223 | Trap Master | none | `flip_y1.json#8` (native_flip) | FLIP+effect |  |
| 265 | Princess of Tsurugi | none | `p20_265.json#0` (native_flip) | FLIP+effect |  |
| 427 | Magician of Faith | none | `flip_427_own.json#0` (native_flip) | FLIP+effect |  |
| 461 | The Immortal of Thunder | none | `flip_sweep_a.json#1` (native_flip) | FLIP+effect |  |
| 468 | Armed Ninja | none | `flip_y1.json#4` (native_flip) | FLIP+effect |  |
| 489 | Needle Ball | custom `duel/core/custom_effects_monsters_1.gd:3685` | `flip_489_needleball.json#0` (native_flip) | FLIP+effect |  |
| 500 | Man-Eater Bug | none | `flip_sweep_b.json#0` (native_flip) | FLIP+effect | 35 scenarios flip 500; most use it as a generic face-down monster, not as the card under test. |
| 539 | Skelengel | none | `fl2_1.json#5` (ai_battle) | FLIP+effect |  |
| 540 | Hane-Hane | custom `duel/core/custom_effects_monsters_1.gd:3790` | `flip_sweep_b.json#1` (native_flip) | FLIP+effect |  |
| 561 | Needle Worm | none | `flip_sweep_a.json#2` (native_flip) | FLIP+effect |  |
| 582 | Weather Report | none | `flip_blanks.json#0` (native_flip_summon) | FLIP+effect |  |
| 585 | Greenkappa | custom `duel/core/custom_effects_monsters_1.gd:3734` | `flip_nofixture.json#0` (native_flip_summon) | FLIP+effect |  |
| 590 | Morphing Jar | none | `flip_sweep_b.json#5` (native_flip) | FLIP+effect |  |
| 601 | Penguin Soldier | none | `hane540_v8.json#5` (native_flip) | FLIP+effect |  |
| 610 | Hiro's Shadow Scout | none | `flip_nofixture.json#7` (native_flip_summon) | FLIP+effect |  |
| 640 | Invader of the Throne | none | `flip_sweep_b.json#6` (native_flip) | FLIP+effect |  |
| 729 | Dark-Eyes Illusionist | custom `duel/core/custom_effects_monsters_1.gd:3757` | `flip_nofixture.json#9` (native_flip_summon) | FLIP+effect |  |
| 731 | Jigen Bakudan | none | NO CELL | none | No fixture mentions 731 at all. |
| 762 | Parasite Paracide | none | `zz_762_paracide.json#0` (native_flip_summon) | FLIP+effect, clause 1 only | MEASURED 2026-12-12: clause 1 GREEN on both routes (card leaves p0 field, p1 deck 35->36, p1 deck holds 762) with a control that fails. NOTES 11.24 "may do nothing" is RETIRED for clause 1. The DRAW clause (immediate Special Summon in Defence, 1000 damage, opponent monsters become Insect-Type) is STILL UNMEASURED. |
| 1048 | The Stern Mystic | custom `duel/core/custom_effects_monsters_1.gd:3692` | `flip_1048_1521.json#0` (native_flip) | FLIP+effect | Effect is reveal-and-return-face-down, so the post-board is identical by design; cells assert the flip and the returned face-down state. |
| 1106 | Cyber Jar | none | `flip_sweep_b.json#2` (native_flip) | FLIP+effect |  |
| 1116 | Spear Cretin | none | `flip_blanks.json#4` (ai_battle) | FLIP+effect |  |
| 1163 | Morphing Jar #2 | none | NO CELL | none | No fixture mentions 1163 at all. |
| 1254 | Slate Warrior | none | `flip_sweep_a.json#5` (native_flip) | FLIP+effect |  |
| 1255 | Electromagnetic Bagworm | none | NO CELL | none | No fixture mentions 1255 as a card. |
| 1256 | Rigras Leever | none | `oc_1256_flipsummon.json#0` (native_flip_summon) | FLIP+effect |  |
| 1307 | Bubonic Vermin | none | `fl2_1.json#0` (native_flip_summon) | FLIP+effect | Deck-summon cells end with a copy of the flipped card on the field (clone artefact, docs/lane-flip-2-2026-12-09.md). The Deck copy leaving is not proved. |
| 1330 | Bite Shoes | custom `duel/core/custom_effects_monsters_1.gd:3747` | `fl2_1.json#2` (native_flip_summon) | FLIP+effect |  |
| 1337 | Bombardment Beetle | custom `duel/core/custom_effects_monsters_1.gd:3767` | `fl2_1.json#4` (native_flip_summon) | FLIP+effect |  |
| 1338 | 4-Starred Ladybug of Doom | none | `fl2_1.json#6` (native_flip_summon) | FLIP+effect |  |
| 1435 | Lady Assailant of Flames | none | `fl2s_2.json#0` (native_flip_summon) | FLIP+effect |  |
| 1436 | Fire Sorcerer | none | `fl2s_2.json#1` (native_flip_summon) | FLIP+effect |  |
| 1512 | Summoner of Illusions | none | `fl2p.json#0` (native_flip_summon) | FLIP+effect | Known issue (NOTES 11.22): takes the tribute and produces nothing. Five cells, all RED, including direct_flip_body - so the body itself does not summon. |
| 1521 | Tornado Bird | custom `duel/core/custom_effects_monsters_1.gd:3725` | `fl2_1521b.json#0` (native_flip_summon) | FLIP+effect |  |
| 1524 | Supply | none | `fl2s_8.json#2` (native_flip) | event only | Only a flip-event cell: the flip resolves (p1.up.0); the effect needs two Fusion materials already in the GY, so nothing asserts the return. |
| 2728 | Shadow Tamer | custom `duel/core/custom_effects_monsters_1.gd:4053` | `fl2s_3.json#0` (native_flip_summon) | FLIP+effect |  |
| 2754 | Dragon Manipulator | custom `duel/core/custom_effects_monsters_1.gd:4074` | `fl2s_3.json#1` (native_flip_summon) | FLIP+effect |  |
| 2770 | Fiber Jar | custom `duel/core/custom_effects_monsters_1.gd:4079` | `des_2770_all.json#0` (card_action) | FLIP+effect |  |
| 2800 | Dice Jar | custom `duel/core/custom_effects_monsters_2.gd:5512` | `fl2s_8.json#0` (native_flip) | FLIP+effect |  |
| 2805 | Jowls of Dark Demise | custom `duel/core/custom_effects_monsters_2.gd:5525` | `fl2s_3.json#3` (native_flip_summon) | FLIP+effect |  |
| 2818 | An Owl of Luck | custom `duel/core/custom_effects_monsters_2.gd:5559` | `p20_2818.json#0` (native_flip_summon) | FLIP+effect | Flip resolves; a deck-top rearrangement has no board delta, so the effect is unmeasured. |
| 2819 | A Cat of Ill Omen | custom `duel/core/custom_card_effects.gd:1653` | `zz_cat_of_ill_omen_2819.json#0` (native_flip_summon) | FLIP+effect | Same as 2818: deck-top placement has no board delta. |
| 2820 | Gravekeeper's Spy | custom `duel/core/custom_effects_monsters_2.gd:5583` | `fl2_probeB.json#0` (native_flip_summon) | FLIP+effect | Same clone artefact as 1307: the summoned monster carries 2820 own id/ATK whatever the Deck top is. |
| 2826 | Gravekeeper's Guard | custom `duel/core/custom_effects_monsters_2.gd:5588` | `fl2_t2.json#3` (direct_flip_body) | FLIP+effect |  |
| 2842 | Poison Mummy | custom `duel/core/custom_effects_monsters_2.gd:5608` | `fl2_probeE.json#0` (native_flip_summon) | FLIP+effect |  |
| 2882 | Cobra Jar | custom `duel/core/custom_effects_monsters_2.gd:5635` | `fl2s_4.json#3` (native_flip_summon) | FLIP+effect | Cell asserts zflag poisonous_snake_token; NOTES 2026-12-06 says the handler spawns token 1920 Insect Monster Token, not a Poisonous Snake Token - the cell measures a flag the player never sees. |
| 2898 | Magical Plant Mandragola | custom `duel/core/custom_effects_monsters_2.gd:5650` | `fl2s_5.json#0` (native_flip_summon) | FLIP+effect |  |
| 2900 | Dark Cat with White Tail | custom `duel/core/custom_effects_monsters_2.gd:5656` | `des_2900_all.json#0` (card_action) | FLIP+effect |  |
| 2923 | Magical Merchant | custom `duel/core/custom_effects_monsters_2.gd:5683` | `fl2s_5.json#2` (native_flip_summon) | FLIP+effect |  |
| 2933 | Old Vindictive Magician | custom `duel/core/custom_effects_monsters_2.gd:5692` | `fl2s_5.json#3` (native_flip_summon) | FLIP+effect |  |
| 2960 | Des Koala | custom `duel/core/custom_effects_monsters_2.gd:5705` | `fl2s_8.json#1` (native_flip) | FLIP+effect |  |
| 2967 | Dimension Jar | custom `duel/core/custom_effects_monsters_2.gd:5708` | `fl2s_6.json#0` (native_flip_summon) | FLIP+effect |  |
| 3059 | Iron Blacksmith Kotetsu | custom `duel/core/custom_effects_monsters_2.gd:5761` | `bf_3059_3065_flip.json#0` (native_flip_summon) | FLIP+effect |  |
| 3065 | Des Feral Imp | custom `duel/core/custom_effects_monsters_2.gd:5779` | `bf_3059_3065_flip.json#1` (native_flip_summon) | FLIP+effect |  |
| 3069 | Arsenal Summoner | custom `duel/core/custom_effects_monsters_2.gd:5784` | `bf_3069_arsenalsummoner.json#0` (native_flip_summon) | FLIP+effect |  |
| 3098 | Crimson Ninja | custom `duel/core/custom_effects_monsters_2.gd:5820` | `fl2s_7.json#0` (native_flip_summon) | FLIP+effect |  |
| 3259 | Subterror Behemoth Phospheroglacier | custom `duel/core/custom_effects_monsters_2.gd:5754` | `fl2s_7.json#1` (native_flip_summon) | FLIP+effect |  |

## What the table says

- **30 have a GDScript arm**: the 22 extras (2500+) and 8 base cards that override the engine row (489, 540, 585, 729, 1048, 1330, 1337, 1521). **32 have no custom arm**; 25 of those have a cell that asserts their effect, so for 25 the engine row is proved by a cell. **7 of the 32 have no effect cell at all** (82, 170, 731, 762, 1163, 1255, and 1524 which has only a flip-event cell) - for those the arm question is open, and 762 already carries a note that it may have no handler and no engine row.
- **6 cards have no cell at all: 82, 170, 731, 762, 1163, 1255.** For 762 this is not a gap in the corpus only - NOTES 11.24 records no handler and no engine row, so it may do nothing when played. That is a lead, not a verdict: no red arm exists yet.
- **55 have a cell that asserts the card own effect; 1 (1524) has only a flip-event cell.** 1512 has five cells and they are RED - the card takes the tribute and produces nothing (NOTES 11.22).
- **Three cells are green for the wrong reason** and should not be counted as proof: 1307 and 2820 (the summoned monster is a copy of the flipped card whatever the Deck top is), 2882 (asserts a token flag while the handler spawns the wrong token id).
- **No fixture in the tree is a "set" cell wearing a flip name.** 15 scenarios name a FLIP and use a non-flip act, but every one of them is about another card (Book of Taiyou, Skill Drain, 2777), not a flip card measured by its set.

## Rig facts a second pair of hands needs

- **Engine**: Godot `4.7.2.stable.official.ed1daf0bf`, binary md5 `41cc7569f3c82bd7feedac31c11f109a`, from `github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip`.
- **Data pack**: mediafire page `https://www.mediafire.com/file/640fin16327b9l3/YU_GI_OH_DATA.pck/file`; fetch the page, pull the `https://download<NNNN>.mediafire.com/...pck` URL out of it, curl THAT with a browser User-Agent (without it the same URL returns a 33KB HTML page). Measured 307,552,788 bytes, first four bytes `GDPC`, md5 `25c970ccefa30bb49e661e3e05916ecd`. Unpack to `/tmp/data` (8,336 files) with a SceneTree script that calls `ProjectSettings.load_resource_pack` and walks `res://data`. `common/db/cards.json` and `common/bin/card_id.bin` are what the census and the harness need.
- **Import once per worktree**: `godot --headless --path game --import`, then `git checkout -- game/project.godot` (the importer drops sections it does not recognise, including `[online_duel] relay_url`). Never copy `.godot` between worktrees.
- **Run a cell**: `xvfb-run -a <godot> --rendering-driver opengl3 --audio-driver Dummy --path game res://tests/duel_harness/duel_harness.tscn -- --data=/tmp/data --scenarios=res://tests/duel_harness/<cell>.json --game=yugi`. No `--headless` on a cell that opens a prompt: headless makes `_local_human_awaiting_pick` false and every pick takes its automatic branch.
- **Dialect flag**: `--game=yugi|kaiba|joey`. `--strict` refuses cells that declare answers they never use.
- **Exit codes**: `0` every cell ran and passed, `1` a claim failed or a cell was refused, `3` the Godot guard refused to start (another Godot alive - it produces no number), `4` no failure but an UNMEASURED cell.
- **Act kinds that drive a flip**: `native_flip` (engine primitive `f54d420`; it does **not** reach custom arms), `native_flip_summon` (UI route; reaches custom arms), `direct_flip_body` (calls `CustomCardEffects.on_summon_or_flip` itself), `card_action` on a face-down card (flip summon through the UI), `ai_battle` with the defender face-down, `joey_flip`. `set`/`setact`/`summon` drive the SET, not the flip.
- **Fixture format**: `{"scenarios":[{"name":..., "field":[[{"card":id,"zone":z,"c":byte}],[...]], "hand":..., "deck_top":..., "act":{"kind":...,"p":...,"card":...,"z":...}, "expect":{"p0.hand.has:7":true,...}, "list_picks":[...]}]}`. The `c` byte is the control byte; bit 1 (`2`) is face-down, so a flip subject is `c:11`.
- **Files**: `game/tests/duel_harness/duel_harness.gd` and `.tscn` (the harness), `RIG-NOTES.md` sections 8 and 8b (the rig, proven from a bare sandbox), `FLIP_CLASS_POPULATION_2026-12-12.md` (this census), `flip_class_census.py` (the script that produced it; pass it the extracted `cards.json`). Nothing in this census lives outside the repo except the downloaded pack and the extracted `cards.json`.

## Cells written 2026-12-12 (the three green-for-the-wrong-reason, plus 762)

Run line: Godot 4.7.2, `xvfb-run -a`, `--data=/tmp/data`, `--game=yugi`; harness md5 `8a1e42b5fa01ec1dd7e9fb69da5cb3b8`, 19,358 lines.

| card | file | verdict | what it proves |
| --- | --- | --- | --- |
| 762 Parasite Paracide | `zz_762_paracide.json` | **GREEN + control GREEN (fails as required)** | clause 1 only: the flip moves the card into the opponent's Deck (p1 deck 35->36, `p1.deck.has:762` true, p0 zone empty) on both `native_flip_summon` and `native_flip`. The draw clause is unmeasured. |
| 2820 Gravekeeper's Spy | `zz_flip_weak_cells.json`#2 | **RED + control GREEN** | with 2826 Guard seeded on the Deck top, 2826 does NOT leave the Deck (`p0.deck.has:2826` true) and does NOT arrive (`p0.field.any:2826` false). The card summons a copy of itself instead of the declared Deck monster - a CARD defect, and the old cell could not see it because the clone satisfied it. |
| 2882 Cobra Jar | `zz_flip_weak_cells.json`#4 | **RED + control GREEN** | the token that lands is race 10 (Insect) Level 1, not the printed Reptile (type_id 20) Level 3; ATK/DEF 1200 match. The handler spawns token 1920 Insect Monster Token - a CARD defect, and the old cell asserted an internal flag instead of what a player sees. |
| 1307 Bubonic Vermin | `zz_flip_weak_cells.json`#0 | **REFUSED (R-AA)** | the deck window (dlg msg 52/type 1) was answered by the ENGINE, so the harness will not judge it. The run still shows the shape: a face-down 1307 arrives in z1 while `p0.deck.count` stays 35 - a copy appears and no card leaves the Deck. Declare the window's answer to make it a judged cell. |

A cell that cannot fail is not evidence, and a red can be the instrument: the first 762 cell written today expected the card in the opponent's Spell/Trap Zone with 1000 damage on the flip, because the expectation came from memory of the card rather than from the printed text in `cards.json`. The engine was right and the cell was wrong. Read the printed text before writing the expectation.
