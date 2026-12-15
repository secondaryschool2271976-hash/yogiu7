# The nine-card batch of 2026-12-15: what is in, what is not, and why

Lane: the ten cards the user sent at 21:25, of which nine are addable. Date: 2026-12-15.
Tree: `secondaryschool2271976-hash/yogiu7`, **base `94bf626` (`origin/main` at the time this delta was cut)**. This patch is
the nine-card delta only; the 3310 Rainbow Neos work it was first cut against is already in main as `9096600b`.
Instrument: Godot `4.7.2.stable.official.ed1daf0bf`, duel harness md5 `50e15266ee56427476c9d90b6632dd91` (23,411 lines).
Status: NOT COMMITTED AND NOT PUSHED.

## 1. The Link question, answered

**This engine has no Link Summoning, and a Link monster cannot even be represented by a card row.** Four code-read facts:

1. **No Link Rating, no Link Arrows.** A row has 30 keys and none is a rating or an arrow; `prop` packs DEF/10, ATK/10,
   monster class, race, Level (bits 25-28) and attribute (bits 29-31) with no spare field. A Link monster has neither
   Level nor DEF.
2. **No Extra Monster Zone.** Five Monster Zones and five Spell/Trap Zones; every reader treats `zone < 5` as a Monster
   Zone (`custom_duel_ops.gd` `zone_idx` / `is_face_up` and the predicates built on them).
3. **The only Extra Deck summon route is Fusion.** `duel_port_e.gd:349` (`f563e50`) gates on
   `(f541950(index) & 0xffff) == 2`, the fusion flag, then matches recipe tables. Nothing counts a Link Rating or checks
   an arrow.
4. **The engine is the Power of Chaos binary**, decades older than Link Summoning, and `custom_effects_monsters_2.gd:746`
   already records the same class of gap for Synchro ("no Synchro").

So **Unchained Soul Lord of Yama (24269961) is not added**. Its data is grounded and ready: DARK Fiend, LINK-2, 2000 ATK,
material "2 Fiend monsters", Arabic `سيد الروح مُطلق السراح ياما`, art downloaded and verified. It goes in the day a Link
Summon route exists.

## 2. The two archetypes, counted

| archetype | cards in this batch | in the pool before this batch | cards in the game (ygoprodeck, name match) |
|---|---|---|---|
| Earthbound | 4 (Chacu Challhua, Geo Gremlina, Geo Kraken, Ultimate Earthbound Immortal) | 0 | 32 |
| Unchained | 4 (Rakea, Lord of Yama, Abomination's Prison, Abominable Chamber) | 0 | 22 |

Both archetypes start from zero. The Unchained half is the thin one: one of its four is the Link that cannot be added, one
is a Level 3 monster, and the other two search and Special Summon "Unchained" cards, so **those two can only ever find
Rakea** until more Unchained monsters exist.

## 3. Arabic text comes from the user's photos, not from arab-duelists

His four photos are official Arabic prints (Konami copyright and Replica banner); arab-duelists is a fan site. The names
and descriptions in these rows are **transcribed by eye from the photos he sent**, in his wording, because a card whose
name does not match the photo reads as the wrong card:

| id | name (his print) |
|---|---|
| 3981 | الخالد الأرضي تشاكو تشاليهوا |
| 3982 | التوأم المُطلق السراح - راكيا |
| 3983 | يوم واحد من السلام |
| 3984 | سجن الرجس |
| 3985 | خادم الأرض جيو غريميلينا |
| 3986 | خادم الأرض جيو كراكن |
| 3987 | توكوسانو شينكيو جين |
| 3988 | غرفة مُطلق السراح البغيضة |
| 3989 | الخالد الأرضي المطلق |

`ara_source` on every row says `user photo of the official Arabic print`. **These are eye transcriptions, not OCR**: a
native reader should glance at them once, and the two long descriptions (3985, 3986) are the ones most worth a check. The
English text is the official database text from `db.ygoprodeck.com`.

## 4. The two fusions, and their materials

Neither is the 3310 case. Both printed materials are archetype names, and this same batch brings them:

- **Geo Gremlina (33202303)**: `1 "Earthbound" monster + 1 DARK monster`. Reachable at once: Chacu Challhua is an
  Earthbound monster and every DARK monster in the pool fills the second slot.
- **Geo Kraken (45716579)**: `2 "Earthbound" monsters`. Reachable with two copies of Chacu Challhua; it does not even need
  Geo Gremlina.

Both recipes are in `EXTRA_FUSION_RECIPES` against a new `SPEC_EARTHBOUND` token (9063, ids `[3981, 3985, 3986]`), and both
are measured in section 6.

## 5. What landed

Nine rows, `internal_id` 3981-3989 at index 2094-2102, pack 7, each with an `original_rows` entry. Art for all nine, and
`check_pool_indices.py` reads rows=939, index 1115..2102, internal_id 1924..3989, no refusal.

The nine passcodes, for pairing the faces: **69931927, 53624265, 33782437, 27412542, 33202303, 45716579, 50357013,
80801743, 70109009**. All nine faces passed `verify_art.py` at `mad=0.00` with the oracle name and the art-page name
matching; `pack_art.py` takes the zip from 2018 to 2027 entries and rewrites nothing.

## 6. What is measured

`tests/duel_harness/probe_earthbound_fusions.json`, 3 cells, `EXIT code=0`, `asserted=3`, one must-fail arm ran:
- Geo Gremlina Fuses from Chacu Challhua (3981) + 2628 Red-Eyes Darkness Metal Dragon under Polymerization,
  `field={ 0: "3985@2000" }` - GREEN.
- Geo Kraken Fuses from two copies of Chacu Challhua, `field={ 0: "3986@2800" }` - GREEN.
- CONTROL: the same board and act as the Gremlina claim, asserting 3986. The fusion really happens, into 3985, so the cell
  goes RED on the claim's own key. An empty-target control cannot be used: the engine's hand mask drops the activate bit
  and the harness refuses the act as R-AB, which measures legality and not the recipe.

One cell was rebuilt because the harness caught a wrong board: the first Kraken cell put Geo Gremlina in the HAND, and a
Fusion Monster lives in the extra deck and can never be in a hand. The board print showed two of three declared cards and
the guard refused the cell rather than measuring it.

## 7. What is NOT built yet: every effect clause of all nine

None of the nine has a `can_activate` / `resolve` / hook arm. They are rows and art today, playable, and they do nothing
when a player activates them. The arms are the next piece of work, in this order:

**Mechanics that already exist in the engine, so these come first:**
1. **3983 One Day of Peace**: draw 1 for each player plus a no-damage window. The engine already has per-player turn flags
   `no_battle_damage_turn` and `no_effect_damage_turn` in `CustomDuelOps.NET_FLAG_KEYS`; the clause needs them applied to
   BOTH players across TWO turns, which is the part that is new, and a cell has to tick two End Phases.
2. **3989 Ultimate Earthbound Immortal**: a field ignition on a Continuous Trap, once per turn, targeting a face-up
   monster and destroying it. The gate needs "a Normal Summoned/Set Earthbound Immortal is on the field" and the tree has
   no per-monster "was Normal Summoned" marker (only `normal_summoned_turn` as a player flag), so this one needs either a
   new zflag written at Normal Summon or a narrower gate. Named here, not worked around.
3. **3987 Tokusano Shinkyojin**: send monsters whose total Levels equal 10, then draw 2. The pickers and the draw both
   exist; the sum is the loop to write.

**Clauses that need a primitive the engine does not have, named rather than faked:**
4. **3985 Geo Gremlina, DARK Synchro clause**: there are no Synchro monsters in this engine at all, so "target 1 DARK Synchro
   Monster you control" can never have a legal target. Dormant for the same reason the Link card is absent.
5. **3984 Abomination's Prison and 3988 Abominable Chamber, the "Unchained" halves**: with one Unchained monster in the pool
   they can only ever find Rakea. Not blocked by a missing primitive, blocked by a missing archetype.
6. **3981 Chacu Challhua**: six clauses, and two of them (only one "Earthbound Immortal" on the field, self-destruct with no
   Field Spell) are continuous state checks that this engine's custom layer does not model as a class yet.
7. **3982 Rakea**: both clauses are ordinary once-per-turn ignitions except the "except Fiend monsters" Special Summon lock,
   which needs a race variant of the existing `ss_lock_kind` reader in `custom_effects_monsters_1.gd`.
8. **3986 Geo Kraken**: the Field Spell recovery is a normal search; the Extra-Deck-summon destroy/burn needs a trigger on
   the opponent's Extra Deck summon, which exists for Fusion only.
