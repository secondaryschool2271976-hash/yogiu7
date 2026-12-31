class_name ExtraCardEffects
extends RefCounted
## Efectos continuos, modificadores dinamicos de ATK/DEF, auras de campo, robo extra de
## Spirit of the Pot of Greed y soporte de invocacion ritual para las cartas de expansion
## (extra_cards.json >= 2500) tanto en el motor compartido Yugi/Kaiba (DuelMem) como en el
## motor nativo de Joey (JoeyMem).

const EXODIA_IDS := [0x10, 0x11, 0x12, 0x13, 0x14, 2573, 2574, 2575, 2657, 2660, 2674]
const AMAZONESS_IDS := [2907, 2940, 2945, 2968, 2981]
const GRAVEKEEPER_IDS := [2820, 2822, 2823, 2826, 2848, 2855, 2857, 2890, 2891]
const HERO_IDS := [2555, 2556, 2557, 2558, 2559, 2560, 2561, 2562, 2563, 2564, 2565, 2566, 2567, 2568, 2569, 2570, 3145, 3146, 3147, 3148, 3149, 3150, 3151, 3152, 3153, 3154, 3157, 3158, 3159, 3166, 3174, 3175, 3260, 3261, 3262, 3263, 3264, 3265, 3266, 3267, 3268, 3269, 3270, 3271, 3272, 3273, 3278]
const SACRED_BEAST_IDS := [2513, 2514, 2589, 2624, 2677]
const EXTRA_RITUAL_SPELLS := [2904, 3018, 3047, 3053, 3083, 3611]
const EXTRA_RITUAL_MONSTERS := [2526, 2966, 3046, 3071, 3084, 3129]
const EXTRA_FUSION_RECIPES := {
	2513: [2677, 2589, 2624], # Armityle the Chaos Phantasm (Uria + Hamon + Raviel)
	2514: [2677, 2589, 2624], # Armityle the Chaos Phantasm - Phantom of Fury
	2519: [0, 0, 0], # Blue-Eyes Ultimate Dragon, the God-Surpassing Servant
	2538: [2531, 2531, 2531], # Cyber End Dragon (3x Cyber Dragon)
	2540: [2531, 2531], # Cyber Twin Dragon (2x Cyber Dragon)
	2545: [34, 808], # Dark Paladin (Dark Magician + Buster Blader)
	2552: [3129, 379], # Dragon Master Knight (Black Luster Soldier + Blue-Eyes Ultimate Dragon)
	3233: [SPEC_YUBEL, SPEC_EFFECT], # Yubel - The Loving Defender Forever: "1 Yubel monster + 1+ Effect Monsters on the field"
	3258: [SPEC_DESTINY_HERO, SPEC_DARK_EFFECT], # Destiny HERO - Dangerous: 1 "Destiny HERO" monster + 1 DARK Effect Monster
	3687: [SPEC_DESTINY_HERO_LV5, SPEC_DESTINY_HERO_LV5], # Destiny HERO - Dreadnought Master: 2 Level 5 or higher "Destiny HERO" monsters
	3688: [SPEC_DESTINY_HERO_FUSION, SPEC_DESTINY_HERO], # Destiny HERO - Dusktopia: 1 "Destiny HERO" Fusion Monster + 1 "Destiny HERO" monster
	3278: [SPEC_MASKED_HERO, SPEC_MASKED_HERO], # Contrast HERO Chaos (c23204029): 2 "Masked HERO" monsters
	# - the engine fixes the material count before the player selects (duel_port_k _k_fusion_swap_material), so the
	# MINIMUM recipe ships: exactly two materials. The card's own text allows more and the burn reads the real count.
	3220: [2561, 9040], # Elemental HERO Shining Neos Wingman (c56733747): "Elemental HERO Neos" + 1 "Wingman" Fusion Monster
	2559: [2555, 2557], # Elemental HERO Flame Wingman (Avian + Burstinatrix)
	2560: [9001, 9003], # Elemental HERO Flame Wingman - Infernal Rage (2 "Elemental HERO" with different Attributes)
	2564: [2561, 9002], # Elemental HERO Neos Knight (Neos + 1 Warrior)
	3150: [2570, 3149], # Elemental HERO Wildedge (Wildheart + Bladedge)
	3151: [2566, 3149], # Elemental HERO Plasma Vice (Sparkman + Bladedge)
	3145: [2557, 2556], # Elemental HERO Steam Healer (Burstinatrix + Bubbleman)
	3146: [2556, 2558], # Elemental HERO Mudballman (Bubbleman + Clayman)
	3147: [2556, 2555], # Elemental HERO Mariner (Bubbleman + Avian)
	3148: [2555, 2557], # Elemental HERO Phoenix Enforcer (Avian + Burstinatrix)
	2565: [2559, 2566], # Elemental HERO Shining Flare Wingman (Flame Wingman + Sparkman)
	2567: [2555, 2566, 2556], # Elemental HERO Tempest (Avian + Sparkman + Bubbleman)
	2568: [2566, 2558], # Elemental HERO Thunder Giant (Sparkman + Clayman)
	2569: [9001, 9003], # Elemental HERO Thunder Giant - Voltic Thunder (2 "Elemental HERO" with different Attributes)
	2620: [0, 0, 0], # Neo Blue-Eyes Ultimate Dragon (3x Blue-Eyes White Dragon)
	2687: [2686, 2690], # XY-Dragon Cannon (X-Head Cannon + Y-Dragon Head)
	2688: [2686, 2690, 2692], # XYZ-Dragon Cannon (X + Y + Z)
	2689: [2686, 2692], # XZ-Tank Cannon (X + Z)
	2691: [2690, 2692], # YZ-Tank Dragon (Y + Z)
	2694: [21, 81], # Black Skull Dragon (Summoned Skull + Red-Eyes B. Dragon)
	216: [21, 81], # B. Skull Dragon (base game): also lists a Red-Eyes as material, so Red-Eyes Fusion (3176) must reach it
	2741: [2764, 2758], # Ryu Senshi (Warrior Dai Grepher + Spirit Ryu)
	2757: [2782, 2710], # Fiend Skull Dragon (Cave Dragon + Lesser Fiend)
	2772: [2742, 2731], # Dark Balter the Terrible (Possessed Dark Soul + Frontier Wiseman)
	2881: [2651, 2854], # Reaper on the Nightmare (Spirit Reaper + Nightmare Horse)
	3000: [34, 14], # Dark Flare Knight (Dark Magician + Flame Swordsman)
	# Recipes from the official scripts (ygopro-scripts), previously missing.
	2506: [34, 9004], # Amulet Dragon (c75380687): "Dark Magician" + 1 Dragon
	2542: [759, 9004], # Dark Magician Girl the Dragon Knight (c43892408): "Dark Magician Girl" + 1 Dragon
	2546: [34, 9007], # Dark Paladin - Wave-Motion (c53038955): "Dark Magician" + 1 Level 7 or higher monster
	2554: [9010, 9009], # Egyptian God Slime (c42166000): 1 Aqua + 1 Level 10 WATER (narrow one first)
	2614: [730, 9008], # Millennium-Eyes Restrict (c41578483): "Relinquished" + 1 Effect Monster
	3179: [2999, 3177, 3178], # Ojama King: "Ojama Green" + "Ojama Yellow" + "Ojama Black"
	3180: [9011, 9011], # Ojama Knight: 1 "Ojama" monster + 1 "Ojama" monster
	2539: [9006, 9006, 9006], # Cyber End Dragon the Decisive Strike Dragon (c30275298): 3 Machines with 2100+ ATK
	# Elemental HERO batch (internal 3260-3273).
	3260: [9001, 9043], # Elemental HERO Absolute Zero: 1 "HERO" monster + 1 WATER monster
	3262: [2561, 9045], # Elemental HERO Brave Neos: "Elemental HERO Neos" + 1 Level 4 or lower Effect Monster
	3263: [9001, 9001, 9001], # Elemental HERO Core: 3 "Elemental HERO" monsters
	3267: [9001, 9044], # Elemental HERO Gaia: 1 "Elemental HERO" monster + 1 EARTH monster
	3250: [9001, 9047], # Elemental HERO Great Tornado: 1 "Elemental HERO" monster + 1 WIND monster
	# Specific-pair Elemental HERO Fusions that had no recipe at all (census: 16 with no route).
	2563: [2561, 3230], # Elemental HERO Neos Kluger: "Elemental HERO Neos" + "Yubel"
	3182: [SPEC_HERO, SPEC_HERO_DIFF_ATTR], # Elemental HERO Sunrise: "2 \"HERO\" monsters with different Attributes"
	# 9001 = any HERO, 9003 = a HERO whose Attribute differs from the first material's - the same pair 2560 and
	# 2569 use for "2 Elemental HERO with different Attributes", so the condition is enforced by _spec_ok, not dropped.
	3184: [2566, 3175], # Elemental HERO Darkbright: Sparkman + Necroshade
	3188: [2558, 2557], # Elemental HERO Rampart Blaster: Clayman + Burstinatrix
	3202: [3152, 3153], # Elemental HERO Inferno: Heat + Lady Heat
	3251: [SPEC_HERO, SPEC_WARRIOR], # Elemental HERO Clay Guardian: "1 \"Elemental HERO\" monster + 1 Warrior monster"
	# 9001 is the repo's existing token for the Elemental HERO slot (3250 and 3267 use it the same way) and 9002 is
	# any Warrior, so the pair is the printed line; 9001 is looser than "Elemental HERO" and that looseness is the
	# table's existing reading, not a new one introduced here.
	3203: [3158, 3154], # Elemental HERO Terra Firma: Ocean + Woodsman
	3205: [2570, 2555], # Elemental HERO Wild Wingman: Wildheart + Avian
	3216: [3148, 2566], # Elemental HERO Shining Phoenix Enforcer: Phoenix Enforcer + Sparkman
	3235: [2570, 3175], # Elemental HERO Necroid Shaman: Wildheart + Necroshade
	# 3653 and 3666 print the same pairs 2559 and 2568 already carry, and until now they had no row in any of the four
	# tables, so a player holding both printed materials with Polymerization was offered no target at all. Measured
	# 2026-12-09: FR-3653B and FR-3666B opened no list window and left the first material on the field (PUMP GAP).
	3653: [2555, 2557], # Evil HERO Inferno Wing: "Elemental HERO Avian" + "Elemental HERO Burstinatrix"
	3666: [2566, 2558], # Evil HERO Lightning Golem: "Elemental HERO Sparkman" + "Elemental HERO Clayman"
	# Elemental HERO Flame Wingman (3280) had no row in any of the four tables, so a player holding the printed
	# materials with Polymerization was offered no target at all. Measured 2026-12-11: the list window never offered
	# 3280 and the first material stayed on the field.
	3280: [2555, 2557], # Elemental HERO Flame Wingman: "Elemental HERO Avian" + "Elemental HERO Burstinatrix"
	# 3281 FAVORITE HERO Shining Flare Wingman prints "1 Fusion Monster + 1 face-up monster on the field" - NOT the
	# Flame Wingman + Sparkman pair this row names. The row is a NARROWED instance of the printed requirement and it is
	# also LOOSER in one direction: 2566 can come from the HAND here, while the text says the second material is face-up
	# ON THE FIELD. Named, not fixed (2026-12-12): the mechanism to express it already exists - spec_match receives
	# `on_field` and uses it for 2561 Neos - so the shape is a token for "a Fusion Monster" plus a token that returns 0
	# when `on_field` is false, with the row becoming [SPEC_FUSION, SPEC_ANY_FIELD]. Until then, a 3281 summoned from any
	# pair other than 3280 + 2566 is unsummonable, and a 3281 summoned with 2566 from the hand is doing something the
	# printed text does not allow.
	3281: [3280, 2566], # Favorite HERO Shining Flare Wingman (row narrowed; see the note above)
	3213: [SPEC_HERO, SPEC_FIRE], # Elemental HERO Nova Master: "1 \"Elemental HERO\" monster + 1 FIRE monster"
	# 3200 and 3204 are the DARK and LIGHT members of the same printed shape 3213 (FIRE), 3250 (WIND), 3267 (EARTH)
	# and 3260 (WATER) already have rows for. Both were unsummonable by any route: no row in EXTRA_FUSION_RECIPES,
	# EXTRA_FUSION_N, the contact table or the engine's native tables. 3204 needed only the row because SPEC_LIGHT
	# existed; 3200 needed SPEC_DARK, because SPEC_DARK_EFFECT refuses a Normal DARK monster and the card does not.
	3200: [SPEC_HERO, SPEC_DARK], # Elemental HERO Escuridao: "1 \"Elemental HERO\" monster + 1 DARK monster"
	3204: [SPEC_HERO, SPEC_LIGHT], # Elemental HERO The Shining: "1 \"Elemental HERO\" monster + 1 LIGHT monster"
	3215: [SPEC_HERO_NORMAL, SPEC_HERO_NORMAL], # Elemental HERO Grandmerge: "2 \"HERO\" Normal Monsters"
	# 3183 Wake Up Your Elemental HERO is deliberately NOT here, and cannot be: it prints "1 \"Elemental HERO\"
	# Fusion Monster + 1+ Warrior monsters", which asks for a card CLASS (a Fusion Monster, where every token above is a
	# predicate over one card's name, race, attribute, level or effect flag) and a VARIABLE material count (1 or more
	# Warriors, where every row here is a fixed-length list and EXTRA_FUSION_N is fixed at 4 or 5). So no row can express
	# it and the card stays unsummonable on purpose. If a second card ever needs the same shape, the mechanism to build is
	# a per-card recipe function; it is not built for one card.
	# THE SIXTEEN-PICTURED-CARDS BATCH (lane/add16-fusion): the four Fusion Monsters in that batch whose printed materials
	# this table can express. 3950/3951 use SPEC_DARK_MAGICIAN and not a raw 34 because "Dark Magician" is a NAME carried
	# by three rows in the pool (34 yugi, 2034 kaiba, 1210 no campaign), and a raw id would refuse the two printings a
	# non-yugi mode deals. 2545 Dark Paladin above keeps its raw 34: that row predates the token and is not this batch's.
	# 3935 Phantom of Yubel is deliberately NOT here: it prints a contact-style summon (shuffle the materials into the Deck)
	# that this table does not model. 3944 Arcana Knight Joker WAS excluded on the finding that its three materials were
	# absent from both card tables. The user approved adding them and integration supplied the rows on 6ecccb9a as 3947
	# Queen's Knight, 3948 Jack's Knight and 3949 King's Knight, so the card has its printed row again. Three materials is
	# the native flow's own limit (it handles at most 3 slots), so no EXTRA_FUSION_N entry is needed.
	3950: [SPEC_DARK_MAGICIAN, SPEC_DRAGON], # Dark Magician the Dragon Knight: "Dark Magician" + 1 Dragon monster
	3951: [SPEC_DARK_MAGICIAN, SPEC_WARRIOR], # Dark Cavalry: "Dark Magician" + 1 Warrior monster
	3934: [SPEC_DARK_MAGICIAN_OR_GIRL, SPEC_SPELLCASTER], # The Dark Magicians: "Dark Magician" or "Dark Magician Girl" + 1 Spellcaster monster
	3944: [3947, 3948, 3949], # Arcana Knight Joker: "Queen's Knight" + "Jack's Knight" + "King's Knight", the three named materials and nothing else
	# RAINBOW NEOS (3310), 2026-12-15. Its printed material is "1 'Ultimate Crystal' monster" and until this row the
	# pool had no such card at all: a text scan of assets/cards/extra_cards.json for "Ultimate Crystal" returned
	# exactly one row, 3310's own description. So the card could not be Fusion Summoned by any route, and adding the
	# material rows alone would not have changed that - it needs this row as well. SPEC_ULTIMATE_CRYSTAL is the
	# archetype, not a raw id, because 3310 prints the archetype name and BOTH Main Deck members are legal materials.
	3310: [2561, SPEC_ULTIMATE_CRYSTAL], # Rainbow Neos: "Elemental HERO Neos" + 1 "Ultimate Crystal" monster
	# THE EARTHBOUND SERVANT FUSIONS (2026-12-15). Unlike 3310 these needed no material hunt: both printed materials are
	# archetype names and the batch that brought the fusions brought their materials too. Geo Gremlina is
	# "1 'Earthbound' monster + 1 DARK monster" and every DARK monster in the pool fills the second slot; Geo Kraken is
	# "2 'Earthbound' monsters" and two copies of Chacu Challhua satisfy it. Neither row is here for a card the pool lacks.
	3985: [SPEC_EARTHBOUND, SPEC_DARK], # Earthbound Servant Geo Gremlina: 1 "Earthbound" monster + 1 DARK monster
	3986: [SPEC_EARTHBOUND, SPEC_EARTHBOUND], # Earthbound Servant Geo Kraken: 2 "Earthbound" monsters
}

## Fusions with 4 or more materials. The native engine handles at most 3 slots, so the native flow is offered the
## first 3 (see fusion_materials) and the rest are paid by CustomFusionN when the monster is summoned.
const EXTRA_FUSION_N := {
	2580: [9004, 9004, 9004, 9004, 9004], # Five-Headed Dragon (c99267150): 5 Dragon monsters
	2660: [9005, 9005, 9005, 9005, 9005], # The Unstoppable Exodia Incarnate (c83257450): 5 "Forbidden One" monsters
	3266: [2555, 2557, 2558, 2556], # Elemental HERO Electrum: Avian + Burstinatrix + Clayman + Bubbleman
	3265: [9041, 9042, 9001, 9046, 9046], # Elemental HERO Divine Neos: any 5, with at least 1 "Neos"/"Neo Space", 1 "Neo-Spacian" and 1 "HERO"
}
const SPEC_DRAGON := 9004
const SPEC_FORBIDDEN_ONE := 9005
const SPEC_MACHINE_2100 := 9006
const SPEC_LEVEL7 := 9007
const SPEC_EFFECT := 9008
## 9040 = any "Wingman" Fusion Monster (Flame Wingman 2559, Flame Wingman - Infernal Rage 2560, Shining Flare Wingman 2565).
const SPEC_WINGMAN := 9040
const WINGMAN_IDS := [2559, 2560, 2565]
const SPEC_AQUA := 9009
const SPEC_WATER_LV10 := 9010
const SPEC_OJAMA := 9011
## "Yubel" as a NAME (3230 Yubel, 3231 Terror Incarnate, 3234 The Ultimate Nightmare; both of the latter print
## "This card's name becomes 'Yubel'"). 3232 Spirit of Yubel and 3233 are NOT "Yubel" by name.
const SPEC_YUBEL := 9012
## 9064 = any Fiend monster with 0 ATK and 0 DEF. Phantom of Yubel (4016) prints "1 'Yubel' monster + 1 Fiend monster
## with 0 ATK/DEF". The same property test is already written inline for Gruesome Grave Squirmer (3936) at
## custom_effects_monsters_2.gd:3568-3579 (race 3, both printed stats 0); this arm is that test as a spec so a recipe
## can name it. Race is prop bits 20-24 (3 = Fiend), ATK bits 9-17 and DEF bits 0-8, both x10 - the same reads
## SPEC_MACHINE_2100 and SPEC_WATER_LV10 use.
const SPEC_FIEND_ZERO := 9064
## "Cannot be used as Fusion Material" - a card's own printed material restriction (4016 Phantom of Yubel). Enforced in
## spec_match because that is the ONE matcher both fusion primitives read: custom_fusion_extra.match_spec calls it
## directly, and custom_effects_traps._ef_spec_hit answers from it too. 0 is this function's "does not match".
const NO_FUSION_MATERIAL_IDS := [4016]
const OJAMA_MONSTER_IDS := [2999, 3177, 3178, 3179, 3180]

## Materiales genericos de las recetas de fusion (ids falsos, no son cartas):
## 9001 = cualquier "Elemental HERO"; 9002 = cualquier monstruo Guerrero; 9003 = "Elemental HERO" con Atributo
## distinto del primer material. Ademas "Elemental HERO Neos" (2561) acepta a Neos Alius cuando esta en el campo
## (su nombre pasa a ser Neos mientras esta en el campo, no en la mano).
const SPEC_HERO := 9001
const SPEC_WARRIOR := 9002
const SPEC_HERO_DIFF_ATTR := 9003
## Elemental HERO batch specs.
const SPEC_WATER := 9043
const SPEC_EARTH := 9044
const SPEC_WIND := 9047
const SPEC_LV4_EFFECT := 9045
const SPEC_NEOS := 9041
const SPEC_NEOSPACIAN := 9042
const SPEC_NEOS_POOL := 9046
## 9048 = any "Destiny HERO" monster; 9049 = any DARK Effect Monster (attribute 2, and the tree's own effect-monster
## flag). NARROW ON PURPOSE, and the only remaining place the flag is read that way: CustomDuelOps.is_effect_monster
## now answers the PRINTED rule (any monster that is not a Normal Monster, so Fusions and Rituals included) as of
## 2026-12-27, while this spec still reads class == 1, so a Fusion Monster whose flag reads 2 is not offered as a
## "DARK Effect Monster" in a RECIPE. Four recipes use these specs (2614, 3233, 3258, 3262); widening them changes
## what those four accept and is its own row, waiting on the effect-site convention above having settled.
const SPEC_DESTINY_HERO := 9048
const SPEC_DARK_EFFECT := 9049
## 9050 = any "Masked HERO" monster (the ids live on CustomDuelOps.MASKED_HERO_IDS, which the Mask Change
## lane already reads). Contrast HERO Chaos (3278) is "2 Masked HERO monsters".
const SPEC_MASKED_HERO := 9050
## 9051 = any "Destiny HERO" monster of Level 5 or higher. Dreadnought Master (3687) is "2 Level 5 or higher
## 'Destiny HERO' monsters", so the plain SPEC_DESTINY_HERO arm cannot stand in for it: that arm would let a
## Level 1 Disk Commander be a material. Level is prop bits 25-28, the same read SPEC_LV4_EFFECT uses.
const SPEC_DESTINY_HERO_LV5 := 9051
## 9052 = a "Destiny HERO" Fusion Monster (3688 Dusktopia's first material).
const SPEC_DESTINY_HERO_FUSION := 9052

## 9054 = any FIRE monster; 9055 = any LIGHT monster. Attribute is prop bits 29-31, the same read SPEC_WATER (3),
## SPEC_EARTH (5) and SPEC_WIND (6) use; those three plus these two are the six attributes the tree reports.
## 3213 Nova Master is "1 Elemental HERO monster + 1 FIRE monster", and before these two the enumeration stopped
## at three of six, so the FIRE slot had no token to name it with. 9052 and 9053 are left free: they belong to the
## Destiny HERO Fusion and Fiend Fusion tokens in a lane that has not merged here yet.
const SPEC_FIRE := 9054
const SPEC_LIGHT := 9055
## 9057 = any DARK monster: attribute 2 in prop bits 29-31, the same read SPEC_DARK_EFFECT makes WITHOUT its
## effect-monster flag. Escuridao (3200) prints "1 \"Elemental HERO\" monster + 1 DARK monster", so SPEC_DARK_EFFECT
## cannot stand in for it: that token refuses a Normal DARK monster, which the card admits. 9052 and 9053 stay free for
## the Destiny HERO Fusion and Fiend Fusion tokens the comment above reserves them for.
const SPEC_DARK := 9057
## 9056 = any Normal Monster in the "Elemental HERO" name space. 3215 Grandmerge is "2 HERO Normal Monsters", and a
## conjunction is already this table's style (SPEC_HERO_DIFF_ATTR is HERO membership AND a differing Attribute), so
## this is that shape and not a new one: HERO_IDS membership AND the tree's own normal-monster flag (prop bits 18-19
## == 0, the same read CustomDuelOps.is_normal_monster makes, which cannot be called here because it takes a field
## index and this predicate sees a raw id and its prop).
const SPEC_HERO_NORMAL := 9056

## THE SIXTEEN-PICTURED-CARDS BATCH (lane/add16-fusion). Four tokens, each a predicate over one card's name or race, the
## same shape as every token above. Numbered 9058-9061: 9057 is the highest in use and 9052/9053 are reserved above for
## the Destiny HERO Fusion and Fiend Fusion tokens another lane owns, so they are not mine to take.
## 9058 = "Dark Magician" by NAME. Three rows print that name - 34 (yugi), 2034 (kaiba), 1210 (no campaign) - so this is
## id-list membership and not a raw id: a raw 34 refuses the other two printings in a mode that deals them.
const SPEC_DARK_MAGICIAN := 9058
const DARK_MAGICIAN_IDS := [34, 2034, 1210]
## 9059 = "Dark Magician" or "Dark Magician Girl" (759): the first material 3934 The Dark Magicians prints, which is an
## OR inside one slot. The table's own style for that is a token whose predicate is the OR (SPEC_DARK_EFFECT is the same
## shape for attribute AND effect flag).
const SPEC_DARK_MAGICIAN_OR_GIRL := 9059
## 9060 = any Spellcaster monster: race 18 in prop bits 20-24, the read SPEC_WARRIOR makes at 15. The god-card stand-ins
## that carry race 18 (2523, 2578, 2601) are excluded on the same reasoning SPEC_WARRIOR excludes the Dragon and Warrior
## stand-ins: a stand-in race is not a recipe race.
const SPEC_SPELLCASTER := 9060
## 9061 = 81 Red-Eyes B. Dragon OR 1 Dragon Effect Monster, the second material 3952 prints. The OR is load-bearing in
## both directions: 81 is a NORMAL Dragon, so a bare race-1-plus-effect token would refuse the card the recipe names
## first, and SPEC_DRAGON alone would accept any Normal Dragon, which the card does not admit.
const SPEC_REDEYES_OR_DRAGON_EFFECT := 9061
const REDEYES_B_DRAGON_ID := 81

## 9062 = any "Ultimate Crystal" monster (2026-12-15). The archetype, not a raw id, because 3310 Rainbow Neos prints
## "1 'Ultimate Crystal' monster" and more than one card carries it: the two rows added beside this token carry the
## archetype condition in their own printed text, "(This card is always treated as an 'Ultimate Crystal' card.)".
## THE ARCHETYPE HAS FOUR MEMBERS in the OCG/TCG and only these two are in the pool: Rainbow Dragon (3979) and
## Rainbow Dark Dragon (3980), both Main Deck monsters that can be a Fusion Material from the hand. The other two,
## Rainbow Overdragon and Ultimate Crystal Rainbow Dragon Overdrive, are Fusion Monsters whose own summon routes do
## not exist in this tree; adding them would have created two more unsummonable cards, which is the defect this row
## exists to end, so they are deliberately absent and this list must not grow to include an id the pool lacks.
const SPEC_ULTIMATE_CRYSTAL := 9062
const ULTIMATE_CRYSTAL_IDS := [3979, 3980]

## 9063 = any "Earthbound" monster, by NAME (2026-12-15). Both Earthbound Servant fusions print the archetype, and the
## archetype is a name string: "Earthbound Immortal Chacu Challhua" 3981, "Earthbound Servant Geo Gremlina" 3985 and
## "Earthbound Servant Geo Kraken" 3986 all carry it. THREE members, and the list must stay in step with the pool: an id
## here that the pool lacks matches nothing, and an Earthbound card the pool gains without a line here is invisible to
## both fusions. Ultimate Earthbound Immortal 3989 is a TRAP and is correctly absent.
const SPEC_EARTHBOUND := 9063
const EARTHBOUND_IDS := [3981, 3985, 3986]

## GOD-CARD STAND-INS (2026-12-11). Ten pool rows carry a stand-in race because this engine has no spec token for the
## base table's Divine type at 24: 2500 Obelisk and 2505 Holactie are stored as Warrior (bits 15), 2501/2502 Ra and
## Slifer and their forms 2503/2504/2664 as Dragon (bits 1), and 2523 Brain Controller, 2578 Fiend Reflection of the
## Millennium and 2601 Maiden of the Millennium Moon as bits 18. The consequence is a rules bug a player can hit: a
## God card is accepted as a Dragon for 2580 Five-Headed Dragon and as a Warrior for 3251 Clay Guardian and 2564 Neos
## Knight. All ten are pack 7 and available in all three campaigns.
## THE EXCLUSION LIVES HERE, ON THE SPEC PATH ONLY, and that is the point: the duel's own ctype() is left untouched,
## so nothing else about the card changes - it still summons, still attacks, and still draws its own explicit
## card_shape and its divine frame (autoload/card_db.gd:436 and :443, neither of which reads the race). Moving the
## rows to type_id 24 was the alternative and it would repaint the three rows that carry divine:false.
## See game/tests/duel_harness/GOD_RACE_STANDINS.md for the three readers and the evidence.
const GOD_STANDIN_IDS := [2500, 2501, 2502, 2503, 2504, 2505, 2664, 2523, 2578, 2601]
## "Destiny HERO" monsters in the pool, read off extra_cards.json (names.eng starts with "Destiny HERO"),
## all sixteen rows and nothing else: 3209 Dreadnought Servant, 3258 Dangerous, 3613 Drilldark, 3622 Malicious,
## 3626 Captain Tenacious, 3627 Departed, 3628 Disk Commander, 3633 Fear Monger, 3641 Celestial, 3643 Dunker,
## 3683 Plasma, 3687 Dreadnought Master, 3688 Dusktopia, 3689 Defender, 3694 Dread Servant, 3916 Dreadmaster.
## The six added on 2026-12-08 were in the pool with that exact prefix and were missing from this list, so 3258
## Dangerous could not use any of them as its "1 Destiny HERO" material: the card read as implemented and did
## nothing. 3916 was the same hole again: the row landed at index 1939 / password 40591390 and the list still
## said fifteen, so every one of the six claims below read Dreadmaster as a non-Destiny-HERO.
##
## SIX CLAIMS READ THIS ONE LIST (enumerated 2026-12-09, one cell per claim):
##   1. extra_card_effects.gd:214 SPEC_DESTINY_HERO, a "1 Destiny HERO" fusion material (3258 Dangerous).
##   2. extra_card_effects.gd:216 SPEC_DESTINY_HERO_LV5, 3687 route (a) "2 Level 5 or higher Destiny HERO
##      monsters". Route (a) and route (b) are TWO SENTENCES: (b) is the tribute of a Dreadmaster, (a) is a
##      generic pair, and a Level 8 monster named Destiny HERO satisfies (a) on its face. Do not read the
##      tribute sentence as a constraint on (a); that mistake was made once already.
##   3. custom_effects_monsters_2.gd:1003 and 4. :1261, 3641 Celestial clause 2, the other Destiny HERO
##      banished from the GY (the same claim at the gate and at the resolve).
##   5. custom_effects_monsters_2.gd:2178, 3687 clause (c) Deck search, the "are Destiny HERO monsters" arm.
##   6. custom_effects_monsters_2.gd:4621 and :4626, 3687 clause 3, the field arm and the GY arm of one sum.
const DESTINY_HERO_IDS := [3209, 3258, 3613, 3622, 3626, 3627, 3628, 3633, 3641, 3643, 3683, 3687, 3688, 3689, 3694, 3916]
const NEOS_IDS := [2561, 2562, 3212, 3227]
const NEOSPACIAN_IDS := [3240, 3241, 3242, 3243, 3244, 3245, 3246]


## 1/0 si la carta `ix` cumple el material `spec`; -1 si `spec` es un id normal (lo resuelve el codigo original).
## `first_ix` es la carta ya elegida como primer material (0 si no hay).
static func spec_match(cards, ix: int, spec: int, on_field: bool, first_ix: int) -> int:
	var raw_id: int = cards.id_of(ix & 0xfff) & 0xffff
	var prop: int = cards.prop(ix & 0xfff)
	# A card that prints "Cannot be used as Fusion Material" never fills a slot, whatever the spec asks for.
	if raw_id in NO_FUSION_MATERIAL_IDS:
		return 0
	# A god-card stand-in is a stand-in RACE, not a material: its pool row carries whatever race/attribute/level the
	# engine could express for a Divine card it has no token for (GOD_STANDIN_IDS above), so every generic slot that
	# tests attribute, level, type or archetype accepts it as a real material. ONE site, above every branch. The four
	# per-branch tests this replaces (the SPEC_DRAGON..SPEC_WATER_LV10 range, SPEC_WARRIOR, SPEC_SPELLCASTER,
	# SPEC_REDEYES_OR_DRAGON_EFFECT) were this same rule scattered where someone had already been bitten, which left
	# the other generic slots - SPEC_HERO, SPEC_LV4_EFFECT, SPEC_DARK and the rest - open.
	# An explicit-id material is NOT affected: match_spec resolves a raw id itself and only a 0 from here refuses it,
	# while every spec token is 9001+ and no card id is, so the owner's by-design God fusion on explicit ids still runs.
	if spec >= 9000 and raw_id in GOD_STANDIN_IDS:
		return 0
	if spec == 2561:
		return 1 if raw_id == 2561 or (raw_id == 2562 and on_field) else 0
	if spec == SPEC_YUBEL:
		return 1 if raw_id in [3230, 3231, 3234] else 0
	if spec == SPEC_FIEND_ZERO:
		return 1 if ((prop >> 20) & 0x1f) == 3 and ((prop >> 9) & 0x1ff) == 0 and (prop & 0x1ff) == 0 else 0
	if spec == SPEC_OJAMA:
		return 1 if raw_id in OJAMA_MONSTER_IDS else 0
	if spec >= SPEC_DRAGON and spec <= SPEC_WATER_LV10:
		var t: int = (prop >> 20) & 0x1f
		if not (t > 0 and t < 0x15 or t == 0x18):
			return 0
		match spec:
			SPEC_DRAGON: return 1 if t == 1 else 0
			SPEC_FORBIDDEN_ONE:
				var nid: int = (raw_id - 2000) if (raw_id >= 2000 and raw_id < 2500) else raw_id
				return 1 if nid >= 0x10 and nid <= 0x14 else 0
			SPEC_MACHINE_2100: return 1 if t == 7 and ((prop >> 9) & 0x1ff) * 10 >= 2100 else 0
			SPEC_LEVEL7: return 1 if ((prop >> 25) & 0xf) >= 7 else 0
			## ASKS THE SAME READER THE CARD EFFECTS ASK (2026-12-27): CustomDuelOps.is_effect_card answers the printed
			## rule - any monster that is not a Normal Monster, minus the two named non-Effect Extra Deck cards - so this
			## arm and CustomDuelOps.is_effect_monster cannot drift apart again. MEASURED on
			## zz_spec_effect_3233_fusion.json: 3233 fuses with 2563 Neos Kluger (an Effect Fusion) as its effect-ness
			## material, and the Normal-monster control in yubel_3233_fuse.json E3 still refuses 2555 Avian.
			SPEC_EFFECT: return 1 if CustomDuelOps.is_effect_card(raw_id, prop) else 0
			SPEC_AQUA: return 1 if t == 14 else 0
			SPEC_WATER_LV10: return 1 if ((prop >> 29) & 7) == 3 and ((prop >> 25) & 0xf) == 10 else 0
	if spec == SPEC_WINGMAN:
		return 1 if raw_id in WINGMAN_IDS else 0
	if spec == SPEC_WATER:
		return 1 if ((prop >> 29) & 7) == 3 else 0
	if spec == SPEC_EARTH:
		return 1 if ((prop >> 29) & 7) == 5 else 0
	if spec == SPEC_WIND:
		return 1 if ((prop >> 29) & 7) == 6 else 0
	if spec == SPEC_LV4_EFFECT:
		# ASKS THE SHARED READER (2026-12-27), like SPEC_EFFECT and SPEC_DARK_EFFECT above it: class == 1 refused every
		# Ritual and Fusion monster below level 5, though the printed rule calls them Effect Monsters. MEASURED on
		# zz_3262_lv4_effect_spec.json - 2966 Paladin of White Dragon (a Level 4 RITUAL monster) fills Brave Neos's slot,
		# while 2555 Avian (Level 4, class 0) stays refused.
		# THE RACE TEST IS LOAD-BEARING HERE, not decoration: 146 of the pool's 360 non-monster rows carry a nonzero
		# class with level 0, and sources() walks the HAND for every slot, so without this test a Spell in hand would
		# fill a "Level 4 or lower Effect Monster" slot. SPEC_DARK_EFFECT is safe from that only by its attribute test.
		var t4: int = (prop >> 20) & 0x1f
		return 1 if (t4 > 0 and t4 < 0x15 or t4 == 0x18) and CustomDuelOps.is_effect_card(raw_id, prop) and ((prop >> 25) & 0xf) <= 4 else 0
	if spec == SPEC_NEOS:
		return 1 if raw_id in NEOS_IDS else 0
	if spec == SPEC_NEOSPACIAN:
		return 1 if raw_id in NEOSPACIAN_IDS else 0
	if spec == SPEC_NEOS_POOL:
		return 1 if raw_id in NEOS_IDS or raw_id in NEOSPACIAN_IDS or CustomDuelOps.is_hero_cid(raw_id) else 0
	if spec == SPEC_DESTINY_HERO:
		return 1 if raw_id in DESTINY_HERO_IDS else 0
	if spec == SPEC_DESTINY_HERO_LV5:
		return 1 if raw_id in DESTINY_HERO_IDS and ((prop >> 25) & 0xf) >= 5 else 0
	if spec == SPEC_DESTINY_HERO_FUSION:
		return 1 if raw_id in DESTINY_HERO_IDS and raw_id in CustomEffectsMonsters1.FUSION_MONSTER_IDS_M1 else 0
	if spec == SPEC_MASKED_HERO:
		return 1 if raw_id in CustomDuelOps.MASKED_HERO_IDS else 0
	if spec == SPEC_DARK_EFFECT:
		# ASKS THE SHARED READER (2026-12-27), like SPEC_EFFECT above it. class == 1 refused every Ritual and Fusion
		# monster, though the printed rule calls them Effect Monsters: is_effect_card answers "not a Normal Monster,
		# minus 2694 and 3129". MEASURED on zz_3258_dark_effect_spec.json - 3084 Dark Master - Zorc (a DARK RITUAL
		# monster) fills 3258's slot, while 2708 Opticlops (DARK, class 0) and 3129 (the named non-Effect exception)
		# stay refused.
		# THE RACE TEST IS NOT DECORATION: without it is_effect_card would accept every Spell and Trap card, whose prop
		# class bits also read 1/2/3 (146 of the pool's 360 non-monster rows carry a nonzero class and level 0, so
		# SPEC_LV4_EFFECT would take a Spell as a "Level 4 or lower Effect Monster"). The attribute test alone keeps
		# this spec safe today - no non-monster has a DARK attribute - but the test belongs here, not in a coincidence.
		var t_de: int = (prop >> 20) & 0x1f
		return 1 if (t_de > 0 and t_de < 0x15 or t_de == 0x18) and ((prop >> 29) & 7) == 2 and CustomDuelOps.is_effect_card(raw_id, prop) else 0
	if spec == SPEC_FIRE:
		return 1 if ((prop >> 29) & 7) == 4 else 0
	if spec == SPEC_LIGHT:
		return 1 if ((prop >> 29) & 7) == 1 else 0
	if spec == SPEC_DARK:
		return 1 if ((prop >> 29) & 7) == 2 else 0
	if spec == SPEC_HERO_NORMAL:
		return 1 if raw_id in HERO_IDS and ((prop >> 18) & 3) == 0 else 0
	if spec == SPEC_WARRIOR:
		return 1 if ((prop >> 20) & 0x1f) == 15 else 0
	if spec == SPEC_DARK_MAGICIAN:
		# 3950 Dark Magician the Dragon Knight's name becomes "Dark Magician" while on the field, so it satisfies this
		# token there. The qualifier is the card's: it does NOT satisfy it in the hand, which is why on_field is part of
		# the test rather than the id being added to the list. Its GY half is not expressible here (this predicate sees a
		# card and whether it is on the field, not which pile it sits in) and no fusion material is drawn from a GY anyway.
		return 1 if raw_id in DARK_MAGICIAN_IDS or (raw_id == 3950 and on_field) else 0
	if spec == SPEC_DARK_MAGICIAN_OR_GIRL:
		return 1 if raw_id in DARK_MAGICIAN_IDS or raw_id == 759 or (raw_id == 3950 and on_field) else 0
	if spec == SPEC_SPELLCASTER:
		return 1 if ((prop >> 20) & 0x1f) == 18 else 0
	if spec == SPEC_EARTHBOUND:
		return 1 if raw_id in EARTHBOUND_IDS else 0
	if spec == SPEC_ULTIMATE_CRYSTAL:
		return 1 if raw_id in ULTIMATE_CRYSTAL_IDS else 0
	if spec == SPEC_REDEYES_OR_DRAGON_EFFECT:
		if raw_id == REDEYES_B_DRAGON_ID:
			return 1
		return 1 if ((prop >> 20) & 0x1f) == 1 and ((prop >> 18) & 3) == 1 else 0
	if spec == SPEC_HERO or spec == SPEC_HERO_DIFF_ATTR:
		# "HERO" is every subtype, so this asks the one predicate. SPEC_HERO_NORMAL above stays narrow on purpose:
		# a normal HERO is a different question and it has no cell yet.
		if not CustomDuelOps.is_hero_cid(raw_id):
			return 0
		if spec == SPEC_HERO_DIFF_ATTR and first_ix != 0:
			return 1 if ((prop >> 29) & 7) != ((cards.prop(first_ix & 0xfff) >> 29) & 7) else 0
		return 1
	return -1


static var _in_avatar_calc := false


## Neo Space (3292): Neos itself, Neos Alius (treated as Neos while face up) and every Fusion Monster that lists Neos.
static func _neos_or_neos_fusion(raw_id: int) -> bool:
	if raw_id == 2561 or raw_id == 2562:
		return true
	if 2561 in fusion_materials(raw_id):
		return true
	if CustomEffectsMonsters2.CONTACT_FUSION_RECIPES.has(raw_id):
		for grp in CustomEffectsMonsters2.CONTACT_FUSION_RECIPES[raw_id]:
			if grp is Array and 2561 in grp:
				return true
	return false


static func fusion_materials(raw_id: int) -> Array[int]:
	var out: Array[int] = []
	if EXTRA_FUSION_N.has(raw_id):
		var n_list: Array = EXTRA_FUSION_N[raw_id]
		for k in 3:
			out.append(int(n_list[k]))
		return out
	if EXTRA_FUSION_RECIPES.has(raw_id):
		var raw_list: Variant = EXTRA_FUSION_RECIPES[raw_id]
		if raw_list is Array:
			for v: Variant in raw_list:
				out.append(int(v))
	return out


static func pot_of_greed_extra_draws_core(duel, activating_player: int) -> int:
	var m: DuelMem = duel.m
	if m.u8(DuelMem.pl(activating_player) + DuelMem.P_DECK_N) <= 2:
		return 0
	for pl in 2:
		for z in 5:
			var zone = DuelMem.zone(pl, z)
			var idx = m.u16(zone) & 0xfff
			if idx == 0:
				continue
			if (m.u16(zone + 6) & 3) == 2 and (m.u16(zone + 6) & 0x1000) == 0:
				if duel.cards.id_of(idx) == 3093:
					return 1
	return 0


static func pot_of_greed_extra_draws_joey(duel, activating_player: int) -> int:
	var m: JoeyMem = duel.m
	if m.u8(JoeyMem.pl(activating_player) + JoeyMem.P_DECK_N) <= 2:
		return 0
	for pl in 2:
		for z in 5:
			var zo = JoeyMem.zone(pl, z)
			var idx = m.u16(zo) & 0xfff
			if idx == 0:
				continue
			var fl = m.u16(zo + JoeyMem.Z_FLAGS)
			if (fl & 3) == 2 and (m.u8(zo + JoeyMem.Z_STATUS) & 0x20) == 0:
				var key = JoeyMem.ident(m.u32(zo))
				if (duel.f56b440(idx, key) & 0xffffffff) == 0 and duel.cards.id_of(idx) == 3093:
					return 1
	return 0


static func matches_ritual_monster_core(duel, card_index: int, ritual_id: int) -> bool:
	var idx = card_index & 0xfff
	if idx == 0 or ritual_id <= 0:
		return false
	return duel.cards.id_of(idx) == ritual_id or (duel.effect_card_id(idx) & 0xffff) == ritual_id


static func matches_ritual_monster_joey(duel, card_index: int, ritual_id: int) -> bool:
	var idx = card_index & 0xfff
	if idx == 0 or ritual_id <= 0:
		return false
	return duel.cards.id_of(idx) == ritual_id or (duel.effect_card_id(idx) & 0xffff) == ritual_id


static func _preferred_ritual_monsters(spell_raw_id: int) -> Array[int]:
	match spell_raw_id:
		2904:
			return [2966]
		3018:
			return [3046]
		3047:
			return [3071]
		3053:
			return [3084] # only DARK Ritual Monster in the card pool
		3083:
			return [3084]
		3611:
			return [2526] # Rebirth of Nephthys: only "Nephthys" Ritual Monster in the card pool
		_:
			return []


static func _is_ritual_monster_core(duel, idx: int) -> bool:
	if idx <= 0:
		return false
	var raw_id: int = duel.cards.id_of(idx)
	if raw_id in EXTRA_RITUAL_MONSTERS:
		return true
	var prop: int = duel.f401a20(idx)
	return ((prop >> 20) & 0x1f) < 0x15 and (duel.f541950(idx) & 0xffff) == 3


static func _is_ritual_monster_joey(duel, idx: int) -> bool:
	if idx <= 0:
		return false
	var raw_id: int = duel.cards.id_of(idx)
	if raw_id in EXTRA_RITUAL_MONSTERS:
		return true
	return (duel.f4025d0(idx) & 0xffff) < 0x15 and (duel.f402740(idx) & 0xffff) == 3


static func sync_ritual_table_core(duel, spell_index: int, player := -1) -> void:
	var idx = spell_index & 0xfff
	if idx == 0:
		return
	var raw_spell: int = duel.cards.id_of(idx)
	var m: DuelMem = duel.m
	var target_row = -1
	var r = 0
	while (m.u32(0x5aa9f0 + r * 4) & 0x3ffe000) != 0:
		if ((m.u32(0x5aa9f0 + r * 4) >> 13) & 0x1fff) == 0x2d0:
			target_row = r
			break
		r += 1
	if target_row < 0:
		return
	if raw_spell == 0x2d0:
		# Dark Magic Ritual names Magician of Black Chaos, which is card 721 (0x2d1) in this card table.
		# The row used to be written with 0x2cf (719), an id card_tables.index_of refuses with its 0xffff
		# sentinel, so the Spell activated, was spent, and summoned nothing. Measured 2026-12-08:
		# tests/duel_harness/ritual_dark_magic_720.json was RED on both cells before this line.
		m.set_u32(0x5aa9f0 + target_row * 4, (6 << 26) | (0x2d0 << 13) | 0x2d1)
		return
	if raw_spell not in EXTRA_RITUAL_SPELLS:
		_resolve_named_ritual_row(duel, idx, raw_spell, player)
		return
	var players: Array[int] = []
	if player >= 0:
		players.append(player & 1)
	else:
		var turn_p = m.u8(0xa1340f) & 1
		players.append(turn_p)
		players.append(1 - turn_p)
	var pref = _preferred_ritual_monsters(raw_spell)
	var chosen_id = 0
	var chosen_lv = 8
	var is_abyss: bool = raw_spell == 3053
	for pl in players:
		var a = DuelMem.pl(pl)
		var hand_n = m.u8(a + DuelMem.P_HAND_N)
		if is_abyss:
			# Contract with the Abyss no nombra monstruo: pide uno de OSCURIDAD. Con dos o mas en
			# la mano el jugador elige; el 3084 fijo de `pref` ya no manda (elegia en silencio).
			var darks: Array = []
			for di in hand_n:
				var d_idx: int = m.u16(a + DuelMem.P_HAND + di * 4) & 0xfff
				if _is_ritual_monster_core(duel, d_idx) and CustomDuelOps.monster_attr(duel, d_idx) == 2:
					darks.append(d_idx)
			if int(duel.get("ritual_choice_id")) != 0:
				var c_idx0: int = duel.cards.index_of(int(duel.ritual_choice_id))
				if c_idx0 > 0:
					chosen_id = int(duel.ritual_choice_id)
					chosen_lv = maxi(1, (duel.f401a20(c_idx0) >> 25) & 0xf)
			elif not darks.is_empty():
				# ONE LEGAL OPTION IS STILL HIS QUESTION (2026-12-20 00:02, general and not per-card): the single DARK
				# Ritual Monster in hand used to be taken with no window (darks.size() == 1 below this used to set
				# chosen_id directly). ask_pick draws the one-row list for a human seat; the automatic branch that
				# remains is only the one ask_pick declines for - a seat with no screen at all (replay, headless) -
				# and a CPU seat answers the pick itself, so the card still resolves there.
				if not bool(duel.get("ritual_choice_pending")):
					duel.ritual_choice_pending = true
					var labels0: Array = []
					var tokens0: Array = []
					for dk in darks:
						# THE ROW MUST NEVER BE BLANK. card_name() answers "" for any card whose data this tree does
						# not carry (it returns "?" from CardDB for an id it does not know), and the first time this
						# window was ever drawn - 2026-12-24, the 3053 cell - it printed declare_options [""]: one row,
						# no label, a player asked to pick a card they cannot see. display_name() is the localised
						# name the rest of the pickers use; the id is the last resort so a nameless card is at least
						# identifiable rather than invisible.
						var dk_id: int = duel.cards.id_of(dk)
						var dk_nm: String = CustomDuelOps.display_name(duel, dk_id)
						if dk_nm == "":
							dk_nm = CustomDuelOps.card_name(duel, dk_id)
						if dk_nm == "":
							dk_nm = "?? (%d)" % dk_id
						labels0.append(dk_nm)
						tokens0.append(dk_id)
					if not CustomDuelOps.ask_pick(duel, pl, CustomDuelOps.lang_text("عقد مع الهاوية", "Contrato con el Abismo", "Contract with the Abyss"), labels0, tokens0, func(v: int) -> void:
						duel.ritual_choice_id = int(v)
						duel.ritual_choice_pending = false
					):
						duel.ritual_choice_pending = false
						chosen_id = duel.cards.id_of(darks[0])
						chosen_lv = maxi(1, (duel.f401a20(darks[0]) >> 25) & 0xf)
			if chosen_id != 0:
				break
			continue
		for target_id in pref:
			for i in hand_n:
				var h_idx = m.u16(a + DuelMem.P_HAND + i * 4) & 0xfff
				if duel.cards.id_of(h_idx) == target_id:
					chosen_id = target_id
					chosen_lv = maxi(1, (duel.f401a20(h_idx) >> 25) & 0xf)
					break
			if chosen_id != 0:
				break
		if chosen_id != 0:
			break
	# La pareja ritual es la que nombra la carta, y solo esa. Si el monstruo nombrado no
	# esta en la mano, la fila se escribe igual con el nombrado: f56ac80 no lo encuentra y
	# la activacion se rechaza, que es lo que ya hace el par nativo (669 -> 363).
	# Antes se sustituia por cualquier monstruo ritual de la mano (o por pref[0]/3129
	# inventado), y la carta invocaba un monstruo que su texto no nombra.
	if chosen_id == 0:
		if pref.is_empty():
			return
		chosen_id = pref[0]
		var c_idx: int = duel.cards.index_of(chosen_id)
		chosen_lv = maxi(1, (duel.f401a20(c_idx) >> 25) & 0xf) if c_idx > 0 else 8
	m.set_u32(0x5aa9f0 + target_row * 4, ((chosen_lv & 0x3f) << 26) | (0x2d0 << 13) | (chosen_id & 0x1fff))


## La tabla ritual guarda UN id de monstruo por Magia. Una carta de Ritual nombra a su monstruo por
## NOMBRE, y la tabla puede tener mas de una carta con ese nombre: 669 "Black Luster Ritual" nombra
## "Black Luster Soldier" y hay dos, 363 (original) y 3129 (anadida). Con la fila apuntando siempre a
## 363, la 3129 no se podia invocar nunca y el jugador no recibia ningun aviso: pulsaba la Magia con la
## carta nueva en la mano y no pasaba nada. Estas funciones resuelven la fila a la carta que el jugador
## tiene en la mano y, cuando estan las dos, le preguntan cual quiere, que es la regla del resto del
## juego: elige el jugador.

static func _card_db_node():
	if Engine.get_main_loop() == null:
		return null
	var root = Engine.get_main_loop().get("root") as Node
	if root == null:
		return null
	var db = root.get_node_or_null("CardDB")
	if db == null or not db.has_method("by_id"):
		return null
	return db


static func _eng_name(card: Dictionary) -> String:
	# Por CardDB.text, no por la fila: hay filas del pack cuyo names.eng esta vacio y que solo
	# tienen nombre por el override de visualizacion (1250, 1251, 1257, 1258). Leido en crudo,
	# una carta ritual como 1257 no se encontraba a si misma en la busqueda por nombre y su Magia
	# de Ritual no la alcanzaba. El nombre que se compara es el que el jugador ve impreso.
	var db = _card_db_node()
	if db != null and db.has_method("text"):
		var shown := str(db.text(card, "names", "eng")).strip_edges()
		if shown != "":
			return shown
	var names: Variant = card.get("names", {})
	if names is Dictionary:
		return str((names as Dictionary).get("eng", "")).strip_edges()
	return ""


## Cartas de Ritual que comparten el NOMBRE de req_id (una sola si no hay colision).
static func ritual_name_ids(req_id: int) -> Array[int]:
	var out: Array[int] = []
	if req_id <= 0:
		return out
	var db = _card_db_node()
	if db == null:
		return out
	var base: Dictionary = db.by_id(req_id)
	if base.is_empty():
		return out
	var want := _eng_name(base)
	if want == "":
		return out
	for card: Dictionary in db.get("cards"):
		if str(card.get("category", "")) != "monster":
			continue
		if str(card.get("monster_kind", "")) != "ritual":
			continue
		if _eng_name(card) != want:
			continue
		out.append(int(card["internal_id"]))
	return out


## Fila ritual de esta Magia (la clave de la fila es el id de la carta), o -1.
static func _ritual_row_of(duel, spell_id: int) -> int:
	var m: DuelMem = duel.m
	var row := 0
	while (m.u32(0x5aa9f0 + row * 4) & 0x1fff) != 0:
		if ((m.u32(0x5aa9f0 + row * 4) >> 13) & 0x1fff) == spell_id:
			return row
		row += 1
	return -1


static func _hand_ids_of(duel, pl: int) -> Array[int]:
	var m: DuelMem = duel.m
	var a := DuelMem.pl(pl & 1)
	var out: Array[int] = []
	for i in m.u8(a + DuelMem.P_HAND_N):
		var idx: int = m.u16(a + DuelMem.P_HAND + i * 4) & 0xfff
		if idx != 0:
			out.append(duel.cards.id_of(idx))
	return out


static func _write_ritual_row(duel, row: int, spell_id: int, monster_id: int) -> void:
	var m: DuelMem = duel.m
	var lv := 8
	var db = _card_db_node()
	if db != null:
		var mr: Dictionary = db.by_id(monster_id)
		if not mr.is_empty():
			lv = maxi(1, int(mr.get("level", 8)))
	m.set_u32(0x5aa9f0 + row * 4, ((lv & 0x3f) << 26) | ((spell_id & 0x1fff) << 13) | (monster_id & 0x1fff))


## Resuelve la fila a la copia con ese nombre que el jugador tiene en la mano (la primera, en orden de
## mano). Sin copias en la mano la fila se queda como estaba y el motor no encuentra material.
static func _resolve_named_ritual_row(duel, spell_index: int, spell_id: int, player: int) -> void:
	var spell_key: int = duel.effect_card_id(spell_index) & 0xffff
	var row := _ritual_row_of(duel, spell_key)
	if row < 0:
		return
	var req_id: int = duel.m.u32(0x5aa9f0 + row * 4) & 0x1fff
	var group := ritual_name_ids(req_id)
	if group.size() < 2:
		return
	var pls: Array[int] = []
	if player >= 0:
		pls.append(player & 1)
	else:
		var turn_p: int = duel.m.u8(0xa1340f) & 1
		pls.append(turn_p)
		pls.append(1 - turn_p)
	for pl in pls:
		var cands: Array[int] = []
		for hid in _hand_ids_of(duel, pl):
			if hid in group:
				cands.append(hid)
		# La primera copia que el jugador tiene en la mano, en el orden de la mano. No se pregunta:
		# las dos copias son la MISMA carta (mismo nombre, mismo ATK/DEF, misma ilustracion), asi que
		# una ventana de eleccion solo ofrecia dos filas identicas. La fila apunta a la copia que sale
		# de la mano, y esa es la que llega al campo.
		if not cands.is_empty():
			_write_ritual_row(duel, row, spell_key, cands[0])
			return


static func sync_ritual_table_joey(duel, spell_index: int, player := -1) -> void:
	var idx = spell_index & 0xfff
	if idx == 0:
		return
	var raw_spell: int = duel.cards.id_of(idx)
	var m: JoeyMem = duel.m
	var target_row = -1
	var r = 0
	while (m.u32(0x5ed060 + r * 4) & 0x3ffe000) != 0:
		if ((m.u32(0x5ed060 + r * 4) >> 13) & 0x1fff) == 0x2d0:
			target_row = r
			break
		r += 1
	if target_row < 0:
		return
	if raw_spell == 0x2d0:
		# Same correction as the Core table above: 721 Magician of Black Chaos, not the refused id 719.
		m.set_u32(0x5ed060 + target_row * 4, (6 << 26) | (0x2d0 << 13) | 0x2d1)
		return
	if raw_spell not in EXTRA_RITUAL_SPELLS:
		return
	var players: Array[int] = []
	if player >= 0:
		players.append(player & 1)
	else:
		var turn_p = m.u8(JoeyMem.TURN) & 1
		players.append(turn_p)
		players.append(1 - turn_p)
	var pref = _preferred_ritual_monsters(raw_spell)
	var chosen_id = 0
	var chosen_lv = 8
	for pl in players:
		var a = JoeyMem.pl(pl)
		var hand_n = m.u8(a + JoeyMem.P_HAND_N)
		for target_id in pref:
			for i in hand_n:
				var h_idx = m.u16(a + JoeyMem.P_HAND + i * 4) & 0xfff
				if duel.cards.id_of(h_idx) == target_id:
					chosen_id = target_id
					chosen_lv = maxi(1, duel.f4026c0(h_idx) & 0xffff)
					break
			if chosen_id != 0:
				break
		if chosen_id == 0 and raw_spell == 3053:
			# Igual que en core: Contract with the Abyss pide un ritual de OSCURIDAD cualquiera.
			for i in hand_n:
				var h_dark: int = m.u16(a + JoeyMem.P_HAND + i * 4) & 0xfff
				if _is_ritual_monster_joey(duel, h_dark) and CustomDuelOps.monster_attr(duel, h_dark) == 2:
					chosen_id = duel.cards.id_of(h_dark)
					chosen_lv = maxi(1, duel.f4026c0(h_dark) & 0xffff)
					break
		if chosen_id != 0:
			break
	# Igual que en core: solo el monstruo que nombra la carta; si no esta en la mano la
	# activacion se rechaza en vez de sustituirlo por otro ritual de la mano.
	if chosen_id == 0:
		if pref.is_empty():
			return
		chosen_id = pref[0]
		var c_idx: int = duel.cards.index_of(chosen_id)
		chosen_lv = maxi(1, duel.f4026c0(c_idx) & 0xffff) if c_idx > 0 else 8
	m.set_u32(0x5ed060 + target_row * 4, ((chosen_lv & 0x3f) << 26) | (0x2d0 << 13) | (chosen_id & 0x1fff))


# --- Core (Yugi / Kaiba) helpers -------------------------------------------------------------

static func _core_gy_monsters(duel, p: int) -> int:
	var m: DuelMem = duel.m
	var pl = DuelMem.pl(p)
	var n = 0
	for i in m.u8(pl + DuelMem.P_GRAVE_N):
		var idx = m.u16(pl + DuelMem.P_GRAVE + i * 4) & 0xfff
		if ((duel.f401a20(idx) >> 20) & 0x1f) < 0x15:
			n += 1
	return n


static func _core_gy_normal_monsters(duel, p: int) -> int:
	var m: DuelMem = duel.m
	var pl = DuelMem.pl(p)
	var n = 0
	for i in m.u8(pl + DuelMem.P_GRAVE_N):
		var idx = m.u16(pl + DuelMem.P_GRAVE + i * 4) & 0xfff
		if ((duel.f401a20(idx) >> 20) & 0x1f) < 0x15 and (duel.f541950(idx) & 0xffff) == 0:
			n += 1
	return n


static func _core_gy_type(duel, p: int, kind: int) -> int:
	var m: DuelMem = duel.m
	var pl = DuelMem.pl(p)
	var n = 0
	for i in m.u8(pl + DuelMem.P_GRAVE_N):
		var idx = m.u16(pl + DuelMem.P_GRAVE + i * 4) & 0xfff
		if ((duel.f401a20(idx) >> 20) & 0x1f) == kind:
			n += 1
	return n


static func _core_hand_type(duel, p: int, kind: int) -> int:
	var m: DuelMem = duel.m
	var pl = DuelMem.pl(p)
	var n = 0
	for i in m.u8(pl + DuelMem.P_HAND_N):
		var idx = m.u16(pl + DuelMem.P_HAND + i * 4) & 0xfff
		if ((duel.f401a20(idx) >> 20) & 0x1f) == kind:
			n += 1
	return n


static func _core_gy_exodia(duel, p: int) -> int:
	var m: DuelMem = duel.m
	var pl = DuelMem.pl(p)
	var n = 0
	for i in m.u8(pl + DuelMem.P_GRAVE_N):
		var idx = m.u16(pl + DuelMem.P_GRAVE + i * 4) & 0xfff
		if duel.cards.id_of(idx) in EXODIA_IDS or (duel.effect_card_id(idx) & 0xffff) in EXODIA_IDS:
			n += 1
	return n


## Suma de los 3 ultimos monstruos que entraron al Cementerio, que son los ofrendados.
## Original ATK/DEF of the monsters Tributed for Ra's summon, summed, which is what its printed text says its
## own ATK/DEF are. last_tribute_ids is written before the Tributes reach the GY (duel_port_n:689,
## joey_port_u:59) and the ids are preferred because the card row carries BOTH original stats. A path that
## records only ATK (last_tribute_atks) cannot know DEF: there the ATK sum stands for both, and the comment
## says so rather than inventing a second number.
static func _ra_tribute_sum(duel, p: int) -> Array:
	var st: Dictionary = CustomDuelOps.state(duel)
	var ids: Array = st.get("last_tribute_ids", {}).get(p & 1, [])
	var atk: int = 0
	var def: int = 0
	if not ids.is_empty():
		for cid in ids:
			var idx: int = CustomDuelOps.card_idx(duel, int(cid))
			if idx == 0:
				continue
			atk += CustomDuelOps.base_atk(duel, idx)
			def += CustomDuelOps.base_def(duel, idx)
		return [atk, def]
	var atks: Array = st.get("last_tribute_atks", {}).get(p & 1, [])
	for v in atks:
		atk += int(v)
	return [atk, atk]




static func _core_top_gy_stat_sum(duel, p: int, count: int, use_def := false) -> int:
	var m: DuelMem = duel.m
	var pl = DuelMem.pl(p)
	var vals: Array[int] = []
	for i in m.u8(pl + DuelMem.P_GRAVE_N):
		var idx = m.u16(pl + DuelMem.P_GRAVE + i * 4) & 0xfff
		if ((duel.f401a20(idx) >> 20) & 0x1f) < 0x15:
			vals.append(duel.f445850(idx) if use_def else duel.f445810(idx))
	vals.sort()
	vals.reverse()
	var total = 0
	for i in mini(count, vals.size()):
		total += vals[i]
	return total


static func _core_field_cards(duel, p: int) -> int:
	var m: DuelMem = duel.m
	var n = 0
	for z in 11:
		if (m.u32(DuelMem.zone(p, z)) & 0xfff) != 0:
			n += 1
	return n


static func _core_field_monsters(duel, p: int) -> int:
	var m: DuelMem = duel.m
	var n = 0
	for z in 5:
		if (m.u32(DuelMem.zone(p, z)) & 0xfff) != 0:
			n += 1
	return n


static func _core_faceup_monsters(duel, p: int) -> int:
	var m: DuelMem = duel.m
	var n = 0
	for z in 5:
		var zone = DuelMem.zone(p, z)
		var idx = m.u16(zone) & 0xfff
		if idx != 0 and (m.u8(zone + 6) & 2) != 0:
			n += 1
	return n


static func _core_amazoness_on_field(duel, p: int) -> int:
	var m: DuelMem = duel.m
	var n = 0
	for z in 5:
		var zone = DuelMem.zone(p, z)
		var idx = m.u16(zone) & 0xfff
		if idx != 0 and (m.u8(zone + 6) & 2) != 0 and duel.cards.id_of(idx) in AMAZONESS_IDS:
			n += 1
	return n


static func _core_other_type_on_field(duel, p: int, skip_z: int, kind: int) -> int:
	var m: DuelMem = duel.m
	var n = 0
	for z in 5:
		if z == skip_z:
			continue
		var zone = DuelMem.zone(p, z)
		var idx = m.u16(zone) & 0xfff
		if idx != 0 and (m.u8(zone + 6) & 2) != 0 and ((duel.f401a20(idx) >> 20) & 0x1f) == kind:
			n += 1
	return n


static func _core_has_active_raw_id(duel, pl: int, target_id: int, skip_p := -1, skip_z := -1) -> bool:
	var m: DuelMem = duel.m
	for z in 5:
		if pl == skip_p and z == skip_z:
			continue
		var zone = DuelMem.zone(pl, z)
		var idx = m.u16(zone) & 0xfff
		if idx != 0 and (m.u8(zone + 6) & 2) != 0 and (m.u16(zone + 6) & 0x1000) == 0:
			if duel.cards.id_of(idx) == target_id:
				return true
	return false


static func _core_count_active_st_raw_id(duel, pl: int, target_id: int) -> int:
	var m: DuelMem = duel.m
	if (m.u32(0xa133ec) & 0x100) != 0:
		return 0
	var n = 0
	for z in range(5, 11):
		var zone = DuelMem.zone(pl, z)
		var idx = m.u16(zone) & 0xfff
		if idx != 0 and (m.u8(zone + 6) & 2) != 0 and (m.u8(zone + 0x8f) & 4) == 0:
			if duel.cards.id_of(idx) == target_id:
				n += 1
	return n


static func _core_skill_drain_active(duel) -> bool:
	return _core_count_active_st_raw_id(duel, 0, 2644) > 0 or _core_count_active_st_raw_id(duel, 1, 2644) > 0


static func _core_highest_other_atk(duel, self_p: int, self_z: int, only_player := -1) -> int:
	var m: DuelMem = duel.m
	var best = 0
	if _in_avatar_calc:
		return best
	_in_avatar_calc = true
	for pl in 2:
		if only_player >= 0 and pl != (only_player & 1):
			continue
		for z in 5:
			if pl == (self_p & 1) and z == self_z:
				continue
			var zone = DuelMem.zone(pl, z)
			var idx = m.u16(zone) & 0xfff
			if idx == 0 or (m.u8(zone + 6) & 2) == 0:
				continue
			if duel.cards.id_of(idx) == 2661:
				continue
			var tmp = m.local(12)
			duel.f546470(pl, z, tmp)
			best = maxi(best, m.u32(tmp + 4))
	_in_avatar_calc = false
	return best


static func _core_dreadroot_active(duel) -> bool:
	return _core_has_active_raw_id(duel, 0, 2662) or _core_has_active_raw_id(duel, 1, 2662)


static func _union_equipped_to(duel, p: int, z: int, union_id: int) -> bool:
	var links: Dictionary = CustomDuelOps.state(duel).get("equip_links", {})
	for ek in links.keys():
		var link: Dictionary = links[ek]
		if int(link.get("card_id", 0)) == union_id \
				and int(link.get("target_p", -1)) == (p & 1) and int(link.get("target_z", -1)) == z:
			return true
	return false


## 3992 زعيم السماء, clause 2: "If a monster is summoned to your opponent's field in Attack or Defense
## Position, that monster loses 2000 ATK, and if its ATK becomes 0 by this it is destroyed." Called from the one
## choke point every landing goes through (CustomCardEffects.on_summon_or_flip), because the trigger belongs to the
## card ON THE FIELD and not to the monster arriving - which is why it cannot live in the summoned card own hook.
## The loss is written as a permanent stat override (set_stat_val with until_ep false), so it survives the stat
## being recomputed and does not depend on the arriving card id being one the custom layer already knows.
static func on_any_summon(duel, p: int, z: int, cid: int, _kind: String) -> void:
	if z < 0 or z >= 5:
		return
	var foe: int = 1 - (p & 1)
	if not CustomDuelOps.has_faceup_id(duel, foe, 3992):
		return
	var atk: int = CustomDuelOps.eff_atk(duel, p, z)
	var dfn: int = CustomDuelOps.eff_def(duel, p, z)
	if atk <= 0 and dfn <= 0:
		return
	if atk - 2000 <= 0:
		CustomDuelOps.destroy_zone(duel, p, z)
		return
	CustomDuelOps.set_stat_val(duel, p, z, atk - 2000, dfn, false)


static func compute_stat_bonuses_core(duel, p: int, z: int, out: int, zone: int) -> Vector2i:
	var m: DuelMem = duel.m
	var raw_id: int = duel.cards.id_of(m.u16(out) & 0xfff)
	if raw_id < 2500:
		return Vector2i.ZERO
	# TIER 1 stat arm: a copier's continuous stat clause is the copied card's. Resolve the id this match dispatches on
	# through the binding, so a copier of a stat booster reads the booster's clause (CustomLegendary.copied_effect_cid).
	raw_id = CustomLegendary.copied_effect_cid(duel, p & 1, raw_id, CustomDuelOps.LOC_FIELD_MONSTER, z)
	# 0x1000 is written by the placement primitive as a constant (duel_prims.gd:582, f5422b0), so it
	# means "on the field" and not "this card's effect is off". The base is still zeroed for the cards
	# whose printed stat is a placeholder, but the function no longer returns here: returning skipped the
	# card's own arm below, so 2501, 2505, 2660 and 2664 read 0/0 on the field with their stat logic dead.
	if (m.u16(zone + 6) & 0x1000) != 0 or _core_skill_drain_active(duel):
		if raw_id in [2501, 2502, 2505, 2574, 2583, 2584, 2660, 2661, 2663, 2664, 2677, 2991, 3030, 3121]:
			m.set_u32(out + 4, 0)
			m.set_u32(out + 8, 0)
	var pl = DuelMem.pl(p)
	var opp = 1 - (p & 1)
	var opp_pl = DuelMem.pl(opp)
	var atk_add = 0
	var def_add = 0
	match raw_id:
		2501:
			# The Winged Dragon of Ra: the PRINTED rule (the user's card, 2026-12-11) is "This card original
			# ATK/DEF equals the combined original ATK/DEF of the monsters Tributed for its Summon." It is read
			# from what was actually Tributed for THIS summon (last_tribute_ids, noted before the Tributes reach
			# the GY by duel_port_n:687-689 and joey_port_u:57-59), not from whatever sits in the GY.
			# WHAT IT REPLACED: max(3000, sum of the top three monsters in the GY), computed from the GY pile's
			# stored ATK/DEF (_core_top_gy_stat_sum). That rule read the last three cards in the GY whatever they
			# were, and its 3000 floor gave a Ra summoned with three 400/400/500 monsters 3000/3000 instead of
			# their 1300/1800. Measured on the same board before this change: zz_ra_stat.json read 3000/3000 RED;
			# after it, 1300/1800 GREEN.
			# ANCIENT CHANT (2507) DOES NOT GET ITS OWN ROUTE (2026-12-29). Its GY clause reads "its original
			# ATK/DEF become the combined original ATK/DEF of the monsters Tributed for its Summon" - the same rule
			# as Ra's own text - so there is nothing for a second route to compute. The arm that used to live here
			# summed the NEWEST THREE MONSTERS IN THE GY (_ra_tributed_stat), which agrees with the Tributes only
			# while nothing else enters the GY, and the two numbers diverge the moment something does. Measured on
			# zz_2507_rule.json, one board, banished 2507 and Armed Dragon LV3 (1200) sent to the GY after the
			# summon: 15100 on the printed rule, 13900 through that arm - 1200 short, exactly the interloper.
			var ra_trib: Array = _ra_tribute_sum(duel, p)
			m.set_u32(out + 4, int(ra_trib[0]))
			m.set_u32(out + 8, int(ra_trib[1]))
		2505:
			# Holactie the Creator of Light: printed 5000/5000 and the card text carries no LP clause -
			# its stats are fixed. The LP-scaled stat above belongs to Ra (2501); this arm used to read
			# maxi(5000, controller LP), which is invisible below 5000 LP and showed an 8000 ATK Holactie
			# to any player already above it. Written as the printed constant, the same style as 2664.
			m.set_u32(out + 4, 5000)
			m.set_u32(out + 8, 5000)
		2506:
			# Amulet Dragon: +100 ATK per Spell in both GYs
			atk_add = (_core_gy_type(duel, p, 22) + _core_gy_type(duel, opp, 22)) * 100
		2537:
			# Cyber Dragon Zwei: +300 ATK if Spell in GY
			if _core_gy_type(duel, p, 22) > 0:
				atk_add = 300
		2539:
			# Cyber End Dragon, the Final Strike Dragon: +500 ATK per Machine in GY
			atk_add = _core_gy_type(duel, p, 7) * 500
		2574:
			# Exodia the Legendary Defender (c5008836): ATK/DEF = totals of the Tributes of its Tribute Summon.
			var exf: Dictionary = _exodia_fixed(duel, p, z)
			if not exf.is_empty():
				m.set_u32(out + 4, int(exf["atk"]))
				m.set_u32(out + 8, int(exf["def"]))
		2660:
			# The Unstoppable Exodia Incarnate (c83257450), effect (2): the card text makes this an
			# optional quick effect DURING DAMAGE CALCULATION ("... during damage calculation (Quick
			# Effect): you can make it gain ATK equal to your current LP"), not a continuous stat.
			# It is paid once by the damage-step branch in custom_effects_monsters_1.gd, which
			# add_battle_atk takes back at battle end. A continuous arm here paid the same LP a second
			# time inside the window: 14000 measured against LP 7000.
			pass
		2661:
			var target_stat = _core_highest_other_atk(duel, p, z) + 100
			m.set_u32(out + 4, target_stat)
			m.set_u32(out + 8, target_stat)
		2664:
			m.set_u32(out + 4, 4000)
			m.set_u32(out + 8, 4000)
		2699:
			# The Hunter with 7 Weapons: +1000 ATK when opponent controls a face-up monster
			if _core_faceup_monsters(duel, opp) > 0:
				atk_add = 1000
		2758:
			# Spirit Ryu: the card text only has the discard Quick Effect (+1000 ATK/DEF, custom_effects_monsters_1);
			# there is no per-Dragon-in-hand bonus, and the rival's machine cannot see the hand anyway.
			pass
		3245:
			# Neo-Spacian Flare Scarab (c89621922): "Gains 400 ATK for each Spell/Trap your opponent controls."
			# A count, not a lookup: count_st(..., true) includes the Field Zone, the same read 2594 and the
			# 4768 arm in custom_effects_monsters_2 use for the same phrase. Nothing is stored, so the ATK follows
			# the board - a second set card raises it, a destroyed one lowers it, and the value is recomputed
			# whenever the engine asks for the stat.
			atk_add = CustomDuelOps.count_st(duel, opp, true) * 400
		3992:
			# زعيم السماء (Slifer fan, the owner fan card): +1000 ATK/DEF for each card in your hand. Printed
			# ATK/DEF X000, so the row 0/0 is the placeholder and the whole value is this bonus. A count, not a
			# stored number: the stat follows the hand, so drawing or spending a card moves it with nothing
			# written down. 2502 arm in custom_effects_monsters_1.gd:3420 is the same clause on the official
			# row and writes atk_set over a printed 4000; here the printed value is 0, so an add is the same
			# number without zeroing anything.
			var sky_hand: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) * 1000
			atk_add += sky_hand
			def_add += sky_hand
		3034:
			# Mirage Knight (c49217579): the card text says the gain happens DURING DAMAGE
			# CALCULATION ONLY, so the damage-step branch in custom_effects_monsters_2.gd is the right
			# layer and this continuous arm was the extra one: it made the gain permanent and doubled
			# it inside the window (6500 against 2800 + one 1850).
			pass
	return Vector2i(atk_add, def_add)


static func apply_post_modifiers_core(duel, p: int, z: int, out: int, zone: int) -> void:
	var m: DuelMem = duel.m
	var idx = m.u16(out) & 0xfff
	var raw_id: int = duel.cards.id_of(idx)
	var skill_drain = _core_skill_drain_active(duel)
	if raw_id == 2661 and (m.u16(zone + 6) & 0x1000) == 0 and not skill_drain:
		var target_stat = _core_highest_other_atk(duel, p, z) + 100
		m.set_u32(out + 4, target_stat)
		m.set_u32(out + 8, target_stat)
		return
	var owner = p & 1
	var opp = 1 - owner
	var prop: int = int(duel.f401a20(idx))
	var m_type: int = m.u8(out + 2) & 0x1f
	var m_lv: int = (prop >> 25) & 0xf
	var atk_delta = 0
	var def_delta = 0
	if not skill_drain:
		# Union monsters: the bonus applies only to the monster the union is equipped to.
		if _union_equipped_to(duel, owner, z, 2690): # Y-Dragon Head: +400 ATK/DEF
			atk_delta += 400
			def_delta += 400
		if _union_equipped_to(duel, owner, z, 2692): # Z-Metal Tank: +600 ATK/DEF
			atk_delta += 600
			def_delta += 600
		if _union_equipped_to(duel, owner, z, 2939): # Pitch-Dark Dragon: +400 ATK/DEF
			atk_delta += 400
			def_delta += 400
		if _union_equipped_to(duel, owner, z, 2941): # Zombie Tiger: +500 ATK/DEF
			atk_delta += 500
			def_delta += 500
		if _union_equipped_to(duel, owner, z, 2959): # Koitsu: +3000 ATK
			atk_delta += 3000
		if _union_equipped_to(duel, owner, z, 2974): # Kiryu: +900 ATK/DEF
			atk_delta += 900
			def_delta += 900
		# 3082 Shooting Star Bow - Ceal is an Equip SPELL that rides the union/equip_links branch, so the loop guard
		# below never saw it. Same immunity test, resolved from the link's own owner.
		if _union_equipped_to(duel, owner, z, 3082) and not CustomDuelOps.equip_spell_blocked_id(duel, owner, z, 3082): # Shooting Star Bow - Ceal: -1000 ATK, ataca directo
			atk_delta -= 1000
		if _union_equipped_to(duel, owner, z, 3140): # Black Metal Dragon: +600 ATK
			atk_delta += 600
		if _union_equipped_to(duel, owner, z, 3141): # Red-Eyes Baby Dragon: +300 ATK
			atk_delta += 300
		if raw_id == 3683:
			# Destiny HERO - Plasma: "Gains ATK equal to half the original ATK of the monster equipped to it by this
			# effect." Read from the equip link Plasma made, so the bonus leaves with the equip instead of outliving it,
			# and it is the ORIGINAL ATK (base_atk), not the equipped monster's current ATK.
			for pe_z in range(5, 10):
				if not bool(CustomDuelOps.zflags(duel, owner, pe_z).get("plasma_equip", false)):
					continue
				var pe_t: Dictionary = CustomDuelOps.get_equip_target(duel, owner, pe_z)
				if int(pe_t.get("target_z", -1)) != z:
					continue
				var pe_idx: int = CustomDuelOps.zone_idx(duel, owner, pe_z)
				if pe_idx != 0:
					atk_delta += int(CustomDuelOps.base_atk(duel, pe_idx) / 2)
		if raw_id == 730:
			# Relinquished (base id, NATIVE_OVERRIDE): "The ATK and DEF of this card become the ATK and DEF of the
			# monster equipped to it by this effect." Its printed ATK/DEF are 0, so the equipped monster's ORIGINAL
			# stats as a delta is the same number, and it is read from the link so it leaves with the equip - the
			# reading Plasma uses at :1204, with the whole value instead of half.
			for rq_z in range(5, 10):
				if not bool(CustomDuelOps.zflags(duel, owner, rq_z).get("relinquished_equip", false)):
					continue
				var rq_t: Dictionary = CustomDuelOps.get_equip_target(duel, owner, rq_z)
				if int(rq_t.get("target_z", -1)) != z:
					continue
				var rq_idx: int = CustomDuelOps.zone_idx(duel, owner, rq_z)
				if rq_idx != 0:
					atk_delta += CustomDuelOps.base_atk(duel, rq_idx)
					def_delta += CustomDuelOps.base_def(duel, rq_idx)
		if m_type == 3 and _core_has_active_raw_id(duel, owner, 2778, owner, z):
			atk_delta += 700
			def_delta += 700
		# Maiden of the Aqua (2816): Umi field aura (solo si no hay magia de campo boca arriba)
		if not CustomDuelOps.has_faceup_field_spell(duel) and (_core_has_active_raw_id(duel, 0, 2816) or _core_has_active_raw_id(duel, 1, 2816)):
			if m_type in [5, 8, 14, 19]:
				atk_delta += 200
				def_delta += 200
			elif m_type in [4, 7]:
				atk_delta -= 200
				def_delta -= 200
	# A Legendary Ocean (2697): WATER monsters on the field gain 200 ATK/DEF. A Field Spell is still a Spell, so a
	# monster unaffected by Spell effects does not get it. Each player's copy is counted apart: spell_immune_opp
	# only blocks the other player's Spell, so the owner of the copy matters.
	# Skill Drain (2644) negates monster effects only; a Field Spell's aura is not one, so this gate is not on
	# skill_drain. The Level clause of the same card is already ungated in CustomDuelOps (custom_duel_ops.gd:1032).
	if int(duel.f545e70(p, z)) == 3: # WATER = 3 in the engine attribute encoding (prop >> 29)
		var alo_n: int = 0
		if _core_count_active_st_raw_id(duel, owner, 2697) > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, owner):
			alo_n += 1
		if _core_count_active_st_raw_id(duel, opp, 2697) > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, opp):
			alo_n += 1
		if alo_n > 0:
			atk_delta += 200
			def_delta += 200
	# Continuous Spells / Traps & Field Spells
	var a_forces = _core_count_active_st_raw_id(duel, owner, 2698)
	# The A. Forces (2698) is a Continuous Spell of the monster's OWN controller, so only the plain flag blocks it.
	if a_forces > 0 and m_type == 15 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, owner):
		var ws_count = (
			_core_other_type_on_field(duel, owner, -1, 15)
			+ _core_other_type_on_field(duel, owner, -1, 18)
		)
		atk_delta += a_forces * ws_count * 200
	var banner = _core_count_active_st_raw_id(duel, owner, 2807)
	if banner > 0 and (m.u8(0xa133f2) & 1) == owner and CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_BP \
			and not CustomDuelOps.spell_stat_blocked(duel, owner, z, owner): # Battle Phase only
		atk_delta += banner * 200
	var y_shield = _core_count_active_st_raw_id(duel, owner, 3091)
	if y_shield > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, owner):
		def_delta += y_shield * 300
	if _neos_or_neos_fusion(raw_id):
		# Neo Space (3292): "Elemental HERO Neos" and every Fusion Monster that specifically lists it gain 500 ATK.
		# A Field Spell and either player's: counted per owner, same reason as A Legendary Ocean above.
		var ns_n: int = 0
		if _core_count_active_st_raw_id(duel, owner, 3292) > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, owner):
			ns_n += 1
		if _core_count_active_st_raw_id(duel, opp, 3292) > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, opp):
			ns_n += 1
		if ns_n > 0:
			atk_delta += 500
	# The Seal of Orichalcos (3915): every monster its controller controls gains 500 ATK. A Field Spell applies to the
	# monsters of the player who controls it, so the monster's controller must be the one with it face up.
	if _core_count_active_st_raw_id(duel, owner, CustomDuelOps.ORICHALCOS_ID) > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, owner):
		atk_delta += 500
	if raw_id in GRAVEKEEPER_IDS:
		# Necrovalley (2846): direct +500 ATK/DEF to Gravekeeper's monsters. Field Spell, either player's.
		var nv_n: int = 0
		if _core_count_active_st_raw_id(duel, owner, 2846) > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, owner):
			nv_n += 1
		if _core_count_active_st_raw_id(duel, opp, 2846) > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, opp):
			nv_n += 1
		if nv_n > 0:
			atk_delta += 500
			def_delta += 500
	# 2646 Skyscraper 2 - Hero City has no stat bonus in its text (only the GY effect); 2645 is handled in custom_card_effects.on_damage_calc
	# Extra Equip Spells & Equip Traps (direct stat modifiers without native alias subtraction).
	if (m.u32(0xa133ec) & 0x100) == 0:
		for i in m.u16(zone + 0x88):
			if m.u8(zone + 0x48 + i * 2) != 1:
				continue
			var link = m.u16(zone + 8 + i * 2)
			var lzone = DuelMem.zone(link & 1, (link >> 8) & 0xff)
			var lix = m.u16(lzone) & 0xfff
			if lix == 0 or (m.u8(lzone + 0x8f) & 4) != 0:
				continue
			# A continuous Spell does not touch a monster that is unaffected by Spell effects (see
			# CustomDuelOps.equip_spell_blocked: the flag, not spell_immune_at, which needs a resolving Spell).
			if CustomDuelOps.equip_spell_blocked(duel, p, z, lix, link & 1):
				continue
			match duel.cards.id_of(lix):
				2729: # Fusion Sword Murasame Blade (+800 ATK)
					atk_delta += 800
				2787, 3011, 3016, 3052: # Blast with Chain / Cestus of Dagla / Gravity Axe - Grarl / Wicked-Breaking Flamberge - Baou (+500 ATK)
					atk_delta += 500
				# 2879 Buster Rancher: +2500 only during damage calculation (custom_card_effects.on_damage_calc)
				2950: # Big Bang Shot (+400 ATK)
					atk_delta += 400
				3008: # Twin Swords of Flashing Light - Tryce (-500 ATK)
					atk_delta -= 500
				3054: # Butterfly Dagger - Elma (+300 ATK)
					atk_delta += 300
				3081: # Rod of Silence - Kay'est (+500 DEF)
					def_delta += 500
				# 3082 Shooting Star Bow - Ceal: -1000 ATK comes from the union branch above (_union_equipped_to); counting it here too applied it twice
				3096: # Fuhma Shuriken (+700 ATK)
					atk_delta += 700
				3294: # Neos Force (+800 ATK)
					atk_delta += 800
				3275: # Bubble Blaster (+800 ATK, and the equip target predicate keeps it on Elemental HERO Bubbleman)
					if CustomDuelOps.name_matches(duel, idx, "elemental hero bubbleman"):
						atk_delta += 800
				3279: # Cyclone Boomerang (+500 ATK)
					atk_delta += 500
				3217: # Favorite Hero: the equipped monster gains ATK equal to its ORIGINAL DEF, and only while
					# its controller has a card in the Field Zone. A gain, not a set, so it adds here.
					# The Field Zone check is the EQUIP's controller, not the equipped monster's controller: link&1.
					if m_lv >= 5 and "HERO" in CustomDuelOps.display_name(duel, raw_id) and CustomDuelOps.zone_idx(duel, link & 1, 10) != 0:
						atk_delta += CustomDuelOps.base_def(duel, idx)
	if atk_delta != 0:
		m.set_u32(out + 4, maxi(0, int(m.u32(out + 4)) + atk_delta))
	if def_delta != 0:
		m.set_u32(out + 8, maxi(0, int(m.u32(out + 8)) + def_delta))
	if not skill_drain and raw_id != 2662 and _core_dreadroot_active(duel):
		m.set_u32(out + 4, duel.f53fbd0(m.u32(out + 4)))
		m.set_u32(out + 8, duel.f53fbd0(m.u32(out + 8)))
	var custom_stats = CustomCardEffects.modify_post_stats(duel, p, z, int(m.u32(out + 4)), int(m.u32(out + 8)))
	m.set_u32(out + 4, maxi(0, custom_stats.x))
	m.set_u32(out + 8, maxi(0, custom_stats.y))


# --- Joey (JoeyMem) helpers ------------------------------------------------------------------

static func _joey_gy_monsters(duel, p: int) -> int:
	var m: JoeyMem = duel.m
	var pl = JoeyMem.pl(p)
	var n = 0
	for i in m.u8(pl + JoeyMem.P_GRAVE_N):
		var idx = m.u16(pl + JoeyMem.P_GRAVE + i * 4) & 0xfff
		if (duel.f4025d0(idx) & 0xffff) < 0x15:
			n += 1
	return n


static func _joey_gy_normal_monsters(duel, p: int) -> int:
	var m: JoeyMem = duel.m
	var pl = JoeyMem.pl(p)
	var n = 0
	for i in m.u8(pl + JoeyMem.P_GRAVE_N):
		var idx = m.u16(pl + JoeyMem.P_GRAVE + i * 4) & 0xfff
		if (duel.f4025d0(idx) & 0xffff) < 0x15 and (duel.f402740(idx) & 0xffff) == 0:
			n += 1
	return n


static func _joey_gy_type(duel, p: int, kind: int) -> int:
	var m: JoeyMem = duel.m
	var pl = JoeyMem.pl(p)
	var n = 0
	for i in m.u8(pl + JoeyMem.P_GRAVE_N):
		var idx = m.u16(pl + JoeyMem.P_GRAVE + i * 4) & 0xfff
		if (duel.f4025d0(idx) & 0xffff) == kind:
			n += 1
	return n


static func _joey_hand_type(duel, p: int, kind: int) -> int:
	var m: JoeyMem = duel.m
	var pl = JoeyMem.pl(p)
	var n = 0
	for i in m.u8(pl + JoeyMem.P_HAND_N):
		var idx = m.u16(pl + JoeyMem.P_HAND + i * 4) & 0xfff
		if (duel.f4025d0(idx) & 0xffff) == kind:
			n += 1
	return n


static func _joey_gy_exodia(duel, p: int) -> int:
	var m: JoeyMem = duel.m
	var pl = JoeyMem.pl(p)
	var n = 0
	for i in m.u8(pl + JoeyMem.P_GRAVE_N):
		var idx = m.u16(pl + JoeyMem.P_GRAVE + i * 4) & 0xfff
		if duel.cards.id_of(idx) in EXODIA_IDS or (duel.effect_card_id(idx) & 0xffff) in EXODIA_IDS:
			n += 1
	return n


static func _joey_top_gy_stat_sum(duel, p: int, count: int, use_def := false) -> int:
	var m: JoeyMem = duel.m
	var pl = JoeyMem.pl(p)
	var vals: Array[int] = []
	for i in m.u8(pl + JoeyMem.P_GRAVE_N):
		var idx = m.u16(pl + JoeyMem.P_GRAVE + i * 4) & 0xfff
		if (duel.f4025d0(idx) & 0xffff) < 0x15:
			vals.append((duel.f402800(idx) if use_def else duel.f4027b0(idx)) & 0xffff)
	vals.sort()
	vals.reverse()
	var total = 0
	for i in mini(count, vals.size()):
		total += vals[i]
	return total


static func _joey_field_cards(duel, p: int) -> int:
	var m: JoeyMem = duel.m
	var n = 0
	for z in 11:
		if (m.u32(JoeyMem.zone(p, z)) & 0xfff) != 0:
			n += 1
	return n


static func _joey_field_monsters(duel, p: int) -> int:
	var m: JoeyMem = duel.m
	var n = 0
	for z in 5:
		if (m.u32(JoeyMem.zone(p, z)) & 0xfff) != 0:
			n += 1
	return n


static func _joey_faceup_monsters(duel, p: int) -> int:
	var m: JoeyMem = duel.m
	var n = 0
	for z in 5:
		var zo = JoeyMem.zone(p, z)
		var idx = m.u16(zo) & 0xfff
		if idx != 0 and (m.u8(zo + JoeyMem.Z_FLAGS) & 2) != 0:
			n += 1
	return n


static func _joey_amazoness_on_field(duel, p: int) -> int:
	var m: JoeyMem = duel.m
	var n = 0
	for z in 5:
		var zo = JoeyMem.zone(p, z)
		var idx = m.u16(zo) & 0xfff
		if idx != 0 and (m.u8(zo + JoeyMem.Z_FLAGS) & 2) != 0 and duel.cards.id_of(idx) in AMAZONESS_IDS:
			n += 1
	return n


static func _joey_other_type_on_field(duel, p: int, skip_z: int, kind: int) -> int:
	var m: JoeyMem = duel.m
	var n = 0
	for z in 5:
		if z == skip_z:
			continue
		var zo = JoeyMem.zone(p, z)
		var idx = m.u16(zo) & 0xfff
		if idx != 0 and (m.u8(zo + JoeyMem.Z_FLAGS) & 2) != 0 and (duel.f56f6d0(p, z) & 0xffff) == kind:
			n += 1
	return n


static func _joey_has_active_raw_id(duel, pl: int, target_id: int, skip_p := -1, skip_z := -1) -> bool:
	var m: JoeyMem = duel.m
	for z in 5:
		if pl == skip_p and z == skip_z:
			continue
		var zo = JoeyMem.zone(pl, z)
		var idx = m.u16(zo) & 0xfff
		if idx != 0 and (m.u8(zo + JoeyMem.Z_FLAGS) & 2) != 0 and (m.u8(zo + JoeyMem.Z_STATUS) & 0x20) == 0:
			var key = JoeyMem.ident(m.u32(zo))
			if (duel.f56b440(idx, key) & 0xffffffff) == 0 and duel.cards.id_of(idx) == target_id:
				return true
	return false


static func _joey_count_active_st_raw_id(duel, pl: int, target_id: int) -> int:
	var m: JoeyMem = duel.m
	var rules = m.u32(0xa577ec)
	if (rules & 0x10000) != 0:
		return 0
	var n = 0
	for z in range(5, 11):
		var zo = JoeyMem.zone(pl, z)
		var idx = m.u16(zo) & 0xfff
		if idx != 0 and (m.u8(zo + JoeyMem.Z_FLAGS) & 2) != 0 and (m.u8(zo + JoeyMem.Z_STATUS) & 0x20) == 0:
			var key = JoeyMem.ident(m.u32(zo))
			if (duel.f56b440(idx, key) & 0xffffffff) == 0 and duel.cards.id_of(idx) == target_id:
				n += 1
	return n


static func _joey_skill_drain_active(duel) -> bool:
	return _joey_count_active_st_raw_id(duel, 0, 2644) > 0 or _joey_count_active_st_raw_id(duel, 1, 2644) > 0


static func _joey_highest_other_atk(duel, self_p: int, self_z: int, only_player := -1) -> int:
	var m: JoeyMem = duel.m
	var best = 0
	if _in_avatar_calc:
		return best
	_in_avatar_calc = true
	for pl in 2:
		if only_player >= 0 and pl != (only_player & 1):
			continue
		for z in 5:
			if pl == (self_p & 1) and z == self_z:
				continue
			var zo = JoeyMem.zone(pl, z)
			var idx = m.u16(zo) & 0xfff
			if idx == 0 or (m.u8(zo + JoeyMem.Z_FLAGS) & 2) == 0:
				continue
			if duel.cards.id_of(idx) == 2661:
				continue
			best = maxi(best, duel.f56f690(pl, z))
	_in_avatar_calc = false
	return best


static func _joey_dreadroot_active(duel) -> bool:
	return _joey_has_active_raw_id(duel, 0, 2662) or _joey_has_active_raw_id(duel, 1, 2662)


static func apply_own_effect_joey(duel, p: int, z: int, out: int, _zo: int, v: Array) -> void:
	var m: JoeyMem = duel.m
	var raw_id: int = duel.cards.id_of(m.u16(out) & 0xfff)
	if raw_id < 2500:
		return
	# TIER 1 stat arm, Joey path: see compute_stat_bonuses_core for the same redirect and the same reason.
	raw_id = CustomLegendary.copied_effect_cid(duel, p & 1, raw_id, CustomDuelOps.LOC_FIELD_MONSTER, z)
	if _joey_skill_drain_active(duel):
		if raw_id in [2501, 2502, 2505, 2574, 2583, 2584, 2660, 2661, 2663, 2664, 2677, 2991, 3030, 3121]:
			m.set_u32(out + 4, 0)
			m.set_u32(out + 8, 0)
		return
	var pl = JoeyMem.pl(p)
	var opp = 1 - (p & 1)
	var opp_pl = JoeyMem.pl(opp)
	match raw_id:
		2501:
			# Joey arm: the same printed rule as the Core arm above - the combined original ATK/DEF of the monsters
			# Tributed for THIS Summon, not max(3000, top three in the GY).
			# THIS ARM WAS MISSED when the Core rule landed on 2026-12-11: the Core arm was moved off the invented
			# 3000 floor and this one was not, so the same Ra read 3000/3000 in a Joey duel against a tribute set
			# whose original stats sum to 1300/1800. MEASURED 2026-12-12 on main 1963e0fa, zz_ra_stat_joey.json,
			# before this change: p1.atk.2 3000 and p1.def.2 3000 RED; after it, 1300/1800 GREEN.
			# Ancient Chant (2507): the same route as the printed rule, for the same reason - the clause's text
			# names the Tributes, not the Graveyard. See the Core arm for the measurement that moved this.
			var ra_trib_j: Array = _ra_tribute_sum(duel, p)
			m.set_u32(out + 4, int(ra_trib_j[0]))
			m.set_u32(out + 8, int(ra_trib_j[1]))
		2505:
			# See the Core arm: printed 5000/5000, no LP clause on this card. Fixed, not LP-scaled.
			m.set_u32(out + 4, 5000)
			m.set_u32(out + 8, 5000)
		2506:
			v[0] += (_joey_gy_type(duel, p, 22) + _joey_gy_type(duel, opp, 22)) * 100
		2537:
			if _joey_gy_type(duel, p, 22) > 0:
				v[0] += 300
		2539:
			v[0] += _joey_gy_type(duel, p, 7) * 500
		2574:
			var exf: Dictionary = _exodia_fixed(duel, p, z)
			if not exf.is_empty():
				m.set_u32(out + 4, int(exf["atk"]))
				m.set_u32(out + 8, int(exf["def"]))
		2660:
			# Same card text as the Core arm above: damage calculation only, paid by the damage-step
			# branch. Removed on the core evidence; the Joey path is unproven and a cell is owed.
			pass
		2661:
			var target_stat = _joey_highest_other_atk(duel, p, z) + 100
			m.set_u32(out + 4, target_stat)
			m.set_u32(out + 8, target_stat)
		2664:
			m.set_u32(out + 4, 4000)
			m.set_u32(out + 8, 4000)
		2699:
			if _joey_faceup_monsters(duel, opp) > 0:
				v[0] += 1000
		2758:
			pass # see the Core branch: no hand-size bonus in the card text
		3245:
			v[0] += CustomDuelOps.count_st(duel, opp, true) * 400 # see the Core arm: 400 per opponent S/T, Field Zone included
		3034:
			# Same card text as the Core arm above: damage calculation only, paid by the damage-step
			# branch. Removed on the core evidence; the Joey path is unproven and a cell is owed.
			pass

static func apply_post_modifiers_joey(duel, p: int, z: int, out: int, zo: int) -> void:
	var m: JoeyMem = duel.m
	var idx = m.u16(out) & 0xfff
	var raw_id: int = duel.cards.id_of(idx)
	var key = JoeyMem.ident(m.u32(zo))
	var skill_drain = _joey_skill_drain_active(duel)
	if raw_id == 2661 and (duel.f56b440(idx, key) & 0xffffffff) == 0 and not skill_drain:
		var target_stat = _joey_highest_other_atk(duel, p, z) + 100
		m.set_u32(out + 4, target_stat)
		m.set_u32(out + 8, target_stat)
		return
	var owner = p & 1
	var opp = 1 - owner
	var m_type: int = m.u8(out + 2) & 0xff
	var m_lv: int = int(duel.f4026c0(idx)) & 0xffff
	var atk_delta = 0
	var def_delta = 0
	if not skill_drain:
		# Union monsters: the bonus applies only to the monster the union is equipped to.
		if _union_equipped_to(duel, owner, z, 2690): # Y-Dragon Head: +400 ATK/DEF
			atk_delta += 400
			def_delta += 400
		if _union_equipped_to(duel, owner, z, 2692): # Z-Metal Tank: +600 ATK/DEF
			atk_delta += 600
			def_delta += 600
		if _union_equipped_to(duel, owner, z, 2939): # Pitch-Dark Dragon: +400 ATK/DEF
			atk_delta += 400
			def_delta += 400
		if _union_equipped_to(duel, owner, z, 2941): # Zombie Tiger: +500 ATK/DEF
			atk_delta += 500
			def_delta += 500
		if _union_equipped_to(duel, owner, z, 2959): # Koitsu: +3000 ATK
			atk_delta += 3000
		if _union_equipped_to(duel, owner, z, 2974): # Kiryu: +900 ATK/DEF
			atk_delta += 900
			def_delta += 900
		# 3082 Shooting Star Bow - Ceal is an Equip SPELL that rides the union/equip_links branch, so the loop guard
		# below never saw it. Same immunity test, resolved from the link's own owner.
		if _union_equipped_to(duel, owner, z, 3082) and not CustomDuelOps.equip_spell_blocked_id(duel, owner, z, 3082): # Shooting Star Bow - Ceal: -1000 ATK, ataca directo
			atk_delta -= 1000
		if _union_equipped_to(duel, owner, z, 3140): # Black Metal Dragon: +600 ATK
			atk_delta += 600
		if _union_equipped_to(duel, owner, z, 3141): # Red-Eyes Baby Dragon: +300 ATK
			atk_delta += 300
		if raw_id == 3683:
			# Destiny HERO - Plasma: "Gains ATK equal to half the original ATK of the monster equipped to it by this
			# effect." Read from the equip link Plasma made, so the bonus leaves with the equip instead of outliving it,
			# and it is the ORIGINAL ATK (base_atk), not the equipped monster's current ATK.
			for pe_z in range(5, 10):
				if not bool(CustomDuelOps.zflags(duel, owner, pe_z).get("plasma_equip", false)):
					continue
				var pe_t: Dictionary = CustomDuelOps.get_equip_target(duel, owner, pe_z)
				if int(pe_t.get("target_z", -1)) != z:
					continue
				var pe_idx: int = CustomDuelOps.zone_idx(duel, owner, pe_z)
				if pe_idx != 0:
					atk_delta += int(CustomDuelOps.base_atk(duel, pe_idx) / 2)
			if raw_id == 730:
				# Relinquished (base id): ATK/DEF become the equipped monster's - the same reading as the core branch.
				for rq_z in range(5, 10):
					if not bool(CustomDuelOps.zflags(duel, owner, rq_z).get("relinquished_equip", false)):
						continue
					var rq_t: Dictionary = CustomDuelOps.get_equip_target(duel, owner, rq_z)
					if int(rq_t.get("target_z", -1)) != z:
						continue
					var rq_idx: int = CustomDuelOps.zone_idx(duel, owner, rq_z)
					if rq_idx != 0:
						atk_delta += CustomDuelOps.base_atk(duel, rq_idx)
						def_delta += CustomDuelOps.base_def(duel, rq_idx)
		if m_type == 3 and _joey_has_active_raw_id(duel, owner, 2778, owner, z):
			atk_delta += 700
			def_delta += 700
		if not CustomDuelOps.has_faceup_field_spell(duel) and (_joey_has_active_raw_id(duel, 0, 2816) or _joey_has_active_raw_id(duel, 1, 2816)):
			if m_type in [5, 8, 14, 19]:
				atk_delta += 200
				def_delta += 200
			elif m_type in [4, 7]:
				atk_delta -= 200
				def_delta -= 200
	# A Legendary Ocean (2697): WATER monsters on the field gain 200 ATK/DEF.
	# Skill Drain (2644) negates monster effects only; a Field Spell's aura is not one (see the Core function above).
	if (int(duel.f56f9e0(p, z)) & 0xffff) == 3: # WATER = 3
		# A Legendary Ocean (2697): a Field Spell is still a Spell; per owner, see the Core function.
		var alo_n: int = 0
		if _joey_count_active_st_raw_id(duel, owner, 2697) > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, owner):
			alo_n += 1
		if _joey_count_active_st_raw_id(duel, opp, 2697) > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, opp):
			alo_n += 1
		if alo_n > 0:
			atk_delta += 200
			def_delta += 200
	# Continuous Spells / Traps & Field Spells
	var a_forces = _joey_count_active_st_raw_id(duel, owner, 2698)
	if a_forces > 0 and m_type == 15 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, owner):
		var ws_count = (
			_joey_other_type_on_field(duel, owner, -1, 15)
			+ _joey_other_type_on_field(duel, owner, -1, 18)
		)
		atk_delta += a_forces * ws_count * 200
	var banner = _joey_count_active_st_raw_id(duel, owner, 2807)
	if banner > 0 and (m.u8(JoeyMem.TURN) & 1) == owner and CustomDuelOps.phase(duel) == CustomDuelOps.PHASE_BP \
			and not CustomDuelOps.spell_stat_blocked(duel, owner, z, owner): # Battle Phase only
		atk_delta += banner * 200
	var y_shield = _joey_count_active_st_raw_id(duel, owner, 3091)
	if y_shield > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, owner):
		def_delta += y_shield * 300
	# The Seal of Orichalcos (3915): every monster its controller controls gains 500 ATK. Same clause as the Core
	# path above, read through the Joey counters.
	if _joey_count_active_st_raw_id(duel, owner, CustomDuelOps.ORICHALCOS_ID) > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, owner):
		atk_delta += 500
	if raw_id in GRAVEKEEPER_IDS:
		var nv_n: int = 0
		if _joey_count_active_st_raw_id(duel, owner, 2846) > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, owner):
			nv_n += 1
		if _joey_count_active_st_raw_id(duel, opp, 2846) > 0 and not CustomDuelOps.spell_stat_blocked(duel, owner, z, opp):
			nv_n += 1
		if nv_n > 0:
			atk_delta += 500
			def_delta += 500
	# 2646 Skyscraper 2 - Hero City has no stat bonus in its text (only the GY effect); 2645 is handled in custom_card_effects.on_damage_calc
	# Extra Equip Spells & Equip Traps (direct stat modifiers without native alias subtraction).
	if (m.u32(0xa577ec) & 0x10000) == 0:
		for i in m.u16(zo + JoeyMem.Z_LINKS_N):
			if (m.u8(zo + JoeyMem.Z_LINK_KIND + i * 2) & 0xf) != 1:
				continue
			var ref = m.u16(zo + JoeyMem.Z_LINK_REF + i * 2)
			var tz = JoeyMem.zone(ref & 1, ref >> 8)
			var lix = m.u16(tz) & 0xfff
			if lix == 0 or (m.u8(tz + JoeyMem.Z_STATUS) & 0x20) != 0 or (m.u8(tz + JoeyMem.Z_FLAGS) & 2) == 0:
				continue
			# Same guard on the Joey side (ref is the link reference there).
			if CustomDuelOps.equip_spell_blocked(duel, p, z, lix, ref & 1):
				continue
			match duel.cards.id_of(lix):
				2729:
					atk_delta += 800
				2787, 3011, 3016, 3052:
					atk_delta += 500
				2879: # damage calculation only (custom_card_effects.on_damage_calc)
					pass
				2950:
					atk_delta += 400
				3008:
					atk_delta -= 500
				3054:
					atk_delta += 300
				3081:
					def_delta += 500
				# 3082: counted by the union branch above
				3096:
					atk_delta += 700
				3275: # Bubble Blaster (+800 ATK to Elemental HERO Bubbleman only)
					if CustomDuelOps.name_matches(duel, lix, "elemental hero bubbleman"):
						atk_delta += 800
				3217: # Favorite Hero: the equipped monster gains ATK equal to its ORIGINAL DEF, and only
					# while its controller has a card in the Field Zone. The same clause as the Core arm
					# above; the side read here is the LINK REFERENCE's owner (ref & 1), which is the
					# field Core calls link & 1. Absent until now: the clause was Core-only, so a Joey
					# Favorite Hero gave the equipped monster nothing (3217, HERO 32 lane).
					if m_lv >= 5 and "HERO" in CustomDuelOps.display_name(duel, raw_id) and CustomDuelOps.zone_idx(duel, ref & 1, 10) != 0:
						atk_delta += CustomDuelOps.base_def(duel, idx)
	if atk_delta != 0:
		m.set_u32(out + 4, maxi(0, int(m.u32(out + 4)) + atk_delta))
	if def_delta != 0:
		m.set_u32(out + 8, maxi(0, int(m.u32(out + 8)) + def_delta))
	# Wicked Dreadroot (2662): the halve is applied once, by modify_post_stats below (the shared
	# path Core uses). Applying it here too quartered every other monster in Joey.
	var custom_stats = CustomCardEffects.modify_post_stats(duel, p, z, int(m.u32(out + 4)), int(m.u32(out + 8)))
	m.set_u32(out + 4, maxi(0, custom_stats.x))
	m.set_u32(out + 8, maxi(0, custom_stats.y))


## Exodia the Legendary Defender (2574): totals fixed when it was Tribute Summoned (custom_effects_monsters_1.exodia_fix_on_summon),
## or sent by the owner's machine (op 21, waiting in the inbox until the monster is here). The owner's machine repeats the packet
## up to 3 times, 3 s apart, because one sent while another was being applied is lost.
static func _exodia_fixed(duel, p: int, z: int) -> Dictionary:
	var st: Dictionary = CustomDuelOps.state(duel)
	var fx: Dictionary = st.get_or_add("exodia_fixed", {})
	var key: String = "%d" % CustomDuelOps.zone_idx(duel, p, z)
	if not fx.has(key):
		var inbox: Array = st.get("garrzett_inbox", [])
		for ib in range(inbox.size()):
			var ent: Dictionary = inbox[ib]
			if int(ent["p"]) == p and int(ent["cid"]) == 2574:
				fx[key] = {"cid": 2574, "atk": int(ent["atk"]), "def": int(ent.get("def", 0))}
				inbox.remove_at(ib)
				break
	if not fx.has(key):
		return {}
	if not CustomDuelOps.net_remote_owner(duel, p) and CustomDuelOps.net_rep_active(duel):
		var sent: Dictionary = st.get_or_add("exodia_sent", {})
		var srec: Array = sent.get(key, [0, -100000])
		var now_ms: int = Time.get_ticks_msec()
		if int(srec[0]) < 3 and now_ms - int(srec[1]) >= 3000:
			CustomDuelOps.net_send_fixed_atk(duel, p, z, 2574, int(fx[key]["atk"]), int(fx[key]["def"]))
			sent[key] = [int(srec[0]) + 1, now_ms]
	return fx[key]


## 4+ material fusions: true if the cards in `pool` (card indexes from the hand and face-up monsters) hold enough
## matching materials for the whole recipe of `fid`. Always true for recipes of 3 or fewer (native flow checks).
static func fusion_n_pool_ok(cards, fid: int, pool: Array) -> bool:
	if not EXTRA_FUSION_N.has(fid):
		return true
	var recipe: Array = EXTRA_FUSION_N[fid]
	var n := 0
	for ix: Variant in pool:
		if spec_match(cards, int(ix), int(recipe[0]), true, 0) == 1:
			n += 1
	return n >= recipe.size()
