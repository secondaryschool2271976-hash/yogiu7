# Presence rescan of the 125 card-pool rows, six representations (2026-12-09)

Build-135 tip `0a7c1dfc`, harness `add46f6a8` (15,569 lines). Source of the rows: the card pool audit at build-135
`0c33c416`, 125 rows collapsing to **123 unique internal ids**. Code searched: every `.gd` under `game/duel/`,
comments stripped, `game/tests/` and `game/tools/` excluded.

## The representations, by name, and what each found

| representation | pattern | cards found |
| --- | --- | --- |
| decimal literal | `(?<![\w.])<id>(?![\w])`, with a hex tail excluded | 51 |
| hex literal, `match` case arm | `0x<hex>` on a line that is nothing but literals and commas ending in `:` | 44 |
| hex literal, array membership | `0x<hex>` on a line containing `[` | 46 |
| hex literal, comparison | `0x<hex>` anywhere else on the line | 70 |
| the card's passcode | the 8-digit `password` from `cards.json` | **0** |
| no literal site at all | none of the above | **21** |

Cards are counted in every representation that found them, so the columns add to more than 123.

**The passcode representation found nothing, and it also produced a false positive worth recording.** 21 of the 123
have no passcode in the data: their `password` is `ffffffff`. A naive passcode search matches that string against the
`0xffffffff` masks in the engine and reports ten ritual monsters as named. They are not named; the mask is. Those ten
are in the no-literal-site list below.

## The 21 with no literal site: UNSEARCHABLE, not absent

This is the class the earlier presence test could not see, and it is not one thing:

- **The five data-driven continuous boosters:** 491 Hoshiningen, 523 Star Boy, 526 Milus Radiant, 597 Little Chimera,
  608 Bladefly. No code names them and the engine runs their effect from card data; 491 is the one already proven
  (`probe_spotcheck_491_hoshiningen.json`: Sparkman reads 2100 next to it, 1600 alone). Their absence from the code is
  correct behaviour, not a gap.
- **Twelve ritual monsters:** 355, 359, 364, 701, 703, 708, 709, 715, 716, 717, 718, 1411. Their printed text is the
  ritual procedure, and the audit already excludes that line as not being an effect clause.
- **Four with no explanation yet:** 627 Witch's Apprentice, 3275 Bubble Blaster, 3310 Rainbow Neos, 3311 Reverse of Neos.
  These are the only cards in the 125 that neither a literal search nor a data path accounts for. Each needs a read of
  its clause and a probe before anyone calls it dead.

## What this changes

The earlier test searched the decimal form only, and reported 38 of the 38 as having no handler. Re-run with the
representations above, **102 of the 123 are named somewhere in production source**; 17 more are explained without being
named - the five data-driven boosters and the twelve ritual monsters listed above; and **4 have no explanation at all**:
627, 3275, 3310, 3311. 102 + 17 + 4 = 123.

**Correction, recorded rather than quietly dropped.** An earlier draft of this paragraph said 111 named and 12 not. That
was wrong. 111 is 123 - 12: it subtracted only the ritual monsters and counted the five data-driven boosters as named,
when no code names them. The no-literal-site count is 21, not 12, and 21 = 5 boosters + 12 rituals + the same 4
unaccounted. The 4 never moved; only the arithmetic around them did.

## The seventh representation, added after the six (2026-12-09)

All six representations above read `.gd` source text. The engine's data-driven dispatch tables are not in source: they
are in the emulated data images that `DuelMem` and `JoeyMem` load into the duel's memory model. Searching all 123 ids
as a u16 at even offsets and as a u32 at 4-byte-aligned offsets across all three images (`rom_scan.tsv`, method and
bound stated in `CARD_AUDIT_CLASS_A.md` §8): **70 of the 123 appear in an image**, and of the 21 with no source literal
**15 appear in an image and 6 do not**: 708, 709, 717, 3275, 3310, 3311.

So "named" below means named in production **source**. The data image is its own column, not a footnote: 627 is the
worked example - no source literal anywhere, and row 1 of the six-row attribute table at `0x59e3e8` is the card.

Naming is still not implementing. The per-card verdict on whether the named site is the card's own clause is the
separate read in `native_sites_read_38.md` for the 38, and it has to be done for the other 73 before any card work.

## The table

| id | card | passcode | representations found | first site |
| --- | --- | --- | --- | --- |
| 11 | Swamp Battleguard | 40453765 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_prims.gd:133  0xb: |
| 20 | Exodia the Forbidden One | 33396948 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_port_l.gd:1566  0x14: |
| 22 | The Wicked Worm Beast | 06285791 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_port_d.gd:1040  0x16: |
| 57 | Kuriboh | 40640057 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_port_l.gd:1674  0x33, 0x36, 0x39, 0x3d, 0x40, 0x47: |
| 62 | Harpie Lady Sisters | 12206212 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_port_l.gd:1692  0x34, 0x37, 0x48, 0x3e: |
| 98 | Pumpking the King of Ghosts | 29155212 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_port_c.gd:720  0x62: |
| 108 | Goddess with the Third Eye | 53493204 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_port_i.gd:1512  0x6c, 0x74, 0x75, 0x76: |
| 113 | White Magical Hat | 15150365 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_base.gd:474  0x71, 0x77, 0xa6, 0xaa: |
| 165 | Mysterious Puppeteer | 54098121 | hex match-arm, hex membership, hex comparison, decimal | duel/joey/joey_base.gd:245  0x71, 0x77, 0xa5, 0xa6, 0xaa: |
| 219 | Masked Sorcerer | 10189126 | hex match-arm, hex membership, hex comparison | duel/core/duel_base.gd:472  0xd7, 0xdb, 0xdc, 0xdd, 0xde: |
| 234 | Wodan the Resident of the Forest | 42883273 | hex match-arm, hex membership, hex comparison | duel/core/duel_port_c.gd:728  0xea: |
| 257 | Beastking of the Swamps | 99426834 | hex membership, hex comparison | duel/core/duel_port_e.gd:909  return 1 if c in [0x6c, 0x101, 0x10c, 0x281, 2596] else 0 |
| 268 | Versago the Destroyer | 50259460 | hex membership, hex comparison, decimal | duel/core/duel_port_e.gd:909  return 1 if c in [0x6c, 0x101, 0x10c, 0x281, 2596] else 0 |
| 287 | Dark Artist | 72520073 | hex comparison | duel/core/duel_port_f.gd:481  if defending_id == 0x11f and f545e70(p, source) == 1: |
| 355 | Super War-Lion | - | **none** | - |
| 359 | Zera The Mant | - | **none** | - |
| 364 | Fiend's Mirror | - | **none** | - |
| 366 | Jirai Gumo | 94773007 | hex comparison | duel/core/duel_port_m.gd:642  elif id == 0x16e: |
| 367 | Shadow Ghoul | - | hex match-arm | duel/core/duel_port_c.gd:731  0x16f: |
| 368 | Wall Shadow | - | hex match-arm, hex membership, hex comparison | duel/core/duel_port_n.gd:1130  0x2e5, 0x170, 0x3e, 0x187, 0x4b2: |
| 370 | Sanga of the Thunder | - | hex membership, hex comparison | duel/core/duel_port_l.gd:1581  dialog_format(0xd2, [{"card": f401ad0((m.u8(0xa1340e) & 15) + 0x172)}]) |
| 371 | Kazejin | - | hex membership, hex comparison | duel/joey/joey_port_a.gd:35  const _JA_568030 := [0xf, 0x51, 0x58, 0x105, 0x172, 0x173, 0x174, 0x186, 0x191, 0x1a0, 0x1a3, 0x1ac, |
| 372 | Suijin | - | hex membership, hex comparison | duel/joey/joey_port_a.gd:35  const _JA_568030 := [0xf, 0x51, 0x58, 0x105, 0x172, 0x173, 0x174, 0x186, 0x191, 0x1a0, 0x1a3, 0x1ac, |
| 373 | Gate Guardian | - | hex match-arm, hex membership, hex comparison | duel/core/duel_port_n.gd:1136  0x175: |
| 379 | Blue-Eyes Ultimate Dragon | - | hex membership, decimal | duel/core/duel_port_k.gd:558  var three := [0x17b, 0x1b9, 0x234] |
| 385 | Harpie's Pet Dragon | 52040216 | hex match-arm | duel/core/duel_port_c.gd:737  0x181: |
| 386 | Mystic Lamp | 98049915 | hex match-arm, hex comparison | duel/joey/joey_port_c.gd:292  0x182, 0x18c, 0x18d, 0x1a5, 0x1e7, 0x27a: |
| 391 | Metalzoa | 50705071 | hex match-arm, hex membership, hex comparison | duel/core/duel_port_n.gd:1130  0x2e5, 0x170, 0x3e, 0x187, 0x4b2: |
| 392 | Zone Eater | 86100785 | hex comparison | duel/core/duel_port_m.gd:1283  if own_id == 0x18e or own_id == 0x188: |
| 393 | Steel Scorpion | 13599884 | hex comparison | duel/core/duel_port_m.gd:1302  elif other_id == 0x189: |
| 396 | Leghul | 12472242 | hex match-arm, hex comparison | duel/joey/joey_port_c.gd:292  0x182, 0x18c, 0x18d, 0x1a5, 0x1e7, 0x27a: |
| 397 | Ooguchi | 58861941 | hex match-arm, hex comparison | duel/joey/joey_port_c.gd:292  0x182, 0x18c, 0x18d, 0x1a5, 0x1e7, 0x27a: |
| 398 | Swordsman from a Foreign Land | 85255550 | hex comparison | duel/core/duel_port_m.gd:1283  if own_id == 0x18e or own_id == 0x188: |
| 406 | Machine King | 46700124 | hex match-arm | duel/core/duel_port_c.gd:742  0x196: |
| 409 | Mechanical Spider | 45688586 | hex comparison | duel/core/duel_port_m.gd:1288  elif own_id == 0x199: |
| 421 | Jinzo #7 | 32809211 | hex match-arm, hex comparison, decimal | duel/joey/joey_port_c.gd:292  0x182, 0x18c, 0x18d, 0x1a5, 0x1e7, 0x27a: |
| 474 | Sinister Serpent | 08131171 | hex membership, hex comparison, decimal | duel/core/duel_port_l.gd:1280  dialog_format(0xd0, [{"card": f401ad0(0x1da)}]) |
| 477 | Insect Soldiers of the Sky | 07019529 | hex comparison | duel/core/duel_port_f.gd:475  if id == 0x1dd and f545e70(other, target) == 6: |
| 483 | Ameba | 95174353 | hex membership, hex comparison | duel/core/duel_port_g.gd:506  if id in [0x1e3, 0x222]: |
| 487 | Rainbow Flower | 21347810 | hex match-arm, hex comparison | duel/joey/joey_port_c.gd:292  0x182, 0x18c, 0x18d, 0x1a5, 0x1e7, 0x27a: |
| 491 | Hoshiningen | 67629977 | **none** | - |
| 492 | Maha Vailo | 93013676 | hex match-arm, hex comparison | duel/core/duel_port_c.gd:745  0x1ec: |
| 515 | Muka Muka | 46657337 | hex match-arm | duel/core/duel_port_c.gd:747  0x203: |
| 522 | The Bistro Butcher | 71107816 | hex membership, hex comparison | duel/core/duel_port_m.gd:1352  if id in [0x20a, 0x71, 0xdb]: |
| 523 | Star Boy | 08201910 | **none** | - |
| 526 | Milus Radiant | 07489323 | **none** | - |
| 546 | Griggle | 95744531 | hex membership, hex comparison | duel/core/duel_port_g.gd:506  if id in [0x1e3, 0x222]: |
| 550 | Dark Elf | 21417692 | hex match-arm, hex membership, hex comparison | duel/core/duel_port_e.gd:779  0x226: |
| 553 | Lava Battleguard | 20394040 | hex match-arm, hex membership, hex comparison | duel/core/duel_port_c.gd:750  0x229: |
| 597 | Little Chimera | 68658728 | **none** | - |
| 608 | Bladefly | 28470714 | **none** | - |
| 609 | Electric Lizard | 55875323 | hex comparison | duel/core/duel_port_m.gd:1306  elif other_id == 0x261: |
| 615 | Hourglass of Courage | 43530283 | hex match-arm, hex membership, hex comparison | duel/core/duel_port_c.gd:752  0x267: |
| 627 | Witch's Apprentice | 80741828 | **none** | - |
| 634 | Queen's Double | 05901497 | hex match-arm, hex comparison | duel/joey/joey_port_c.gd:292  0x182, 0x18c, 0x18d, 0x1a5, 0x1e7, 0x27a: |
| 641 | Mystical Sheep #1 | 30451366 | hex membership | duel/core/duel_port_e.gd:909  return 1 if c in [0x6c, 0x101, 0x10c, 0x281, 2596] else 0 |
| 700 | Performance of Sword | - | decimal | duel/core/custom_effects_traps.gd:1396  CustomDuelOps.damage(duel, opp, 700) |
| 701 | Hungry Burger | - | **none** | - |
| 703 | Skull Guardian | - | **none** | - |
| 708 | Chakra | - | **none** | - |
| 709 | Crab Turtle | - | **none** | - |
| 715 | Garma Sword | 90844184 | **none** | - |
| 716 | Javelin Beetle | - | **none** | - |
| 717 | Fortress Whale | - | **none** | - |
| 718 | Dokurorider | - | **none** | - |
| 721 | Magician of Black Chaos | - | hex comparison, decimal | duel/core/duel_port_c.gd:765  if gid == 0x4ba or gid == 0x22 or gid == 0x2d1 or gid == 0x7f2: |
| 726 | Manga Ryu-Ran | 38369349 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_port_e.gd:782  0x2d6, 0x2d7, 0x2d8, 0x2fe: |
| 727 | Toon Mermaid | 65458948 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_port_e.gd:782  0x2d6, 0x2d7, 0x2d8, 0x2fe: |
| 728 | Toon Summoned Skull | 91842653 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_port_e.gd:782  0x2d6, 0x2d7, 0x2d8, 0x2fe: |
| 735 | Blast Sphere | 26302522 | hex membership, hex comparison, decimal | duel/joey/joey_port_zd.gd:95  return int((effect_card_id(index) & 0xffff) in [0x4db, 0x2df, 0x492, 0x585]) |
| 740 | Lord of D. | 17985575 | hex comparison, decimal | duel/core/duel_port_h.gd:979  if f543330(p) == 0 or f56e660(p) == 0 or (f543010(0, 0x2e4) < 1 and f543010(1, 0x2e4) < 1): |
| 741 | Red-Eyes Black Metal Dragon | 64335804 | hex match-arm, hex membership, hex comparison | duel/core/duel_port_n.gd:1130  0x2e5, 0x170, 0x3e, 0x187, 0x4b2: |
| 744 | Panther Warrior | 42035044 | hex match-arm, hex membership, hex comparison | duel/core/duel_port_e.gd:785  0x2e8, 0x2f9: |
| 759 | Dark Magician Girl | - | hex match-arm, decimal | duel/core/duel_port_c.gd:759  0x2f7: |
| 761 | Insect Queen | 91512835 | hex match-arm, hex membership, hex comparison | duel/core/duel_port_c.gd:768  0x2f9: |
| 766 | Blue-Eyes Toon Dragon | 53183600 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_port_e.gd:782  0x2d6, 0x2d7, 0x2d8, 0x2fe: |
| 796 | Total Defense Shogun | 75372290 | hex comparison | duel/core/duel_port_n.gd:46  elif id == 0x31c: f54e660(p, z, 0, 0) |
| 808 | Buster Blader | 78193831 | hex match-arm, decimal | duel/core/duel_port_c.gd:771  0x328: |
| 1107 | Banisher of the Light | 61528025 | hex comparison, decimal | duel/core/duel_port_l.gd:1254  if effect_card_id(index) == 0x5ea and p != owner and f543010(0, 0x453) < 1 and f543010(1, 0x453) < 1 and z < 5: |
| 1111 | Flash Assailant | 96890582 | hex match-arm | duel/core/duel_port_c.gd:779  0x457: |
| 1113 | Dark Zebra | 59784896 | hex comparison | duel/core/duel_port_m.gd:242  elif id == 0x459 and f5431b0(p) == 1: |
| 1118 | Boar Soldier | 21340051 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_port_c.gd:782  0x45e: |
| 1121 | Ceremonial Bell | 20228463 | hex comparison | duel/core/duel_port_c.gd:278  if f543a30(other, 0x445) > 0 or f543a30(p, 0x461) > 0 or f543a30(other, 0x461) > 0: |
| 1124 | Kotodama | 19406822 | hex comparison, decimal | duel/core/duel_port_l.gd:881  if (f543010(0, 0x464) > 0 or f543010(1, 0x464) > 0) and f543cf0(p, z) > 0: |
| 1170 | Kiseitai | 04266839 | hex membership, hex comparison | duel/joey/joey_port_zd.gd:95  return int((effect_card_id(index) & 0xffff) in [0x4db, 0x2df, 0x492, 0x585]) |
| 1201 | Big Shield Gardna | 65240384 | hex membership, hex comparison | duel/core/duel_port_i.gd:372  if effect_card_id(m.u16(a)) in [0x3ff, 0x4bb] and effect_card_id(index) == 0x4b1 and (m.u16(zone + 6) & 3) == 1: |
| 1202 | Dark Sage | 92377303 | hex match-arm, hex membership, hex comparison | duel/core/duel_port_n.gd:1130  0x2e5, 0x170, 0x3e, 0x187, 0x4b2: |
| 1231 | Rocket Warrior | 30860696 | hex match-arm, hex comparison | duel/core/duel_port_c.gd:678  0x4cf: |
| 1249 | Cyber Harpie | 80316585 | hex membership, hex comparison | duel/core/duel_port_f.gd:642  0x39: [0x76d], 0x76d: [0x39], 0x3d: [0x4e1], 0x4e1: [0x3d], |
| 1252 | Fairy King Truesdale | 45425051 | hex membership, hex comparison | duel/joey/joey_port_e.gd:83  v[_JE_ATK] += f569cd0(p, 0x4e4, 1) * 500 |
| 1350 | The Fiend Megacyber | 66362965 | hex match-arm, hex membership, hex comparison | duel/core/duel_port_n.gd:1148  0x546: |
| 1351 | Gearfried the Iron Knight | 00423705 | hex comparison, decimal | duel/core/duel_port_g.gd:697  if effect_card_id(index) == 0x547: |
| 1411 | The Masked Beast | 49064413 | **none** | - |
| 1413 | Nuvia the Wicked | 12953226 | hex match-arm, hex membership, hex comparison, decimal | duel/core/duel_port_c.gd:785  0x585: |
| 1434 | Fire Princess | 64752646 | hex comparison | duel/core/duel_port_g.gd:826  var reflect := f543010(p, 0x59a) |
| 1518 | The Rock Spirit | 76305638 | hex match-arm, hex membership, hex comparison | duel/core/duel_port_n.gd:651  0x5ee: |
| 1901 | Kuriboh | - | hex membership, hex comparison | duel/core/duel_port_o.gd:17  return int(priority >= 2 and id in [0x39, 0x1a3, 0x76d]) |
| 3185 | Heroic Envoy | 45337544 | decimal | duel/core/custom_effects_traps.gd:66  3185: "Heroic Envoy - target 1 'Heroic' card in your GY", |
| 3236 | Skydive Scorcher | 40522482 | decimal | duel/core/custom_effects_spells.gd:24  3236, 3282, 3284, 3285, 3290, 3299, 3295, 3185, 3699, 3700 |
| 3240 | Neo-Spacian Glow Moss | 17732278 | decimal | duel/core/custom_effects_monsters_2.gd:184  3210: [[2561, 2562], [3240]], |
| 3241 | Neo-Spacian Aqua Dolphin | 17955766 | decimal | duel/core/custom_effects_monsters_2.gd:186  3221: [[2561, 2562], [3242], [3241, 3246]], |
| 3242 | Neo-Spacian Air Hummingbird | 54959865 | decimal | duel/core/custom_effects_monsters_2.gd:186  3221: [[2561, 2562], [3242], [3241, 3246]], |
| 3243 | Neo-Spacian Dark Panther | 43237273 | decimal | duel/core/custom_effects_monsters_2.gd:188  3223: [[2561, 2562], [3243]], |
| 3244 | Neo-Spacian Grand Mole | 80344569 | decimal | duel/core/custom_effects_monsters_2.gd:185  3211: [[2561, 2562], [3245], [3244]], |
| 3245 | Neo-Spacian Flare Scarab | 89621922 | decimal | duel/core/custom_effects_monsters_2.gd:185  3211: [[2561, 2562], [3245], [3244]], |
| 3246 | Neo-Spacian Marine Dolphin | 78734254 | decimal | duel/core/custom_effects_monsters_2.gd:186  3221: [[2561, 2562], [3242], [3241, 3246]], |
| 3275 | Bubble Blaster | 53586134 | **none** | - |
| 3280 | Favorite HERO Flame Wingman | 13243124 | decimal | duel/core/custom_duel_ops.gd:37  const HERO_IDS := [2555, 2556, 2557, 2558, 2559, 2560, 2561, 2562, 2563, 2564, 2565, 2566, 2567, 2568, 2569, 2570, 2646, |
| 3281 | Favorite HERO Shining Flare Wingman | 87758525 | decimal | duel/core/custom_duel_ops.gd:37  const HERO_IDS := [2555, 2556, 2557, 2558, 2559, 2560, 2561, 2562, 2563, 2564, 2565, 2566, 2567, 2568, 2569, 2570, 2646, |
| 3282 | Feather Shot | 19394153 | decimal | duel/core/custom_effects_spells.gd:24  3236, 3282, 3284, 3285, 3290, 3299, 3295, 3185, 3699, 3700 |
| 3284 | Generation Next | 85787173 | decimal | duel/core/custom_effects_spells.gd:24  3236, 3282, 3284, 3285, 3290, 3299, 3295, 3185, 3699, 3700 |
| 3285 | Hero Flash!! | 191749 | decimal | duel/core/custom_effects_spells.gd:24  3236, 3282, 3284, 3285, 3290, 3299, 3295, 3185, 3699, 3700 |
| 3290 | Miracle Contact | 35255456 | decimal | duel/core/custom_effects_spells.gd:24  3236, 3282, 3284, 3285, 3290, 3299, 3295, 3185, 3699, 3700 |
| 3295 | Neos Fusion | 14088859 | decimal | duel/core/custom_effects_spells.gd:24  3236, 3282, 3284, 3285, 3290, 3299, 3295, 3185, 3699, 3700 |
| 3299 | Parallel World Fusion | 54283059 | decimal | duel/core/custom_effects_spells.gd:24  3236, 3282, 3284, 3285, 3290, 3299, 3295, 3185, 3699, 3700 |
| 3310 | Rainbow Neos | 86346643 | **none** | - |
| 3311 | Reverse of Neos | 18302224 | **none** | - |
| 3654 | Evil HERO Malicious Edge | 58554959 | decimal | duel/core/custom_effects_monsters_2.gd:4838  return cid in [2857, 2994, 3027, 3149, 3151, 3184, 3229, 3653, 3654, 3613] or bool(CustomDuelOps.zflags(duel, p, z).get( |
| 3687 | Destiny HERO - Dreadnought Master | 54641720 | decimal | duel/core/custom_effects_monsters_2.gd:123  3687, |
| 3688 | Destiny HERO - Dusktopia | 93657021 | hex comparison, decimal | duel/joey/joey_port_h.gd:574  f47c4d0(m.u32(_JH_GRAPHICS) + 0xe68 + (p << 6), 0) |
| 3699 | Dark Calling | 12071500 | decimal | duel/core/custom_effects_spells.gd:24  3236, 3282, 3284, 3285, 3290, 3299, 3295, 3185, 3699, 3700 |
| 3700 | Dark Fusion | 94820406 | decimal | duel/core/custom_effects_spells.gd:24  3236, 3282, 3284, 3285, 3290, 3299, 3295, 3185, 3699, 3700 |
| 3704 | Destiny HERO - Double Dude | 28355718 | decimal | duel/core/custom_effects_monsters_1.gd:3161  if cid == 2540 or cid == 2564 or cid == 2785 or cid == 3704: |
