# Class A: cards that print an effect and have no handler in production code

Status: **38 cards**. The list was derived at **544da468** (harness
`cf9780da042f82dd2bdb62ac01ffcf30`, 14882 lines) and re-cut on the tip **fc3b2d5b** (harness
`33b7c0dc`), where it is **38**. The known-answer cell `bls_collision.json`
was 4/4 GREEN on that tree before the scan ran, so the instrument was trusted first.

This document exists because the first version of this list lived in a chat message and a
`/tmp` file. If the box turns over, this file is the audit.

## 1. The number

**38.** Of the 125 rows in the original card pool audit (build-135 at `0c33c416`, pck
`25c970ccefa30bb49e661e3e05916ecd`), 38 cards have no handler anywhere in production code and
do print an effect. **The 125 that was reported at 10:47 was wrong twice over.** Most of those cards were wired by
other lanes after the audit, and some were never broken at all, because the engine produces
their behaviour from card data. A smaller number here is not the audit shrinking its own
scope; it is the card work consuming the list.

The list moved three times on 2026-12-09: 105 at `0c33c416`, 48 absent at `9a9dd696`, 41 after
the printed-text pass, 39 after the two data-driven probes. Re-run it on whatever tip it is
quoted on.

## 2. The list

```
219 Masked Sorcerer
257 Beastking of the Swamps
287 Dark Artist
366 Jirai Gumo
367 Shadow Ghoul
371 Kazejin
372 Suijin
373 Gate Guardian
391 Metalzoa
392 Zone Eater
393 Steel Scorpion
396 Leghul
397 Ooguchi
398 Swordsman from a Foreign Land
421 Jinzo #7
615 Hourglass of Courage
627 Witch's Apprentice
634 Queen's Double
641 Mystical Sheep #1
741 Red-Eyes Black Metal Dragon
744 Panther Warrior
761 Insect Queen
796 Total Defense Shogun
1113 Dark Zebra
1121 Ceremonial Bell
1170 Kiseitai
1201 Big Shield Gardna
1202 Dark Sage
1231 Rocket Warrior
1249 Cyber Harpie
1252 Fairy King Truesdale
1350 The Fiend Megacyber
1434 Fire Princess
1518 The Rock Spirit
1901 Kuriboh
3275 Bubble Blaster
3310 Rainbow Neos
3311 Reverse of Neos
```

## 3. Method, in enough detail to re-run

1. **Presence test on production code.** Take the audit's 125 rows, collapse to the 123 unique
   ids (two rows share an id). Walk every `.gd` under `game/duel/`, strip comments and `"""`
   docstrings, then look for each id as a standalone integer
   (`(?<![0-9])<id>(?![0-9])`). An id that appears nowhere is absent: 48 were absent at
   `9a9dd696`.
   Do **not** count `game/tests/` or `game/tools/`. A test that names a card proves nothing
   about the game running it.
2. **Printed-text read.** For each absent id read the printed English text from the pool dump
   (`card_pool_dump-*.jsonl`, fields `id` / `name` / `type` / `text`, built from the pack's
   `cards.json` plus the repo's `extra_cards.json`). Four rows in that dump have no name and
   nine have no text; filter them rather than assuming.
3. **Ritual-line exclusion.** Seven cards drop out here: 359 Zera The Mant, 364 Fiend's
   Mirror, 703 Skull Guardian, 715 Garma Sword, 716 Javelin Beetle, 718 Dokurorider,
   1411 The Masked Beast. Their entire text is the ritual-summon line plus the Tribute line,
   which is the ritual procedure and not an effect clause, so they are vanilla for this
   purpose. The audit's "15 ritual monsters" shrinks to these 7 still-absent ones.
4. **Activated-GY exclusion.** A card whose only clause is an effect the player activates from
   the Graveyard belongs to engine gap 5 (no hook for a player-activated GY effect), not to
   missing code, and is excluded. At `9a9dd696` this removed **nothing**: no remaining id had
   an activated-GY-only clause. Recorded so the next person does not re-run it.
5. **Spot probes** on the shapes most likely to be handled from card data. See section 5.

## 4. Caveats that travel with the number

- **It is a presence test.** A card implemented only through a name-string path would be
  miscounted. The printed names of all 48 absent ids were checked against the tree and none
  appears, so this did not bite on this pass; the method cannot rule it out in principle.
- **It moves, and one card already moved.** Other lanes land handlers continuously. 3700 Dark
  Fusion was on the list at `544da468` and came off at `fc3b2d5b`, where its handler is three
  real code lines in `core/custom_effects_spells.gd`: the `IDS` row at line 24, the
  `if cid == 3700` guard at line 543 and the resolver at line 1066 - not a comment and not a
  table-only row. That is the only change between the two trees; 3185, 3699, 3295 and the
  HERO series were already off the list before `544da468`.
- **Some of the remainder may be data-bit continuous effects**, which the engine runs without
  any code naming the id. Three of the six most likely shapes were probed:
  - **491 Hoshiningen** (`probe_spotcheck_491_hoshiningen.json`): face-up next to Sparkman
    (LIGHT, printed 1600) the ATK reads **2100**, the control with Sparkman alone reads
    **1600**. Engine-handled, **removed** from the list.
  - **1111 Flash Assailant** (`probe_spotcheck_1111_flash_assailant.json`): face-up with a
    five-card opening hand the ATK reads **0**, which is 2000 minus 400 per card.
    Engine-handled, **removed** from the list.
  - **1249 Cyber Harpie** (`probe_spotcheck_1249_cyber_harpie.json`): the probe **fails**.
    `p0.isnamed.0.Harpie Lady` reads false with Cyber Harpie in zone 0, and the control with
    Avian in the same zone correctly reads false, so the reader works and the answer is real.
    **1249 stays in the list** as a genuinely broken card.
- **Three of the six are unprobed**: 396 Leghul, 1201 Big Shield Gardna, 1901 Kuriboh. All
  three need a battle-shaped probe, and the corpus's only attacker-side battle cell
  (`p20_flip_2603.json`) names the **defender** in `act.card` with `turn_p` set to the
  attacker's turn. Written the wrong way round the control fails too, which is how the
  mistake was caught. Get the shape from the harness owner rather than re-deriving it by
  trial.
- **The six were a sample, not a sweep.** Two of the sample were engine-handled and one was
  not. If that ratio held across the list the number would move by roughly a dozen, so 39
  must not be read as fully classified. The 38 survivors were re-checked at `fc3b2d5b` by the
ship lane, which has the tip and ran the same whole-token scan with hash comments and
triple-quoted blocks stripped.

## 5. The probe cells

| Cell | What it decides | Result at 544da468 |
| --- | --- | --- |
| `probe_spotcheck_491_hoshiningen.json` | is Hoshiningen's ATK bonus engine-handled | 2/2 GREEN, removed from the list |
| `probe_spotcheck_1111_flash_assailant.json` | is Flash Assailant's ATK penalty engine-handled | 1/1 GREEN, removed from the list |
| `probe_spotcheck_1249_cyber_harpie.json` | is Cyber Harpie treated as named Harpie Lady | probe RED, control GREEN, stays in the list |

Every probe carries its control in the same file. A cell that cannot fail proves nothing, and
a control that fails tells you the instrument is wrong rather than the card.
