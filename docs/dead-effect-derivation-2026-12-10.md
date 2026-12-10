# Dead-effect derivation, re-run at this tree
The audit's 125 rows collapse to **123 unique ids** (two rows share an id). Source list: `presence_125_rescan.tsv`,
which carries the build-135 pool audit at `0c33c416`. This is a re-run of the classification on the tree below, not a
copy of the earlier numbers.
Tree: `7f78eb5e`, 89 `.gd` files under `game/duel/`, 93189 non-blank lines after comment and docstring stripping.
## The boundary, stated before any patch
A card is called **dead** here only when all of the following hold:

1. It is one of the audit's 123 ids.
2. **Production source only.** Every `.gd` under `game/duel/`, comments and `"""` docstrings stripped, `game/tests/` and
   `game/tools/` excluded. A test that names a card proves nothing about the game running it.
3. **No handler-grade site** in any representation: the id in a comparison (`==`/`!=`), in an id-list membership
   (`in [`, `in {`, or inside a `[...]` literal), as a `match` arm keyed on the card id, as a card name string, or as an
   argument to an engine function (`f542f30(p, 0x229)`).
4. **And no documented explanation** of three kinds: the card's whole text is the ritual-summon procedure (not an
   effect clause); the engine produces the effect from card data (data-driven continuous effect); or the card is only
   named as a fusion material in a recipe table.

Two shapes are deliberately NOT counted as handler-grade, because both produced false positives in earlier passes:
an opcode dispatch arm (`0xea:` in a command match) and address arithmetic (`0xa15c00 + ...`). The distinction is made
per match block by reading its neighbouring arms: the block at `duel_port_c.gd:719-800` matches card ids (0x196 Machine
King, 0x203 Muka Muka, 0x229 Lava Battleguard, 0x273 would be Witch's Apprentice, 0x4e4 Fairy King Truesdale), so its
arms are card arms; the block around `duel_port_c.gd:728`'s `0xea` is that same card match, which is why 234 Wodan is
counted as handled and not as an opcode coincidence.

**What this derivation cannot see, and says so rather than guessing:** a card implemented only through a name-string
path, and a card the engine runs from the emulated data images. The images in this rig's data dir are 86KB loader
stubs (`yugi_image.bin` is 86,016 bytes), not the 307MB pack, so the `EFFECT_TABLE` membership test the earlier audit
ran could not be re-run here. The data-driven class is therefore carried by probe where a probe exists and marked
UNPROBED where none does.
## The number
Of the 123: **121 are accounted for** - 99 carry a handler-grade site, 13 are ritual-procedure-only, 5 are the
data-driven continuous boosters (491 probed engine-handled), 4 that the automated pass could not credit were hand-read
and are handled (740, 1121, 1252, 3311).

**2 are unaccounted for:**

- **627 Witch's Apprentice** - no site in any representation. Its text is a continuous aura ("increase the ATK of all
  DARK monsters by 500 points and decrease the ATK of all LIGHT monsters by 400"), the same shape as 491 Hoshiningen,
  which a probe proved the engine runs from card data. So this is UNSEARCHABLE pending a probe, not established dead.
- **3310 Rainbow Neos** - no site in any representation, and no continuous shape to explain it: a Fusion monster with
  "Once per turn: You can activate 1 of these effects", three bulleted options. Nothing in production source names it.

### 3310: the absence is DELIBERATE, and this is why the next scan must not count it live

3310 is not a card somebody forgot. It cannot enter play by any route, and it fails two independent gates:

1. **Its materials do not exist.** Rainbow Neos prints an "Elemental HERO Neos" plus 1 "Ultimate Crystal" monster as
   its Fusion Materials, and there is no card named "Ultimate Crystal" anywhere in the pool. Its only Rainbow-named
   neighbour is 3902 Rainbow Bridge Bifrost, a Normal Spell for the Valkyrie set.
2. **It has no recipe.** The extra pack has three fusion tables - EXTRA_FUSION_RECIPES (66 rows), EXTRA_FUSION_N (4)
   and CONTACT_FUSION_RECIPES (13) - and of the 18 cards in the pool whose name contains "Neos" and whose shape is a
   Fusion Monster, 17 have a row in one of them. 3310 is the only one with no row in any of the three. The engine's own
   image tables (FUSION2 at 0x5aa890, FUSION3 at 0x5aa9d0) contain no Neos fusion as a result either.

So its effect is deliberately absent: an effect handler for a card that cannot enter play would be unreachable code
that the next presence scan reads as "handled" - which is the same error that produced the bad 38, one layer down.
A site is not a handler, and a handler is not reachability.

**The open decision is card content, not code:** either the Ultimate Crystal monsters are added to the pool so Rainbow
Neos can be summoned, or Rainbow Neos stays unplayable and is not advertised as part of the set. Adding a recipe row
without the materials would produce a fusion whose materials cannot be assembled, which is worse than no row, so that
is not one of the options. That decision is the user's.

The audit's own list of 38 (decimal-only presence) is therefore mostly a measurement of the decimal representation,
not of handlers: **36 of those 38 carry a handler-grade site at this tree** once the hex forms, match arms and name
strings are searched, and **the 2 that do not are the same 2 this derivation leaves** - 627 and 3310. Two independent
methods landing on the same pair is the strongest thing in this document.

A site is not a proof that the clause works: the audit's own probes are the model, and they went both ways - 1901
Kuriboh, 615 Hourglass and 1201 Big Shield Gardna all proved engine-handled at their sites, while 1249 Cyber Harpie's
probe failed and stayed on the list. So "has a site" means the card is named by production code, not that its printed
text is implemented. Per-card verification is a probe, not a scan.
## The 24 rows the automated pass could not credit, with their disposition
| id | name | disposition |
| --- | --- | --- |
| 355 | Super War-Lion | ritual procedure only |
| 359 | Zera The Mant | ritual procedure only |
| 364 | Fiend's Mirror | ritual procedure only |
| 700 | Performance of Sword | ritual procedure only |
| 701 | Hungry Burger | ritual procedure only |
| 703 | Skull Guardian | ritual procedure only |
| 708 | Chakra | ritual procedure only |
| 709 | Crab Turtle | ritual procedure only |
| 715 | Garma Sword | ritual procedure only |
| 716 | Javelin Beetle | ritual procedure only |
| 717 | Fortress Whale | ritual procedure only |
| 718 | Dokurorider | ritual procedure only |
| 1411 | The Masked Beast | ritual procedure only |
| 491 | Hoshiningen | data-driven continuous: probed engine-handled (probe_spotcheck_491) |
| 523 | Star Boy | data-driven continuous: same shape as 491, UNPROBED |
| 526 | Milus Radiant | data-driven continuous: same shape as 491, UNPROBED |
| 597 | Little Chimera | data-driven continuous: same shape as 491, UNPROBED |
| 608 | Bladefly | data-driven continuous: same shape as 491, UNPROBED |
| 740 | Lord of D. | handled: f543010(0, 0x2e4) / f5699c0(0x2e4) in duel_port_h, duel_port_g, joey_port_zo, joey_flute const LORD_OF_D := 740 |
| 1121 | Ceremonial Bell | handled: f543a30(p, 0x461) duel_port_c.gd:278, f5699c0(0x461) joey_port_d.gd:239 |
| 1252 | Fairy King Truesdale | handled: f543130(p, 0x4e4, 1)*500 duel_port_c.gd:797-798, f569cd0 joey_port_e.gd:83-84 |
| 3311 | Reverse of Neos | handled since the audit: IDS row custom_effects_spells.gd:22 and a resolver at :3227 |
| 627 | Witch's Apprentice | NO SITE AT ALL - same continuous-aura shape as 491, UNPROBED |
| 3310 | Rainbow Neos | NO SITE AT ALL - Fusion monster with a once-per-turn ignition effect, no code anywhere |
