# Build plan: the 97 cards that need no new mechanic

Basis: the scoping report of this session. 124 HERO cards missing from the pool, minus 23 parked (5 Vision HERO trap-zone, 3 excavate, 10 Xyz, 4 Link, 1 Synchro) minus 4 Skill cards = **97 buildable**. That is one fewer than the 98 I gave you: Vision HERO Adoration stays but **Rafale, Champion Fur Hire moves to parked**, because its first clause is excavate. I had filed it under negation on its second clause. Nothing else moved.

No rows written, no code written. This is the assignment and the clause list.

## 1. ID assignment

Order is mechanical and reproducible: the 14 families in the order below, and inside a family alphabetical by card name. First six get the six free slots inside the HERO block, next eight get the free ids after it, everything else the clean block from 3612. Two lanes cannot collide because the list is total and ordered; a lane that owns one family owns a contiguous run of ids.

| internal_id | passcode | card | family |
|---|---|---|---|
| 3207 | 16605586 | Destiny HERO - Denier | search |
| 3208 | 62542673 | Destiny HERO - Doom Overlord | search |
| 3209 | 98931282 | Destiny HERO - Dreadnought Servant | search |
| 3218 | 13650422 | Evil HERO Adusted Gold | search |
| 3219 | 76978105 | Evil HERO Infernal Rider | search |
| 3229 | 65848811 | Heroic Challenger - Assault Halberd | search |
| 3238 | 28194325 | Heroic Challenger - Clasp Sword | search |
| 3239 | 18548966 | Heroic Challenger - Morning Star | search |
| 3248 | 59642500 | Masked HERO Anki | search |
| 3249 | 10808715 | Masked HERO Dusk Crow | search |
| 3256 | 58288218 | Masked HERO Furnace | search |
| 3257 | 54185227 | Vision HERO Gravito | search |
| 3258 | 30757127 | Destiny HERO - Dangerous | mill |
| 3259 | 1151281 | Subterror Behemoth Phospheroglacier | mill |
| 3612 | 27780618 | Vision HERO Vyon | mill |
| 3613 | 91691605 | Destiny HERO - Drilldark | ss_hand |
| 3614 | 87750925 | Disguise, the Copycat Hero | ss_hand |
| 3615 | 30583090 | Evil HERO Dead-End Prison | ss_hand |
| 3616 | 50304345 | Evil HERO Infernal Prodigy | ss_hand |
| 3617 | 3598351 | Evil HERO Toxic Bubble | ss_hand |
| 3618 | 35095329 | Evil HERO Vicious Claws | ss_hand |
| 3619 | 30676200 | Hero of the Ashened City | ss_hand |
| 3620 | 71549257 | Heroic Challenger - Knuckle Sword | ss_hand |
| 3621 | 66206748 | Masked HERO Fountain | ss_hand |
| 3622 | 9411399 | Destiny HERO - Malicious | ss_deck |
| 3623 | 32679370 | Hero Kid | ss_deck |
| 3624 | 1833916 | Heroic Challenger - Thousand Blades | ss_deck |
| 3625 | 62624486 | Masked HERO Dian | ss_deck |
| 3626 | 77608643 | Destiny HERO - Captain Tenacious | ss_gy |
| 3627 | 39829561 | Destiny HERO - Departed | ss_gy |
| 3628 | 56570271 | Destiny HERO - Disk Commander | ss_gy |
| 3629 | 28355718 | Destiny HERO - Double Dude | ss_gy |
| 3630 | 48150362 | Destiny HERO - Drawhand | ss_gy |
| 3631 | 40591390 | Destiny HERO - Dreadmaster | ss_gy |
| 3632 | 66262416 | Destiny HERO - Dreamer | ss_gy |
| 3633 | 80744121 | Destiny HERO - Fear Monger | ss_gy |
| 3634 | 86282581 | Evil HERO Darkest Knight | ss_gy |
| 3635 | 33995387 | Hero's Rule 1: Five Freedoms | ss_gy |
| 3636 | 32175429 | Heroic Call | ss_gy |
| 3637 | 92609670 | Heroic Challenger - Ambush Soldier | ss_gy |
| 3638 | 89774530 | Heroic Challenger - Double Lance | ss_gy |
| 3639 | 85672957 | Masked HERO Atomic | ss_gy |
| 3640 | 55461064 | Destiny HERO - Blade Master | ignition |
| 3641 | 63362460 | Destiny HERO - Celestial | ignition |
| 3642 | 26964762 | Destiny HERO - Dark Angel | ignition |
| 3643 | 93431862 | Destiny HERO - Dunker | ignition |
| 3644 | 37780349 | Destiny HERO - Dynatag | ignition |
| 3645 | 95943058 | Evil HERO Infernal Gainer | ignition |
| 3646 | 45659520 | Evil HERO Sinister Necrom | ignition |
| 3647 | 52370835 | Heroic Challenger - Swordshield | ignition |
| 3648 | 68786330 | Attack Pheromones | battle |
| 3649 | 81866673 | Destiny HERO - Dasher | battle |
| 3650 | 64184058 | Destiny HERO - Decider | battle |
| 3651 | 60461804 | Destiny HERO - Destroyer Phoenix Enforcer | battle |
| 3652 | 58332301 | Evil HERO Dark Gaia | battle |
| 3653 | 22160245 | Evil HERO Inferno Wing | battle |
| 3654 | 58554959 | Evil HERO Malicious Edge | battle |
| 3655 | 86676862 | Evil HERO Malicious Fiend | battle |
| 3656 | 21924381 | Heroic Advance | battle |
| 3657 | 50491121 | Heroic Challenger - Spartan | battle |
| 3658 | 26885836 | Heroic Challenger - War Hammer | battle |
| 3659 | 53466826 | Heroic Chance | battle |
| 3660 | 58147549 | Masked HERO Goka | battle |
| 3661 | 50608164 | Masked HERO Koga | battle |
| 3662 | 45170821 | Vision HERO Adoration | battle |
| 3663 | 46759931 | Vision HERO Trinity | battle |
| 3664 | 41613948 | Destiny HERO - Doom Lord | removal |
| 3665 | 25123713 | Dyna, Hero Fur Hire | removal |
| 3666 | 21947653 | Evil HERO Lightning Golem | removal |
| 3667 | 86165817 | Evil HERO Malicious Bane | removal |
| 3668 | 13708888 | Evil HERO Neos Lord | removal |
| 3669 | 13293158 | Evil HERO Wild Cyclone | removal |
| 3670 | 61132951 | Heroic Challenger - Night Watchman | removal |
| 3671 | 29095552 | Masked HERO Acid | removal |
| 3672 | 89870349 | Masked HERO Blast | removal |
| 3673 | 58481572 | Masked HERO Dark Law | removal |
| 3674 | 30426226 | Switcheroroo | removal |
| 3675 | 99590524 | Treacherous Trap Hole | removal |
| 3676 | 82697428 | Vision HERO Witch Raider | removal |
| 3677 | 25158975 | Destiny HERO - Destro-Dogma | burn_lp |
| 3678 | 17132130 | Destiny HERO - Dogma | burn_lp |
| 3679 | 90579153 | Destiny HERO - Dystopia | burn_lp |
| 3680 | 50282757 | Evil HERO Infernal Sniper | burn_lp |
| 3681 | 59893882 | Evil HERO Inferno Wing - Backfire | burn_lp |
| 3682 | 95920682 | Heroic Gift | burn_lp |
| 3683 | 83965310 | Destiny HERO - Plasma | negate_protect |
| 3684 | 85854214 | Hero's Rule 2 | negate_protect |
| 3685 | 22093873 | Masked HERO Divine Wind | negate_protect |
| 3686 | 10920352 | Masked HERO Vapor | negate_protect |
| 3687 | 54641720 | Destiny HERO - Dreadnought Master | fusion_summon |
| 3688 | 93657021 | Destiny HERO - Dusktopia | fusion_summon |
| 3689 | 54749427 | Destiny HERO - Defender | draw_extra |
| 3690 | 10489311 | Hero Medal | draw_extra |
| 3691 | 25614410 | Legacy of a HERO | draw_extra |
| 3692 | 26647858 | Hero Ring | equip |
| 3693 | 49551909 | Heroic Retribution Sword | equip |
| 3694 | 36625827 | Destiny HERO - Dread Servant | counters |

Range used: 3207 to 3694. The six free slots inside the HERO block and the eight free ids after it are used first; every other id in this plan is new, from 3612 up, which was empty before.

Rows also need the pack and image fields on the existing convention: pack 7, image ad_<passcode>.webp, art from arab-duelists media/cards/<passcode>.jpg resized to 200x290 WEBP at q75.

## 2. Clause list by family

One line per card, keyed by the internal_id above. This is what the code has to do, not how.

### search - 12 cards

- **3207 · Destiny HERO - Denier** (16605586, Effect Monster) - On Normal/Special Summon: place 1 Destiny HERO from Deck, GY or banishment on top of the Deck (needs a deck-top write; the only deck-order primitive today is shuffle). Once per Duel: Special Summon this card from the GY while you control or have a Destiny HERO in the GY.
- **3208 · Destiny HERO - Doom Overlord** (62542673, Effect Monster) - On Normal/Special Summon: banish 1 opponent monster until the next Standby Phase. Then: send 1 Destiny HERO from Deck to GY to add 1 Clock Tower Prison or Dark City at Midnight from Deck or GY; HERO-only Special Summon lock for the turn.
- **3209 · Destiny HERO - Dreadnought Servant** (98931282, Effect Monster) - Special Summon this card from hand while you control a Destiny HERO or a face-up Field Spell, then destroy 1 card you control to add 1 Polymerization from Deck. GY: banish this card to place 1 opponent card on top of the Deck.
- **3218 · Evil HERO Adusted Gold** (13650422, Effect Monster) - Discard this card from hand: add 1 Dark Fusion, or 1 card naming Dark Fusion, from Deck. Cannot attack unless you control a Fusion Monster.
- **3219 · Evil HERO Infernal Rider** (76978105, Effect Monster) - On Normal/Special Summon: add 1 Dark Fusion from Deck or GY. Banish this card and 4 other monsters from GY: Set 1 Super Polymerization from Deck with a HERO-only Special Summon lock until the end of the opponent's turn.
- **3229 · Heroic Challenger - Assault Halberd** (65848811, Effect Monster) - Special Summon this card from hand if the opponent controls a monster and you control none. Piercing. On battle damage: add 1 Heroic card from Deck.
- **3238 · Heroic Challenger - Clasp Sword** (28194325, Effect Monster) - When Special Summoned by a Heroic Challenger effect: add 1 Heroic Challenger monster from Deck.
- **3239 · Heroic Challenger - Morning Star** (18548966, Effect Monster) - Special Summon this card from hand while you control 2 or more Warriors. On Normal/Special Summon: add 1 Heroic Spell/Trap from Deck. In GY with 500 or less LP: Special Summon it with its effects negated.
- **3248 · Masked HERO Anki** (59642500, Fusion Monster) - Direct attack at half damage. On battle destruction: add 1 Change Quick-Play Spell from Deck.
- **3249 · Masked HERO Dusk Crow** (10808715, Effect Monster) - In hand: banish 1 HERO from GY to Special Summon this card. On Normal/Special Summon: add 1 Masked HERO from Deck or GY.
- **3256 · Masked HERO Furnace** (58288218, Effect Monster) - Reveal in hand: add 1 Mask Change or Polymerization from Deck, then discard 1; HERO-only Extra Deck lock for the turn. When a non-FIRE HERO Fusion is Special Summoned: Special Summon this card from GY or hand, banished when it leaves the field.
- **3257 · Vision HERO Gravito** (54185227, Effect Monster) - On Normal/Special Summon: add 1 banished HERO to hand. Tribute this card to Special Summon 2 Vision HERO Monster Cards from the Spell and Trap Zone. PARTIAL: the second clause needs the trap-zone monster state, which does not exist yet.

### mill - 3 cards

- **3258 · Destiny HERO - Dangerous** (30757127, Fusion Monster) - Quick Effect: discard 1 card; send 1 Destiny HERO from hand or Deck to GY, then your Destiny HERO gain 200 ATK per Destiny HERO in GY until end of turn.
- **3259 · Subterror Behemoth Phospheroglacier** (1151281, Flip Effect Monster) - FLIP: send 1 card from Deck to GY. When a face-up monster you control is flipped face-down and you control no face-up monsters: Special Summon this card from hand in Defense. Once per turn: flip this card face-down.
- **3612 · Vision HERO Vyon** (27780618, Effect Monster) - On Normal/Special Summon: send 1 HERO from Deck to GY. Once per turn: banish 1 HERO from GY to add 1 Polymerization from Deck.

### ss_hand - 9 cards

- **3613 · Destiny HERO - Drilldark** (91691605, Effect Monster) - On Normal/Special Summon: Special Summon 1 Destiny HERO from hand with ATK less than or equal to this card's ATK. Piercing.
- **3614 · Disguise, the Copycat Hero** (87750925, Tuner Monster) - Special Summon this card from hand while you have an Equip Spell on the field or in GY. On Normal/Special Summon: add 1 Cursed Copycat Noble Arms from Deck. While equipped: copy a non-Tuner Warrior's Level and name until the End Phase.
- **3615 · Evil HERO Dead-End Prison** (30583090, Effect Monster) - Special Summon this card from hand while you control a Fusion that must be Special Summoned with Dark Fusion. Send 1 HERO from Deck to GY to make this card a named-material substitute for one HERO Fusion Summon this turn.
- **3616 · Evil HERO Infernal Prodigy** (50304345, Effect Monster) - Special Summon this card from hand while you control no monsters. End Phase: draw 1 if it was Tributed for the Tribute Summon of a HERO this turn.
- **3617 · Evil HERO Toxic Bubble** (3598351, Effect Monster) - Special Summon this card from hand with a HERO-only Special Summon lock for the turn. If Special Summoned while you control a Dark Fusion Fusion: draw 2.
- **3618 · Evil HERO Vicious Claws** (35095329, Effect Monster) - Target 1 HERO on the field: Special Summon this card from hand in Defense and give that monster 300 ATK. GY: when a monster you control is destroyed, Special Summon this card and optionally destroy 1 card on the field (once per Duel).
- **3619 · Hero of the Ashened City** (30676200, Effect Monster) - Special Summon this card from hand while Obsidim, the Ashened City is in the Field Zone. Main Phase Quick Effect: destroy 1 Pyro monster, then place 1 Obsidim from Deck face-up in the Field Zone.
- **3620 · Heroic Challenger - Knuckle Sword** (71549257, Effect Monster) - Special Summon this card from hand while you control a Heroic monster that is not Level 1. On Normal/Special Summon: match the Level of this card and another Warrior; Xyz-only attack lock for the turn.
- **3621 · Masked HERO Fountain** (66206748, Effect Monster) - Reveal in hand: Special Summon 1 HERO from hand in Defense. When sent to GY by a card effect: Set 1 Mask Change from Deck or GY.

### ss_deck - 4 cards

- **3622 · Destiny HERO - Malicious** (9411399, Effect Monster) - Banish this card from GY: Special Summon 1 Destiny HERO - Malicious from Deck.
- **3623 · Hero Kid** (32679370, Effect Monster) - When Special Summoned: Special Summon any number of Hero Kid from Deck.
- **3624 · Heroic Challenger - Thousand Blades** (1833916, Effect Monster) - Once per turn in Attack Position: discard 1 Heroic card to Special Summon 1 Heroic monster from Deck, then switch this card to Defense; Heroic-only Special Summon lock. GY: when you take damage, Special Summon this card in Attack Position.
- **3625 · Masked HERO Dian** (62624486, Fusion Monster) - On battle destruction: Special Summon 1 Level 4 or lower HERO from Deck.

### ss_gy - 14 cards

- **3626 · Destiny HERO - Captain Tenacious** (77608643, Effect Monster) - Standby Phase: Special Summon 1 Destiny HERO from GY that was destroyed by battle since your last Standby Phase, if you controlled this face-up card when it was destroyed.
- **3627 · Destiny HERO - Departed** (39829561, Effect Monster) - Standby Phase while in GY: Special Summon it to the opponent's field in Attack Position. Banish instead of going to GY.
- **3628 · Destiny HERO - Disk Commander** (56570271, Effect Monster) - If Special Summoned from GY: draw 2 (once per Duel). Cannot be Special Summoned from GY the turn it was sent there.
- **3629 · Destiny HERO - Double Dude** (28355718, Effect Monster) - Cannot be Special Summoned. Attacks twice each Battle Phase. Standby Phase while in GY, if destroyed since your last Standby: Special Summon 2 Double Dude Tokens.
- **3630 · Destiny HERO - Drawhand** (48150362, Effect Monster) - If Special Summoned by a HERO effect: each player draws 1. Next Standby Phase after being sent to GY: Special Summon this card, banished when it leaves the field.
- **3631 · Destiny HERO - Dreadmaster** (40591390, Effect Monster) - If Special Summoned by Clock Tower Prison: destroy your monsters except Destiny HERO, then Special Summon up to 2 Destiny HERO from GY; Destiny HERO are indestructible and battle damage is 0 for the rest of the turn; ATK/DEF become the combined original ATK of your other Destiny HERO.
- **3632 · Destiny HERO - Dreamer** (66262416, Effect Monster) - During damage calculation, if your Destiny HERO battles while this card is in GY: Special Summon this card; that monster is not destroyed by that battle and you take no battle damage; banish this card when it leaves the field.
- **3633 · Destiny HERO - Fear Monger** (80744121, Effect Monster) - Standby Phase while in GY, if destroyed by battle since your last Standby: Special Summon 1 Destiny HERO from GY, except a Fear Monger.
- **3634 · Evil HERO Darkest Knight** (86282581, Fusion Monster) - If this Special Summoned card leaves the field by an opponent's card: Special Summon 1 Fiend or Warrior from GY in Defense.
- **3635 · Hero's Rule 1: Five Freedoms** (33995387, Trap Card) - Target up to 5 cards in any GYs and banish them. GY: banish this card to Special Summon 1 banished Elemental HERO, ignoring its Summoning conditions.
- **3636 · Heroic Call** (32175429, Spell Card) - Special Summon 1 Warrior from hand or GY; a non-Heroic Summoned this way has its effects negated and cannot attack. GY with 500 or less LP: banish this card to give a monster 500 ATK per Heroic card you control and per Heroic material attached to your Xyz.
- **3637 · Heroic Challenger - Ambush Soldier** (92609670, Effect Monster) - Standby Phase: Tribute this card to Special Summon up to 2 Heroic Challenger from hand or GY. GY: banish this card to make your Heroic Challenger monsters Level 1.
- **3638 · Heroic Challenger - Double Lance** (89774530, Effect Monster) - On Normal Summon: Special Summon 1 copy of this card from hand or GY in Defense. Cannot be a Synchro material; Xyz material only for a Warrior Xyz (both restrictions are flags that do nothing until Synchro and Xyz exist).
- **3639 · Masked HERO Atomic** (85672957, Fusion Monster) - First destruction each turn is prevented. On Special Summon: Special Summon 1 non-FIRE Masked HERO from GY or banishment, ignoring its Summoning conditions. End Phase: Set 1 Change Quick-Play Spell from GY.

### ignition - 8 cards

- **3640 · Destiny HERO - Blade Master** (55461064, Effect Monster) - During the opponent's Battle Phase: discard this card; your face-up Destiny HERO gain 800 ATK until the End Phase.
- **3641 · Destiny HERO - Celestial** (63362460, Effect Monster) - When this card declares an attack: destroy 1 face-up opponent Spell and burn 500. While your hand is empty: banish this card and 1 Destiny HERO from GY to draw 2.
- **3642 · Destiny HERO - Dark Angel** (26964762, Effect Monster) - Discard this card, then target 1 Destiny HERO in GY: Special Summon it to the opponent's field in Defense. When a Spell you activate resolves, negate it and destroy it. Standby Phase: banish this card and 1 Destiny HERO from GY; each player places 1 Normal Spell from Deck on top of their Deck.
- **3643 · Destiny HERO - Dunker** (93431862, Effect Monster) - Send 1 Destiny HERO card from hand to GY: burn 500.
- **3644 · Destiny HERO - Dynatag** (37780349, Effect Monster) - During damage calculation, when you would take battle damage: discard this card; you take no battle damage and each player takes 1000. GY: banish this card to give a Destiny HERO 1000 ATK until the end of the opponent's next turn.
- **3645 · Evil HERO Infernal Gainer** (95943058, Effect Monster) - Main Phase 1: banish this card from the field to give a Fiend a second attack while you control it. Special Summon this card back in your second Standby Phase after that.
- **3646 · Evil HERO Sinister Necrom** (45659520, Effect Monster) - Banish this card from GY: Special Summon 1 Evil HERO from hand or Deck.
- **3647 · Heroic Challenger - Swordshield** (52370835, Effect Monster) - Send this card from hand to GY while you control a Heroic monster: for the rest of the turn you take no battle damage and your Heroic monsters cannot be destroyed by battle.

### battle - 16 cards

- **3648 · Attack Pheromones** (68786330, Spell Card) - Continuous: if your Reptile monster attacks a Defense Position monster, switch it to Attack at the end of the Damage Step.
- **3649 · Destiny HERO - Dasher** (81866673, Effect Monster) - Once per turn: Tribute 1 other monster; gain 1000 ATK until the End Phase. After it attacks, switch it to Defense at the end of the Battle Phase. GY: one time only, when you draw a monster in your Draw Phase, reveal it to Special Summon it.
- **3650 · Destiny HERO - Decider** (64184058, Effect Monster) - Level 6 or higher opponent monsters cannot target this card for attacks. On Normal/Special Summon: add 1 HERO from GY to hand during the End Phase. GY Quick Effect: return this card to hand to make an effect that would damage you deal 0.
- **3651 · Destiny HERO - Destroyer Phoenix Enforcer** (60461804, Fusion Monster) - Opponent monsters lose 200 ATK per HERO card in your GY. Quick Effect: destroy 1 card you control and 1 card on the field. When destroyed: Special Summon 1 Destiny HERO from GY in the next Standby Phase.
- **3652 · Evil HERO Dark Gaia** (58332301, Fusion Monster) - Original ATK equals the combined original ATK of its materials. When it declares an attack: switch all opponent Defense Position monsters to face-up Attack (Flip Effects do not activate).
- **3653 · Evil HERO Inferno Wing** (22160245, Fusion Monster) - Piercing. On battle destruction: burn the higher of the destroyed monster's ATK or DEF.
- **3654 · Evil HERO Malicious Edge** (58554959, Effect Monster) - Tribute Summon with 1 Tribute while the opponent controls a monster. Piercing.
- **3655 · Evil HERO Malicious Fiend** (86676862, Fusion Monster) - During the opponent's Battle Phase, all their monsters are switched to face-up Attack and must attack this card if able.
- **3656 · Heroic Advance** (21924381, Trap Card) - When a Heroic monster is targeted for an attack: retarget to another Level 4 or lower Heroic, double its ATK for the Battle Phase, and neither monster is destroyed by that battle.
- **3657 · Heroic Challenger - Spartan** (50491121, Effect Monster) - When an opponent's monster declares an attack: gain ATK equal to another face-up Heroic monster's original ATK until the end of the Battle Phase.
- **3658 · Heroic Challenger - War Hammer** (26885836, Effect Monster) - On battle destruction: equip the destroyed monster to this card (max 1) and gain its ATK.
- **3659 · Heroic Chance** (53466826, Spell Card) - Target 1 Heroic monster: double its ATK this turn, but it cannot attack directly.
- **3660 · Masked HERO Goka** (58147549, Fusion Monster) - Gains 100 ATK per HERO monster in your GY.
- **3661 · Masked HERO Koga** (50608164, Fusion Monster) - Gains 500 ATK per monster the opponent controls. Quick Effect: banish 1 HERO from GY to make a face-up monster lose ATK equal to the banished monster's ATK until end of turn.
- **3662 · Vision HERO Adoration** (45170821, Fusion Monster) - Once per turn: target 1 opponent monster and 1 other HERO you control; the opponent's monster loses ATK and DEF equal to your monster's ATK until end of turn.
- **3663 · Vision HERO Trinity** (46759931, Fusion Monster) - After being Fusion Summoned, its ATK becomes double its original ATK for the rest of the turn; it can attack a second and third time each Battle Phase; it cannot attack directly.

### removal - 13 cards

- **3664 · Destiny HERO - Doom Lord** (41613948, Effect Monster) - Once per turn: banish 1 opponent monster; you cannot attack that turn; it returns in your second Standby Phase after activation.
- **3665 · Dyna, Hero Fur Hire** (25123713, Effect Monster) - On Special Summon: banish up to 1 card per differently named Fur Hire monster you control from the opponent's GY. The opponent cannot attack your other Fur Hire monsters.
- **3666 · Evil HERO Lightning Golem** (21947653, Fusion Monster) - Once per turn: destroy 1 monster on the field.
- **3667 · Evil HERO Malicious Bane** (86165817, Fusion Monster) - Cannot be destroyed by battle or card effects. Main Phase: destroy all opponent monsters with ATK less than or equal to this card's and gain 200 ATK per monster destroyed; HERO-only attacks for the rest of the turn.
- **3668 · Evil HERO Neos Lord** (13708888, Fusion Monster) - Cannot be destroyed by battle or card effects. If Special Summoned, or a monster is sent to the opponent's GY while this card is on the field: take control of 1 face-up opponent monster.
- **3669 · Evil HERO Wild Cyclone** (13293158, Fusion Monster) - The opponent cannot activate Spell/Trap Cards when this card attacks. When it inflicts battle damage: destroy all face-down opponent Spell and Trap Cards.
- **3670 · Heroic Challenger - Night Watchman** (61132951, Effect Monster) - Before damage calculation, when it attacks a Defense Position monster: destroy that monster.
- **3671 · Masked HERO Acid** (29095552, Fusion Monster) - On Special Summon: destroy as many opponent Spells and Traps as possible, then opponent monsters lose 300 ATK.
- **3672 · Masked HERO Blast** (89870349, Fusion Monster) - On Special Summon: halve a face-up opponent monster's current ATK. Quick Effect: pay 500 LP to return 1 opponent Spell/Trap to the hand.
- **3673 · Masked HERO Dark Law** (58481572, Fusion Monster) - Cards sent to the opponent's GY are banished instead. Once per turn, when the opponent adds a card from Deck to hand outside the Draw Phase: banish 1 random card from their hand.
- **3674 · Switcheroroo** (30426226, Trap Card) - If you control the same number of monsters as the opponent: switch control of all those monsters.
- **3675 · Treacherous Trap Hole** (99590524, Trap Card) - If you have no Trap Cards in your GY: destroy 2 monsters on the field.
- **3676 · Vision HERO Witch Raider** (82697428, Effect Monster) - You may Tribute Traps as well as monsters for its Tribute Summon. On Normal Summon: destroy all opponent Spells and Traps; HERO-only Special Summon lock for the turn.

### burn_lp - 6 cards

- **3677 · Destiny HERO - Destro-Dogma** (25158975, Effect Monster) - Cannot be Normal Summoned. Special Summon from hand or GY by banishing 3 Warrior and/or DARK monsters from GY. If Summoned that way: burn 2000 in the next Standby Phase. Quick Effect: Fusion Summon 1 Warrior or DARK Fusion using materials from hand, field and/or GY shuffled into the Deck.
- **3678 · Destiny HERO - Dogma** (17132130, Effect Monster) - Cannot be Normal Summoned. Special Summon from hand by Tributing 3 monsters including a Destiny HERO. In the opponent's next Standby Phase, if you still control it: halve the opponent's LP.
- **3679 · Destiny HERO - Dystopia** (90579153, Fusion Monster) - On Special Summon: burn equal to the ATK of 1 Level 4 or lower Destiny HERO in your GY. Quick Effect, while its current ATK differs from its original: destroy 1 card on the field, then reset its ATK.
- **3680 · Evil HERO Infernal Sniper** (50282757, Fusion Monster) - Cannot be destroyed by Spell Cards. Each of your Standby Phases, while in face-up Defense Position: burn 1000.
- **3681 · Evil HERO Inferno Wing - Backfire** (59893882, Fusion Monster) - On Special Summon: add 1 Dark Fusion or a card naming it from Deck or GY, except a Fusion. When your HERO destroys an opponent's monster by battle: burn 2100.
- **3682 · Heroic Gift** (95920682, Trap Card) - If the opponent's LP are 2000 or less: make them 8000, and if you do, draw 2.

### negate_protect - 4 cards

- **3683 · Destiny HERO - Plasma** (83965310, Effect Monster) - Cannot be Normal Summoned. Special Summon by Tributing 3 monsters. Negate the effects of face-up monsters while the opponent controls them. Once per turn: equip 1 opponent monster to this card and gain half its original ATK.
- **3684 · Hero's Rule 2** (85854214, Trap Card) - Counter Trap: negate the activation of a Spell, Trap or monster effect that targets cards in a GY, and destroy it.
- **3685 · Masked HERO Divine Wind** (22093873, Fusion Monster) - Cannot be destroyed by battle. The opponent can attack with only 1 monster each Battle Phase. On battle destruction: draw 1.
- **3686 · Masked HERO Vapor** (10920352, Fusion Monster) - Cannot be destroyed by card effects.

### fusion_summon - 2 cards

- **3687 · Destiny HERO - Dreadnought Master** (54641720, Fusion Monster) - Must be Fusion Summoned, or Special Summoned from the Extra Deck by Tributing 1 Destiny HERO - Dreadmaster (once per turn). On Special Summon: add 2 Destiny HERO or Dark Fusion-naming cards from Deck. ATK becomes the total original ATK of other Destiny HERO on your field and in your GY.
- **3688 · Destiny HERO - Dusktopia** (93657021, Fusion Monster) - On Fusion Summon: Fusion Summon 1 Fusion Monster from the Extra Deck using monsters from hand or field. Once per turn Quick Effect: make 1 monster unable to be destroyed by battle or card effects and take no battle damage from attacks involving it until end of turn.

### draw_extra - 3 cards

- **3689 · Destiny HERO - Defender** (54749427, Effect Monster) - During each of the opponent's Standby Phases: the opponent draws 1, while this card is in face-up Defense Position.
- **3690 · Hero Medal** (10489311, Trap Card) - When this Set card is destroyed and sent to GY by an opponent's card effect: shuffle it into the Deck, then draw 1.
- **3691 · Legacy of a HERO** (25614410, Spell Card) - Return 2 Fusion Monsters from your GY to the Extra Deck that list a HERO monster as material; draw 3.

### equip - 2 cards

- **3692 · Hero Ring** (26647858, Trap Card) - Target 1 Warrior with 1500 or less ATK: equip this card to it; opponent monsters with 1900 or more ATK cannot attack it.
- **3693 · Heroic Retribution Sword** (49551909, Trap Card) - Target 1 Heroic monster: equip this card; battle damage you take from battles involving it is also inflicted to the opponent; after damage calculation, destroy the opponent's monster that battled it.

### counters - 1 cards

- **3694 · Destiny HERO - Dread Servant** (36625827, Effect Monster) - On Normal Summon: place 1 Clock Counter on each Clock Tower Prison (needs a clock counter kind; COUNTER_KINDS is a fixed list of spell/reflector/balloon). When destroyed by battle: destroy 1 Spell/Trap you control.
## 3. Parked: 23 cards, by what they are waiting for

**Vision HERO trap-zone state (5):** Vision HERO Faris 18094166, Increase 22865492, Minimum Ray 61320914, Multiply Guy 96693371, Poisoner 83414006.

**excavate / look at top and reorder (3):** Destiny HERO - Diamond Dude 13093792, Destiny HERO - Dominance 69394324, Rafale, Champion Fur Hire 38916526.

**Xyz, overlay and detach (10):** CXyz Comics Hero Legend Arthur 13030280, Comics Hero King Arthur 77631175, Heroic Challenger - Extra Sword 34143852, Heroic Champion - Claivesolish 97453744, Excalibur 60645181, Gandiva 48009503, Jarngreipr 23848752, Kusanagi 74593218, Magnum Excalibur 14301396, Number 86: Heroic Champion - Rhongomyniad 63504681.

**Link, arrows (4):** Xtra HERO Cross Crusader 58004362, Dread Decimator 63813056, Infernal Devicer 19324993, Wonder Driver 1948619.

**Synchro, Tuner (1):** Penguin Brave 91397409.

**Skill cards, not deck cards (4):** HERO World 300302049, HEROES UNITE - FUSION!! 300302050, The Right Hero for the Job 300302041, Switcheroo 300104005.

## 4. Dark Fusion and Mask Change: additional cards, not part of the 124

Neither spell is in the 124, and neither is in his pool - checked both card files by passcode, not by name:

- Dark Fusion 94820406 - not in pool.
- Mask Change 21143940 - not in pool.

They are not in the 124 because the 124 came from ygoprodeck fname=HERO, which matches names containing "HERO". Neither spell has HERO in its name, so the query never returned them.

What that does to the count:

- 20 of the 28 fusions are gated: 10 need Dark Fusion, 10 need Mask Change. A gated fusion without its spell is a dead Extra Deck slot, so those are 10 pairs, not 20 cards. **Minimum 2 additional cards.**

- Four of the 97 fetch these by name: Adusted Gold and Infernal Rider take Dark Fusion, Anki and Atomic take a "Change" Quick-Play, Fountain sets Mask Change. For those to have targets as written the pool also needs **Dark Calling 12071500** (it names Dark Fusion, so Adusted Gold can take it) and **Mask Change II 93600443** (a Change Quick-Play). **4 additional cards.**

- All four have art on arab-duelists: 94820406, 12071500, 21143940, 93600443 each returned 200 with a real image size.

So the number to give him: **101 rows can be built now** (97 + the 4 gate spells), and 27 more wait (23 parked + 4 Skill cards). If he wants the fusions playable but the searchers not fed, it is 99.

## 5. Denier art: arab-duelists does not have this card

Destiny HERO - Denier 16605586 has no page and no image there. What I checked:

- media/cards/16605586.jpg, .webp, .png, .JPG, /card/, 16605586_1.jpg - all 404.
- media/cards/thumbs/16605586.webp - 404.
- cards/16605586 - 404, while cards/9411399 and cards/58481572 return 200, so card pages exist and this one does not.
- The site search for 16605586 and for "Denier" returns generic results, not this card.

So it has no page there. I did not substitute another source. Denier goes in without art, or waits.

## 6. Flags inside the 97

- **Destiny HERO - Denier 16605586** needs a deck-top write. Today the only deck-order primitive is shuffle_deck, so "place on top of the Deck" has nowhere to land. One small addition, not a mechanic.

- **Destiny HERO - Dread Servant 36625827** needs a "clock" counter kind. COUNTER_KINDS is a fixed list of spell, reflector, balloon.

- **Vision HERO Gravito 54185227** is inside the 97 on its first clause, but its second clause Tributes 2 Vision HERO Monster Cards out of the Spell and Trap Zone. Build clause 1 only, or move it to parked and the number becomes 96.

- **Heroic Challenger - Double Lance 89774530** carries a Synchro-material ban and an Xyz-material restriction. Both are flags that do nothing until those mechanics exist.

## 7. Does the grouping hide variation

Yes, in two ways, and both matter for lanes.

1. Inside a family the shapes differ. "search" is four different primitives (Deck to hand, GY to hand, banished to hand, place on top of Deck). "Special Summon from GY" is self-revive, revive another, Standby recursion and banish-return. So a family is not one mechanism to write once.

2. 27 of the 124 have two or more separate effects, and most of those span two families. The family counts do not partition the work: a card appears once, by dominant clause, but its second clause still has to be written.

For lanes I would not split by the 14 families. Five lanes, weighted by count and by how much code each shares:

- summon primitives and self-cost ignitions (ss_hand 9, ss_deck 4, ss_gy 14, ignition 8) - **35 cards**
- search, mill, draw (12, 3, 3) - **18 cards**
- stats, battle properties and equip (15, 3) - **18 cards**
- removal and damage (13, 6) - **19 cards**
- negation, fusion summon, counters (4, 2, 1) - **7 cards**

That is 97 and the five add up. The last lane is small but it touches the chain and the counter table, so it is not the cheap lane.

## 8. ID TABLE CORRECTIONS, verified against the live pool by passcode (2026-12-08)

The table in section 1 was written from an assumed id space. Three entries disagree with the pool. Each was
checked by looking the PASSCODE up in game/assets/cards/extra_cards.json, not by trusting the table:

| plan id | card | passcode | live internal_id | what the pool holds at the plan id |
|---|---|---|---|---|
| 3615 | Evil HERO Dead-End Prison | 30583090 | **3695** | 3615 = H - Heated Heart, passcode 74825788 |
| 3623 | Hero Kid | 32679370 | **3614** | 3614 = Hero Kid, so the plan was two ids off, not one |
| 3616 | Evil HERO Infernal Prodigy | (row at 3696) | **3696** | the 3616 slot is not Infernal Prodigy |

Rule for every lane that reads this file: look the passcode up in extra_cards.json and use the internal_id the
row actually carries. Write the row only against the live index, and report the index, the internal_id written
and the internal_id that was there before.

## 9. The 18 rows still missing, looked up by PASSCODE (2026-12-08)

Every entry was read off its own card page in /tmp/art/page_<passcode>.html, and every index and id below was
checked against the live extra_cards.json at the same moment. Indexes stay under 0x800 (2048); ids start above
the pool's current maximum of 3700 so no lane can collide with a block already allocated.

| index | internal_id | passcode | card | family | state |
|---|---|---|---|---|---|
| 1897 | 3701 | 87750925 | Disguise, the Copycat Hero | ss_hand | blocked: "an Equip Spell in your field or GY" - needs an Equip Spell in the pool |
| 1898 | 3702 | 30676200 | Hero of the Ashened City | ss_hand | blocked: needs Obsidim, the Ashened City (no row) |
| 1898 | 3703 | 71549257 | Heroic Challenger - Knuckle Sword | ss_hand | LANDED: hand Special Summon (hero97_knuckle_sword.json) and clause 2 (hero97_knuckle_lock.json, 3 cells red before / green after) - the Level taken from this card plus the Xyz-only attack lock as a turn-scoped pflag in can_attack, in NET_FLAG_KEYS. NAMED GAP: the player's choice of Level direction |
| 1900 | 3704 | 66206748 | Masked HERO Fountain | ss_hand | buildable: reveal in hand, SS 1 HERO from hand in Defense |
| 1901 | 3705 | 1833916 | Heroic Challenger - Thousand Blades | ss_deck | multi-clause; clause 1 is a discard ignition |
| 1899 | 3704 | 28355718 | Destiny HERO - Double Dude | ss_gy | LANDED: index 1899 / id 3704, attacks-twice arm in CustomEffectsMonsters1.max_attacks, cell hero97_double_dude.json (2 cells, red before / green after). Clause 3 (2 Double Dude Tokens in the Standby Phase) is still a NAMED GAP |
| 1903 | 3707 | 48150362 | Destiny HERO - Drawhand | ss_gy | blocked: "by a HERO effect" needs the summoning source, not exposed |
| 1904 | 3708 | 40591390 | Destiny HERO - Dreadmaster | ss_gy | blocked: needs Clock Tower Prison (no row) |
| 1905 | 3709 | 66262416 | Destiny HERO - Dreamer | ss_gy | damage-calculation trigger |
| 1923 | 3710 | 86282581 | Evil HERO Darkest Knight | ss_gy | blocked: needs Dark Fusion and a Fusion recipe |
| 1924 | 3711 | 33995387 | Hero's Rule 1: Five Freedoms | ss_gy | blocked: "up to 5" needs the list-decline key |
| 1925 | 3712 | 32175429 | Heroic Call | ss_gy | buildable: SS 1 Warrior from hand or GY (single pick) |
| 1926 | 3713 | 92609670 | Heroic Challenger - Ambush Soldier | ss_gy | blocked: "up to 2" needs the list-decline key |
| 1927 | 3714 | 85672957 | Masked HERO Atomic | ss_gy | blocked: needs Mask Change and a Fusion recipe |
| 1928 | 3715 | 55461064 | Destiny HERO - Blade Master | ignition | buildable: opponent Battle Phase discard -> +800 ATK |
| 1929 | 3716 | 26964762 | Destiny HERO - Dark Angel | ignition | multi-clause; clause 1 is a discard + SS to the opponent field |
| 1930 | 3717 | 37780349 | Destiny HERO - Dynatag | ignition | damage-calculation trigger |
| 1931 | 3718 | 95943058 | Evil HERO Infernal Gainer | ignition | buildable: the second attack rides the same max_attacks path (extra_atk_grant is already read per zone); the "return in your second Standby Phase" half needs a delayed-summon slot |

Blocked-on-the-harness means blocked on the list-window decline key (README, 'a list window cannot be
closed with NO selection'), not on card code. Blocked-on-a-missing-card names the card that has to exist
first; none of those are in the pool today.

CORRECTION 2026-12-08, found by reading max_attacks instead of trusting the first pass: the two cards above were
marked blocked on "no attack-count mechanism", and that was WRONG. CustomEffectsMonsters1.max_attacks
(monsters_1.gd:3069) is exactly that mechanism - it returns 1 by default and 2/3/5 for hardcoded ids, for the
multi_atk_n flag pair, for multi_atk_2, for extra_atk_grant and for attack_all_turn. A card that "can attack
twice" is a line in that list plus a row, not a new subsystem. Check a claimed missing mechanism against the
function that would read it before writing "blocked" in this table.

## 10. THE INDEX AND ID COLUMNS IN SECTION 9 ARE NOT ALLOCATIONS (2026-12-08)

Do not write a row from the index/internal_id columns in section 9. Two lanes read the same live file on the same
day, both saw 3702 free, and both wrote it - the field-spell lane for Dark City at Midnight and this lane for
Knuckle Sword. Knuckle Sword was renumbered to 3703 (commit aeb5cd49). The numbers in section 9 were a first pass
taken from the live file and they carry the same blind spot.

RULE: ask the parent for the internal_id AND the pool index before writing a row. One list, held centrally,
because parallel branches cannot see each other's rows. While waiting, work on handlers and cells for cards whose
rows already exist - that part does not touch the id space.

## 11. BUILD SHEET: 3645 Evil HERO Infernal Gainer (id 3705, index 1900)

Read from source 2026-12-08 so the next cycle does not re-derive it. NOTHING of this is in the tree yet: the row and
art were built and reverted in the same run, because a row whose text says something while the engine does nothing is
the failure mode this lane exists to stop. Numbers captured: passcode 95943058, Level 4 EARTH Fiend 1600/0, prop
2822062080, ctype/type_id 3 (Fiend), art ad_95943058.webp, zip 1944 -> 1945, rows 860 -> 861.

CLAUSES. (1) "During your Main Phase 1: You can banish this card from the field, then target 1 Fiend monster you
control; that target can make a second attack during each Battle Phase while you control it face-up." (2) "Once per
turn, during your second Standby Phase after this card was banished to activate this effect: Special Summon this card
in Attack Position." Clause 2 is a delayed-summon slot; if it is not found in the same pass it lands as a NAMED GAP.

THE IGNITION PAIR, both keyed by cid in custom_effects_monsters_2.gd: can_activate at :860, resolve at :1087. 3646
Sinister Necrom is the closest shape in this lane: a self-banishing ignition with a condition in can_activate.

WHERE THE GRANT LIVES. On the TARGET's zone, not on Gainer: max_attacks = 2 plus a marker holding the target's card
id. Gainer is banished as the cost, so it is not on the field while the buff is live, and the text ties the buff to
controlling the TARGET face-up.

THE CLEAR, which is the cell that matters. on_left_field exists (monsters_2.gd:3238) and is called from on_destroyed,
send_zone_to_gy, destroy_zone, banish_zone, bounce_zone, spin_zone and tribute_zone. The sweep goes at the TOP of
on_left_field, before its "if left_cid != 3231: return": for each of the five zones, if the gainer marker equals
left_cid, erase the marker and max_attacks. Without it the next monster summoned into that zone inherits a second
attack it never earned.

HOW TO ASSERT IT, which was the open question: the harness reads zone flags. `p0.zflag.<z>.<key>` returns
CustomDuelOps.zflags(...).get(key, false) (duel_harness.gd, the "zflag" reader), so the grant asserts
p0.zflag.1.max_attacks == 2 and the clear asserts the same key reads false after the granted monster leaves. The
ignition itself is driven the way 3646 is: act {"p":0,"card":<id>,"loc":"field","z":0,"settle":true} with the target
pick auto-resolving when there is a single legal Fiend (add list_picks only if a second legal target exists).

## 12. 3645 build attempt 2: what the run taught, so attempt 3 is two edits from green

The row (id 3705, index 1900) and the handler were built and measured, then reverted again because one assert in the
grant cell could not be made true inside the run: the card was NOT banished. Everything else worked. The handler as
measured is saved verbatim as `hero97_3645_handler.patch.txt` next to this file, and the fixture was written and run
(grant cell + clear cell) before being removed with the row.

WHAT IS NOW KNOWN, in order of how much time it saves:

1. AN IDS REGISTRATION IS MANDATORY. `custom_effects_monsters_2.gd` has a list near line 60-70 of cids that
   `handles()` accepts. Without an entry the router never calls the card and can_activate is never reached - the first
   run printed nothing at all from inside the arm until `3705,` was added to that list. This is the trap the file's own
   comments record for 3249, 3212, 3685.
2. THE CARD ID IS THE INTERNAL_ID. The fixture's `card` field and the handler's `cid` are the ROW's internal_id
   (3705), not the plan's row number (3645). The first run was rejected by PF12 for exactly this: "field holds card
   3645 :: not in the engine's card tables".
3. `state()` HAS NO turn_p/phase KEYS. A gate written as `st45.get("turn_p")` reads MISSING and refuses the card
   forever (measured in the probe print). The correct accessors exist elsewhere in the file:
   `CustomDuelOps.turn_player(duel)`, `CustomDuelOps.PHASE_M1`, `CustomDuelOps.PHASE_M2` (see the 1052 area of
   monsters_2). Use those for the Main Phase 1 window.
4. THE GRANT WORKS. With the IDS entry and no phase gate, `p0.zflag.1.max_attacks == 2` and
   `p0.zflag.1.gainer_grant == 3696` both PASSED after activating the effect: the target predicate found the Fiend, the
   marker and the count landed on the target's zone.
5. THE COST STEP IS THE ONLY BROKEN PIECE. `CustomDuelOps.banish_zone(duel, p, g45_z)` did not banish the card -
   `p0.banish.has == 3705` came back null. Next step is to read `static func banish_zone` for its real signature (it
   may take a location, or an index rather than a zone) and use that; the rest of the resolve body needs no change.
6. THE CLEAR CELL AS WRITTEN DOES NOT PROVE ANYTHING YET. Planting `gainer_grant`/`max_attacks` through the act's
   `zflag` list and playing out an auto_turn p:1 battle left the Fiend alive (`p0.gy.has == 3696` null), so the leave
   never happened and the sweep was never exercised. Either the 0-ATK Fiend is not what 3696 is, or the AI did not
   attack that zone. Check the card's real ATK and force the attack explicitly before trusting that cell.

### 12a. TRAPS paid for in attempt 2, written here so no cycle pays again

1. **A card is invisible until it is registered.** `custom_effects_monsters_2.gd` keeps a list of cids near line 60
   that `handles()` accepts. Without an entry the router never asks the card anything: can_activate is never called and
   a print inside the card's own arm stays silent. Symptom that looks like something else entirely: every cell red,
   nothing in the log. The file's own comments record the same trap for 3249, 3212 and 3685.
2. **The card id is the ROW's internal_id, not the plan's row number.** 3645 is a line in section 9; the card is 3705.
   A fixture that names 3645 is rejected by PF12 with "field holds card 3645 :: not in the engine's card tables", and
   the handler arm never matches because `cid` is 3705.
3. **`state()` has no `turn_p` or `phase` keys.** A gate written on them reads MISSING, and a gate that refuses on
   MISSING refuses the card forever, which looks exactly like "the effect does nothing". The real accessors are
   `CustomDuelOps.turn_player(duel)`, `PHASE_M1` and `PHASE_M2`. Never call a window a gap without trying those first.

### 12b. banish_zone: 30 call sites, so it is not an unused primitive

`static func banish_zone(duel, p: int, z: int, face_down := false) -> bool` (custom_duel_ops.gd:2644) is called from
30 places in the duel layer - traps at 1204/1287/1790, the God cards at monsters_1:377-379, monsters_2:267/2851/3790
and more - so the family is in use and at least one measured path (the Bottomless Trap Hole cell) resolves through it.
The refusal in attempt 2 therefore looks like the ZONE argument rather than a dead primitive. Its first early return is
the one to read first:

    if zone_idx(duel, p, z) == 0:
        return false

`zone_idx` is `zone_entry(duel, p, z) & 0xfff`, an engine card index. If a real card can carry engine index 0, then
this line refuses to banish that card from ANY effect, which would be a family defect with its own line rather than a
fact about 3705. Attempt 3 answers it with one print inside banish_zone's early returns (which one fired, and
`zone_idx`/`raw_id` for the zone passed), not by reading further.

### 12c. The clear cell

As written it left the Fiend alive, so it proved nothing. Two rules for the rewrite, the second of which is the one
worth remembering:

1. If a cell rides a path the engine already drives, it tests the product; if it forces a battle through machinery it
   had to bend, it tests the machinery. Prefer the driven path even when the bent one is faster to write.
2. A cell that plants its own precondition is a weaker claim than a cell that reaches the same state through an effect.
   `banish_zone` calls `CustomEffectsMonsters2.on_left_field` itself, so the leave can be reached by banning the granted
   Fiend for real - and then the clear is tested on a trigger the game produces, not on one the fixture staged.

So the rewrite grants by activating 3645 (proved) and takes the granted Fiend off the field through an effect the
engine drives. If no driven leave can be arranged, DELETE the cell rather than leave a green cell that never exercised
the sweep, and say in the README which cell is missing and why.

### 12b-1. banish_zone's early returns, named and in order (read from the function, not re-derived)

Print these in this order in attempt 3, each with its own label, so the reader never has to re-derive which of them
refused:

1. `zone_idx(duel, p, z) == 0`
2. `wildheart_trap_immune(duel, p, z) or spell_immune_at(duel, p, z) or trap_immune_at(duel, p, z)`

The first one is the one under suspicion: `zone_idx` is an engine card index, and if a real card can carry index 0
then the guard refuses to banish it from every effect in the game.

### 12d. The clear cell does not need a battle

Read from banish_zone itself: it ends with `CustomEffectsMonsters2.on_left_field(duel, p, left_cid)` before returning
true. So a banish IS a leave for the sweep's purposes. Attempt 3 should therefore write the clear cell as: grant the
marker on a Fiend (by activating 3645, which is already proved to work), then have that Fiend banished by an effect the
engine drives, and assert the marker and max_attacks are gone. That uses a path the engine already calls rather than
forcing an attack through auto_turn, and it leaves the attacker question to a separate cell if anyone wants it.

## 13. Registry: ids are the ship lane's to assign (Main, 18:53 - supersedes the 18:01 derivation)

**THE RULE NOW: this lane does not take an id itself. Every row asks the ship lane for its internal_id, and the row
quotes the id the ship lane gave back.** The ship lane holds the push path and can see every branch, so its list is the
only one that can be trusted; a lane's own pool view cannot see a claim another lane has already made in a tree it
cannot see. The section below is kept as history, because the failure it describes was real and the next lane needs to
know both what went wrong and how it was caught. The index is NOT covered by this rule - it is a slot in this tree's own
index space, still derived here and still reported in the commit.

WHAT WENT WRONG, as measured: this lane landed Heroic Challenger - Knuckle Sword at internal_id 3702 (commit ea232465).
The field-spell lane claimed 3702 six minutes later, and the row was renumbered to 3703 (commit aeb5cd49) with its
index 1898 and its passcode unchanged. Nothing was pushed and no other lane's row was overwritten in this tree, but the
renumber was luck plus a re-read of the pool, not prevention: "highest id plus one" reads the pool this lane can see and
is blind to the claim that beat it. That is the whole reason the rule changed.

THE AUDIT THAT ACCOMPANIED IT: all thirteen rows this lane landed in that stretch - 3617, 3626, 3627, 3628, 3633, 3638,
3641, 3643, 3646, 3647, 3703, 3704, 3705 - were checked across the last 40 commits that touch the row file, and each id
carried exactly one card name from the commit that created it to HEAD. 3702 is the single contested id, and it is
contested no longer: no row holds it on this tree.

HISTORY - the 18:01 derivation, kept because it is what produced the collision: **highest existing internal_id in the pool plus
one**, then check no row already holds it before landing, and re-check uniqueness against the pool as it stands AFTER
landing, because another lane may have landed a row in between and that is the only real collision risk. The index is
the same shape: the next free index above the lane's last row, reported in the commit.

State measured at HEAD 505239d5, this tree only: 861 extra rows, 1114 base rows (base tops at id 2389), max internal_id
3705, 3706 free, max index 2046, index 1901 free. So the next row takes 3706 and index 1901 unless the pool has moved
by the time it is built - which is exactly why the two checks exist.

THE PASCODE OWED ITEM, in the words it has to be carried in: every row's passcode is checked against THIS TREE's tables
only (/tmp/pckdata/common/db/cards.json plus assets/cards/extra_cards.json), and the shipping tree is not visible from
this lane, so the merge-time passcode check against the shipping tree is OWED there and is not closed by a local PASS
verdict.


### 13a. Free index slots, with the constant and the arithmetic shown

THE CONSTANT: `MAX_INDEX = 0x7fe = 2046`. `row_index_refusal()` refuses an index > 0x7fe, so 2047 and 2048 are refused
exactly like 3000 and are NOT free slots. (An earlier version of this section used 0x800 as the ceiling and counted
two dead slots as free. Do not repeat it: the constant is 0x7fe, inclusive.)

THE ARITHMETIC, at HEAD bb875f58 on this tree: 861 extra rows, indices from 1115 to 2046, and the highest used index
IS 2046 - the top of the space is already occupied, so nothing above it can ever be used.

- window 1901..2046: 146 values, 76 of them used, so **70 free**
- below 1900: **1 free** (1897)
- total free under the ceiling: **71**

Free values at or above 1900:

    1901, 1902, 1903, 1904, 1905, 1923, 1924, 1925, 1926, 1927, 1928, 1929, 1930, 1931, 1932, 1933, 1934, 1935, 1936, 1937, 1938, 1939, 1940, 1941, 1943, 1945, 1946, 1947, 1948, 1949, 1969, 1973, 1974, 1975, 1977, 1978, 1979, 1980, 1981, 1982, 1983, 1984, 1985, 1986, 1987, 1988, 1989, 1990, 1991, 1992, 1993, 1994, 1995, 1996, 1997, 1998, 1999, 2000, 2001, 2002, 2003, 2004, 2005, 2006, 2007, 2008, 2009, 2010, 2011, 2012

THE SHAPE, which matters as much as the count: the pool is FRAGMENTED - 1906-1910 are taken, 1922 is taken, 1942 and
1944 are taken, 2013-2046 are taken - so contiguous space is not available and no lane can assume it can append from
its last row. A lane that reads the count without the shape will plan a block and lose rows in the middle of it.

Every row commit reports the id, the index it took, and this free-slot count.

## 14. Race audit: was any other landed row built by constant? (Main's question, answered)

The 3705 defect was `(15 << 20)` written into the prop by hand. The question that follows is whether any OTHER row this
lane landed carries a race that came from a constant and is right only by luck.

METHOD: for each of the lane's 20 landed rows, compare the card's own race (`type_id`) with the race the engine actually
reads (`(prop >> 20) & 0x1f`), and separate the rows where those two would have DIFFERED if the constant 15 had been
used. A Warrior row cannot answer the question - a constant 15 is correct for it either way. A non-Warrior row answers
it, because the only way it can carry the right race is if the value came from the card.

RESULT, at ad5e1f05: five of the twenty are non-Warriors, and all five carry the correct race -

    3696 Infernal Prodigy (Fiend, ctype 3), 3617 Toxic Bubble (Fiend, 3), 3618 Vicious Claws (Fiend, 3),
    3646 Sinister Necrom (Fiend, 3), 3705 Infernal Gainer (Fiend, 3)

so the race was derived from the card for every row where it mattered, and 3705 was the single row built by hand from the
build sheet's formula with the 15 baked in. The other fifteen are Warriors (type_id 15), where a constant and a derived
value are indistinguishable and a constant would have been correct anyway. Whole-pool scan for `ctype != type_id` across
all 861 rows: zero.

THE RULE THAT COMES OUT OF IT: never write a race by hand. Derive it from `type_id`, and after building a row run the
whole-pool `ctype != type_id` scan and report the count in the commit.
### 14a. A pool count is only true of the tree it was counted at

The whole-pool scan result must always be quoted as `count at sha`, never as a bare number. This lane's scan is over the
`cards` list of `game/assets/cards/extra_cards.json` and nothing else - there is no second card file, overlay or in-memory
merge in the pool. At 0ef96382 that list is 861 rows (distinct internal_ids, 1924..3705), plus the 1114-row base table
`common/db/cards.json`, which is the 1975 the gate probe prints.

Another lane reading 848 rows is reading the same file 13 rows behind: b9e012f9 and 7f9b5b6e both hold 848, and this lane
added 3617, 3626, 3627, 3628, 3633, 3638, 3641, 3643, 3646, 3647, 3703, 3704, 3705 on top of them. Both scans are
correct for their own tree. Quote the sha.

## 15. The class bits: a second field written by constant, and 3625 Masked HERO Dian repaired

Same family as section 14, one field over. The engine reads a card's shape from the prop word and from nothing else:

    bits 0-8    DEF / 10
    bits 9-17   ATK / 10          (bit 17 is ATK's high end, so csub() misreads above 2550 ATK - see below)
    bits 18-19  CLASS             monster: 0 normal, 1 effect, 2 fusion, 3 ritual
    bits 20-24  race (monster) or kind (21 trap, 22 spell)
    bits 25-28  level
    bits 29-31  attribute

and the subtype for a Spell/Trap is bits 17-19 (normal 0, counter 1, field 2, equip 3, continuous 4, quick-play 5,
ritual 6). Every one of those mappings is measured: the class values come from common/bin/card_prop.bin against the
base rows (a base Fusion reads class 2, a base Ritual 3, an effect monster 1, a normal monster 0), and the subtype
values are the whole non-monster pool, 318 rows, zero exceptions.

`CustomDuelOps.is_extra_deck_monster` is `(prop >> 18) & 3 == 2`. `is_ritual_monster` is `== 3`. So a Fusion row
built with the standard row formula's `| 0x40000` is an EFFECT monster to the engine, whatever the row's
monster_kind, card_shape, frame_type, monster_card_types and classifications say - the engine reads none of them.

3625 Masked HERO Dian shipped that way: prop 2968924460 (0xb0f6312c), class 1, five fields saying fusion. Not an
Extra Deck monster, not Fusion Summonable, dealt to the main deck, skipped by every caller of is_extra_deck_monster.
Repaired to 2969186604 (0xb0fa312c), class 2, +0x40000 and nothing else touched.

THE GATE, which is the point of the section: tests/prop_gate.gd now reads the class bits against monster_kind, the
subtype bits against subcategory, and ATK and DEF back against the row, and exits non-zero on any disagreement. On
the pre-fix tree it printed `failures=1` naming 3625; after the fix `failures=0 PROP GATE PASS`, 861 rows, 543
monsters, 318 non-monsters. Run it before every row commit:

    xvfb-run -a <godot> --headless --path game --script res://tests/prop_gate.gd -- --pack=res://assets/cards/extra_cards.json

WHY IT IS A GATE AND NOT A REPAIR: 28 of the 124 HERO cards are Fusions, and every lane copies the same formula, so
without this check the default outcome for the rest of the Extra Deck is a main-deck card with a fusion's name.

The gate also had to stop classifying by the attribute field: 3690 Hero Medal and 3691 Legacy of a HERO are a trap
and a spell that carry a stray attribute, so reading attribute first called them monsters and failed them for having
no monster bits. It classifies by category now and prints the stray field as a note.

CONFIRMED FROM A SECOND TREE, 2026-12-08: the ship lane ran this same gate on the merge commit and got RED with exactly
the four lines the category-before-attribute fix removes - 3690 and 3691 each failing twice, as monsters with level
bits 0 and attribute bits 0. So the order is load-bearing in two independent trees and not a local convenience. Do not
"simplify" it back to reading the attribute field first: two rows in this pool are non-monsters that carry a stray
attribute, and the engine ignores that field for them (their ctype is 21 and 22 in the prop, which is what it reads).

## 16. 3701 Disguise, the Copycat Hero: built, measured, and the clause-3 red that was a fixture bug (2026-12-08)

**Row.** id 3701, assigned by the ship lane (this lane did not derive it; see section 13). Index 1901, a free slot in this
tree's own index space, 0x7fe = 2046 inclusive. Passcode 87750925, LIGHT Level 4 Warrior 1400/1200. prop 687151224,
which decodes to class 1 (effect), race bits 15 (Warrior), level 4, attribute 1 (LIGHT) - built from the row's own fields,
not a copied constant, and prop_gate PASSes with it. Art `ad_87750925.webp` in `game/assets/cards/arabic_cards.zip`.

**Cells** (`game/tests/duel_harness/hero97_copycat.json`, four scenarios, all GREEN on the commit that lands this row):
1. clause 1 measurement: an Equip Spell in the GY is enough to Special Summon it from the hand.
2. clause 1 control: a non-equip Spell in the GY refuses (the GY holds 2571 Enemy Controller).
3. clause 3 measurement: equipped via the harness `preequip` link, it takes the Level of a Level 7 Warrior on the field.
4. clause 3 control: the same board with a Level 7 FIEND refuses.

**The red, and where it actually was.** Clause 3 first ran RED with `can_activate: false`, and the cause was the FIXTURE,
not the handler: the target cell placed 3618 Evil HERO Vicious Claws, which is a Fiend (type_id 3, race bits 3) at Level 7.
The predicate requires race 15, so it correctly found no target. The fix was the board (2561 Elemental HERO Neos, a
Level 7 Warrior by its own row) plus cell 4, which keeps the Fiend in the fixture as the control that proves the predicate
reads the race. This is the same lesson as the 3705 prop: the race is the field that goes wrong, so every clause that
names a race gets a cell on each side of it.

**Named gaps, written where the next person meets them** (each is also a comment at the code):
- clause 2's search target, "Cursed Copycat Noble Arms", is in no card table in this tree. It goes on the never-built
  list next to Clock Tower Prison, Dark City at Midnight and the two field spells.
- the NAME half of clause 3 is not written yet, and the mechanism does exist: `CustomDuelOps.name_matches` honours
  `state["name_ov"]`, a turn-scoped per-zone-index override that 3214 Prisma already writes, so every name-based lookup
  would see the new name. What is missing is a route that makes the rename observable to a cell. (Corrected 2026-12-08:
  the row first landed saying the engine had no name-override mechanism at all, which was wrong.)
- the Tuner restriction in clause 3 has no property to read: this engine has no Tuner flag.

**Passcode.** Checked against THIS TREE's tables only (`/tmp/pckdata/common/db/cards.json` plus
`assets/cards/extra_cards.json`). The shipping tree is not visible from this lane, so the merge-time passcode check
there is OWED and is not closed by a local PASS.

**Rule, from the third race bug in one night (Main, 19:17).** When a cell's target predicate names a race, a type, a
count or a category, the cell asserts the ROW's own value for it before it asserts the effect. 3625's class bits, 3705's
prop and 3701's clause-3 target were all this same field, and each time a wrong row made a working card look broken. A
cheap first cell reads the row back (`scan_race`, the prop decode, or a field assertion on the placed card); the effect
cell comes after it.

## 17. 3706 Hero of the Ashened City: the buildable half, and two named gaps that are both missing cards (2026-12-08)

**Row.** id 3706 from the ship lane, index 1897 (the lone hole below 1898-1901). Passcode 30676200, DARK Level 7 Pyro
2600/2100, type_id 4. prop 1313212626, built from the row's own fields: class 1, race 4, level 7, attribute 2. The
attribute code was read off two landed rows rather than assumed (LIGHT = 1 on 3701, DARK = 2 on 3618), and the formula was
re-checked by recomputing 3701's prop from its own fields and getting 687151224 back. Art `ad_30676200.webp`.

**What is built.** Clause 2's destruction half: "target 1 Pyro monster on the field; destroy it". Pyro is race 4 in this
engine's own numbering (custom_duel_ops.gd line 860), read from the prop's ctype, not from type_id alone. Both sides of
the field are candidates and the card may target itself, which the printed text allows.

**Cells** (`game/tests/duel_harness/hero97_ashened.json`):
1. measurement: 3706 with 2763 Hino-Kagu-Tsuchi (Pyro, 2800) and 3618 (Fiend, 2500) on the field. The chooser prefers the
   higher ATK, so the Pyro dies, 3706 stays and the Fiend is untouched. RED before the handler (`can_activate: false`, and
   the two board claims read against the refused board), GREEN after.
2. control: 3706 with the Fiend only. The Fiend is never offered, so the card targets itself - the only legal Pyro on that
   board. RED before, GREEN after.

**Two named gaps, both of them missing cards rather than missing code:**
- clause 1 needs "Obsidim, the Ashened City" in the Field Zone. Searched by name across `assets/cards/extra_cards.json`:
  zero rows. `can_special_summon` refuses and says why, so the clause cannot read as working.
- clause 2's "then, if you destroyed 'Veidos the Eruption Dragon of Extinction' by this effect, you can place 1 'Obsidim'
  from your Deck face-up in your Field Zone" needs both of those cards. Also zero rows.
Both belong on the never-built list with Clock Tower Prison, Dark City at Midnight, the two field spells and Cursed Copycat
Noble Arms. The card ships on the clause a harness can drive, and this is the second row where the printed Quick Effect is
offered as a Main Phase ignition (3258, 3210) - the Quick timing stays a lane-wide named gap.

**Passcode.** Checked against THIS TREE's tables only. The shipping tree is not visible from this lane, so the merge-time
passcode check there is OWED and is not closed by a local PASS.

**Measured at the row's commit:** prop_gate PASS rows=863 monsters=545 non_monsters=318 failures=0; whole-pool
ctype != type_id 0 rows; pool gate PASS pool=1977 reachable=1971 expected=1971; 69 free index values under 0x7fe.

## 18. 3707 Masked HERO Fountain: the hand Special Summon, and a control that cannot discriminate before the change (2026-12-08)

**Row.** id 3707 from the ship lane, index 1902. Passcode 66206748, WATER Level 4 Warrior 1000/1400, type_id 15.
prop 1760872588 from the row's own fields: class 1, race 15, level 4, attribute 3 (WATER). The attribute code was
measured off 39 landed WATER rows rather than assumed, and both earlier rows' props were re-derived before the formula
was used again. Art `ad_66206748.webp`.

**What is built.** Clause 1: "You can reveal this card in your hand; Special Summon 1 'HERO' monster from your hand in
Defense Position." "HERO" resolves through `CustomDuelOps.HERO_IDS`, the curated list `name_matches` already answers for
the bare string "hero", so cards whose printed names merely contain the letters (2646 Skyscraper 2 - Hero City, 3108 A
Hero Emerges) are not offered. The reveal is not a state this engine carries, so it is a no-op; the summon is the effect.

**Cells** (`game/tests/duel_harness/hero97_fountain.json`):
1. measurement: 3707 and 2561 Elemental HERO Neos in the hand, empty field. Neos arrives in zone 0 AND the cell asserts
   `p0.atkpos.0` is false, because "in Defense Position" is a separate claim from "a monster arrived".
2. control: same hand size, but the other monster is 2815 Molten Behemoth, a Pyro with no HERO name, and the activation
   must be refused.

**The honest part about the control.** With the handler stashed, the measurement cell is RED and the control cell is
GREEN: without a handler every activation is refused, so the control cannot discriminate on the unpatched tree. It
discriminates against a HANDLER whose filter accepts any monster, which is the defect it exists to catch, and it is the
first cell in this lane whose red-before comes from the measurement side alone.

**Hand counts.** The harness fills the rest of a declared hand with filler cards (2521/2522), so these cells assert
membership by id (`p0.hand.has:<id>`) rather than `p0.hand.count`. The first draft asserted counts and read 6 where it
expected 2 - the cells were right and the expectations were wrong.

**Named gap.** Clause 2, "If this card is sent to the GY by card effect, or to activate a card effect: You can Set 1
'Mask Change' from your Deck or GY", needs Mask Change, which is in no table in this tree. It goes on the never-built
list. (The same absence is why 3625 Masked HERO Dian cannot be Mask Change'd in.)

**Open question for the HERO_IDS table, not fixed here.** 3707 is not in `CustomDuelOps.HERO_IDS`, and neither are the
Evil HERO rows this lane landed (3705 Evil HERO Infernal Gainer). A card that searches "HERO" will therefore not find
them. That is a shared constant read by every HERO search in the tree, so it is not this lane's to widen mid-row; it is
reported with the count instead.

**Measured at the row's commit:** prop_gate PASS rows=864 monsters=546 non_monsters=318 failures=0; whole-pool
ctype != type_id 0 rows; pool gate PASS pool=1978 reachable=1972 expected=1972; 68 free index values under 0x7fe.

**Passcode.** Checked against THIS TREE's tables only. The merge-time check against the shipping tree is the ship lane's
and remains OWED.

## 19. 3708 Heroic Challenger - Thousand Blades: three claims, two named gaps, one absent mechanism (2026-12-08)

**Row.** id 3708 from the ship lane, index 1903. Passcode 1833916, EARTH Level 4 Warrior 1300/1100, type_id 15.
prop 2834629742 from the row's own fields (class 1, race 15, level 4, attribute 5 = EARTH, measured off landed EARTH
rows). The three earlier rows' props were re-derived from their own fields before the formula was used again. Art
`ad_1833916.webp`.

**Built.** Clause 1: discard 1 "Heroic" card, Special Summon 1 "Heroic" monster from the Deck, and change this card to
Defense Position. "Heroic" is the archetype test `name_matches(..., "heroic")`, which covers the family's monsters and its
Spell/Trap rows. The printed "if this card is in Attack Position" is checked rather than assumed.

**Cells** (`game/tests/duel_harness/hero97_thousand_blades.json`), three separate claims because they fail separately:
the Heroic card leaves the hand for the GY, the Heroic monster arrives from the Deck, and this card is no longer in
Attack Position. RED before the handler on all four assertions, GREEN after. The control holds the same board with 2815
Molten Behemoth in the hand and must stay refused.

**Two named gaps at the code, and one of them is a mechanism that does not exist:**
- the printed restriction, "you cannot Special Summon monsters for the rest of this turn, except 'Heroic' monsters", is
  NOT written. There is no player-level Special Summon lock flag in this engine for anything to read, and a flag nobody
  honours is worse than a named gap because it looks like the restriction works. See section 20.
- the discard and the Deck pick are first-match, not player choices: a choice prompt is a harness capability this lane
  does not have yet.
- clause 2, "when you take damage while this card is in your GY", is not written: there is no damage-taken trigger in
  this tree, only `adjust_battle_damage_taken`, which changes an amount instead of announcing that damage happened.

**Measured at the row's commit:** prop_gate PASS rows=865 monsters=547 non_monsters=318 failures=0; whole-pool
ctype != type_id 0 rows; pool gate PASS pool=1979 reachable=1973 expected=1973; 67 free index values under 0x7fe.

**Passcode.** Checked against THIS TREE's tables only. The merge-time check against the shipping tree is the ship lane's
and remains OWED.

## 20. MISSING MECHANISMS: the third list, and why some cards cannot work however well they are written (2026-12-08)

A card blocked by a missing mechanism is not a card nobody implemented. This list is separate from the never-built list
(which is about cards named in a clause that do not exist) because the fix is different: a mechanism, not a card.

1. **No Special Summon lock flag.** Would live in `custom_duel_ops.gd` beside `special_summon_from_pile`, which checks a
   card's own conditions and no player-level lock. Blocks 3708 clause 1's restriction. Text count: 13 cards in the pool
   say "cannot Special Summon" (a grep, so it is an upper bound - some of those cards may enforce their lock another way
   and the count must be re-run before it is quoted to the user).
2. **No damage-taken trigger.** Would live beside `on_battle_damage` in `custom_effects_monsters_2.gd`; the only damage
   hook is `adjust_battle_damage_taken`, a modifier rather than an announcement. Blocks 3708 clause 2. Text count: 2.
3. **No route to make a name override observable to a cell.** `name_ov` exists and `name_matches` honours it, so the
   mechanism is there and the gap is in the harness. Blocks 3701 clause 3's name half.
4. **No activate-shaped route for an on_destroyed trigger.** Named by Main, not yet verified by this lane.
