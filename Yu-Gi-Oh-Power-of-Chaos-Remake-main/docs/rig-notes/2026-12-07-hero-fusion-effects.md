# HERO Fusion effects: the remaining printed clauses (2026-12-07)

Base: build-100 tip 1d6c5b71 (0.1.0-Abdo.115). Harness `tests/duel_harness/duel_harness.gd`
md5 8904293d148858fd28558487bf6ea72f, 12073 lines. Data root `/tmp/pckdata/data` (the pack extracted
with its own `data/` level, so the root that holds `common/bin/card_id.bin` is `/tmp/pckdata/data`).
Branch: `hero-fusion-effects`, commit 4cc1ae09, local only (this box has no push credentials).

## Two premises in the assignment were already false on the tip, and the register says so

1. **The on-Fusion-Summon defect is closed on build-100.** `CustomDuelOps.is_fusion_summon`,
   the `fusion_summoned` zflag raised in `CustomCardEffects.on_summon_or_flip`, and
   `CustomEffectsMonsters2.on_fusion_summon` all exist on the tip, with `FUSION_SUMMON_IDS = [3250, 3267, 3233]`.
   The register's own section "Fusion-summon hook (branch card-fix-fusion-hook 1d3c6b6b)" carries the
   3267 red-before/green-after and the 2559 control. What was left was the third card that prints the
   trigger, 3266 Electrum, which had no branch and no IDS entry. It has both now.
2. **`hero14_recipes_test.gd:54` no longer asserts the absence of Air Neos.** On the tip, line 57 asserts
   that 3261, 3264 and 3268 ARE in `CONTACT_FUSION_EP_RETURN`, and line 58 asserts 3220 and 3228 are not,
   with the comment above explaining that the old assertion held a gap shut. So the question is settled in
   the tree: the assertion was the defect wearing a test's clothes, it was corrected, and the list gained
   the three cards. Nothing in this change touches either side.

## Red-before, on the pristine tip (no code changes)

`hero_cont.json` on 1d6c5b71, log `hero_cont_red.log`:
- 3261 Air Neos, LP 6000 vs 8000: ATK 2500, expected 4500. RED.
- 3261 control, LP level: 2500. GREEN (a control that can fail: a buff that fired with no LP gap would move it).
- 3182 Sunrise with Avian beside it: 3182 2500 (expected 2900), Avian 1000 (expected 1400). RED, 2 asserts.
- 3266 Electrum with a WIND and a DARK opposite: 2900, expected 3200. RED.
- 3266 control, DARK only opposite: 2900. GREEN.

`hero_ign.json` on 1d6c5b71, log `ign_red.log`: 3205 RED, 3228 RED, 3224 RED, 3210 RED, 3222 RED,
3265 RED; the 3205 control (no Spell/Trap on the field -> not activatable) GREEN, as it must be.

## Green-after, on this branch

`hero_cont.json`, log `hero_cont_green.log`: 5 of 5 GREEN, 6 asserts.
`hero_ign.json`, log `ign_green2.log`:
- 3205 Wild Wingman: hand [2555, 2566], opponent has a set Spell in zone 5 -> activation offered, the
  Spell leaves the field, 2555 is the discarded card and 2566 stays in hand. GREEN, 4 asserts.
- 3205 control: no Spell/Trap on the field -> `expect_can` false, nothing leaves the hand. GREEN.
- 3228 Marine Neos: opponent hand [2555, 2566] -> exactly one card leaves that hand for the Graveyard.
  GREEN, 2 asserts. Which card is random, so the cell does not name it.
- 3224 Grand Neos: the opponent's only monster returns to their hand. GREEN, 3 asserts.
- 3210 Glow Neos (phase 2): the target is destroyed and 3210 carries `no_atk_turn` for that turn. GREEN, 3.
- 3222 Aqua Neos: 2555 is discarded, one card leaves the opponent's hand for the Graveyard. GREEN, 3.
- 3265 Divine Neos: RED. The card is written (banish a Neos/Neo Space/Neo-Spacian/HERO monster from the
  GY, +500 ATK until the End Phase) but the cell leaves the GY card where it was and the ATK at 2500, with
  two pump guards: the pile prompt is opened and not answered on this act path. Written, not measured.

## Per card

Written and measured (cell, claim, red first):
- 3261 Air Neos: continuous ATK equal to the LP difference while behind. Route: continuous-atk.
- 3182 Sunrise: +200 ATK to your monsters per different Attribute you control. Route: continuous-atk,
  team-wide, applied through a new ungated `team_bonus` hook because `modify_continuous` is only consulted
  for a card `handles()` accepts and the buffed monsters are base-pool cards.
- 3266 Electrum: +300 per opponent monster that shares an Attribute (it is LIGHT and also WIND, WATER,
  FIRE and EARTH, so only DARK and DIVINE fail to share).
- 3205 Wild Wingman: discard 1, destroy 1 Spell/Trap on the field.
- 3228 Marine Neos: once per turn, destroy 1 random card in the opponent's hand.
- 3224 Grand Neos: once per turn, return 1 opponent monster to the hand.
- 3210 Glow Neos: Main Phase 1, destroy 1 face-up opponent card, then the type rider (Monster -> cannot
  attack this turn, Spell -> direct attack this turn, Trap -> Defense Position).
- 3222 Aqua Neos: once per turn, discard 1, destroy 1 random card in the opponent's hand.

Written, not yet measured:
- 3183 Wake Up Your Elemental HERO: 300 per material (from `fused_count`), attack count per Fusion
  Monster used as material (from the new `fused_ids`), post-damage destroy + burn of the battled
  monster's original ATK, and the Warrior revive when it is destroyed. Needs a staged fusion cell and a
  battle cell; neither exists yet.
- 3213 Nova Master: draw 1 when it destroys a monster by battle. Needs an `ai_battle` cell.
- 3215 Grandmerge: ATK/DEF = combined original Levels of the materials x300 (from `fused_ids`), the
  battle-destroy rider (Tribute this card, Special Summon an Elemental HERO Fusion from the Extra Deck
  ignoring conditions, out of LOC_FUSION), and the attack restriction that it cannot attack monsters with
  an equal or lower Level (enforced in `on_attack_declare`). Needs a real fusion with recorded materials
  plus a battle.
- 3263 Core: the Damage-Step ATK doubling when targeted for an attack (pushed at attack declare, taken
  back in `on_battle_end`), the end-of-Battle-Phase destroy (flag set in `on_battle_end`, consumed in
  `apply_bp_end_positions`), and the Level 8 or lower Elemental HERO Fusion revive from the GY.
- 3265 Divine Neos: written; the cell is red on the pile prompt (see above).
- 3251 Clay Guardian: the Special Summon trigger (Summon 1 Elemental HERO from the Deck, then 400 damage
  per card the opponent controls) and the continuous protection of the other Elemental HEROes. The
  protection cell needs a destroy source that can act on player 0's side; a cell that activates the
  opponent's Dark Hole is refused by the harness (`expect_can` false on a p1 activation), so it is not
  measured.
- 3264 Cosmo Neos and 3268 Nebula Neos: the End Phase riders are written (destroy all cards the opponent
  controls / banish all cards on the field face-down) and 3268's draw-plus-negate is written. Neither has
  a cell: they need a contact fusion from the Extra Deck, and no fixture here drives one.
- 3223 Dark Neos: written (target a face-up Effect Monster, negate it while Dark Neos is face-up, lifted
  in `on_continuous_enforce`). No cell.
- 3225 Chaos Neos: written (3 coins: 3 heads destroy all opponent monsters, 2 negate them for the turn,
  1 return your monsters to the hand). No cell: the coin is the duel's own RNG, so a cell cannot assert a
  fixed outcome; it needs a seeded run or a record-only probe.

Not implementable with the current engine:
- 3188 Rampart Blaster: "can attack while in face-up Defense Position". No engine path lets a Defense
  Position monster declare an attack; the attack flow reads the attacker's position. Missing capability:
  attack-from-defense.
- 3264 Cosmo Neos: "your opponent cannot activate cards, also cards your opponent controls cannot activate
  their effects" for the rest of the turn. The tree has `cannot_activate_st_until_turn`, a Spell/Trap-only
  lock. Missing flag: a general activation lock.
- 3251 Clay Guardian: "you cannot Special Summon from the Extra Deck for the rest of this turn, except
  HERO monsters". Missing flag: an Extra Deck summon lock.
- 3265 Divine Neos: "until the End Phase it also gains the banished monster's effects". Missing
  capability: copying a card's effects onto another. The +500 ATK half is written.
- 3182 Sunrise: "add 1 'Miracle Fusion' from your Deck to your hand". `Miracle Fusion` is in no card table
  in this tree (checked `assets/cards/extra_cards.json` and the base `common/db/cards.json`): there is
  nothing to search for. The other two clauses are written.

## What the cells do not say

Every cell here is a single-resolution read of the state after one act. None of them exercises the
engine's own activation flow, chain building or trigger windows (the harness does not cover those), so
"measured" means the clause fires and moves the state the way its text says when the card is asked to
resolve, not that the real UI offers it at the right timing.

## A "cannot" cell is trivially green on a build where the card has no code

Measured twice in this lane on 2026-12-07.

- 3223 Dark Neos, "set face-down cannot activate": GREEN on pristine tag build-115 (1d6c5b71), where the card has no IDS entry and nothing on it can activate at all. It went RED only on 8723d211, the commit that carries the effect code without the face-up clause, and GREEN again on b24fb7a3 with the clause.
- 3213 Nova Master control, "the attack destroyed nothing, so no draw": GREEN on 1d6c5b71 for the same reason.

The rule: a cell whose claim is that something does NOT happen (cannot activate, does not fire, not offered, no draw) must name the build where the thing DOES happen and show its red there. Green against a tree where the card is inert is not evidence of a guard, it is evidence that the tree has no code. For an effect added in this lane the red-first tree is the commit that carries the code minus the clause under test, not pristine build-115.
