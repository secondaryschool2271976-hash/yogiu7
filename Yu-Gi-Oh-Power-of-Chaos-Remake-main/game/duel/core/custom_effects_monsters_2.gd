class_name CustomEffectsMonsters2
extends RefCounted
## (3146 Elemental HERO Mudballman has no effect besides its Fusion Summon.)
## Faithful implementations for all 162 custom Monster cards with internal_id >= 2800 (2800..3129)
## across both Core (Duel / DuelMem) and Joey (JoeyEngine / JoeyMem).
##
## RULE (2026-12-07): any id used in can_activate, resolve or can_special_summon MUST have an entry in IDS below.
## handles() is `cid in IDS or CONTACT_FUSION_RECIPES.has(cid)`, so without the entry CustomCardEffects never routes
## the card here and its clause silently does nothing while the row sits in the pool (3249, 3212, 3214, 3227, 3612,
## 3613, 3625 and 3695 were each lost that way). Arms in hook functions (on_summon_or_flip, on_destroyed,
## on_battle_end, on_damage_calc, ...) do NOT need an entry, because hooks dispatch by event rather than through
## handles() - that is why 3230 Yubel and 3184 Darkbright work with no IDS line - but adding one costs nothing.
## After adding a card, re-run tools/audit_custom_effects_ids.py: it lists every id this file names that no module
## can route, and the answer should be a short list of hook-only arms you can account for.

const IDS: Array[int] = [
	# 2026-12-17 EARTHBOUND / UNCHAINED BATCH. Registered here: 3997 Aslla piscu, 3999 Stone Sweeper,
	# 4000 Ccapac Apu, 4001 Uru, 4005 Ground Keeper, 4006 Line Walker. The four cards from that batch that need a
	# Synchro Summon are NOT in the pool and are NOT registered: 71101678 Geo Grasha, 45836982 Greater Linewalker,
	# 44710391 Geoglyph, 5267507 Red Nova. 3998 Oni of Shara, 4003 Sharvara and 4004 Kamra are in the pool with
	# their rows and art and are NOT registered yet - their handlers are the next pass, so they sit as plain bodies
	# rather than as half-implemented effects.
	3997, 3998, 3999, 4000, 4001, 4003, 4004, 4005, 4006,
	# 2026-12-19: 3982 Unchained Twins - Rakea, registered for its SECOND clause only (destroyed by card effect or
	# by battle: Special Summon 1 "Unchained" monster from the hand or Deck). Its FIRST clause (Quick Effect:
	# target 1 card you control; destroy it, and Fiend-only Special Summons for the rest of the turn) has no
	# handler and no arm here - the card is half-implemented, and this line says so instead of leaving it to be
	# discovered. Without this entry handles() is false, so can_activate/resolve never route and an on_destroyed
	# arm would be dead code that still reads as implemented.
	3982,
	# 2026-12-19: 3981 was never in this table, and that is why its once-per-turn burn was dead on the field -
	# CustomCardEffects.can_activate only reaches the monsters2 arms when handles(cid) is true, so every 3981 arm
	# (can_activate, resolve, on_standby_tick, the Defense-Position Battle Phase skip) was unreachable while the card
	# sat in the pool looking implemented. Measured 2026-12-19: can_activate returned false with its DEF reading 2400.
	# 4007 Ccarayhua and 4008 Wiraqocha Rasca are the two cards this lane added, registered for the same reason.
	3981, 4007, 4008,
	# 2026-12-19: 3944 Arcana Knight Joker, registered for its Quick Effect. It is a Fusion RECIPE in
	# extra_card_effects.gd:131 and nothing else, and handles() here is `cid in IDS or cid in HOOK_ONLY_IDS or
	# CONTACT_FUSION_RECIPES.has(cid)` - EXTRA_FUSION_RECIPES is not one of those, so without this line the card's
	# negation arm is unreachable and the card reads as implemented while it is dead on the field.
	3944,
	3231, 3234, # Yubel - Terror Incarnate / Ultimate Nightmare: claimed so the "Cannot be Normal Summoned or Set"
	# row in can_normal_summon actually runs for them. MEASURED 2026-12-08: without the claim handles() was false,
	# the row never executed and the hand menu offered a Normal Summon and a Set (mask 0x11); with the claim the
	# gate answers false and the menu offers neither. The Yubel clauses themselves were already reachable through
	# this module's tables and every existing Yubel cell keeps its verdict.
	3259, 3689,
	3906, # Valkyrie Brunhilde: continuous (+500 ATK per monster the opponent controls) + opponent's-Spell immunity + DEF-for-battle-protection trigger
	3614, # Hero Kid: Special Summoned -> Special Summon any number of "Hero Kid" from the Deck
	3622, # Destiny HERO - Malicious: GY ignition, banishes itself to Special Summon a second copy from the Deck
	3296, # Neos Wiseman: summon condition + card-effect protection + Damage Step burn
	3907, # Valkyrie Zweite: summon trigger (destroy 1 face-up opponent monster) + GY Continuous Spell recovery
	3903, # Valkyrie Sechste: Special-Summon trigger (Special Summon 1 Valkyrie from the Deck) + Main Phase mill of 2
	3904, # Valkyrie Sigrun: Special-Summon trigger (Level 8 or lower Valkyrie from hand or GY). Clause 1, the hand ignition, is a NAMED GAP.
	3905, # Valkyrie Erste: summon trigger (Special Summoned from the hand by a Spell effect -> add 3910 from the GY) + field ignition (banish 1 monster from the opponent's GY, ATK becomes its original ATK).
	# 2026-12-10 (Neo-Spacian lane): the seven 3240-3246 rows appear in this tree only as fusion MATERIALS - in
	# CONTACT_FUSION_RECIPES below and in NEOSPACIAN_IDS (extra_card_effects.gd:198, a class test for material
	# matching). Neither is an effect, so handles() was false for all seven, the router never asked them anything,
	# and the 123-id audit recorded them ABSENT. An IDS entry is what makes can_activate/resolve reachable at all.
	3242, # Neo-Spacian Air Hummingbird: once per turn, gain 500 LP per card in the opponent's hand
	3241, 3246, # Neo-Spacian Aqua Dolphin / Marine Dolphin: once per turn, discard 1, look at the opponent's hand,
	# pick 1 monster, destroy it and burn 500 if my biggest ATK covers it, otherwise take 500. Same clause on both
	# cards, one code path, so a divergence between them cannot happen by accident.
	3244, # Neo-Spacian Grand Mole: Damage Step, return both itself and the monster it battles to the hand
	3243, # Neo-Spacian Dark Panther: ONCE PER TURN, in any Main Phase, copy the name and the field-activated effects
	# of 1 face-up monster the opponent controls (a COPY BINDING, CustomDuelOps.COPY_BINDINGS). The printed clause is
	# an ignition effect, NOT a summon trigger - it was one until 2026-12-10; see the resolve arm. Triggered and
	# continuous effects are NOT copied, and a copied card whose effect lives in the pck's native table copies
	# nothing: both limits are named in the arm. Expiry "end_phase", swept in this file's on_end_phase.
	3240, # Neo-Spacian Glow Moss: attack or be attacked, the opponent draws 1 and the drawn card's type picks
	# the arm (Monster ends the Battle Phase, Trap changes this card to Defense Position, Spell is a NAMED GAP: no
	# retarget primitive at declaration). The draw and the type read are measured; the Monster arm needs BOTH
	# negate_attack and end_battle_phase, see the arm's own note.
	2800, 2803, 2805, 2811, 2812, 2813, 2814, 2816, 2817, 2818,
	2819, 2820, 2822, 2823, 2826, 2833, 2835, 2836, 2839, 2840,
	2841, 2842, 2843, 2844, 2847, 2848, 2849, 2850, 2854, 2855,
	2857, 2861, 2864, 2865, 2866, 2870, 2874, 2876, 2877, 2878,
	2881, 2882, 2883, 2884, 2885, 2886, 2889, 2890, 2891, 2894,
	2895, 2898, 2899, 2900, 2903, 2905, 2906, 2907, 2908, 2911,
	2914, 2915, 2922, 2923, 2925, 2931, 2933, 2935, 2936, 2937,
	2938, 2939, 2940, 2941, 2942, 2945, 2947, 2959, 2960, 2962,
	2965, 2966, 2967, 2968, 2969, 2970, 2974, 2975, 2981, 2983,
	2986, 2987, 2989, 2990, 2991, 2992, 2993, 2994, 2995, 2996,
	2997, 3000, 3001, 3002, 3019, 3020, 3021, 3022, 3023, 3025,
	3026, 3027, 3028, 3030, 3032, 3034, 3036, 3038, 3039, 3046,
	3048, 3049, 3056, 3057, 3058, 3059, 3060, 3061, 3062, 3063,
	3064, 3065, 3066, 3069, 3070, 3071, 3074, 3084, 3085, 3086,
	3087, 3088, 3089, 3090, 3092, 3093, 3097, 3098, 3100, 3109,
	3113, 3115, 3116, 3121, 3122, 3123, 3124, 3125, 3126, 3127,
	3128, 3129, 3133, 3136, 3138, 3139, 3140, 3141, 3142, 3145,
	3146, 3147, 3148, 3149, 3150, 3151, 3152, 3153, 3154, 3157, 3158, 3159, 3166, 3174, 3175, 3179, 3180,
	3182, 3200, 3201, 3203, 3204, 3216, 3220, 3226, 3260, 3262, 3271, 3272, 3273, 3293, 3315, 3500, 3501, 3502, 3503, 3504, 3505,
	# 2026-12-07: the Elemental HERO Fusions whose own printed clause is an ignition. Each needs its IDS entry or
	# handles() returns false and the router skips the card before can_activate/resolve is ever asked (3249 was lost
	# that way). Their clauses are in can_activate/resolve below, one branch per card.
	3205, 3210, 3221, 3222, 3223, 3224, 3225, 3228, 3265,
	# 2026-12-07 (inert-HERO lane): 3212 Spirit of Neos, 3214 Prisma and 3227 Honest Neos printed an effect and had no
	# IDS entry, so CustomCardEffects.handles() said false and the router skipped them before can_activate/resolve was
	# ever asked. Their clauses are below, one branch per card.
	3212, 3214, 3227,
	# 2026-12-08: 3206 Neo Bubbleman printed a Nomi summon (send a face-up "Elemental HERO Bubbleman" you control and
	# "Metamorphosis" from your hand to the GY) and had no IDS entry, so handles() was false and the engine's hand menu
	# answered can_special_summon false for the only route the card has. Measured: hero_3206_neobubbleman.json cell 1.
	3206,
	# 2026-12-07 negate/fusion lane. Same reason again: no IDS entry means handles() is false and the router
	# never asks the card anything, so its printed clause silently does nothing while the row sits in the pool.
	3685, 3686,
	# 3694 Destiny HERO - Dread Servant: its battle-destruction trigger is written below with the others.
	3694,
	# 3613 Destiny HERO - Drilldark (summon trigger + piercing) and 3695 Evil HERO Dead-End Prison (hand Special Summon
	# gate): without an IDS entry handles() is false and the router skips the card before its clause is asked - the
	# same trap the notes above record for 3249, 3212 and 3685.
	3613, 3618, 3625, 3695, 3696,
	3238, # Heroic Challenger - Clasp Sword: its summon trigger is gated on WHO summoned it, read from summon_source.
	3945, # Nobleman-Eater Bug: FLIP, destroy 2 monsters on the field. Two picks, opponent's first.
	3936, # Gruesome Grave Squirmer: hand Quick Effect Special Summon while you control a Fiend, then an
	# optional destroy of 1 "Yubel" or 1 monster that mentions it in your Monster Zone.
	3939, # Samsara D Lotus: Tribute itself to Special Summon a "Yubel" monster from the Deck, and the End Phase
	# return from the GY. The replacement clause (opponent's turn, a monster effect becomes "Destroy 1 Yubel") is
	# NOT claimed: it needs a shared effect-replacement hook that does not exist yet.
	3942, # Masked Dragon: destroyed by battle -> Special Summon a Dragon of 1500 or less ATK from the Deck.
	3949, # King's Knight: Normal Summoned while you control Queen's Knight -> Special Summon Jack's Knight from the Deck.
	3703, # Heroic Challenger - Knuckle Sword: hand Special Summon gate + the Level swap as a named gap
	# 2026-12-08 (summon-primitive lane). Each of these is reached through can_activate, can_special_summon or a
	# summon/standby trigger, so handles() has to accept it or the router skips the card before its clause is asked -
	# the same trap the notes above record for 3249, 3212 and 3685.
	3617, 3627, 3638, 3643, 3646,
	# 3705 Evil HERO Infernal Gainer (plan row 3645): a field ignition reached only through can_activate, so
	# handles() has to accept it or the router skips the card before its clause is asked.
	3705,
	# 2026-12-08 (ss_gy / ignition lane, batch 2): 3626 Captain Tenacious and 3633 Fear Monger are reached only through
	# the Standby tick, and 3647 Swordshield only through a hand activation, so handles() has to accept all three or
	# the router skips the card before its clause is asked - the trap this file records for 3249, 3212 and 3685.
	3626, 3633, 3647,
	# 3701 Disguise, the Copycat Hero: reached through can_special_summon (hand) and can_activate (the equipped
	# ignition), so handles() has to accept it or the router skips the card before either clause is asked.
	3701,
	# 3706 Hero of the Ashened City: reached through can_special_summon (hand, gated on a Field Zone card this tree does
	# not have) and can_activate (the Pyro-destroy ignition), so handles() has to accept it or the router skips the card
	# before either clause is asked.
	3706,
	# 3707 Masked HERO Fountain: reached through a HAND activation (reveal it in hand, Special Summon 1 HERO monster from
	# the hand), so handles() has to accept it or the router skips the card before the clause is asked.
	3707,
	# 3708 Heroic Challenger - Thousand Blades: reached through a field ignition only, so handles() has to accept it or
	# the router skips the card before the clause is asked.
	3708,
	# 3709 Destiny HERO - Drawhand: clause 1 is a summon trigger and clause 2 a GY trigger plus a delayed revive, so
	# the card arrives through hooks rather than through the router - but the IDS entry costs nothing and the rule at
	# the top of this file asks for it.
	3709,
	# 2026-12-08 (Plasma): 3683 Destiny HERO - Plasma is reached through can_normal_summon (to refuse the Normal
	# Summon), a hand Special Summon, a Main Phase ignition and the continuous enforce pass, so handles() has to
	# accept it or the router skips the card before any of its clauses is asked.
	3683,
	730, # Relinquished (base id, NATIVE_OVERRIDE): the equip-to-the-opponent arm, same move as 3683. Registered 2026-12-16.
	# ...and the ones whose clause is continuous or a trigger reached through handles(): modify_post_stats only
	# consults modify_continuous for a card handles() accepts (3261 Air Neos arrives through its contact recipe;
	# 3266 Electrum has none, which is why its first cell read the printed 2900).
	3183, 3213, 3215, 3251, 3263, 3264, 3266, 3268, 3278, 3628, 3641,
	# 3507-3513: the Hermos/Critias Fusion Monsters and Timaeus. They were reachable only through
	# CONTACT_FUSION_RECIPES or their own summon route, so CustomCardEffects.handles() said false and the
	# monsters_2 gates (can_normal_summon / can_special_summon / can_activate -> CustomLegendary) never ran
	# for them: a Fusion that cannot be Normal Summoned could be offered as a normal summon. 3513 is a Trap
	# (CustomEffectsTraps) and 3506 a Spell (CustomEffectsSpells), so neither belongs in this list.
	3507, 3508, 3509, 3510, 3511, 3512,
	# 2026-12-07: HERO build lane. 3612 Vision HERO Vyon has an activated effect, so it must be in IDS or
	# handles() says false and the router never asks can_activate/resolve (the way 3249 was lost).
	3612,
	# 2026-12-07: HERO build lane. 3209 Destiny HERO - Dreadnought Servant has an ignition from the hand, so it must
	# be in IDS or handles() says false and the router never asks can_activate/resolve (the way 3249 was lost).
	3209,
	# 2026-12-07: HERO build lane. 3257 Vision HERO Gravito is a summon trigger (clause 1), so it must be in IDS or
	# handles() says false and the router never reaches on_summon_or_flip for it.
	3257,
	# 2026-12-09: 3687 Destiny HERO - Dreadnought Master. Its ATK clause is CONTINUOUS, and modify_post_stats only
	# consults modify_continuous for a card handles() accepts, so without this entry the 3687 arm below is dead code
	# and the card keeps its printed 0. This is the 3266 Electrum shape the note above the continuous block records.
	3687,
	# 2026-12-07: HERO build lane. 3256 Masked HERO Furnace has a hand ignition (reveal, search, discard), so it must
	# be in IDS or handles() says false and the router never asks can_activate/resolve for it.
	3256,
	3653, 3657, 3660,
	3662,
	3239,
	# 2026-12-08: 3249 Masked HERO Dusk Crow has a hand Special Summon (clause 1) and a summon trigger (clause 2).
	# Without this entry handles() is false, the router never asks can_special_summon, and clause 2 is unreachable
	# from the card's own summon. Measured: hero19_3249.json cells 1 and 3 read can_special_summon false and no add
	# with the handler already in place and only this list missing the id.
	3249,
	# 2026-12-08: 3258 Destiny HERO - Dangerous has a field ignition (discard 1 -> send a "Destiny HERO" from hand or
	# Deck to the GY -> +200 ATK per Destiny HERO in the GY), so it needs an IDS entry or handles() is false and the
	# router never asks can_activate/resolve for it (the trap the notes above record for 3249).
	3258,
	# 2026-12-09: 3916 Destiny HERO - Dreadmaster. Clause 3 is CONTINUOUS (ATK/DEF become the combined original ATK
	# of the other Destiny HERO monsters you control) and modify_post_stats only consults modify_continuous for a
	# card handles() accepts, so without this entry the 3916 arm below is dead code and the card keeps its printed
	# 0/0. Measured: DM3-A read 0/0 with the arm in place and only this list missing the id.
	3916,
	# TARGETED REGISTRATION (2026-12-10). 3270 Elemental HERO Ice Edge. Both of its printed clauses were already
	# written in this file (clause 1 in on_battle_damage, clause 2 as the Main Phase 1 ignition in can_activate and
	# resolve) and neither could ever run: 3270 was in no IDS array, so handles() answered false and the router skipped
	# the card before can_activate or the battle hook was ever asked. Measured before this line, tree f9d85b14, harness
	# e8d32479 @17,278, display X11: "activate 3270 can:false" on a face-up Ice Edge in Main Phase 1 with a card in hand.
	# This entry is a TARGETED REGISTRATION and NOT a fix of the predicate. handles() still under-reports eleven other
	# implemented cards: 3184, 3187, 3202, 3235, 3248, 3250, 3267, 3269, 3654, 3704, 3797. They are named in
	# todo-01M9FM3899DSZGTA08SBAFM65P. A registry repaired card by card drifts again, so the class fix is still owed.
	3270,
	3229,
	3924, 3925, 3926, 3927, 3928, 3929, 3930, # the seven Crystal Beasts (rows added 2026-12-11); each clause is below
	3280,  # Favorite HERO Flame Wingman (2026-12-12): its clause is in on_attack_declare, and the entry is what
	# makes the router and modify_continuous accept the card at all.
	3281,  # Favorite HERO Shining Flare Wingman (2026-12-12): clause 1 is the Extra Deck Special Summon trigger in
	# on_summon_or_flip below and clause 2 is the battle burn in CustomEffectsMonsters1.on_battle_end. The entry is
	# what makes handles() true, which is what the battle hook and modify_continuous read.
	# Rainbow Dragon (3979) and Rainbow Dark Dragon (3980), added 2026-12-15 so 3310 Rainbow Neos has a legal material
	# for its printed "1 'Ultimate Crystal' monster". Both print a Nomi summon condition and the can_normal_summon /
	# can_special_summon / special_summon arms below enforce it. Their own ignition effects are a NAMED GAP written out
	# above the 3979 arm: these two exist here as Fusion Materials and 4000 ATK bodies, not as finished cards.
	3979, 3980,
	# 24 Dec 2026, the Yubel-deck batch. 4017 Imperial Bower is reached through can_activate/resolve (a field
	# ignition) and 4012 Dark Beckoning Beast through on_summon_or_flip, so without an IDS entry handles() is
	# false and the router skips each card before its clause is asked - the trap this file records for 3249.
	4017, 4012]

## Favorite HERO Flame Wingman, added 2026-12-12. It was in the pool with NO effect code at all: its only sites in
## the tree were the fusion-recipe table (extra_card_effects.gd:95-96) and name lists, so it printed a clause and had no
## line of it. It is separated from IDS above on purpose: IDS is the array the audit tool reads for "is this card
## routed", and this card is reached through a hook (an attack declaration), which dispatches by event rather than
## through handles(). The IDS entry is what makes the router accept it; this constant is the hook-side registration.
## ITS SIBLING 3281 IS NOT HERE ON PURPOSE: Favorite HERO Shining Flare Wingman's shuffle-5/draw-2/+1000 arm was written
## and never executed by any run, so it was withdrawn from this landing rather than shipped unmeasured. It is kept in
## the working tree at /tmp/3281_work (see the note there) and lands with the cell that proves the arm reachable.
const FAVORITE_HERO_FLAME_WINGMAN := 3280

const FLIP_DOWN_CYCLE_IDS := [2811, 2812, 2814, 2833, 2835, 2839, 2841, 2864, 2874, 3089, 3259]
const UNION_PAIR_IDS := {
	2914: [2937],        # Des Dendle -> Vampiric Orchis
	2915: [2969],        # Second Goblin -> Giant Orc
	2939: [2910],        # Pitch-Dark Dragon -> Dark Blade
	2941: [2905],        # Zombie Tiger -> Decayed Commander
	2947: [2975],        # Burning Beast -> Freezing Beast
	2959: [2943],        # Koitsu -> Aitsu
	2974: [2910],        # Kiryu -> Dark Blade
	2975: [2947],        # Freezing Beast -> Burning Beast
	2989: [],            # Metallizing Parasite - Lunatite -> any face-up monster you control
}
const ARCHFIEND_UPKEEP := {
	2990: 500, # Infernalqueen Archfiend
	2992: 900, # Shadowknight Archfiend
	3022: 500, # Darkbishop Archfiend
	3023: 800, # Terrorking Archfiend
	3048: 500, # Skull Archfiend of Lightning
	3057: 500, # Desrook Archfiend
	3058: 500, # Vilepawn Archfiend
}
const GUARDIAN_EQUIP_REQ := {
	2993: 3081, # Guardian Kay'est <- Rod of Silence - Kay'est
	2995: 3082, # Guardian Ceal <- Shooting Star Bow - Ceal
	3026: 3008, # Guardian Tryce <- Twin Swords of Flashing Light - Tryce
	3028: 3016, # Guardian Grarl <- Gravity Axe - Grarl
	3060: 3052, # Guardian Baou <- Wicked-Breaking Flamberge - Baou
	3062: 3054, # Guardian Elma <- Butterfly Dagger - Elma
}


## Contact Fusion table (same idea as EXTRA_FUSION_RECIPES, but the materials come from the FIELD and are shuffled into the
## Deck as the cost; the Fusion Monster is Special Summoned straight from the Extra Deck, no "Polymerization").
## Each entry is a list of material slots; a slot is the list of internal_ids that fill it.
## 2561 = Elemental HERO Neos (2562 Neos Alius also counts while on the field). 3240-3246 = the Neo-Spacian rows
## (3240 Glow Moss, 3241 Aqua Dolphin, 3242 Air Hummingbird, 3243 Dark Panther, 3244 Grand Mole, 3245 Flare Scarab,
## 3246 Marine Dolphin, which is also treated as "Neo-Spacian Aqua Dolphin").
const CONTACT_FUSION_RECIPES := {
	3210: [[2561, 2562], [3240]],                      # Glow Neos: Neos + Glow Moss
	3211: [[2561, 2562], [3245], [3244]],              # Magma Neos: Neos + Flare Scarab + Grand Mole
	3221: [[2561, 2562], [3242], [3241, 3246]],        # Storm Neos: Neos + Air Hummingbird + Aqua Dolphin
	3222: [[2561, 2562], [3241, 3246]],                # Aqua Neos: Neos + Aqua Dolphin
	3223: [[2561, 2562], [3243]],                      # Dark Neos: Neos + Dark Panther
	3224: [[2561, 2562], [3244]],                      # Grand Neos: Neos + Grand Mole
	3225: [[2561, 2562], [3243], [3240]],              # Chaos Neos: Neos + Dark Panther + Glow Moss
	3226: [[2561, 2562], [3245]],                      # Flare Neos: Neos + Flare Scarab
	3228: [[2561, 2562], [3246]],                      # Marine Neos: Neos + Marine Dolphin
	3261: [[2561, 2562], [3242]],                      # Air Neos: Neos + Air Hummingbird
	3268: [[2561, 2562], [3244], [3243]],              # Nebula Neos: Neos + Grand Mole + Dark Panther
	# Cosmo Neos: Neos + 3 "Neo-Spacian" monsters with different Attributes (checked in _cf_finish).
	3512: [[3500], [3501], [3502]],                 # Timaeus the Knight of Destiny: the three Legendary Knights (to the GY, not the Deck)
	3264: [[2561, 2562], [3240, 3241, 3242, 3243, 3244, 3245, 3246], [3240, 3241, 3242, 3243, 3244, 3245, 3246], [3240, 3241, 3242, 3243, 3244, 3245, 3246]],
}
## Printed "During the End Phase: shuffle this card into the Extra Deck". Marine Neos (3228) and Shining Neos Wingman (3220)
## print no such line, so they are not here. Air Neos (3261), Cosmo Neos (3264) and Nebula Neos (3268) DO print it: they
## were left out of this list, and hero14_recipes_test.gd used to assert their absence, which held the gap shut.
## Their own riders ARE resolved - _cf_end_phase_return below destroys all cards the opponent controls for 3264 and
## banishes all cards on the field face-down for 3268, after the spin succeeds. This list is only which cards the End
## Phase returns at all. (It used to say the riders were unimplemented; stale, corrected 2026-12-10 on bec28405.)
const CONTACT_FUSION_EP_RETURN := [3210, 3211, 3221, 3222, 3223, 3224, 3225, 3226, 3261, 3264, 3268]


## ---- Special Summon by the card's OWN printed procedure: no Spell, materials shuffled back into the Deck ----
## Phantom of Yubel (4016): "1 'Yubel' monster + 1 Fiend monster with 0 ATK/DEF. Must be Special Summoned (from your
## Extra Deck) by shuffling the above cards from your hand, field, and/or GY into the Deck/Extra Deck."
##
## NOT a Contact Fusion and NOT a Fusion Summon. It prints "Must be Special Summoned", not "Must be Fusion Summoned",
## so the summon must not write a fusion record - that is custom_fusion_extra.fuse_srcs(..., fusion_summon = false).
## The two halves it needs already exist and are joined here rather than copied: custom_fusion_extra supplies the slot
## vocabulary (SPEC_YUBEL / SPEC_FIEND_ZERO through ExtraCardEffects.spec_match) and the hand-and-GY sources, and
## fuse_srcs supplies the shuffle-to-Deck destination. Nothing in CONTACT_FUSION_RECIPES is touched, so 3268, 3261,
## 3210-3226, 3264 and 3512 keep the exact route they were measured on.
const OWN_PROCEDURE_RECIPES := {
	4016: [ExtraCardEffects.SPEC_YUBEL, ExtraCardEffects.SPEC_FIEND_ZERO],
}
## Where the own-procedure materials may come from besides the controller's face-up field, which every slot may use.
## 4016 prints "from your hand, field, and/or GY"; the field half is implicit in candidates()/sources().
const OWN_PROCEDURE_LOCS := [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE]


## The greedy plan for slots k.. of `recipe`, or [] when one of them cannot be paid. Used only to drop a slot option
## that would leave the REST of the recipe unpayable - the player is still asked for every slot.
static func _op_plan(duel, p: int, recipe: Array, k: int, used: Array, first_ix: int) -> Array:
	var out: Array = []
	var u: Array = used.duplicate()
	var fi: int = first_ix
	while k < recipe.size():
		var opts: Array = FusionExtra.candidates(duel, p, int(recipe[k]), u, fi, OWN_PROCEDURE_LOCS)
		if opts.is_empty():
			return []
		var pick: Array = opts[0]
		out.append(pick)
		u.append(FusionExtra.src_key(pick))
		if fi == 0:
			fi = int(pick[2])
		k += 1
	return out


## Can the card be offered at all: is every slot payable right now.
static func _op_feasible(duel, p: int, cid: int) -> bool:
	var recipe: Array = OWN_PROCEDURE_RECIPES[cid]
	return _op_plan(duel, p, recipe, 0, [], 0).size() == recipe.size()


## Ask the player for EVERY slot, one legal card included (his rule of 2026-12-20), then summon with exactly the
## sources that were chosen. `chosen` holds the sources answered so far.
static func _op_start(duel, p: int, cid: int, loc: int, slot: int, k: int, chosen: Array) -> int:
	var recipe: Array = OWN_PROCEDURE_RECIPES[cid]
	if k >= recipe.size():
		return _op_finish(duel, p, cid, loc, slot, chosen)
	var used: Array = []
	var first_ix: int = 0
	for src: Array in chosen:
		used.append(FusionExtra.src_key(src))
		if first_ix == 0:
			first_ix = int(src[2])
	var opts: Array = FusionExtra.candidates(duel, p, int(recipe[k]), used, first_ix, OWN_PROCEDURE_LOCS)
	var keep: Array = []
	for o: Array in opts:
		var rest_fi: int = first_ix if first_ix != 0 else int(o[2])
		if _op_plan(duel, p, recipe, k + 1, used + [FusionExtra.src_key(o)], rest_fi).size() == recipe.size() - (k + 1):
			keep.append(o)
	if keep.is_empty():
		return -1
	var labels: Array = []
	for o: Array in keep:
		labels.append("%s (#%d)" % [CustomDuelOps.card_name(duel, int(o[2])), int(o[1]) + 1])
	var title: String = CustomDuelOps.lang_text(
		"اختر مادة %s رقم %d" % [CustomDuelOps.card_name(duel, cid), k + 1],
		"Elige el material %d de %s" % [k + 1, CustomDuelOps.card_name(duel, cid)],
		"Choose material %d for %s" % [k + 1, CustomDuelOps.card_name(duel, cid)])
	var kk := k
	var ch: Array = chosen.duplicate()
	var res: Array = [-1]
	var on_pick := func(sel) -> void:
		res[0] = _op_start(duel, p, cid, loc, slot, kk + 1, ch + [sel])
	var asked: bool = CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
		return CustomDuelOps.ask_pick(duel, p, title, labels, keep, on_pick))
	if asked:
		return int(res[0])
	return _op_start(duel, p, cid, loc, slot, k + 1, chosen + [keep[0]])


## The summon itself, after every slot was chosen. The pre-flight is _cf_finish's, asked before a single card moves:
## the materials on the field free their own zones, which is why the field count is added back to the free zones.
static func _op_finish(duel, p: int, cid: int, loc: int, slot: int, chosen: Array) -> int:
	var field_mats: int = 0
	for src: Array in chosen:
		if int(src[0]) == 0:
			field_mats += 1
	# free_monster_zone answers a ZONE INDEX (-1 when the field is full), not a count: the field materials free their
	# own zones, so a full field is only fatal when every material came from a pile.
	var free_z: int = CustomDuelOps.free_monster_zone(duel, p)
	if (free_z < 0 and field_mats == 0) \
			or CustomDuelOps.extra_deck_locked(duel, p) or CustomDuelOps.ss_lock_refuses(duel, p, cid) \
			or CustomDuelOps.colosseum_blocks(duel, p) or CustomDuelOps.ss_intrinsic_refuses(cid, CustomDuelOps.LOC_FUSION) \
			or not CustomDuelOps.ss_route_ok(duel, cid, false, CustomDuelOps.LOC_FUSION):
		return -1
	var z: int = FusionExtra.fuse_srcs(duel, p, cid, chosen, CustomDuelOps.LOC_DECK, false)
	# Zone of the last finished own-procedure summon, for a caller that got -1 because a material prompt was still open.
	CustomDuelOps.state(duel)["last_own_procedure"] = {"p": p, "cid": cid, "z": z}
	return z

## Elemental HERO Brave Neos (3262): "When this card destroys an opponent's monster by battle: You can add 1
## Spell/Trap from your Deck to your hand that specifically lists the card "Elemental HERO Neos" in its text."
## The set is MEASURED, not guessed, the same way DARK_FUSION_LISTERS_M1 was: every row of
## assets/cards/extra_cards.json was searched for the printed name "Elemental HERO Neos" (and the older
## "Elemental Hero Neos" spelling 3261 and 3311 use), and the Spell/Trap rows that carry it are these nine.
## Monster rows that name it (3210-3228, 3261-3268, 3296, 3293) are not Spells/Traps and cannot be added by this
## clause; 3262 itself names it and is a monster, so the card cannot add itself either.
const NEOS_LISTERS_3262 := [3186, 3287, 3290, 3292, 3294, 3295, 3297, 3311, 3314]


static func _cf_zone_ok(duel, p: int, z: int, ids: Array, used: Array) -> bool:
	if used.has(z) or CustomDuelOps.zone_idx(duel, p, z) == 0 or not CustomDuelOps.is_face_up(duel, p, z):
		return false
	return CustomDuelOps.zone_id(duel, p, z) in ids


static func _cf_feasible(duel, p: int, recipe: Array, k: int, used: Array) -> bool:
	if k >= recipe.size():
		return true
	for z in 5:
		if _cf_zone_ok(duel, p, z, recipe[k], used) and _cf_feasible(duel, p, recipe, k + 1, used + [z]):
			return true
	return false


## Contact Fusion: pick the materials slot by slot. The player chooses for EVERY slot, ONE legal card included (his rule
## of 2026-12-20); only a seat with nobody behind it (CPU, replay, no screen) takes the first card automatically.
static func _cf_start(duel, p: int, cid: int, loc: int, slot: int, k0: int, used0: Array) -> int:
	var recipe: Array = CONTACT_FUSION_RECIPES[cid]
	var k := k0
	var used: Array = used0.duplicate()
	while k < recipe.size():
		var opts: Array = []
		for z in 5:
			if _cf_zone_ok(duel, p, z, recipe[k], used) and _cf_feasible(duel, p, recipe, k + 1, used + [z]):
				opts.append(z)
		if opts.is_empty():
			return -1
		# ONE LEGAL MATERIAL IS STILL A QUESTION (his rule of 2026-12-20). The gate used to be `opts.size() > 1`,
		# so a slot with exactly one legal card was filled by the loop itself and the player never saw it. The count
		# no longer decides; ask_or_queue keeps the question for a local human when the screen is busy (the old
		# direct ask_pick returned false there and the material was taken silently) and returns false only for a
		# seat with nobody behind it, which is where the automatic branch belongs.
		var labels: Array = []
		for oz in opts:
			labels.append("%s (#%d)" % [CustomDuelOps.card_name(duel, CustomDuelOps.zone_id(duel, p, int(oz))), int(oz) + 1])
		var title: String = CustomDuelOps.lang_text(
			"اختر مادة الدمج رقم %d لـ %s" % [k + 1, CustomDuelOps.card_name(duel, cid)],
			"Elige el material %d de %s" % [k + 1, CustomDuelOps.card_name(duel, cid)],
			"Choose Fusion Material %d for %s" % [k + 1, CustomDuelOps.card_name(duel, cid)])
		var kk := k
		var uu: Array = used.duplicate()
		var res: Array = [-1]
		var on_pick := func(zsel) -> void:
			res[0] = _cf_start(duel, p, cid, loc, slot, kk + 1, uu + [int(zsel)])
		var asked: bool = CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
			return CustomDuelOps.ask_pick(duel, p, title, labels, opts, on_pick))
		if asked:
			return int(res[0]) # answered at once (test hook, CPU path): the real zone; still -1 while a screen prompt is open
		used.append(int(opts[0]))
		k += 1
	return _cf_finish(duel, p, cid, loc, slot, used)


static func _cf_finish(duel, p: int, cid: int, loc: int, slot: int, used: Array) -> int:
	var recipe: Array = CONTACT_FUSION_RECIPES[cid]
	# A COST IS NEVER PAID BEFORE THE SUMMON IS KNOWN TO BE POSSIBLE (2026-12-25). The materials are spun into the
	# Deck and the Deck is shuffled a few lines below, BEFORE special_summon_from_pile - and that primitive has several
	# early returns that then leave the player with three monsters gone, a shuffled Deck and no monster. The shuffle
	# cannot be undone, so a restore is not a fix: ask the whole set BEFORE the first spin. Same pre-flight as
	# _miracle_finish (custom_effects_spells.gd:4768), which asks it before it banishes a single material, and the same
	# set special_summon_from_pile itself refuses on (:5061, :5090, :5104, :5116). free_monster_zone is read with the
	# material zones added back, because the cost is what frees them. Measured on hero_3268_colosseum_refusal.json:
	# without this, Kaiser Colosseum 2930 makes the contact fusion pay its cost and summon nothing.
	if CustomDuelOps.free_monster_zone(duel, p) + used.size() < 1 \
			or CustomDuelOps.extra_deck_locked(duel, p) or CustomDuelOps.ss_lock_refuses(duel, p, cid) \
			or CustomDuelOps.colosseum_blocks(duel, p) or CustomDuelOps.ss_intrinsic_refuses(cid, CustomDuelOps.LOC_FUSION) \
			or not CustomDuelOps.ss_route_ok(duel, cid, false, CustomDuelOps.LOC_FUSION):
		return -1
	for i in used.size():
		if not _cf_zone_ok(duel, p, int(used[i]), recipe[i], used.slice(0, i)):
			return -1
	# Cosmo Neos (3264): the three Neo-Spacians must have different Attributes (slots 1-3).
	if cid == 3264:
		var seen_attr: Array = []
		for i in range(1, used.size()):
			var ci: int = CustomDuelOps.zone_idx(duel, p, int(used[i]))
			var pr: int = duel.cards.prop(ci & 0xfff)
			var at: int = (pr >> 29) & 7
			if seen_attr.has(at):
				return -1
			seen_attr.append(at)
	var to_gy: bool = cid == 3512 # Timaeus the Knight of Destiny: "by sending the above cards you control to the Graveyard"
	for z in used:
		if to_gy:
			CustomDuelOps.send_zone_to_gy(duel, p, int(z))
		else:
			CustomDuelOps.spin_zone(duel, p, int(z)) # cost: shuffle the materials into the Deck
	if not to_gy:
		CustomDuelOps.shuffle_deck(duel, p)
	var nz: int = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
	# Zone of the last finished contact fusion, for callers that got -1 because the material prompt was still open
	# (screen path): {p, cid, z}. The summon is complete once this is set for the card.
	CustomDuelOps.state(duel)["last_contact_fusion"] = {"p": p, "cid": cid, "z": nz}
	return nz


## Neo Space (3292) is face up on either side and cid is a Neos Fusion: the End Phase shuffle is waived.
## The field read is the whole condition - the card is a Field Spell, so "on the field" is the only state it has.
static func _neo_space_waives_shuffle(duel, cid: int) -> bool:
	if not ExtraCardEffects._neos_or_neos_fusion(cid):
		return false
	for np in 2:
		if CustomDuelOps.has_faceup_id(duel, np, 3292):
			return true
	return false


## End Phase: shuffle the Neos fusion into the Extra Deck, then the riders printed on Magma Neos / Storm Neos.
static func _cf_end_phase_return(duel, pl: int, z: int, cid: int) -> void:
	# Neo Space (3292) clause 2: a Fusion Monster that lists "Elemental HERO Neos" as a material "does not have to
	# be shuffled into the Extra Deck during the End Phase" while Neo Space is on the field. The waiver is on the
	# SHUFFLE, so the riders printed on 3264/3268/3211/3221 - all worded "and if you do" - do not happen either;
	# returning here is what makes that true, and it is why this is one change and not five.
	# Read from the field at the moment the End Phase resolves, not cached in a flag: Neo Space can leave mid-turn.
	# NOT DONE HERE, and it is a separate defect rather than an omission: the shuffle is mandatory in this code for
	# every Neos Fusion, while the printed clause says "does not have to", which is the player's choice. That is the
	# player-choice class (todo-01M8R35C8W757GKR1SCDQHC4MR), not this fix, and it is unchanged by this patch.
	if _neo_space_waives_shuffle(duel, cid):
		return
	if not CustomDuelOps.spin_zone(duel, pl, z):
		return
	if cid == 3264: # Cosmo Neos: "Shuffle this card into the Extra Deck, and if you do, destroy all cards your opponent controls."
		for cz in range(10, 4, -1):
			if CustomDuelOps.zone_idx(duel, 1 - pl, cz) != 0:
				CustomDuelOps.destroy_zone(duel, 1 - pl, cz)
		for cz2 in range(4, -1, -1):
			if CustomDuelOps.zone_idx(duel, 1 - pl, cz2) != 0:
				CustomDuelOps.destroy_zone(duel, 1 - pl, cz2)
		return
	if cid == 3268: # Nebula Neos: "Shuffle this card into the Extra Deck, and if you do, banish all cards on the field face-down."
		for np in 2:
			for nz in range(10, -1, -1):
				if CustomDuelOps.zone_idx(duel, np, nz) != 0:
					CustomDuelOps.banish_zone(duel, np, nz, true)
		return
	if cid == 3211: # Magma Neos: if shuffled this way, return all cards on the field to the hand
		for q in 2:
			for zz in range(10, -1, -1):
				if CustomDuelOps.zone_idx(duel, q, zz) != 0:
					CustomDuelOps.bounce_zone(duel, q, zz)
	elif cid == 3221: # Storm Neos: if shuffled this way, shuffle all cards on the field into the Deck
		for q in 2:
			for zz in range(10, -1, -1):
				if CustomDuelOps.zone_idx(duel, q, zz) != 0:
					CustomDuelOps.spin_zone(duel, q, zz)
			CustomDuelOps.shuffle_deck(duel, q)
	elif cid == 3225: # Chaos Neos: "Shuffle this card into the Extra Deck, and if you do, Set all face-up monsters on the field."
		# The printed rider had no branch here, so the shuffle happened and the Set never did. Monsters only (zones 0-4):
		# the clause says monsters, and 3225 itself has already left the field through spin_zone above, so it cannot Set itself.
		for q in 2:
			for zz in range(4, -1, -1):
				if CustomDuelOps.zone_idx(duel, q, zz) != 0 and CustomDuelOps.is_face_up(duel, q, zz):
					CustomDuelOps.change_position(duel, q, zz, 1, 0)


## Valkyrie Sechste (3903) clause 1 searches a "Valkyrie" monster from the Deck. The archetype in this pool is the
## six monsters 3903-3908; membership is by internal id, never by the word in the name (the same trap the HERO lane
## recorded: a comment that says "there is no list" is a claim, and counting names is not counting handlers).
const VALKYRIE_MONSTER_IDS: Array[int] = [3903, 3904, 3905, 3906, 3907, 3908]
## Every "Valkyrie" CARD in the pool, monsters and Spells alike (3901 Ride of the Valkyries, 3909 Valkyrie's
## Embrace). Valkyrie Erda's gate says "by the effect of a Valkyrie card", not "monster", so a Valkyrie Spell that
## summons it qualifies. Membership is by internal id, never by the word in the name.
const VALKYRIE_CARD_IDS: Array[int] = [3901, 3903, 3904, 3905, 3906, 3907, 3908, 3909]


## Cards this module implements whose only arms are HOOKS (on_summon_or_flip, on_destroyed, on_battle_end,
## on_damage_calc, on_fusion_summon, has_pierce), with no can_activate / resolve / can_special_summon /
## can_normal_summon arm and therefore no IDS entry. handles() answered false about them, so the router skipped
## the card AND every census built on handles() counted it as unimplemented while its hook ran.
## MEASURED 2026-12-12 at main 42113bd, each GREEN in a cell that asserts a delta the act produced:
##   3184 Darkbright     piercing battle damage        hero11_battle_three.json (+ control)
##   3187 Shadow Mist    GY add on destroy and on send hero_3187_shadowmist.json (4 cells)
##   3202 Inferno        +1000 in the Damage Step     hero11_battle_three.json (+ 2 controls)
##   3235 Necroid Shaman destroy + revive to the opponent probe_clause_3235.json (+ 2 controls)
##   3250 Great Tornado  halve all opponent monsters  hero11_3250_3267_fusion.json (+ control)
##   3267 Gaia           halve one and gain it        hero11_3250_3267_fusion.json
##   3269 Flash          pay four and recover a Spell hero35_flash_exact_grave.json (6 cells + control)
## 3188 Rampart Blaster lives in custom_effects_monsters_1.gd's HOOK_ONLY_IDS (its arm is can_attack_defense).
## Keep in step with tools/audit_custom_effects_ids.py: an id named in a non-routing function belongs here.
const HOOK_ONLY_IDS: Array[int] = [3184, 3187, 3202, 3230, 3232, 3233, 3235, 3250, 3267, 3269, 3654, 3688, 3934, 3951]


static func handles(cid: int) -> bool:
	return cid in IDS or cid in HOOK_ONLY_IDS or CONTACT_FUSION_RECIPES.has(cid) or OWN_PROCEDURE_RECIPES.has(cid)


## Black Metal Dragon / Red-Eyes Baby Dragon: equip the card in `loc`/`slot` (hand, GY or its own
## Monster Zone) to the Monster Zone `tz` as an equipped monster, the way Union monsters do.
static func _equip_monster_to(duel, p: int, loc: int, slot: int, tz: int) -> bool:
	var eq_z: int = CustomDuelOps.free_st_zone(duel, p)
	if eq_z < 0 or tz < 0:
		return false
	if loc == CustomDuelOps.LOC_FIELD_MONSTER:
		var eqm_cid: int = CustomDuelOps.zone_id(duel, p, slot)
		var tmp: int = duel.m.local(4)
		duel.m.set_u32(tmp, CustomDuelOps.zone_entry(duel, p, slot))
		if CustomDuelOps.is_joey(duel):
			duel.f570790(p, slot, 0)
			duel.f5686e0(p, eq_z, tmp, 1)
		else:
			duel.f542c40(p, slot)
			duel.f5423a0(p, eq_z - 5, tmp, 1)
		CustomDuelOps.net_rep_send_zone_move(duel, p, slot, p, eq_z, eqm_cid, true, false)
	else:
		eq_z = CustomDuelOps.set_st_from_pile(duel, p, loc, slot, p, true)
		if eq_z < 5:
			return false
	CustomDuelOps.link_equip(duel, p, eq_z, p, tz)
	CustomDuelOps.set_zflag_net(duel, p, eq_z, "union_equipped", true)
	return true


## Black Metal Dragon: the face-up "Red-Eyes" monster it can be equipped to (other than itself).
static func _bmd_target(duel, p: int, self_z: int) -> int:
	var pick: Dictionary = CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and zz != self_z and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.name_matches(d, idx, "red-eyes"), true, false)
	if pick.is_empty():
		return -1
	return int(pick["z"])


## The Black Stone of Legend: a Level 7 or lower "Red-Eyes" monster. The current official text has no
## exclusion for "Red-Eyes B. Chick" (3136); the old print did, and the engine carried it. Removed 2026-12-09.
static func _stone_pred() -> Callable:
	return func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "red-eyes") and CustomDuelOps.monster_level(d, idx) <= 7


## Red-Eyes Black Meteor Dragon: a Level 5 or higher Normal Monster in the hand or Deck, as (location, index).
static func _meteor_cost(duel, p: int) -> Vector2i:
	var pred := func(d, idx, _i): return CustomDuelOps.is_normal_monster(d, idx) and CustomDuelOps.monster_level(d, idx) >= 5
	var hi: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, pred, false)
	if hi >= 0:
		return Vector2i(CustomDuelOps.LOC_HAND, hi)
	var di: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, pred, false)
	if di >= 0:
		return Vector2i(CustomDuelOps.LOC_DECK, di)
	return Vector2i(-1, -1)


## Red-Eyes Alternative Black Dragon: the "Red-Eyes" card to Tribute, as (location, zone or hand
## index). The field is preferred, then the hand (never the card being summoned). (-1, -1) if none.
## Neos Wiseman (3296): the face-up field zones it sends to the GY as its Special Summon cost, or empty when either
## material is missing. Both are printed by name and both must be face up, so the set is fixed, not chosen.
static func _nw_materials(duel, p: int) -> Array:
	var neos: int = CustomDuelOps.find_zone_of_id(duel, p, 2561, true)
	var yubel: int = CustomDuelOps.find_zone_of_id(duel, p, 3230, true)
	if neos < 0 or yubel < 0 or neos == yubel:
		return []
	return [neos, yubel]


## Elemental HERO Neo Bubbleman (3206): the face-up zone of an "Elemental HERO Bubbleman" (2556) the controller can
## send as its summon cost, or -1. The card names the material, so it is found, never chosen.
static func _nb_bubbleman_zone(duel, p: int) -> int:
	return CustomDuelOps.find_zone_of_id(duel, p, 2556, true)


## Elemental HERO Neo Bubbleman (3206): "Destroy an opponent's monster that battles this card at the end of the Damage
## Step." A zone that is already empty (the battle destroyed it) is nothing to destroy, not an error.
static func _nb_destroy_battled(duel, p: int, z: int) -> void:
	if z < 0 or z > 4:
		return
	if CustomDuelOps.zone_idx(duel, p & 1, z) == 0:
		return
	CustomDuelOps.destroy_zone(duel, p & 1, z)


static func _alt_black_tribute(duel, p: int, self_slot: int) -> Vector2i:
	var pick: Dictionary = CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.name_matches(d, idx, "red-eyes"), false, false)
	if not pick.is_empty():
		return Vector2i(CustomDuelOps.LOC_FIELD_MONSTER, int(pick["z"]))
	var hi: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, i): return i != self_slot and CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "red-eyes"), false)
	if hi >= 0:
		return Vector2i(CustomDuelOps.LOC_HAND, hi)
	return Vector2i(-1, -1)


## Monstruos Red-Eyes que se pueden ofrendar: campo (boca arriba) y mano, sin la propia carta.
static func _alt_black_candidates(duel, p: int, self_slot: int) -> Array:
	var out: Array = []
	for z in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, z) and CustomDuelOps.name_matches(duel, idx, "red-eyes"):
			out.append(Vector2i(CustomDuelOps.LOC_FIELD_MONSTER, z))
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		var hidx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i)
		if i != self_slot and hidx != 0 and CustomDuelOps.is_monster(duel, hidx) and CustomDuelOps.name_matches(duel, hidx, "red-eyes"):
			out.append(Vector2i(CustomDuelOps.LOC_HAND, i))
	return out


static func _alt_black_ask(duel, p: int, cid: int, loc: int, slot: int, cands: Array, k: int) -> bool:
	var c: Vector2i = cands[k]
	var cidx: int = CustomDuelOps.zone_idx(duel, p, c.y) if c.x == CustomDuelOps.LOC_FIELD_MONSTER else CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, c.y)
	var nm: String = CustomDuelOps.card_name(duel, CustomDuelOps.raw_id(duel, cidx))
	var where_ar: String = "من الملعب" if c.x == CustomDuelOps.LOC_FIELD_MONSTER else "من اليد"
	var where_es: String = "del campo" if c.x == CustomDuelOps.LOC_FIELD_MONSTER else "de la mano"
	var where_en: String = "from the field" if c.x == CustomDuelOps.LOC_FIELD_MONSTER else "from your hand"
	var text: String = CustomDuelOps.lang_text(
		"ضحِّ بـ %s (%s) للاستدعاء الخاص؟\nنعم = هذه البطاقة، لا = البطاقة التالية." % [nm, where_ar],
		"¿Ofrendar a %s (%s) para la Invocación Especial?\nSí = esta carta, No = la siguiente." % [nm, where_es],
		"Tribute %s (%s) for the Special Summon?\nYes = this card, No = the next candidate." % [nm, where_en])
	var pick := func() -> void:
		_alt_black_finish(duel, p, cid, loc, slot, c)
	var nxt := func() -> void:
		if k + 2 >= cands.size():
			_alt_black_finish(duel, p, cid, loc, slot, cands[cands.size() - 1])
		elif not _alt_black_ask(duel, p, cid, loc, slot, cands, k + 1):
			_alt_black_finish(duel, p, cid, loc, slot, cands[k + 1])
	return CustomDuelOps.ask_optional(duel, p, text, pick, nxt)


static func _fenrir_finish(duel, p: int, cid: int, loc: int, slot: int, a: int, b: int) -> int:
	if a < 0 or b < 0 or a == b or not can_special_summon(duel, p, cid, loc, slot):
		return -1
	var hi: int = maxi(a, b)
	var lo: int = mini(a, b)
	# Necrovalley (2846): the two banishes are the whole of this summon ("can only be Special Summoned by removing
	# 2 WATER monsters in your Graveyard from play"), so a refused banish must not leave a free Special Summon
	# behind. hi is banished first because it is the higher pile index: taking it out does not shift lo.
	# Fenrir prints no once-per-turn, so there is no mark to hold back on a refused banish.
	if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, hi) <= 0:
		return -1
	if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, lo) <= 0:
		return -1
	var z: int = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
	if z >= 0:
		# The deferred finish skips the special_summon wrapper tail: run it here (harmless if it also runs after a synchronous call).
		CustomCardEffects.on_continuous_enforce(duel)
		CustomCardEffects.check_and_apply_win(duel)
		CustomDuelOps.sync_visuals(duel)
	return z


static func _alt_black_finish(duel, p: int, cid: int, loc: int, slot: int, alt_tr: Vector2i) -> int:
	if alt_tr.x < 0 or not can_special_summon(duel, p, cid, loc, slot):
		return -1
	CustomDuelOps.mark_hopt(duel, p, 3133)
	var alt_slot: int = slot
	if alt_tr.x == CustomDuelOps.LOC_FIELD_MONSTER:
		CustomDuelOps.tribute_zone(duel, p, alt_tr.y)
	else:
		CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, alt_tr.y, p, CustomDuelOps.LOC_GRAVE)
		if alt_tr.y < slot:
			alt_slot -= 1
	var alt_z: int = CustomDuelOps.special_summon_from_pile(duel, p, loc, alt_slot, p, true, false)
	return alt_z


static func is_spirit(_cid: int) -> bool:
	return false


## 2026-12-17 (Earthbound batch). The three "Earthbound Immortal" monsters added that day print four clauses word
## for word: only one may be on the field, it destroys itself while no face-up Field Spell is up, the opponent cannot
## target it for attacks, and it can attack directly. One table serves all three so they cannot drift apart; the attack
## and direct-attack halves are read in custom_card_effects.gd (can_attack_target / can_direct_attack).
## 3981 Earthbound Immortal Chacu Challhua is the fourth member: it is already in the pool from the 2026-12-15 batch
## with the same four clauses and had NO handler at all, so its four shared clauses are enforced here and its own two
## clauses are the 3981 arms in can_activate / resolve / on_standby_tick.
## 2026-12-19 (this batch): 4007 Earthbound Immortal Ccarayhua and 4008 Wiraqocha Rasca join the same four clauses.
const EB_IMMORTAL_IDS: Array[int] = [3981, 3997, 4000, 4001, 4007, 4008]
## The pck's card row carries no Tuner bit, so "a Fiend Tuner" is read from this list: the two Tuners the 17 Dec batch
## adds are the only ones in the pack. A third Tuner must be added here - the same "keep it in step with the pool" rule
## extra_card_effects.gd:251 records for EARTHBOUND_IDS.
const EB_TUNER_IDS: Array[int] = [4005, 4006]


static func _eb_immortal_on_field(duel, skip_p: int, skip_z: int) -> bool:
	for eb_p in 2:
		for eb_z in 5:
			if eb_p == skip_p and eb_z == skip_z:
				continue
			if CustomDuelOps.zone_idx(duel, eb_p, eb_z) != 0 and CustomDuelOps.is_face_up(duel, eb_p, eb_z) \
					and CustomDuelOps.zone_id(duel, eb_p, eb_z) in EB_IMMORTAL_IDS:
				return true
	return false


static func _field_zone_occupied(duel) -> bool:
	# "a card in a Field Zone" is either player's, and face-down counts: the text says card, not face-up card. The
	# face-up-only reading lives in CustomDuelOps.has_faceup_field_spell and is a different clause.
	for fz_p in 2:
		if CustomDuelOps.zone_idx(duel, fz_p, CustomDuelOps.LOC_FIELD_SPELL) != 0:
			return true
	return false


static func _eb_tuner_row(d, idx: int) -> bool:
	return CustomDuelOps.raw_id(d, idx) in EB_TUNER_IDS and CustomDuelOps.monster_race(d, idx) == 3 \
		and CustomDuelOps.monster_level(d, idx) <= 3


static func _eb_tuner_in_deck(duel, p: int) -> int:
	for et_i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK):
		if _eb_tuner_row(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, et_i)):
			return et_i
	return -1


static func _gk_ss(duel, p: int) -> void:
	# Ground Keeper: "Special Summon 1 Level 5 or lower 'Earthbound' monster from your Deck or GY, except 'Earthbound
	# Prisoner Ground Keeper'". Both piles are offered as ONE list because the printed text names one choice, and the
	# "Earthbound" test is the NAME every member prints (the rule extra_card_effects.gd:251 records), not an id list.
	var gk_rows: Array = []
	for gk_loc in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE]:
		for gk_i in CustomDuelOps.pile_count(duel, p, gk_loc):
			var gk_idx: int = CustomDuelOps.pile_idx(duel, p, gk_loc, gk_i)
			if gk_idx == 0 or CustomDuelOps.raw_id(duel, gk_idx) == 4005:
				continue
			if CustomDuelOps.raw_id(duel, gk_idx) in EB_IMMORTAL_IDS and _eb_immortal_on_field(duel, -1, -1):
				# "There can only be 1 'Earthbound Immortal' monster on the field" is enforced at the two gates the engine
				# asks for a card's OWN summon, and CustomDuelOps.special_summon_from_pile does not ask them. This arm is the
				# one route in the pool that could put a second one on the field, so it refuses the candidate itself rather
				# than shipping a clause the rule does not reach.
				continue
			if CustomDuelOps.is_monster(duel, gk_idx) and CustomDuelOps.name_matches(duel, gk_idx, "earthbound") \
					and CustomDuelOps.monster_level(duel, gk_idx) <= 5:
				gk_rows.append([gk_loc, gk_i])
	if gk_rows.is_empty():
		return
	CustomDuelOps.choose_rows_then(duel, p, gk_rows, CustomDuelOps.lang_text(
		"حامي الأرض: استدعاء وحش أرضي من المستوى 5 أو أقل من المجموعة أو المقبرة؟",
		"Guardián Terrestre: ¿Invocar un monstruo Terrestre de Nivel 5 o menos del Deck o Cementerio?",
		"Ground Keeper: Special Summon 1 Level 5 or lower Earthbound monster from your Deck or GY?"),
		func(gk_row_loc: int, gk_row_i: int) -> void:
			CustomDuelOps.special_summon_from_pile(duel, p, gk_row_loc, gk_row_i, p, true, false))


static func _lw_add(duel, p: int) -> void:
	# Line Walker: "add 1 'Earthbound Prison' or 'Harmonic Synchro Fusion' from your Deck or GY to your hand."
	# Earthbound Prison is 3994 in this pack. Harmonic Synchro Fusion is in NO TABLE in this tree (searched by name
	# across assets/cards/extra_cards.json and the data pack: zero rows), so the search can only ever find 3994 - the
	# honest shape 3706's arm records for Obsidim, and a NAMED GAP rather than a narrowed clause.
	var lw_rows: Array = []
	for lw_loc in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE]:
		for lw_i in CustomDuelOps.pile_count(duel, p, lw_loc):
			var lw_idx: int = CustomDuelOps.pile_idx(duel, p, lw_loc, lw_i)
			if lw_idx != 0 and CustomDuelOps.raw_id(duel, lw_idx) == 3994:
				lw_rows.append([lw_loc, lw_i])
	if lw_rows.is_empty():
		return
	CustomDuelOps.choose_rows_then(duel, p, lw_rows, CustomDuelOps.lang_text(
		"مراقب الحد: أضف السجن الأرضي من المجموعة أو المقبرة؟",
		"Vigía del Confín: ¿añadir Prisión Terrestre del Deck o Cementerio?",
		"Line Walker: add 1 Earthbound Prison from your Deck or GY?"),
		func(lw_row_loc: int, lw_row_i: int) -> void:
			CustomDuelOps.add_from_pile_to_hand(duel, p, lw_row_loc, lw_row_i))


static func _controls_any_card(duel, p: int) -> bool:
	# "a card you control" is a card in any of your zones: Monster, Spell/Trap or Field. zone_idx covers 0..10.
	for ca_z in 11:
		if CustomDuelOps.zone_idx(duel, p, ca_z) != 0:
			return true
	return false


static func _shara_hand_fiend(duel, p: int) -> int:
	# Oni of Shara's own copy cannot be the Fiend it summons - it is the card paying the cost.
	for sf_i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		var sf_idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, sf_i)
		if sf_idx != 0 and CustomDuelOps.raw_id(duel, sf_idx) != 3998 \
				and CustomDuelOps.is_monster(duel, sf_idx) and CustomDuelOps.monster_race(duel, sf_idx) == 3:
			return sf_i
	return -1


static func _shara_gy_trigger(duel, p: int) -> void:
	# Oni of Shara: "If a card(s) on the field is destroyed by card effect (except the effect of 'Unchained Oni of
	# Shara') or by battle, while this card is in your GY: You can add this card to your hand or Special Summon it, but
	# place it on the bottom of the Deck when it leaves the field."
	# THE RIDER IS A NAMED GAP: the tree keeps no per-copy marker on a card that has already reached the GY, so "the
	# copy summoned this way goes to the bottom when it leaves" cannot be told apart from any other copy of it. The
	# add-or-summon half IS written.
	if int(CustomDuelOps.pflags(duel, p).get("shara_own_destroy", 0)) == 1:
		# The destroy the card's own first effect just performed is excluded by the printed text. The flag is consumed
		# by the first destroy it meets.
		CustomDuelOps.set_pflag_net(duel, p, "shara_own_destroy", 0)
		return
	if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3998) < 0:
		return
	if not CustomDuelOps.can_hopt(duel, p, 3998, 1):
		return
	var sg_texts: Array = []
	var sg_bodies: Array = []
	sg_texts.append(CustomDuelOps.lang_text("شارا: أضف هذه البطاقة إلى يدك؟", "Shara: ¿añadir esta carta a tu mano?", "Oni of Shara: add this card to your hand?"))
	sg_bodies.append(func() -> void:
		CustomDuelOps.mark_hopt(duel, p, 3998, 1)
		var sg_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3998)
		if sg_i >= 0:
			CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, sg_i))
	sg_texts.append(CustomDuelOps.lang_text("شارا: استدعاء هذه البطاقة استدعاءً خاصًا؟", "Shara: ¿Invocar esta carta por Procedimiento Especial?", "Oni of Shara: Special Summon this card?"))
	sg_bodies.append(func() -> void:
		CustomDuelOps.mark_hopt(duel, p, 3998, 1)
		var ss_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3998)
		if ss_i >= 0:
			CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, ss_i, p, true, false))
	CustomDuelOps.optional_one_of(duel, p, sg_texts, sg_bodies, 0)


static func _sharvara_set(duel, p: int) -> void:
	# Sharvara: "If this card is sent to the GY: You can Set 1 'Unchained' Spell/Trap directly from your Deck." The
	# archetype is the printed NAME, not an id list, and the pool carries exactly one such card today (3988 Abominable
	# Chamber of the Unchained); a second one lands in the search for free.
	if not CustomDuelOps.can_hopt(duel, p, 4003):
		return
	var sv_rows: Array = []
	for sv_i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK):
		var sv_idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, sv_i)
		if sv_idx != 0 and (CustomDuelOps.is_spell(duel, sv_idx) or CustomDuelOps.is_trap(duel, sv_idx)) \
				and CustomDuelOps.name_matches(duel, sv_idx, "unchained"):
			sv_rows.append([CustomDuelOps.LOC_DECK, sv_i])
	if sv_rows.is_empty():
		return
	CustomDuelOps.mark_hopt(duel, p, 4003)
	CustomDuelOps.choose_rows_then(duel, p, sv_rows, CustomDuelOps.lang_text(
		"شارفارا: ضع بطاقة المتحرر من نوع سحر أو فخ من مجموعتك؟",
		"Sharvara: ¿Colocar una Mágica/Trampa Desencadenado de tu Deck?",
		"Sharvara: Set 1 Unchained Spell/Trap from your Deck?"),
		func(sv_loc: int, sv_pi: int) -> void:
			CustomDuelOps.set_st_from_pile(duel, p, sv_loc, sv_pi, p, false))


static func _wr_own_count(duel, p: int) -> int:
	# How many cards this player controls (Monster 0-4 and Spell/Trap 5-9): the target-count cap for 4008.
	var n: int = 0
	for wr_z in 10:
		if CustomDuelOps.zone_idx(duel, p & 1, wr_z) != 0:
			n += 1
	return n


static func _wr_ask_count(duel, p: int, self_z: int, cap: int) -> void:
	# Wiraqocha Rasca 4008 asks HOW MANY of the 1..cap it may take, then _wr_pick takes exactly that many with the
	# same picker a fixed-count card uses. One ask and one pick, so the count and the picks cannot disagree.
	var wr_labels: Array = []
	var wr_tokens: Array = []
	for wr_n in range(1, cap + 1):
		wr_labels.append(str(wr_n))
		wr_tokens.append(wr_n)
	CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("ويراكوتشا راسكا: كم بطاقة تخلطها في المجموعة؟", "Wiraqocha Rasca: ¿cuántas cartas barajas al Deck?", "Wiraqocha Rasca: shuffle how many cards into the Deck?"), wr_labels, wr_tokens, func(tok) -> void:
		_wr_pick(duel, p, self_z, int(tok)))


static func _wr_pick(duel, p: int, self_z: int, n: int) -> void:
	var wr_pred := func(_d, pl, zz, _idx) -> bool: return pl == (p & 1) and zz < 10
	CustomDuelOps.pick_zones_then(duel, p, wr_pred, n, false, func(chosen: Array) -> void:
		_wr_apply(duel, p, self_z, chosen), CustomDuelOps.lang_text("اختر بطاقاتك", "Elige tus cartas", "Wiraqocha Rasca: pick your cards"))


static func _wr_apply(duel, p: int, self_z: int, chosen: Array) -> void:
	# "shuffle them into the Deck, then discard the same number of random cards from your opponent's hand (or as many
	# as possible), and if you do, this card gains 1000 ATK for each card discarded by this effect." The ATK gain
	# counts what was actually DISCARDED, not what was targeted: a hand of 1 against 3 targets discards 1 and gains
	# 1000, which is the printed "or as many as possible" rider read where it bites.
	var wr_spun: int = 0
	for wr_pair in chosen:
		var wr_p2: int = int((wr_pair as Array)[0])
		var wr_z2: int = int((wr_pair as Array)[1])
		if CustomDuelOps.zone_idx(duel, wr_p2, wr_z2) != 0 and CustomDuelOps.spin_zone(duel, wr_p2, wr_z2, false):
			wr_spun += 1
	if wr_spun <= 0:
		return
	CustomDuelOps.shuffle_deck(duel, p & 1)
	var wr_disc: int = CustomDuelOps.discard_random(duel, 1 - (p & 1), wr_spun)
	if wr_disc > 0 and CustomDuelOps.zone_idx(duel, p & 1, self_z) != 0 \
			and CustomDuelOps.raw_id(duel, CustomDuelOps.zone_idx(duel, p & 1, self_z)) == 4008:
		CustomDuelOps.add_stat_mod(duel, p & 1, self_z, 1000 * wr_disc, 0, false)


static func _kamra_wipe(duel, p: int) -> void:
	# Kamra: "If this card on the field is destroyed by card effect: You can destroy all monsters on the field." Both
	# sides, every monster, face-up or face-down - the text says monsters, not face-up monsters.
	if not CustomDuelOps.can_hopt(duel, p, 4004, 1):
		return
	CustomDuelOps.mark_hopt(duel, p, 4004, 1)
	CustomDuelOps.optional_effect(duel, p, 4004, func() -> void:
		for kw_p in 2:
			for kw_z in 5:
				if CustomDuelOps.zone_idx(duel, kw_p, kw_z) != 0:
					CustomDuelOps.destroy_zone(duel, kw_p, kw_z))


static func can_normal_summon(duel, p: int, cid: int, is_set := false) -> bool:
	p &= 1
	if cid in EB_IMMORTAL_IDS and _eb_immortal_on_field(duel, -1, -1):
		# "There can only be 1 'Earthbound Immortal' monster on the field." BOTH sides are read: the restriction is
		# about the field, not about one player's board, so a second copy cannot be Normal Summoned or Set while any
		# is face-up anywhere.
		return false
	if CustomLegendary.handles(cid):
		return CustomLegendary.can_normal_summon(duel, p, cid, is_set)
	if cid in [2833, 3034, 3070, 3085, 3133]:
		return false
	if cid in [3231, 3234, 3296, 3206, 3272]: # "Cannot be Normal Summoned or Set."
		return false
	if cid in [3979, 3980]: # Rainbow Dragon / Rainbow Dark Dragon: "Cannot be Normal Summoned/Set."
		return false
	if cid == 3683: # Destiny HERO - Plasma: "Cannot be Normal Summoned/Set."
		return false
	if cid == 3683: # Destiny HERO - Plasma: "Cannot be Normal Summoned/Set."
		return false
	if cid == 2885 and not is_set: # Dark Dust Spirit cannot be SS, can NS
		return true
	if cid == 3023 and not is_set: # Terrorking Archfiend requires Archfiend on field
		return _has_archfiend_on_field(duel, p)
	if GUARDIAN_EQUIP_REQ.has(cid):
		var eq_id := int(GUARDIAN_EQUIP_REQ[cid])
		return CustomDuelOps.has_faceup_id(duel, p, eq_id)
	return true


## Destiny HERO - Dreadnought Servant (3209) clause 2: the "1 card your opponent controls" it places on top of
## the Deck. Any card they control, monster zone or S/T zone, face-up or face-down - the text names no other limit.
static func _dhs_opp_pred(opp: int) -> Callable:
	return func(d, pl: int, zz: int, idx: int) -> bool:
		return pl == opp and zz < 10 and idx != 0


## Evil HERO Vicious Claws (3618): the "1 HERO monster on the field" its hand Special Summon targets. Face-up only -
## a face-down monster has no name to match, and the card says "target", so it is the same set choose_zone_then offers.
static func _vclaws_pred() -> Callable:
	return func(d, pl: int, zz: int, idx: int) -> bool:
		return zz < 5 and idx != 0 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.name_matches(d, idx, "hero")


## Evil HERO Infernal Prodigy (3696): "If you control no monsters" - the gate for its hand Special Summon.
## Destiny HERO - Dunker (3643): "1 "Destiny HERO" card" in the hand - the archetype, so the name test, not HERO_IDS.
static func _destiny_card_pred() -> Callable:
	return func(d, idx, _s) -> bool: return CustomDuelOps.name_matches(d, idx, "destiny hero")


## Destiny HERO - Plasma (3683): the Spell/Trap zones of `p` that hold a monster Plasma at zone `z` equipped to
## itself with its own effect. "(max. 1)" is read from these zones, so the cap and the ATK bonus cannot drift apart.
static func _plasma_equip_zones(duel, p: int, z: int) -> Array:
	var out: Array = []
	for pz in range(5, 10):
		if not bool(CustomDuelOps.zflags(duel, p, pz).get("plasma_equip", false)):
			continue
		var t: Dictionary = CustomDuelOps.get_equip_target(duel, p, pz)
		if int(t.get("target_z", -1)) == z:
			out.append(pz)
	return out


## Evil HERO Sinister Necrom (3646): "1 "Evil HERO" monster from your hand or Deck, except "Evil HERO Sinister
## Necrom". A Fusion Monster cannot be Special Summoned from the hand or Deck, so the Extra Deck is excluded.
static func _necrom_pred() -> Callable:
	return func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "evil hero") \
			and CustomDuelOps.raw_id(d, idx) != 3646 and not CustomDuelOps.is_extra_deck_monster(d, idx)


static func _heroic_faceup_count(duel, p: int) -> int:
	# "Heroic" is a name match, not an id list: the family spans 3229, 3238, 3239, 3620, 3624, 3637, 3638, 3647 and
	# the Spell/Trap rows, and CustomDuelOps.name_matches is the single function every "named X" effect here calls.
	var n := 0
	for hz in 5:
		var h_idx: int = CustomDuelOps.zone_idx(duel, p & 1, hz)
		if h_idx != 0 and CustomDuelOps.is_face_up(duel, p & 1, hz) and CustomDuelOps.name_matches(duel, h_idx, "heroic"):
			n += 1
	return n


static func _controls_no_monsters(duel, p: int) -> bool:
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0:
			return false
	return true


## Heroic Challenger - Morning Star (3239): face-up Warriors you control.
static func _morning_star_warriors(duel, p: int) -> int:
	var n := 0
	for z in 5:
		if CustomDuelOps.zone_idx(duel, p, z) != 0 and CustomDuelOps.is_face_up(duel, p, z) \
				and CustomDuelOps.ctype(duel, CustomDuelOps.zone_idx(duel, p, z)) == 15:
			n += 1
	return n


## Heroic Challenger - Assault Halberd (3229): monsters a side controls. A Set monster is still a monster, so
## only an occupied zone matters here, not the position.
static func _assault_side_monsters(duel, p: int) -> int:
	var n := 0
	for z in 5:
		if CustomDuelOps.zone_idx(duel, p & 1, z) != 0:
			n += 1
	return n


## Heroic Challenger - Clasp Sword (3238) IS implemented - see on_summon_or_flip below, which reads the summoning
## card for the clause "Special Summoned by the effect of a "Heroic Challenger" monster". This block used to say the
## tree records nothing about WHICH effect summoned a monster and that the card therefore had no effect. Both halves
## were stale: the provenance exists in zflags["summoned_by"], written at the zone-gain point in duel_prims.gd, and
## CustomDuelOps.summon_source reads it back as {"state": "id"|"unknown"|"none", "cid": <summoner>} (with
## summoned_by_id as the name test). Corrected 2026-12-10 on bec28405.

## Masked HERO Dusk Crow (3249) clause 1 cost: a "HERO" monster in the GY to banish.
static func _dusk_crow_gy(duel, p: int) -> int:
	var n := 0
	for i in CustomDuelOps.pile_count(duel, p & 1, CustomDuelOps.LOC_GRAVE):
		var idx: int = CustomDuelOps.pile_idx(duel, p & 1, CustomDuelOps.LOC_GRAVE, i)
		if CustomDuelOps.is_hero_name(duel, idx):
			n += 1
	return n


## Disguise, the Copycat Hero (3701) clause 1: "If you have an Equip Spell in your field or GY".
## An Equip Spell is decided by the prop's subtype bits - is_spell() plus csub() == 3 - which is the engine's own
## property, not a name list. Measured over the whole pool: 25 equip Spell rows, all csub 3, no exceptions.
static func _copycat_has_equip(duel, p: int) -> bool:
	for z in range(5, 11): # the five Spell & Trap zones and the Field Zone
		var idx: int = CustomDuelOps.zone_idx(duel, p & 1, z)
		if idx != 0 and CustomDuelOps.is_spell(duel, idx) and CustomDuelOps.csub(duel, idx) == 3:
			return true
	for g in CustomDuelOps.pile_count(duel, p & 1, CustomDuelOps.LOC_GRAVE):
		var gidx: int = CustomDuelOps.pile_idx(duel, p & 1, CustomDuelOps.LOC_GRAVE, g)
		if CustomDuelOps.is_spell(duel, gidx) and CustomDuelOps.csub(duel, gidx) == 3:
			return true
	return false


## Disguise, the Copycat Hero (3701) clause 3 target: a Warrior monster with a Level, on either field, not this card.
## "non-Tuner" is not a property this engine carries (no Synchro), so every Warrior with a Level qualifies and the
## Tuner restriction is a NAMED GAP, like the name half of the same clause.
static func _copycat_pred(p: int, self_z: int) -> Callable:
	return func(d, pl, zz, idx) -> bool:
		if zz < 0 or zz >= 5 or idx == 0 or not CustomDuelOps.is_face_up(d, pl, zz):
			return false
		if pl == (p & 1) and zz == self_z:
			return false
		return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 15 \
			and CustomDuelOps.monster_level(d, idx) >= 1


## Hero of the Ashened City (3706) clause 2 target: "target 1 Pyro monster on the field; destroy it". Pyro is race 4 in
## this engine's own numbering (custom_duel_ops.gd line 860: 1 Dragon, 2 Zombie, 3 Fiend, 4 Pyro), which is the prop's
## ctype field, not the row's type_id alone. The text says "on the field", not "the opponent controls", so both sides are
## candidates; the card may target itself, which is legal for this text and is what the control cell measures.
static func _ashened_pred(_p: int, _self_z: int) -> Callable:
	return func(d, pl, zz, idx) -> bool:
		if zz < 0 or zz >= 5 or idx == 0 or not CustomDuelOps.is_face_up(d, pl, zz):
			return false
		return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 4


## Masked HERO Fountain (3707) clause 1: "You can reveal this card in your hand; Special Summon 1 'HERO' monster from
## your hand in Defense Position." "HERO" is CustomDuelOps.HERO_IDS, the curated list name_matches already resolves for
## the bare string "hero", so a card whose printed name merely contains the letters (Skyscraper 2 - Hero City 2646, A
## Hero Emerges 3108) is not offered. 3707 IS in HERO_IDS (it was added to that list with Masked HERO Fountain's own
## printed name as the evidence), so the id check below is what keeps it from summoning itself, and it is now
## load-bearing rather than belt and braces. Masked HERO Fountain 3707 also joined MASKED_HERO_IDS on the same day.
static func _fountain_hero_hand(duel, p: int) -> int:
	var fh_pred := func(d, idx, _s) -> bool:
		return idx != 0 and CustomDuelOps.raw_id(d, idx) != 3707 and CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "hero")
	return CustomDuelOps.choose_pile_card(duel, p & 1, CustomDuelOps.LOC_HAND, fh_pred, true)


## Heroic Challenger - Thousand Blades (3708) clause 1: "discard 1 'Heroic' card; ... Special Summon 1 'Heroic' monster
## from your Deck". Both are the archetype test, name_matches "heroic", which covers the monsters and the Spell/Trap rows
## of the family. The pick is the FIRST match rather than a player choice: a choice prompt is a harness capability this
## lane does not have yet, so a first-match pick is written and named as a gap instead of pretending to offer a choice.
static func _thousand_blades_hand(duel, p: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p & 1, CustomDuelOps.LOC_HAND):
		var idx: int = CustomDuelOps.pile_idx(duel, p & 1, CustomDuelOps.LOC_HAND, i)
		if idx != 0 and CustomDuelOps.raw_id(duel, idx) != 3708 and CustomDuelOps.name_matches(duel, idx, "heroic"):
			return i
	return -1


static func _thousand_blades_deck(duel, p: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p & 1, CustomDuelOps.LOC_DECK):
		var idx: int = CustomDuelOps.pile_idx(duel, p & 1, CustomDuelOps.LOC_DECK, i)
		if idx != 0 and CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.name_matches(duel, idx, "heroic"):
			return i
	return -1


static func can_special_summon(duel, p: int, cid: int, loc: int, _slot: int) -> bool:
	p &= 1
	if cid in EB_IMMORTAL_IDS and _eb_immortal_on_field(duel, -1, -1):
		return false
	if cid == 3999:
		# Earthbound Prisoner Stone Sweeper: "If there is a card in a Field Zone, you can Special Summon this card (from
		# your hand). You can only Special Summon 'Earthbound Prisoner Stone Sweeper' once per turn this way." The
		# once-per-turn is recorded in special_summon when the card lands, NOT here: marking it in this gate made the
		# engine's second ask refuse the summon it had just allowed (the trap 3695's arm records).
		if loc != CustomDuelOps.LOC_HAND:
			return false
		if int(CustomDuelOps.pflags(duel, p).get("stone_ss_turn", -1)) == CustomDuelOps.turn_number(duel):
			return false
		return _field_zone_occupied(duel)
	if cid == 3625:
		# Masked HERO Dian: "Must be Special Summoned with 'Mask Change'." Mask Change is not in this tree (plan section 4,
		# another lane's gate), so no route to the field exists. This case is reached only because 3625 is in IDS; before
		# that entry CustomCardEffects.can_special_summon answered false at the handles() check and this branch never ran,
		# so the refusal was true for the wrong reason. With the entry it is reached (probed 2026-12-07) and refuses
		# because of the Mask Change condition.
		return false
	if cid == 3701:
		# Disguise, the Copycat Hero clause 1: "If you have an Equip Spell in your field or GY: You can Special Summon
		# this card from your hand." Clause 2 (add "Cursed Copycat Noble Arms" from the Deck) is a NAMED GAP: that card
		# is in no table in this tree, so the search could only ever find nothing. Clause 3 is below.
		return loc == CustomDuelOps.LOC_HAND and _copycat_has_equip(duel, p)
	if cid == 3706:
		# Hero of the Ashened City clause 1: "If 'Obsidim, the Ashened City' is in the Field Zone, you can Special
		# Summon this card (from your hand)." Obsidim is in NO TABLE in this tree - searched by name across
		# assets/cards/extra_cards.json and the data pack, zero rows - so no board can satisfy the clause. The refusal
		# below is the honest answer until that Field Spell exists, and it is a NAMED GAP, not a measurement.
		return false
	if cid == 3703:
		# Heroic Challenger - Knuckle Sword: "If you control a 'Heroic' monster, except a Level 1 monster: You can
		# Special Summon this card from your hand." The except clause is about the monster you CONTROL, not about
		# this card, which is itself Level 1.
		# Clause 2 is implemented in on_summon_or_flip: the optional prompt, the target Warrior, the Level taken from
		# this card, and the "only Xyz monsters may attack this turn" lock as a turn-scoped player flag read by
		# CustomCardEffects.can_attack. What is still a NAMED GAP is the card's choice of DIRECTION for the Level
		# ("the Level of that monster or this card becomes the Level of the other"): only the target taking this
		# card's Level is implemented, because the other direction needs a second prompt.
		if loc != CustomDuelOps.LOC_HAND:
			return false
		for ks_z in 5:
			var ks_idx: int = CustomDuelOps.zone_idx(duel, p, ks_z)
			if ks_idx != 0 and CustomDuelOps.is_face_up(duel, p, ks_z) \
					and CustomDuelOps.name_matches(duel, ks_idx, "heroic") \
					and CustomDuelOps.monster_level(duel, ks_idx) != 1:
				return true
		return false
	if cid == 3687:
		# Destiny HERO - Dreadnought Master (b): "Must first be Special Summoned (from your Extra Deck) by Tributing 1
		# 'Destiny HERO - Dreadmaster'." Extra Deck only, one face-up Dreadmaster 3916 on this side, and once per turn
		# on THIS route. The summon must never write fusion_check: is_fusion_summon reads that record and every
		# "If this card is Fusion Summoned" clause depends on it, so (b) calls the plain special-summon path only.
		if loc != CustomDuelOps.LOC_FUSION:
			return false
		if bool(CustomDuelOps.pflags(duel, p).get("dreadnought_way_used", false)):
			return false
		return CustomDuelOps.find_zone_of_id(duel, p, 3916, true) >= 0
	if not CustomDuelOps.ss_route_ok(duel, cid): # 3231 by Yubel, 3234 by Yubel - Terror Incarnate
		return false
	if CustomLegendary.handles(cid):
		return CustomLegendary.can_special_summon(duel, p, cid, loc, _slot)
	if OWN_PROCEDURE_RECIPES.has(cid):
		# Only from the Extra Deck, by shuffling the printed materials from the hand, field and/or GY. No Spell is
		# used and the summon is not a Fusion Summon.
		return loc == CustomDuelOps.LOC_FUSION and _op_feasible(duel, p, cid)
	if CONTACT_FUSION_RECIPES.has(cid):
		# Only from the Extra Deck, by shuffling the printed materials from the field (the materials free their own zone).
		return loc == CustomDuelOps.LOC_FUSION and _cf_feasible(duel, p, CONTACT_FUSION_RECIPES[cid], 0, [])
	if cid == 2885:
		return false
	if CustomDuelOps.free_monster_zone(duel, p) < 0 and cid != 2833 and cid != 3133:
		return false
	if GUARDIAN_EQUIP_REQ.has(cid):
		var eq_id := int(GUARDIAN_EQUIP_REQ[cid])
		if not CustomDuelOps.has_faceup_id(duel, p, eq_id):
			return false
		# With its equip up a Guardian's condition is met, so a Special Summon is legal; the
		# generic "no route" answer below would refuse it. Grarl is the exception: its own
		# clause narrows it to "only card in hand", which the match arm below still applies.
		if cid != 3028:
			return true
	match cid:
		3133: # Red-Eyes Alternative Black Dragon: Tribute 1 "Red-Eyes" from hand or field
			if loc != CustomDuelOps.LOC_HAND or not CustomDuelOps.can_hopt(duel, p, 3133):
				return false
			var alt_cost: Vector2i = _alt_black_tribute(duel, p, _slot)
			if alt_cost.x < 0:
				return false
			return CustomDuelOps.free_monster_zone(duel, p) >= 0 or alt_cost.x == CustomDuelOps.LOC_FIELD_MONSTER
		2833: # Fushioh Richie: Tribute Great Dezard w/ 2 kills
			if loc != CustomDuelOps.LOC_HAND and loc != CustomDuelOps.LOC_DECK:
				return false
			var dz = CustomDuelOps.find_zone_of_id(duel, p, 2884, true)
			return dz >= 0 and int(CustomDuelOps.zflags(duel, p, dz).get("dezard_kills", 0)) >= 2
		3618: # Evil HERO Vicious Claws: from the hand, targeting 1 "HERO" monster on the field, once per turn.
			# The target is asked when the summon resolves (choose_zone_then in special_summon below) rather than at
			# activation: a custom Special Summon resolves in one call here, so there is no activation window to hang
			# the pick on. Clause 2 (GY: when a monster you control is destroyed, Special Summon this card, then
			# optionally destroy 1 card if a monster that mentions "Dark Fusion" is in the GY) IS implemented, in
			# on_destroyed below, keyed on the vclaws_duel_used pflag because the card prints once per DUEL. This
			# line used to say it was not implemented; stale, corrected 2026-12-11 on dd07cbe7.
			if loc != CustomDuelOps.LOC_HAND or int(CustomDuelOps.pflags(duel, p).get("vclaws_turn", -1)) == CustomDuelOps.turn_number(duel):
				return false
			return not CustomDuelOps.collect_matching_zones(duel, _vclaws_pred()).is_empty()
		3696: # Evil HERO Infernal Prodigy: from the hand while you control no monsters, in Attack Position. Clause 2
			# Evil HERO Infernal Prodigy: from the hand while you control no monsters, in Attack Position. Clause 2
			# (End Phase: draw 1 if it was Tributed this turn for a Tribute Summon of a HERO) IS implemented, in
			# CustomEffectsMonsters1.on_summon_or_flip's kind == "tribute" arm, which schedules the draw for this turn's
			# End Phase and resolves it through CustomCardEffects._execute_delayed "ep_draw_prodigy", reading the same
			# last_tribute_ids record Skull Knight #2 does. This note said "NOT implemented" until 2026-12-16 while the
			# mechanism it asked for was already in the tree; armed by zz_3696_ep_draw.json.
			return loc == CustomDuelOps.LOC_HAND and _controls_no_monsters(duel, p)
		3695: # Evil HERO Dead-End Prison: from the hand while you control a Fusion that must be Special Summoned with
			# "Dark Fusion" (3666 Evil HERO Lightning Golem, 3653 Evil HERO Inferno Wing are the pool's two such Fusions),
			# once per turn this way. Clause 2 of the card is NOT implemented: sending 1 HERO from the Deck to the GY to
			# become a named-material substitute needs the engine's substitute bit (f563b40/f568580), which no custom
			# hook reaches - recorded here rather than faked.
			# The once-per-turn is tracked on a pflag set when the summon actually lands (on_summon_or_flip below), not
			# here: marking it inside can_special_summon made the engine's own second call - special_summon asks this
			# gate again before placing the card - refuse the summon the cell had just been allowed.
			if loc != CustomDuelOps.LOC_HAND or int(CustomDuelOps.pflags(duel, p).get("dep_prison_turn", -1)) == CustomDuelOps.turn_number(duel):
				return false
			if not (CustomDuelOps.has_faceup_id(duel, p, 3666) or CustomDuelOps.has_faceup_id(duel, p, 3653)):
				return false
			return true
		3617: # Evil HERO Toxic Bubble: from the hand, once per turn this way. The restriction that follows it - "you cannot
			# Special Summon for the rest of this turn, except "HERO" monsters" is NOT enforced, but the lock is not
			# missing: CustomDuelOps.ss_lock_refuses is the gate a summon actually passes, it reads the
			# ss_lock_until_ep pflag with an ss_lock_kind, and its "hero"/"heroic" exception arm is already written
			# and its comment already names 3708 and this card. What no site does yet is WRITE that flag for 3617 -
			# the summon below records only toxic_turn. This line used to say the tree had no per-turn summon lock at
			# all; stale, corrected 2026-12-11 on dd07cbe7.
			if loc != CustomDuelOps.LOC_HAND:
				return false
			return int(CustomDuelOps.pflags(duel, p).get("toxic_turn", -1)) != CustomDuelOps.turn_number(duel)
		3683: # Destiny HERO - Plasma: "Must be Special Summoned (from your hand) by Tributing 3 monsters."
			# WHICH three is the player's choice and this route places the card synchronously, so the three are
			# scored (weakest first) rather than asked. That is a declared limitation, not a silent default: the
			# cell's note says so, so the cell claims the Tribute and the placement, not the choice.
			if loc != CustomDuelOps.LOC_HAND:
				return false
			return CustomDuelOps.count_monsters(duel, p, false) >= 3
		3296: # Neos Wiseman: from the hand only, by sending a face-up "Elemental HERO Neos" and a face-up "Yubel"
			# you control to the GY. Both materials leave the field, so the free-zone check above is not what gates it.
			if loc != CustomDuelOps.LOC_HAND:
				return false
			return _nw_materials(duel, p).size() == 2
		3239: # Heroic Challenger - Morning Star: Special Summon this card from your hand while you control 2+ Warriors
			# Clause 3 ("If this card is in your GY and your LP are 500 or less: You can Special Summon this card, but
			# negate its effects") IS implemented - it is the GY arm on slot 1 at :1482/:2339, which writes the per-card
			# "negated" zone flag the effect paths honour (CustomEffectsMonsters1:770 and :3181, CustomEffectsMonsters2:1095,
			# :1109, :1192, :1363, :1375, :1388, pruned in the enforce pass). This note said "NOT implemented" until
			# 2026-12-16 while the arm existed; corrected here so the next reader is not sent hunting a gap that is not
			# there. The Extra Deck restriction in the next clause is a separate gap.
			return loc == CustomDuelOps.LOC_HAND and _morning_star_warriors(duel, p) >= 2 \
				and CustomDuelOps.can_hopt(duel, p, 3239, 2)
		3229: # Heroic Challenger - Assault Halberd: from the hand while the opponent controls a monster and you control none
			return loc == CustomDuelOps.LOC_HAND \
				and _assault_side_monsters(duel, 1 - p) >= 1 and _assault_side_monsters(duel, p) == 0 \
				and CustomDuelOps.can_hopt(duel, p, 3229)
		3249: # Masked HERO Dusk Crow: from the hand by banishing 1 "HERO" monster from the GY
			return loc == CustomDuelOps.LOC_HAND and _dusk_crow_gy(duel, p) >= 1 \
				and CustomDuelOps.can_hopt(duel, p, 3249)
		3028: # Guardian Grarl: only card in hand
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) == 1
		3085: # Fenrir: banish 2 WATER monsters from GY
			return loc == CustomDuelOps.LOC_HAND and _collect_attr_indices_in_gy(duel, p, 3).size() >= 2
		3206: # Elemental HERO Neo Bubbleman: a Nomi. From the hand only, by sending a face-up "Elemental HERO Bubbleman"
			# (2556) you control and "Metamorphosis" (2607) from your hand to the GY. Both costs are named by the card, so
			# nothing is asked; the Bubbleman leaving the field frees the zone the summon lands in, which is why the
			# free-zone check above is not what gates this one (the same shape as 3296).
			if loc != CustomDuelOps.LOC_HAND:
				return false
			return _nb_bubbleman_zone(duel, p) >= 0 \
				and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2607) >= 0
	# THE TWO "ULTIMATE CRYSTAL" MONSTERS (3979, 3980), added 2026-12-15 so 3310 Rainbow Neos has a legal material.
	# THE SUMMON CONDITIONS are in the arms below. THE IGNITION EFFECTS: 3980's single clause and 3979's FIRST clause
	# are implemented (can_activate + resolve, each with a harness cell). WHAT IS NOT IMPLEMENTED, said here so neither
	# card is read as finished:
	#  - 3979's SECOND clause, "banish all "Crystal Beast" monsters from your GY; shuffle all cards on the field into
	#    the Deck". The shuffle itself is not the obstacle - 3221 Storm Neos already does it at the resolve arm below
	#    (loop both players, zones 10..0, spin_zone then shuffle_deck). The obstacle is that this card would then have
	#    TWO separate ignition clauses and nothing in this path can say which one the player chose:
	#    custom_card_effects.gd calls CustomEffectsMonsters2.can_activate (:498) and .resolve (:609) with a ctx that
	#    carries no effect index, so a second arm in resolve() would fire on the first clause's activation. Until the
	#    dispatch carries a slot (can_hopt already takes one), writing clause 2 here would be an effect the player
	#    cannot choose - so it is not written. Reported to the lane owner as a structural gap, not a card finding.
	#  - BOTH cards print "This card cannot activate the following effects the turn it is Special Summoned". Not
	#    enforced: state(duel)["summoned_this_turn"] is a list of card IDS per player (custom_duel_ops.gd:4895, :4993),
	#    not a per-zone record, so with two copies on the field it would block the wrong one. Marked on both arms.
	# 3310 needs none of this: it needs the card in the hand as a Fusion Material.
	if cid == 3979:
		# Rainbow Dragon: "Must be Special Summoned (from your hand) by having 7 "Crystal Beast" cards with different
		# names on your field and/or GY." The pool carries exactly one row per Crystal Beast name (3924-3930), so
		# "different names" is "different ids", and the count is over the field (Monster OR Spell/Trap Zone - a Crystal
		# Beast can sit face-up there as a Continuous Spell and the printed text says "cards") plus the GY. All seven.
		return loc == CustomDuelOps.LOC_HAND and _crystal_names_owned(duel, p) >= CustomDuelOps.CRYSTAL_BEAST_IDS.size()
	if cid == 3980:
		# Rainbow Dark Dragon: "Must be Special Summoned (from your hand) by banishing 7 DARK monsters with different
		# names from your GY." Attribute 2 is DARK in this tree (custom_effects_monsters_1.gd:241 records the order).
		return loc == CustomDuelOps.LOC_HAND and _dark_names_in_gy(duel, p) >= 7
	return false


static func special_summon(duel, p: int, cid: int, loc: int, slot: int) -> int:
	p &= 1
	if not can_special_summon(duel, p, cid, loc, slot):
		return -1
	if OWN_PROCEDURE_RECIPES.has(cid):
		return _op_start(duel, p, cid, loc, slot, 0, [])
	if CONTACT_FUSION_RECIPES.has(cid):
		return _cf_start(duel, p, cid, loc, slot, 0, [])
	if cid == 3999:
		# Stone Sweeper has no cost to pay: "a card in a Field Zone" is a state can_special_summon has already checked,
		# so this is the plain hand summon 3979's arm models. The once-per-turn is recorded HERE, where the card lands.
		var sts_h: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3999)
		if sts_h < 0:
			return -1
		var sts_z: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, sts_h, p, true, false)
		if sts_z >= 0:
			CustomDuelOps.set_pflag_net(duel, p, "stone_ss_turn", CustomDuelOps.turn_number(duel))
		return sts_z
	match cid:
		3979: # Rainbow Dragon: no cost to pay - the printed condition is a state ("having 7 Crystal Beast cards with
			# different names on your field and/or GY"), already checked by can_special_summon above, so this is the
			# plain hand summon the 3239 arm below already models.
			return CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
		3980: # Rainbow Dark Dragon: "by banishing 7 DARK monsters with different names from your GY" - the banish IS the
			# cost, so it is paid before the card lands. WHICH seven: the first seven distinct DARK names in GY order,
			# because no picker is opened here. That is a NAMED GAP and it can only be seen when the GY holds MORE than
			# seven distinct DARK names; with exactly seven the choice is not a choice and this is the printed cost.
			var rd_paid: int = _banish_dark_names_gy(duel, p, 7)
			if rd_paid < 7:
				return -1
			return CustomEffectsMonsters1._summon_after_cost(duel, p, loc, slot, cid)
		3133:
			# El coste es "1 monstruo Red-Eyes de tu mano o campo": con mas de uno el jugador local
			# elige cual (Si = este, No = el siguiente). Sin jugador local se elige solo, como antes.
			var cands: Array = _alt_black_candidates(duel, p, slot)
			# ONE LEGAL TRIBUTE IS STILL A QUESTION (his rule of 2026-12-20). The gate used to be
			# `cands.size() > 1`, so with a single legal Red-Eyes the scored picker took it with no window at all.
			# The count no longer decides; _alt_black_ask is a yes/no that names the card, and ask_or_queue keeps
			# the question for a local human when the screen is busy (the old path fell through to the scored pick
			# there). It returns false only for a seat with nobody behind it, where the automatic branch belongs.
			if not cands.is_empty():
				var alt_asked: bool = CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
					return _alt_black_ask(duel, p, cid, loc, slot, cands, 0))
				if alt_asked:
					return -1
			return _alt_black_finish(duel, p, cid, loc, slot, _alt_black_tribute(duel, p, slot))
		3701: # Disguise, the Copycat Hero: clause 1 is a plain Special Summon from the hand, no cost and no pick,
			# so this is the 3239 shape with nothing to pay. WITHOUT this case the dispatch falls through to this
			# function's final "return -1", so can_special_summon answers true and the summon still never happens -
			# which is exactly what hero97_copycat.json cell 1 measured before this line existed.
			var cp_z: int = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return cp_z
		3239: # Heroic Challenger - Morning Star
			# SLOT 2 (2026-12-16): the card prints 'each effect ... once per turn' and this clause had no slot at all, so
			# two copies could both be Special Summoned from the hand in one turn. Armed by zz_3239_clause1_limit.json,
			# whose gate cell was RED on the missing limit and green after it.
			CustomDuelOps.mark_hopt(duel, p, 3239, 2)
			var ms_z: int = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return ms_z
		3229: # Heroic Challenger - Assault Halberd: "You can only Special Summon this card this way once per turn",
			# so the once-per-turn is on this route only and is marked as the summon happens.
			CustomDuelOps.mark_hopt(duel, p, 3229)
			var ah_z: int = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return ah_z
		3249: # Masked HERO Dusk Crow: the banish is the cost, so the summon runs inside the pick's callback and
			# this returns -1 while the window is open (the 3133 shape). With no local player the scored pick is used.
			var dc_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_hero_name(d, idx)
			if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, dc_pred, true) >= 0:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, dc_pred, true, func(dc_i: int) -> void:
					if dc_i >= 0:
						# Necrovalley (2846): the banish is the cost, so a refused banish must not Special Summon.
						if CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, dc_i, p, CustomDuelOps.LOC_BANISH) <= 0:
							return
						CustomDuelOps.mark_hopt(duel, p, 3249)
						var dc_z: int = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false))
			return -1
		3687:
			# (b) the printed Extra Deck method: tribute the face-up Dreadmaster 3916, mark the route once per turn,
			# then the plain special summon. No fusion_check write on this path, on purpose.
			var dm_z: int = CustomDuelOps.find_zone_of_id(duel, p, 3916, true)
			if dm_z < 0:
				return -1
			CustomDuelOps.tribute_zone(duel, p, dm_z)
			CustomDuelOps.set_pflag_net(duel, p, "dreadnought_way_used", true)
			return CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
		2833:
			var dz = CustomDuelOps.find_zone_of_id(duel, p, 2884, true)
			CustomDuelOps.tribute_zone(duel, p, dz)
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		3296:
			# Cost first: the two face-up materials go to the GY, then the summon. Both materials are fixed by the
			# card's own text ("1 face-up Neos and 1 face-up Yubel"), so there is no picker to open.
			for mz in _nw_materials(duel, p):
				CustomDuelOps.send_zone_to_gy(duel, p, int(mz))
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		3206:
			# Cost first, both halves fixed by the card's own text: the Bubbleman you control goes to the GY and
			# Metamorphosis leaves the hand. The hand card is moved with the tree's hand->GY primitive
			# (discard_hand_slot) because there is no separate "send from hand" helper and it keeps the engine's own
			# send triggers; nothing is picked, because the card names both costs. The hand index of the card being
			# summoned shifts when the discarded card sat before it.
			var nb_bz: int = _nb_bubbleman_zone(duel, p)
			if nb_bz >= 0:
				CustomDuelOps.send_zone_to_gy(duel, p, nb_bz)
			var nb_hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2607)
			var nb_slot: int = slot
			if nb_hi >= 0:
				CustomDuelOps.discard_hand_slot(duel, p, nb_hi, 0)
				if nb_hi < nb_slot:
					nb_slot -= 1
			var nb_z: int = CustomDuelOps.special_summon_from_pile(duel, p, loc, nb_slot, p, true, false)
			return nb_z
		3618: # Evil HERO Vicious Claws: summoned in Defense Position, then the targeted HERO gains 300 ATK for good.
			# "and if you do" - the boost only happens if the summon landed, which is why it sits inside the z >= 0 branch.
			var vz = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, true)
			if vz >= 0:
				CustomDuelOps.choose_zone_then(duel, p, _vclaws_pred(), true, false, func(vc_pick: Dictionary) -> void:
					CustomDuelOps.add_stat_mod(duel, int(vc_pick["p"]), int(vc_pick["z"]), 300, 0, false))
			return vz
		3696: # Evil HERO Infernal Prodigy: summoned in Attack Position ("in Attack Position" is in the text).
			var ip_z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return ip_z
		3695: # Evil HERO Dead-End Prison: the hand Special Summon its gate above allows, placed like the other
			# condition-summoned cards (3028 Guardian Grarl, 3296 Neos Wiseman).
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		3703: # Heroic Challenger - Knuckle Sword: the hand Special Summon its gate above allows, placed like the
			# other condition-summoned cards (3028 Guardian Grarl, 3695 Dead-End Prison).
			var ks_sz: int = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return ks_sz
		3617: # Evil HERO Toxic Bubble: from the hand in Attack Position, placed like the other condition-summoned cards.
			var tb_z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return tb_z
		3683: # Destiny HERO - Plasma: Tribute 3 monsters, then place it from the hand in Attack Position.
			# last_tribute_ids is written the way the engine writes it (duel_port_n._n_note_tributes:689): other
			# cards' gates read that note, so it is a contract, not a log line. A card that READS it (3026 Guardian
			# Tryce, :3204) is the proof that the shape is right, not Plasma's own cell.
			# The three zones are chosen BEFORE any of them is paid: tribute_zone does not clear the zone inside the
			# same call (the card leaves through the engine's own move), so paying as we choose picked the same zone
			# three times and Tributed one monster. Measured, not guessed: the first run of this cell left 2555 and
			# 2557 on the field with only 2556 in the GY.
			var pb_ids: Array = []
			var pb_pick: Array = []
			for _pb_k in 3:
				var pb_z: int = -1
				var pb_atk: int = 1 << 30
				for pb_zz in 5:
					if pb_pick.has(pb_zz) or CustomDuelOps.zone_idx(duel, p, pb_zz) == 0:
						continue
					var pb_a: int = CustomDuelOps.eff_atk(duel, p, pb_zz)
					if pb_a < pb_atk:
						pb_atk = pb_a
						pb_z = pb_zz
				if pb_z < 0:
					break
				pb_pick.append(pb_z)
				pb_ids.append(CustomDuelOps.zone_id(duel, p, pb_z))
			for pb_pz in pb_pick:
				CustomDuelOps.tribute_zone(duel, p, int(pb_pz))
			CustomDuelOps.state(duel).get_or_add("last_tribute_ids", {})[p & 1] = pb_ids
			var pb_slot: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3683)
			if pb_slot < 0:
				return -1
			var pb_out: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, pb_slot, p, true, false)
			return pb_out
		3028:
			var z = CustomDuelOps.special_summon_from_pile(duel, p, loc, slot, p, true, false)
			return z
		3085:
			var wis = _collect_attr_indices_in_gy(duel, p, 3)
			wis.sort()
			if wis.size() > 2:
				# c00218704: the player chooses WHICH 2 WATER monsters in the GY to banish. The ask returns true when a list was opened:
				# the summon is finished from its answers (returns -1 now, like the other ask-then-finish Special Summons).
				var fn_flt := func(d, idx, _i) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_attr(d, idx) == 3
				var fn_second := func(first_slot: int, first_idx: int) -> void:
					var fn_flt2 := func(d, idx, i) -> bool: return int(idx) != first_idx and bool(fn_flt.call(d, idx, i))
					var fn_done := func(second_slot: int) -> void:
						var fs2: int = second_slot
						if fs2 < 0 or fs2 >= CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE) or fs2 == first_slot:
							fs2 = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, fn_flt2, false)
						_fenrir_finish(duel, p, cid, loc, slot, first_slot, fs2)
					if not CustomDuelOps.ask_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, fn_flt2, fn_done):
						fn_done.call(-1)
				var fn_first := func(first_slot: int) -> void:
					var f1: int = first_slot
					if f1 < 0 or f1 >= CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
						f1 = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, fn_flt, false)
					fn_second.call(f1, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, f1))
				if CustomDuelOps.ask_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, fn_flt, fn_first):
					return -1
			return _fenrir_finish(duel, p, cid, loc, slot, wis[wis.size() - 1], wis[wis.size() - 2])
	return -1


static func _gainer_pred(p: int, self_z: int) -> Callable:
	# Evil HERO Infernal Gainer (3705, plan row 3645): "target 1 Fiend monster you control". Fiend is race 3 in this table.
	return func(d, pl, zz, idx) -> bool:
		return pl == p and zz != self_z and CustomDuelOps.is_face_up(d, pl, zz) \
			and CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 3


## The zones a Dark Panther copy may name: face-up monsters the OPPONENT controls. One predicate for the offer,
## the pick and the can_activate gate, so a target that can be offered cannot be one the pick then refuses.
static func _panther_copy_filter(opp: int) -> Callable:
	return func(d, pl, zz, idx) -> bool:
		return pl == opp and zz >= 0 and zz < 5 and idx != 0 and CustomDuelOps.is_face_up(d, pl, zz)


## The first face-up Crystal Beast card this player controls, in a Monster Zone or in a Spell/Trap zone (a Crystal Beast
## can be sitting there as a Continuous Spell and the printed text says "Crystal Beast CARD"), or -1. Used by 3928.
static func _crystal_faceup_zone(duel, p: int) -> int:
	for cz in range(0, 10):
		var ci: int = CustomDuelOps.zone_idx(duel, p, cz)
		if ci != 0 and CustomDuelOps.is_face_up(duel, p, cz) and CustomDuelOps.raw_id(duel, ci) in CustomDuelOps.CRYSTAL_BEAST_IDS:
			return cz
	return -1


## Rainbow Dragon (3979): how many of the seven Crystal Beast cards with DIFFERENT NAMES this player owns - on the
## field (a Monster Zone or a Spell/Trap Zone, face-up, because a Crystal Beast can sit in a Spell/Trap Zone as a
## Continuous Spell and the printed text says "cards") or in the GY. The pool carries one row per name (3924-3930),
## so a distinct-id count is a distinct-name count. The ids come from CustomDuelOps.CRYSTAL_BEAST_IDS, the same list
## 3924-3930's own clauses read, so this is one list and not a second copy of it.
static func _crystal_names_owned(duel, p: int) -> int:
	var seen: Dictionary = {}
	for cz in range(0, 10):
		var ci: int = CustomDuelOps.zone_idx(duel, p, cz)
		if ci != 0 and CustomDuelOps.is_face_up(duel, p, cz):
			var cc: int = CustomDuelOps.raw_id(duel, ci)
			if cc in CustomDuelOps.CRYSTAL_BEAST_IDS:
				seen[cc] = true
	for gi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var gx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
		var gc: int = CustomDuelOps.raw_id(duel, gx)
		if gc in CustomDuelOps.CRYSTAL_BEAST_IDS:
			seen[gc] = true
	return seen.size()


## Rainbow Dark Dragon (3980): how many DARK monsters with DIFFERENT NAMES sit in this player's GY. Attribute 2 is
## DARK in this tree, the same read SPEC_DARK and _count_attr_in_gy make.
static func _dark_names_in_gy(duel, p: int) -> int:
	var seen: Dictionary = {}
	for gi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var gx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
		if CustomDuelOps.is_monster(duel, gx) and CustomDuelOps.monster_attr(duel, gx) == 2:
			seen[CustomDuelOps.raw_id(duel, gx)] = true
	return seen.size()


## Rainbow Dragon (3979) clause 1: how many face-up "Crystal Beast" MONSTERS this player controls, counting a Beast
## sitting in a Spell/Trap Zone as the Continuous Spell it becomes (the printed text of 3979 says "monsters you
## control", and a Crystal Beast in a Spell/Trap Zone is still a monster card this player controls - the same reading
## _crystal_faceup_zone takes for 3928).
static func _crystal_faceup_count(duel, p: int) -> int:
	var n: int = 0
	for cz in range(0, 10):
		var ci: int = CustomDuelOps.zone_idx(duel, p, cz)
		if ci != 0 and CustomDuelOps.is_face_up(duel, p, cz) \
				and CustomDuelOps.raw_id(duel, ci) in CustomDuelOps.CRYSTAL_BEAST_IDS:
			n += 1
	return n


## Rainbow Dragon (3979): run one of its two clauses. slot 0 is the (Quick Effect) send; slot 1 is the banish-and-shuffle.
## Split out of resolve() so the list prompt's answer and the single-clause path run the same code - two spellings of one
## clause is how a picker ends up measuring something different from the plain activation.
static func _run_3979_clause(duel, p: int, z: int, slot: int) -> void:
	if slot == 1:
		# "You can banish all "Crystal Beast" monsters from your GY; shuffle all cards on the field into the Deck."
		# The banish is highest-index-first because each removal shifts the indexes below it. The shuffle is 3221 Storm
		# Neos's loop verbatim (custom_effects_monsters_2.gd:399-404): both players, zones 10..0, spin_zone then
		# shuffle_deck. 3979 itself is on the field and is shuffled with everything else, as the printed text says.
		CustomDuelOps.mark_hopt(duel, p, 3979, 1)
		for gi in range(CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE) - 1, -1, -1):
			var gx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
			if not (CustomDuelOps.raw_id(duel, gx) in CustomDuelOps.CRYSTAL_BEAST_IDS):
				continue
			CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi)
		for q in 2:
			for zz in range(10, -1, -1):
				if CustomDuelOps.zone_idx(duel, q, zz) != 0:
					CustomDuelOps.spin_zone(duel, q, zz)
			CustomDuelOps.shuffle_deck(duel, q)
		return
	# slot 0, clause 1. The send is NOT a cost and no pick is made: the printed text says "all", so every face-up
	# Crystal Beast goes, in zone order, and the ATK gain is the number that actually reached the GY (send_zone_to_gy
	# answers false when a removal is refused, and counting the refusal as a sent monster would pay the player for a
	# card that stayed). The gain is permanent, not until end of turn.
	CustomDuelOps.mark_hopt(duel, p, 3979, 0)
	var rd_sent: int = 0
	for cz in range(0, 10):
		var ci: int = CustomDuelOps.zone_idx(duel, p, cz)
		if ci == 0 or not CustomDuelOps.is_face_up(duel, p, cz):
			continue
		if not (CustomDuelOps.raw_id(duel, ci) in CustomDuelOps.CRYSTAL_BEAST_IDS):
			continue
		if CustomDuelOps.send_zone_to_gy(duel, p, cz):
			rd_sent += 1
	if rd_sent > 0:
		CustomDuelOps.add_stat_mod(duel, p, z, rd_sent * 1000, 0, false)


## Rainbow Dragon (3979) clause 2's condition: "banish all "Crystal Beast" monsters from your GY" needs at least one
## Crystal Beast card in the GY to do anything.
static func _crystal_in_gy(duel, p: int) -> int:
	var n: int = 0
	for gi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var gx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
		if CustomDuelOps.raw_id(duel, gx) in CustomDuelOps.CRYSTAL_BEAST_IDS:
			n += 1
	return n


## Rainbow Dark Dragon (3980) clause 1: how many OTHER DARK monsters this player has to banish - face-up monsters in
## the Monster Zones other than the zone the effect is activated from, plus every DARK monster in the GY. A face-down
## monster is not counted: its attribute is not public, so an effect that banishes DARK monsters cannot see one.
static func _dark_other_count(duel, p: int, self_z: int) -> int:
	var n: int = 0
	for cz in range(0, 5):
		if cz == self_z:
			continue
		var ci: int = CustomDuelOps.zone_idx(duel, p, cz)
		if ci != 0 and CustomDuelOps.is_face_up(duel, p, cz) \
				and CustomDuelOps.is_monster(duel, ci) and CustomDuelOps.monster_attr(duel, ci) == 2:
			n += 1
	for gi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var gx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
		if CustomDuelOps.is_monster(duel, gx) and CustomDuelOps.monster_attr(duel, gx) == 2:
			n += 1
	return n


## 3980's cost: banish `want` DARK monsters with different names from this player's GY and answer how many were
## banished. Pile order, because this is the one place the printed text lets the player choose and no picker is
## opened here (NAMED GAP, written out at the special_summon arm). Positions are removed HIGHEST FIRST so an earlier
## removal cannot shift a later one.
static func _banish_dark_names_gy(duel, p: int, want: int) -> int:
	var seen: Dictionary = {}
	var slots: Array = []
	for gi in range(CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE) - 1, -1, -1):
		var gx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
		if not CustomDuelOps.is_monster(duel, gx):
			continue
		if CustomDuelOps.monster_attr(duel, gx) != 2:
			continue
		var gc: int = CustomDuelOps.raw_id(duel, gx)
		if seen.has(gc):
			continue
		seen[gc] = true
		slots.append(gi)
		if slots.size() >= want:
			break
	if slots.size() < want:
		return 0
	slots.sort()
	slots.reverse()
	var done: int = 0
	for gi: int in slots:
		if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi) > 0:
			done += 1
	return done


static func can_activate(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> bool:
	p &= 1
	if cid == 3998:
		# Oni of Shara: "During the Main Phase (Quick Effect): You can discard this card; Special Summon 1 Fiend monster
		# from your hand, then destroy 1 card you control." A hand effect is only offered in the Main Phase by the
		# engine's own quick-effect window, so no phase test is added here; the gate refuses when either half has
		# nothing to act on, because the discard would otherwise be paid for half an effect.
		if loc != CustomDuelOps.LOC_HAND:
			return false
		if not CustomDuelOps.can_hopt(duel, p, 3998):
			return false
		if _shara_hand_fiend(duel, p) < 0:
			return false
		return _controls_any_card(duel, p)
	if cid == 4003:
		# Sharvara: "During the Main Phase, if this card is in your hand (Quick Effect): You can target 1 Fiend monster
		# or 1 face-down card you control; destroy it, and if you do, Special Summon this card." The target set is the
		# printed one: a face-up Fiend monster, or any face-down card, on your own side.
		if loc != CustomDuelOps.LOC_HAND:
			return false
		if not CustomDuelOps.can_hopt(duel, p, 4003):
			return false
		for sv_z in 11:
			var sv_idx: int = CustomDuelOps.zone_idx(duel, p, sv_z)
			if sv_idx == 0:
				continue
			if not CustomDuelOps.is_face_up(duel, p, sv_z):
				return true
			if sv_z < 5 and CustomDuelOps.monster_race(duel, sv_idx) == 3:
				return true
		return false
	if cid == 4004:
		# Kamra: "If this card is in your hand: You can target up to 3 cards you control; destroy them, Special Summon
		# this card, then ...". At least one card of yours must be there to destroy, and a zone must be free for it.
		if loc != CustomDuelOps.LOC_HAND:
			return false
		if not CustomDuelOps.can_hopt(duel, p, 4004):
			return false
		return _controls_any_card(duel, p)
	if cid == 3999:
		# Stone Sweeper: "You can discard this card; add 1 Level 3 or lower Fiend Tuner from your Deck to your hand,
		# also you cannot Special Summon from the Extra Deck for the rest of this turn, except Fusion or Synchro
		# Monsters." The Extra Deck lock is a NAMED GAP: CustomDuelOps.ss_lock_refuses knows the kinds "divine",
		# "machine", "dark_hero", "hero" and "heroic" and has no "fusion" kind, so writing the lock here would do
		# nothing while reading as done. Synchro does not exist in this tree at all, so the printed exception is Fusion
		# only. With no legal Tuner in the Deck the effect is not offered: the discard would be paid for nothing.
		if loc != CustomDuelOps.LOC_HAND:
			return false
		if not CustomDuelOps.can_hopt(duel, p, 3999):
			return false
		return _eb_tuner_in_deck(duel, p) >= 0
	if cid == 3981:
		# Chacu Challhua: "Once per turn: You can inflict damage to your opponent equal to half this card's DEF. This
		# card cannot attack during the turn you activate this effect." Its four shared Immortal clauses come from
		# EB_IMMORTAL_IDS; this is its own ignition. With 0 DEF printed there is nothing to deal, so it is not offered.
		if loc != CustomDuelOps.LOC_FIELD_MONSTER:
			return false
		if not CustomDuelOps.can_hopt(duel, p, 3981):
			return false
		return CustomDuelOps.eff_def(duel, p, z) > 0
	if cid == 4001:
		# Uru: "Once per turn: You can Tribute 1 other monster, then target 1 face-up monster your opponent controls;
		# take control of that target, until the End Phase." Both halves must be possible before the turn's use is
		# spent, so the gate counts another monster of yours AND a face-up monster of theirs.
		if loc != CustomDuelOps.LOC_FIELD_MONSTER:
			return false
		if not CustomDuelOps.can_hopt(duel, p, 4001):
			return false
		var uru_other := false
		for uru_z in 5:
			if uru_z != z and CustomDuelOps.zone_idx(duel, p, uru_z) != 0:
				uru_other = true
				break
		if not uru_other:
			return false
		for uru_oz in 5:
			if CustomDuelOps.zone_idx(duel, 1 - p, uru_oz) != 0 and CustomDuelOps.is_face_up(duel, 1 - p, uru_oz):
				return true
		return false
	# Crystal Beast Cobalt Eagle (3928): "Once per turn: You can target 1 face-up "Crystal Beast" card you control;
	# return that target to the top of the Deck." A field ignition: offered from a Monster Zone only, it needs a face-up
	# Crystal Beast card you control (it may be itself) and its once-per-turn slot.
	if cid == 3928:
		if loc != CustomDuelOps.LOC_FIELD_MONSTER or not CustomDuelOps.can_hopt(duel, p, 3928):
			return false
		return _crystal_faceup_zone(duel, p) >= 0
	if cid == 3979:
		# Rainbow Dragon clause 1: "(Quick Effect): You can send all face-up "Crystal Beast" monsters you control to the
		# GY; this card gains 1000 ATK for each monster sent to the GY." A field ignition: offered from the Monster Zone
		# the card occupies, once per turn, and only when there is at least one face-up Crystal Beast to send - a card
		# that offers the effect with nothing to send spends the turn's once-per-turn on nothing.
		# NAMED GAP, and the card's own text says it: "This card cannot activate the following effects the turn it is
		# Special Summoned." That restriction is NOT enforced here. The tree does keep a marker that could carry it
		# (state(duel)["summoned_this_turn"], written at custom_duel_ops.gd:4895 and :4993) but it is a list of card IDS
		# per player, not a per-zone record, so with two copies on the field it would block the wrong one. Writing a
		# per-zone marker at Special Summon is a change to the summon path and is its own row.
		# TWO clauses, both field ignitions, and the offer menu has one bit per card and zone (duel_port_m.gd:1110,
		# :1204) - it cannot say which clause the player wants. So the card is offered when EITHER clause is legal, each
		# clause keeps its own once-per-turn slot (0 and 1), and the choice is asked at resolve, the only place a
		# player's answer can still change what happens (see the resolve arm).
		if loc != CustomDuelOps.LOC_FIELD_MONSTER:
			return false
		if _crystal_faceup_count(duel, p) >= 1 and CustomDuelOps.can_hopt(duel, p, 3979, 0):
			return true
		if _crystal_in_gy(duel, p) >= 1 and CustomDuelOps.can_hopt(duel, p, 3979, 1):
			return true
		return false
	if cid == 3980:
		# Rainbow Dark Dragon clause 1: "You can banish all other DARK monsters from your field and GY; this card gains
		# 500 ATK for each card banished this way." A field ignition, once per turn, offered only when there is at least
		# one other DARK monster to banish.
		# NAMED GAP, the same one 3979 carries: "This card cannot activate the following effects the turn it is Special
		# Summoned" is not enforced - see the 3979 arm for why the existing marker cannot carry it per zone.
		if loc != CustomDuelOps.LOC_FIELD_MONSTER or not CustomDuelOps.can_hopt(duel, p, 3980):
			return false
		return _dark_other_count(duel, p, z) >= 1
	var opp = 1 - p
	var t = CustomDuelOps.turn_number(duel)
	var ev := str(ctx.get("event", "free"))
	if cid == 3641 and loc == CustomDuelOps.LOC_GRAVE:
		# Destiny HERO - Celestial clause 2: "While you have no cards in your hand, except the turn this card was
		# sent to the GY: You can banish this card and 1 "Destiny HERO" monster from your GY; draw 2 cards. You can
		# only use this effect of "Destiny HERO - Celestial" once per turn." Four gates, each one a cell: hand
		# empty; NOT the turn it was sent (sent_gy_this_turn is the engine's own record of that turn); one turn
		# (hopt); and a PARTNER other than itself in the GY, because the text says "this card AND 1" - the
		# no-partner board is the control that must stay refused.
		if not CustomDuelOps.can_hopt(duel, p, 3641):
			return false
		if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) != 0:
			return false
		if 3641 in (CustomDuelOps.state(duel)["sent_gy_this_turn"][p] as Array):
			return false
		var cel2_self: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3641)
		if cel2_self < 0:
			return false
		# choose_pile_card calls the filter with the ENGINE index first and the PILE index second, so "not this
		# card" is the pile index; comparing the engine index to a pile index silently keeps this card in the
		# pool and the no-partner board then looks legal.
		return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, i) -> bool: return i != cel2_self and CustomDuelOps.raw_id(d, idx) in ExtraCardEffects.DESTINY_HERO_IDS, true) >= 0
	# Vision HERO Adoration (3662). "HERO" here is the ARCHETYPE, not the word: membership is HERO_IDS, so
	# Heroic Challenger - Spartan (3657) is not a HERO for this card. The negative cell uses exactly that card.
	if cid == 3662:
		if loc != CustomDuelOps.LOC_FIELD_MONSTER:
			return false
		if not CustomDuelOps.can_hopt(duel, p, 3662):
			return false
		var ad_has_opp := false
		for oz in range(5):
			if CustomDuelOps.is_face_up(duel, opp, oz) and CustomDuelOps.zone_idx(duel, opp, oz) != 0:
				ad_has_opp = true
				break
		if not ad_has_opp:
			return false
		for mz in range(5):
			if CustomDuelOps.zone_idx(duel, p, mz) != 0 and CustomDuelOps.is_face_up(duel, p, mz) and CustomDuelOps.zone_id(duel, p, mz) != 3662 and CustomDuelOps.name_matches(duel, CustomDuelOps.zone_idx(duel, p, mz), "hero"):
				return true
		return false
	match cid:
		730: # Relinquished (base id, NATIVE_OVERRIDE): "Once per turn: You can target 1 monster your opponent
			# controls; equip that target to this card." Same gate as Destiny HERO - Plasma: face-up on the field,
			# not negated, the once-per-turn mark, a free S/T zone, and something on the other side to take.
			if loc != CustomDuelOps.LOC_FIELD_MONSTER or z < 0 or z >= 5 or not CustomDuelOps.is_face_up(duel, p, z):
				return false
			if CustomDuelOps.is_skill_drain_active(duel) or bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
				return false
			if not CustomDuelOps.can_opt(duel, p, 730, z):
				return false
			if CustomDuelOps.free_st_zone(duel, p) < 0:
				return false
			return CustomDuelOps.count_monsters(duel, 1 - p, true) > 0
	if cid == 3683: # Destiny HERO - Plasma: once per turn, equip 1 monster the opponent controls to this card (max. 1).
		if loc != CustomDuelOps.LOC_FIELD_MONSTER or z < 0 or z >= 5 or not CustomDuelOps.is_face_up(duel, p, z):
			return false
		if CustomDuelOps.is_skill_drain_active(duel) or bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
			return false
		if not CustomDuelOps.can_opt(duel, p, 3683, z):
			return false
		if not _plasma_equip_zones(duel, p, z).is_empty():
			return false # "(max. 1)" - a second equip is refused, and the cell for it is its own case
		if CustomDuelOps.free_st_zone(duel, p) < 0:
			return false
		return CustomDuelOps.count_monsters(duel, 1 - p, false) > 0
	if cid == 3278: # Contrast HERO Chaos: once per turn, during either player's turn: target 1 face-up card on the
		# field; negate that target's effects until the end of this turn. The target may be ANY face-up card, on either
		# side, including this card, so the gate is only "is there one to name" - which card is the player's pick.
		if loc != CustomDuelOps.LOC_FIELD_MONSTER or z < 0 or z >= 5 or not CustomDuelOps.is_face_up(duel, p, z):
			return false
		if CustomDuelOps.is_skill_drain_active(duel) or bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
			return false
		if not CustomDuelOps.can_opt(duel, p, 3278, z):
			return false
		for ctn_p in 2:
			for ctn_z in 10:
				if CustomDuelOps.zone_idx(duel, ctn_p, ctn_z) != 0 and CustomDuelOps.is_face_up(duel, ctn_p, ctn_z):
					return true
		return false
	if cid == 3643: # Destiny HERO - Dunker: send 1 "Destiny HERO" card from the hand to the GY, then burn 500. No
		# once-per-turn: the card prints none, so a second copy in hand is a second legal activation.
		if loc != CustomDuelOps.LOC_FIELD_MONSTER or z < 0 or z >= 5 or not CustomDuelOps.is_face_up(duel, p, z):
			return false
		return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, _destiny_card_pred(), true) >= 0
	if cid == 3646: # Evil HERO Sinister Necrom: GY ignition, once per turn, banishing itself as the cost.
		if loc != CustomDuelOps.LOC_GRAVE or not CustomDuelOps.can_hopt(duel, p, 3646):
			return false
		return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, _necrom_pred(), true) >= 0 \
				or CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, _necrom_pred(), true) >= 0
	if cid == 3905 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z):
		# Valkyrie Erste clause 2: "If you control a "Valkyrie" monster other than "Valkyrie Erste": You can banish 1
		# monster from your opponent's GY, then this card's ATK becomes equal to the banished monster's original ATK,
		# until the end of this turn." Slot 1; slot 0 is clause 1, the Spell-summon search, which is a summon trigger
		# and lives in on_summon_or_flip. The gate is
		# the printed condition (another face-up Valkyrie under this player's control) plus "there is a monster in the
		# opponent's GY to banish" - without the second the effect would open with nothing to resolve.
		if not CustomDuelOps.can_hopt(duel, p, 3905, 1):
			return false
		var er_other := false
		for er_oz in 5:
			if er_oz == z:
				continue
			if CustomDuelOps.is_face_up(duel, p, er_oz) and CustomDuelOps.zone_id(duel, p, er_oz) in VALKYRIE_MONSTER_IDS:
				er_other = true
				break
		if not er_other:
			return false
		return CustomDuelOps.choose_pile_card(duel, opp, CustomDuelOps.LOC_GRAVE, func(d, idx, _i) -> bool: return CustomDuelOps.is_monster(d, idx), true) >= 0
	if cid == 3903 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z):
		# Valkyrie Sechste clause 2: "During your Main Phase: You can send the top 2 cards of your opponent's Deck to
		# the GY." Slot 1 of the card's two once-per-turn effects (slot 0 is the Special Summon trigger). The phase
		# window itself is the UI's, as recorded on 3705 - state() carries no phase keys, so a gate on them would
		# refuse the card forever. What this answers is the once-per-turn and whether the opponent has a Deck left.
		if not CustomDuelOps.can_hopt(duel, p, 3903, 1):
			return false
		return CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_DECK) > 0
	if cid == 3705: # Evil HERO Infernal Gainer: Main Phase 1 ignition, banishing itself from the field as the cost.
		# The window is the controller's own Main Phase 1 (the phase number the engine keeps in state), the card must
		# be face-up on the field, and there must be a Fiend to target. Clause 2, the return in the second Standby
		# Phase after the banish, has no delayed-summon slot in this tree and is a NAMED GAP.
		var st45: Dictionary = CustomDuelOps.state(duel)
		if loc != CustomDuelOps.LOC_FIELD_MONSTER or not CustomDuelOps.can_hopt(duel, p, 3705):
			return false
		# The Main Phase 1 window itself is not re-checked here: state() carries no phase/turn-player keys,
		# so a gate on them would refuse the card forever (probe read turn_p=MISSING phase=MISSING). The
		# activation window is the UI's, and this is a NAMED GAP like clause 2.
			return false
		return not CustomDuelOps.choose_zone(duel, p, _gainer_pred(p, z), true, false).is_empty()
	if cid == 3701: # Disguise, the Copycat Hero clause 3: "While this card is equipped with an Equip Card"
		# The equip condition is the engine's own link table, so the card only offers the effect while an Equip Card is
		# actually attached to it. Once per turn.
		if loc != CustomDuelOps.LOC_FIELD_MONSTER or z < 0 or z >= 5 or not CustomDuelOps.is_face_up(duel, p, z):
			return false
		if not CustomDuelOps.can_hopt(duel, p, 3701):
			return false
		if CustomDuelOps.equip_count_on_monster(duel, p, z) <= 0:
			return false
		return not CustomDuelOps.choose_zone(duel, p, _copycat_pred(p, z), true, false).is_empty()
	if cid == 3706 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z):
		# Hero of the Ashened City clause 2: "During the Main Phase (Quick Effect): You can target 1 Pyro monster on the
		# field; destroy it". This lane has no quick-effect window (the same gap 3258 and 3210 carry), so it is offered
		# as a Main Phase ignition and the Quick timing is a NAMED GAP. The rest of the clause - "then if you destroyed
		# 'Veidos the Eruption Dragon of Extinction' by this effect, you can place 1 'Obsidim, the Ashened City' from your
		# Deck face-up in your Field Zone" - is a SECOND NAMED GAP: neither card is in any table in this tree.
		return CustomDuelOps.can_opt(duel, p, cid, z) \
			and not CustomDuelOps.choose_zone(duel, p, _ashened_pred(p, z), true, false).is_empty()
	if cid == 3622: # Destiny HERO - Malicious: only from the GY, and only with a second copy in the Deck to summon
		if loc != CustomDuelOps.LOC_GRAVE:
			return false
		return CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3622) >= 0
	if CustomLegendary.handles(cid):
		return CustomLegendary.can_activate(duel, p, cid, loc, z, ctx)
	if z >= 0 and z < 5 and loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.is_skill_drain_active(duel) and CustomDuelOps.is_face_up(duel, p, z):
		return false
	if z >= 0 and z < 5 and bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
		return false
	# Goblin of Greed blocks discard-cost activation
	if cid == 2925 and _has_goblin_of_greed(duel):
		return false
	if cid == 3151 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Plasma Vice: discard 1 -> destroy 1 Attack Position monster
		return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.is_atk_pos(d, pl, zz), true, true).is_empty()
	if cid == 3205 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Elemental HERO Wild Wingman: discard 1 -> destroy 1 Spell/Trap on the field
		return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and not _field_st_zones(duel).is_empty()
	if cid == 3270 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Elemental HERO Ice Edge, clause 2
		# PRINTED: "Once per turn, during your Main Phase 1: You can discard 1 card; this card can attack your opponent
		# directly this turn." Four gates, all printed, and each one is a cell: face-up on the field; the controller's
		# OWN Main Phase 1 (the card names the phase, so Main Phase 2 is refused - unlike the bare "Main Phase" clauses
		# in this file); once per turn; and a hand holding a card, because the discard is a cost and a player who cannot
		# pay it never gets the grant. NO position requirement: the text prints none, and a Defense Position monster
		# that turns itself into a direct attacker for the turn is exactly what a player uses this clause for.
		if CustomDuelOps.is_skill_drain_active(duel) or bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
			return false
		if CustomDuelOps.turn_player(duel) != p or CustomDuelOps.phase(duel) != CustomDuelOps.PHASE_M1:
			return false
		if not CustomDuelOps.can_opt(duel, p, 3270, z):
			return false
		return CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0
	if cid == 3258 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Destiny HERO - Dangerous: discard 1 -> send 1 "Destiny HERO" monster from the hand or Deck to the GY
		# The printed clause is a (Quick Effect). This engine's custom lane has no quick-effect window, so the card is
		# offered as a Main-Phase ignition like the rest of this file; the Quick timing is a named gap, not measured.
		var dg_can := func(d, idx, _s) -> bool: return CustomDuelOps.name_matches(d, idx, "destiny hero")
		return CustomDuelOps.can_opt(duel, p, cid, z) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 \
			and (CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, dg_can, true) >= 0 or CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, dg_can, true) >= 0)
	if cid == 3210 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Elemental HERO Glow Neos: Main Phase 1 only, target 1 face-up card the opponent controls
		return CustomDuelOps.phase(duel) == 2 and CustomDuelOps.can_opt(duel, p, cid, z) and not _faceup_cards_of(duel, opp).is_empty()
	if cid == 3221 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Elemental HERO Storm Neos: once per turn, destroy all Spell and Trap Cards on the field
		# The printed clause has no target, so it is legal with nothing to destroy; the once-per-turn is the only gate.
		return CustomDuelOps.can_opt(duel, p, cid, z)
	if cid == 3222 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Elemental HERO Aqua Neos: once per turn, discard 1 -> destroy 1 random card in the opponent's hand
		return CustomDuelOps.can_opt(duel, p, cid, z) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0
	if cid == 3223 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Elemental HERO Dark Neos: target 1 face-up Effect Monster; its effects are negated while you control this card
		return CustomDuelOps.can_opt(duel, p, cid, z) and not _faceup_effect_monsters(duel).is_empty()
	if cid == 3224 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Elemental HERO Grand Neos: once per turn, target 1 monster the opponent controls and return it to the hand
		if OS.get_environment("DIAG3224") != "":
			print("DIAG3224 can_activate p=%d z=%d can_opt=%s faceup_opp=%d" % [p, z, str(CustomDuelOps.can_opt(duel, p, cid, z)), _faceup_monsters_of(duel, opp).size()])
		return CustomDuelOps.can_opt(duel, p, cid, z) and not _faceup_monsters_of(duel, opp).is_empty()
	if cid == 3225 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Elemental HERO Chaos Neos: Main Phase 1, toss a coin 3 times
		return CustomDuelOps.phase(duel) == 2 and CustomDuelOps.can_opt(duel, p, cid, z)
	if cid == 3228 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Elemental HERO Marine Neos: once per turn, destroy 1 random card in the opponent's hand
		return CustomDuelOps.can_opt(duel, p, cid, z) and CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0
	if cid == 3265 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Elemental HERO Divine Neos: once per turn, banish 1 Neos/Neo Space/Neo-Spacian/HERO monster from the GY; +500 ATK
		return CustomDuelOps.can_opt(duel, p, cid, z) and _neos_pile_index(duel, p, CustomDuelOps.LOC_GRAVE) >= 0
	if cid == 3203 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Terra Firma: Tribute 1 face-up "Elemental HERO" -> gains its ATK until the End Phase
		return _collect_monster_zones(duel, p, func(d, pl, zz, idx): return pl == p and zz < 5 and zz != z and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.is_face_up(d, pl, zz)).size() >= 1
	if cid == 3214 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Elemental HERO Prisma: once per turn, reveal a Fusion Monster and send one of its named materials from the Deck to the GY
		return CustomDuelOps.can_opt(duel, p, cid, z) and _prisma_material_index(duel, p) >= 0
	if cid == 3227 and loc == CustomDuelOps.LOC_HAND: # Elemental HERO Honest Neos, first effect: discard this card, then target 1 "HERO" monster on the field
		return CustomDuelOps.can_opt(duel, p, cid, 0) and _hero_zone_count(duel) > 0
	if cid == 3227 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # second effect: discard 1 "HERO" monster, gain its ATK
		return CustomDuelOps.can_opt(duel, p, cid, 1) and _hero_pile_index(duel, p, CustomDuelOps.LOC_HAND, cid) >= 0
	if cid == 3293 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Neo Space Connector, clause 2: Tribute this card, then target 1 "Neo-Spacian" monster or 1 "Elemental HERO Neos" in the GY
		return CustomDuelOps.can_opt(duel, p, cid, 1) and not CustomDuelOps.is_skill_drain_active(duel) and _neo_space_gy_index(duel, p) >= 0
	if cid == 3212 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Elemental HERO Spirit of Neos: Main Phase, shuffle this card into the Deck and Special Summon an Elemental HERO Normal Monster
		return CustomDuelOps.can_opt(duel, p, cid, z) and CustomDuelOps.phase(duel) == 2 and _spirit_normal_hero_index(duel, p) >= 0
	if cid == 2974 and loc == CustomDuelOps.LOC_FIELD_ST: # Kiryu: only while it is equipped to a monster
		return CustomDuelOps.can_opt(duel, p, cid, z) and CustomDuelOps.union_host_zone(duel, p, z) >= 0
	if cid in FLIP_DOWN_CYCLE_IDS and loc == CustomDuelOps.LOC_FIELD_MONSTER:
		if not CustomDuelOps.can_opt(duel, p, cid, z):
			return false
		if cid == 2833 and int(CustomDuelOps.zflags(duel, p, z).get("lock_pos_until_turn", -1)) >= t:
			return false
		return CustomDuelOps.is_face_up(duel, p, z)
	if UNION_PAIR_PAIR_MATCH(cid):
		if loc == CustomDuelOps.LOC_FIELD_MONSTER:
			return CustomDuelOps.can_opt(duel, p, cid, z) and CustomDuelOps.free_st_zone(duel, p) >= 0 and _find_union_host(duel, p, z, cid) >= 0
		if loc == CustomDuelOps.LOC_FIELD_ST:
			return CustomDuelOps.can_opt(duel, p, cid, z) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and not bool(CustomDuelOps.zflags(duel, p, z).get("union_stolen", false))
		return false
	match cid:
		3174: # Elemental HERO Blazeman: Main Phase ignition
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.is_face_up(duel, p, z) and int(CustomDuelOps.pflags(duel, p).get("blazeman_turn", -1)) != CustomDuelOps.turn_number(duel) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.raw_id(d, idx) != 3174, true) >= 0
		3166: # Elemental HERO Captain Gold: discard itself; add Skyscraper from the Deck
			return loc == CustomDuelOps.LOC_HAND and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2645) >= 0
		3140: # Black Metal Dragon: equip itself from the hand or field to a Red-Eyes monster
			if loc != CustomDuelOps.LOC_HAND and loc != CustomDuelOps.LOC_FIELD_MONSTER:
				return false
			if loc == CustomDuelOps.LOC_FIELD_MONSTER and not CustomDuelOps.is_face_up(duel, p, z):
				return false
			return CustomDuelOps.free_st_zone(duel, p) >= 0 and _bmd_target(duel, p, z if loc == CustomDuelOps.LOC_FIELD_MONSTER else -1) >= 0
		3136: # Black Dragon's Chick: send itself to the GY; SS "Red-Eyes B. Dragon" from the hand
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.is_face_up(duel, p, z) and not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.NATIVE_RED_EYES) >= 0
		3239: # Heroic Challenger - Morning Star clause 3: from the GY, while your LP are 500 or less
			if loc == CustomDuelOps.LOC_GRAVE:
				return CustomDuelOps.can_hopt(duel, p, 3239, 1) and CustomDuelOps.get_lp(duel, p) <= 500 \
						and CustomDuelOps.free_monster_zone(duel, p) >= 0 and not CustomDuelOps.is_skill_drain_active(duel)
			return false
		3138: # The Black Stone of Legend: Tribute -> SS from the Deck, or from the GY -> add to hand
			if not CustomDuelOps.can_hopt(duel, p, 3138):
				return false
			if loc == CustomDuelOps.LOC_FIELD_MONSTER:
				return CustomDuelOps.is_face_up(duel, p, z) and not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, _stone_pred()) >= 0
			if loc == CustomDuelOps.LOC_GRAVE:
				return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, i): return _stone_pred().call(d, idx, i) and CustomDuelOps.raw_id(d, idx) != 3138) >= 0
			return false
		3139: # Red-Eyes Black Meteor Dragon: hand SS by sending a Normal Monster; GY banish -> add Red-Eyes Fusion
			if loc == CustomDuelOps.LOC_HAND:
				return CustomDuelOps.can_hopt(duel, p, 3139) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and _meteor_cost(duel, p) != Vector2i(-1, -1)
			if loc == CustomDuelOps.LOC_GRAVE:
				if not CustomDuelOps.can_hopt(duel, p, 13139) or CustomDuelOps.is_necrovalley_active(duel):
					return false
				if 3139 in (CustomDuelOps.state(duel)["sent_gy_this_turn"][p] as Array):
					return false
				var mp: int = CustomDuelOps.phase(duel)
				if CustomDuelOps.turn_player(duel) != p or (mp != CustomDuelOps.PHASE_M1 and mp != CustomDuelOps.PHASE_M2):
					return false
				return CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3176) >= 0 or CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3176) >= 0
			return false
		2823: # Gravekeeper's Watcher (hand negate opp discard effect)
			return ev == "chain_negate" and loc == CustomDuelOps.LOC_HAND and bool(ctx.get("opp_discards", false)) and int(ctx.get("chain_p", -1)) == opp
		2847: # Charm of Shabti (hand Quick -> Gravekeepers battle indest until EP)
			return loc == CustomDuelOps.LOC_HAND and _has_archetype_on_field(duel, p, CustomDuelOps.GRAVEKEEPER_IDS)
		2884: # Great Dezard w/ 2 kills -> Tribute to SS Fushioh Richie
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and int(CustomDuelOps.zflags(duel, p, z).get("dezard_kills", 0)) >= 2 and (CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2833) >= 0 or CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2833) >= 0)
		2891: # Gravekeeper's Cannonholder: Tribute 1 other GK -> 700 dmg
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and _collect_monster_zones(duel, p, func(d, _pl, zz, idx): return zz != z and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.GRAVEKEEPER_IDS).size() >= 1
		2899: # Magical Marionette: remove 2 Spell Counters -> destroy 1 monster
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.get_counter(duel, p, z, "spell") >= 2 and CustomDuelOps.count_total_monsters_on_field(duel) > 0
		2911: # Union Rider: steal opp Union monster & equip
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.free_st_zone(duel, p) >= 0 and not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, idx): return pl == opp and zz < 5 and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.UNION_IDS, true, true).is_empty()
		2915: # Second Goblin equipped to Giant Orc -> change equipped battle pos once per turn
			return false
		2925: # Tribe-Infecting Virus: discard 1 -> destroy all of declared Type
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 and CustomDuelOps.count_total_monsters_on_field(duel) > 0
		2935: # Roulette Barrel
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2935, z)
		2936, 2970: # Skilled White / Dark Magician: Tribute w/ 3 Spell Counters -> SS Buster Blader / DM
			if loc != CustomDuelOps.LOC_FIELD_MONSTER or CustomDuelOps.get_counter(duel, p, z, "spell") < 3:
				return false
			var targets = [CustomDuelOps.NATIVE_BUSTER_BLADER] if cid == 2936 else CustomDuelOps.NATIVE_DARK_MAGICIAN
			return _find_any_in_piles(duel, p, [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE], targets) >= 0
		2962: # Royal Magical Library: remove 3 Spell Counters -> draw 1
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.get_counter(duel, p, z, "spell") >= 3 and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0
		2965: # Chaos Command Magician: "Negate any monster effects that target this 1 card". The two flags say a
			# monster effect with one target; the printed clause also says the target is THIS card, so the entry's own
			# target has to be this zone. Without the pair the arm negated any single-target monster effect on the
			# board, including one aimed at a different monster (measured: lane_bucket2_i.json cell 2).
			return ev == "chain_negate" and bool(ctx.get("is_monster", false)) and bool(ctx.get("targets_single_monster", false)) \
					and int(ctx.get("target_p", -1)) == (p & 1) and int(ctx.get("target_z", -1)) == z
		3944: # Arcana Knight Joker: "Once per turn, when a Spell/Trap Card, or monster effect, is activated that
			# targets this face-up card on the field (Quick Effect): You can discard the same type of card (Monster,
			# Spell, or Trap); negate the effect." 2965 above is the same clause narrower - it takes monster effects only
			# and pays nothing - so the two flags it reads are read here too, plus the two this card adds: the chain's
			# card may be a Spell or a Trap as well, and there must be a card of that same TYPE in hand to pay with.
			# The target has to be THIS zone: without that test the arm would negate anything aimed at any monster.
			if ev != "chain_negate" or loc != CustomDuelOps.LOC_FIELD_MONSTER:
				return false
			if not CustomDuelOps.is_face_up(duel, p, z):
				return false
			if int(ctx.get("target_p", -1)) != (p & 1) or int(ctx.get("target_z", -1)) != z:
				return false
			var akj_m: bool = bool(ctx.get("is_monster", false))
			var akj_s: bool = bool(ctx.get("is_spell", false))
			if not (akj_m or akj_s or bool(ctx.get("is_trap", false))):
				return false
			if not CustomDuelOps.can_opt(duel, p, 3944, z):
				return false
			var akj_flt := func(d, idx, _s) -> bool:
				if akj_m:
					return CustomDuelOps.is_monster(d, idx)
				if akj_s:
					return CustomDuelOps.is_spell(d, idx)
				return CustomDuelOps.is_trap(d, idx)
			return not CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_HAND, akj_flt).is_empty()
		2966: # Paladin of White Dragon: Tribute -> SS BEWD from hand or Deck
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and _find_any_in_piles(duel, p, [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK], CustomDuelOps.NATIVE_BLUE_EYES) >= 0
		2995: # Guardian Ceal: send 1 Equip equipped to it -> destroy 1 opp monster
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.equip_count_on_monster(duel, p, z) > 0 and CustomDuelOps.count_monsters(duel, opp, false) > 0
		2997: # Sasuke Samurai #2: pay 800 LP -> S/T cannot be activated until EP
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 2997, z) and CustomDuelOps.can_pay_lp(duel, p, 800)
		3046: # Legendary Flame Lord: remove 3 Spell Counters -> destroy all other monsters
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.get_counter(duel, p, z, "spell") >= 3 and CustomDuelOps.count_total_monsters_on_field(duel) > 1
		3084: # Dark Master - Zorc: roll die destroy monsters
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 3084, z)
		3100: # Freed the Brave Wanderer: banish 2 LIGHT from GY -> destroy monster w/ higher ATK
			var my_atk = CustomDuelOps.eff_atk(duel, p, z)
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and CustomDuelOps.can_opt(duel, p, 3100, z) and _collect_attr_indices_in_gy(duel, p, 1).size() >= 2 and not CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.eff_atk(d, pl, zz) > my_atk, true, true).is_empty()
		3122: # Levia-Dragon - Daedalus: send face-up Umi -> destroy all other cards
			return loc == CustomDuelOps.LOC_FIELD_MONSTER and (CustomDuelOps.has_faceup_id(duel, p, CustomDuelOps.NATIVE_UMI) or CustomDuelOps.has_faceup_id(duel, p, 2697))
	if cid == 3256 and loc == CustomDuelOps.LOC_HAND: # Masked HERO Furnace: reveal in hand, add 1 "Mask Change" or "Polymerization" from the Deck, then discard 1
		return CustomDuelOps.can_opt(duel, p, 3256, 0) and _furnace_deck_index(duel, p) >= 0 and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0
	if cid == 3209 and loc == CustomDuelOps.LOC_HAND: # Destiny HERO - Dreadnought Servant: Special Summon from hand while you control a Destiny HERO or a face-up Field Spell
		return CustomDuelOps.can_opt(duel, p, 3209, 0) and _dhs_ready(duel, p) and CustomDuelOps.free_monster_zone(duel, p) >= 0
	if cid == 3612 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z): # Vision HERO Vyon: banish 1 HERO from the GY -> add 1 Polymerization from the Deck
		return CustomDuelOps.can_opt(duel, p, 3612) and _vyon_gy_hero_index(duel, p) >= 0 and _vyon_poly_deck_index(duel, p) >= 0
	if cid == 3707 and loc == CustomDuelOps.LOC_HAND: # Masked HERO Fountain clause 1: reveal this card, Special Summon 1 HERO monster from the hand in Defense Position
		# The reveal is not a state this engine carries (the hand is private to the router), so it is a no-op and the
		# summon is the whole measurable effect. Once per turn, by the printed clause. Clause 2 - "If this card is sent
		# to the GY by card effect, or to activate a card effect: You can Set 1 'Mask Change' from your Deck or GY" - is
		# a NAMED GAP: Mask Change is in no table in this tree, so that search could only ever find nothing.
		return CustomDuelOps.can_opt(duel, p, cid, 0) and _fountain_hero_hand(duel, p) >= 0
	if cid == 3936 and loc == CustomDuelOps.LOC_HAND: # Gruesome Grave Squirmer: "If you control a Fiend monster
		# (Quick Effect): You can Special Summon this card from your hand, then you can destroy 1 \"Yubel\", or 1
		# monster that mentions it, in your Monster Zone." The destroy is optional and is offered after the summon
		# lands; the once-per-turn is the card's own, tracked by can_opt/mark_opt like every other hand ignition.
		return CustomDuelOps.can_opt(duel, p, cid, 0) and _squirmer_fiend_ctl(duel, p) \
				and CustomDuelOps.free_monster_zone(duel, p) >= 0
	if cid == 3936 and loc == CustomDuelOps.LOC_GRAVE: # Gruesome Grave Squirmer clause 2
		# "You can banish this card from your GY; Special Summon 1 Fiend monster with 0 ATK/DEF from your hand or GY,
		# except 'Gruesome Grave Squirmer'." The banish is the COST, so a board with no legal Fiend is not offered at
		# all - an offer here would cost the player the card in the GY for nothing. The 0/0 read is the PRINTED stat
		# (orig_stat), not eff_atk/eff_def, because the clause names what the card prints.
		return CustomDuelOps.can_opt(duel, p, 3936, 1) and not _squirmer_fiend_target(duel, p).is_empty()
	if cid == 3939 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5: # Samsara D Lotus clause 1
		# "You can Tribute this card; Special Summon 1 'Yubel' monster from your Deck." The Tribute is the cost, so the
		# Deck must hold a "Yubel" monster before the card is offered at all - otherwise the offer would cost the
		# player their Lotus for nothing. The once-per-turn is the card's own and shared by its effects (printed last
		# line), so clause 1 uses slot 0 and clause 3 uses slot 1.
		return CustomDuelOps.can_opt(duel, p, 3939, 0) and CustomDuelOps.is_face_up(duel, p, z) \
				and _lotus_deck_yubel(duel, p) >= 0
	if cid == 4017 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5: # Imperial Bower
		# "If you control no other monsters: You can Tribute this card; take 2 different monsters from your Deck
		# among 'Queen's Knight', 'King's Knight' and/or 'Jack's Knight', and either add to your hand or Special
		# Summon each monster." The Tribute is the COST and it frees this card's own zone, so the offer needs
		# nothing but a Deck holding two DIFFERENT knights: with one knight in the Deck the card would be spent for
		# one card, which the printed "2" does not allow.
		return CustomDuelOps.can_hopt(duel, p, 4017) and CustomDuelOps.is_face_up(duel, p, z) \
				and CustomDuelOps.count_monsters(duel, p) == 1 and _bower_knights(duel, p).size() >= 2
	if cid == 4012 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5: # Dark Beckoning Beast, clause 2
		# "During your Main Phase, you can Normal Summon 1 Fiend monster with 0 ATK/DEF in addition to your Normal
		# Summon/Set. (You can only gain this effect once per turn.)" The once-per-turn is its OWN flag - the search
		# clause above already spends can_hopt(4012), and the printed card gives the two clauses separate limits.
		# THE HAND GATE IS GONE (2026-12-26). This arm used to return false unless a Fiend with 0 ATK/DEF was in the
		# hand, on the reasoning that a grant with nothing to spend it on is a window that can only be declined. The
		# printed clause does not require one: it names what the grant may SUMMON, not what must be in hand to gain
		# it, and the hand can change after the effect is gained. A player holding this card with no such Fiend in
		# hand was getting no offer for an effect he is entitled to use. What keeps the grant honest is the KIND on
		# the grant (grant_normal_summon's fiend_0atk0def), not the hand.
		if not CustomDuelOps.is_face_up(duel, p, z):
			return false
		var dbb_ph: int = CustomDuelOps.phase(duel)
		if dbb_ph != CustomDuelOps.PHASE_M1 and dbb_ph != CustomDuelOps.PHASE_M2:
			return false
		if int(CustomDuelOps.pflags(duel, p).get("dbb_grant_turn", -1)) == CustomDuelOps.turn_number(duel):
			return false
		return true
	if cid == 3708 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5 and CustomDuelOps.is_face_up(duel, p, z):
		# Heroic Challenger - Thousand Blades clause 1: "Once per turn, if this card is in Attack Position: You can
		# discard 1 'Heroic' card; you cannot Special Summon monsters for the rest of this turn, except 'Heroic'
		# monsters, also Special Summon 1 'Heroic' monster from your Deck, and if you do, change this card to Defense
		# Position." The Attack Position requirement is printed, so it is checked here and not assumed.
		# TWO NAMED GAPS. The Special Summon restriction is NOT written: the player-level lock flag it needs EXISTS -
		# CustomDuelOps.ss_lock_refuses reads the ss_lock_until_ep pflag by ss_lock_kind, its "heroic" arm is the one
		# this card needs, and the comment above that function names 3708 by id - so what is missing is the write on
		# this card's summon, not the mechanism. (This line used to say the engine had no such flag for anything to
		# read; stale, corrected 2026-12-11 on dd07cbe7.) The second gap: the discard/Deck picks are first-match
		# rather than player choices.
		return CustomDuelOps.can_opt(duel, p, cid, z) and CustomDuelOps.is_atk_pos(duel, p, z) \
			and _thousand_blades_hand(duel, p) >= 0 and _thousand_blades_deck(duel, p) >= 0
	if cid == 3647 and loc == CustomDuelOps.LOC_HAND: # Heroic Challenger - Swordshield: send this card from the hand to the GY while you control a "Heroic" monster
		return _heroic_faceup_count(duel, p) > 0
	if (cid == 3241 or cid == 3246) and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Neo-Spacian Aqua Dolphin / Marine Dolphin
		# "Once per turn: You can discard 1 card; look at your opponent's hand and choose 1 monster." Two gates: the
		# discard is a cost, so my hand must hold a card; and the clause names a monster in the opponent's hand, so
		# with no monster there the effect has nothing to act on and is not offered (the same reading 3242 uses, and
		# the empty board is a cell of its own). 3246 Marine Dolphin prints the same clause with the same cost, and
		# its "also treated as Neo-Spacian Aqua Dolphin" identity is already honoured where this tree uses it: the
		# contact-fusion recipes list 3246 beside 3241 (CONTACT_FUSION_RECIPES) and NEOSPACIAN_IDS holds both.
		if z < 0 or z >= 5 or not CustomDuelOps.is_face_up(duel, p, z):
			return false
		if CustomDuelOps.is_skill_drain_active(duel) or bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
			return false
		return CustomDuelOps.can_opt(duel, p, cid, z) \
			and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0 \
			and CustomDuelOps.choose_pile_card(duel, opp, CustomDuelOps.LOC_HAND, func(d, idx, _i) -> bool: return CustomDuelOps.is_monster(d, idx), true) >= 0
	if cid == 3242 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Neo-Spacian Air Hummingbird
		# "Once per turn: You can gain 500 LP for each card in your opponent's hand." The gate is "there is
		# something to gain": with an empty opposing hand the clause pays 0, and this tree does not offer an effect
		# that can only do nothing (3683 and 3278 are gated the same way). That is this patch's reading, not the
		# card's text, and the empty-hand board is its own cell so the reading is visible instead of assumed.
		if z < 0 or z >= 5 or not CustomDuelOps.is_face_up(duel, p, z):
			return false
		if CustomDuelOps.is_skill_drain_active(duel) or bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
			return false
		return CustomDuelOps.can_opt(duel, p, 3242, z) and CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) > 0
	if cid == 3243 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Neo-Spacian Dark Panther
		# PRINTED, quoted from assets/cards/extra_cards.json: "Once per turn: You can target 1 face-up monster your
		# opponent controls; until the End Phase, this card's name becomes that monster's original name, also
		# replace this effect with that monster's original effects (if any)."
		# That is an IGNITION effect: once per turn, in any Main Phase. Until 2026-12-10 it was written on the Normal
		# Summon hook (kind == "normal") only, so the card copied on the turn it landed and never again and had no
		# once-per-turn, and its comment quoted the card as "When this card is Normal Summoned", a sentence the data
		# does not print. The once-per-turn is the opt store 3241 and 3242 use.
		if z < 0 or z >= 5 or not CustomDuelOps.is_face_up(duel, p, z):
			return false
		if CustomDuelOps.is_skill_drain_active(duel) or bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
			return false
		if not CustomDuelOps.can_opt(duel, p, 3243, z):
			return false
		return not CustomDuelOps.collect_matching_zones(duel, _panther_copy_filter(opp)).is_empty()
	return false


static func resolve(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> void:
	p &= 1
	if cid == 3998:
		# Oni of Shara: the discard is the COST and it is this card, so it is found by id and discarded first; then the
		# Fiend comes out of the hand, then one card you control is destroyed. That destroy is this card's OWN effect,
		# so a flag is set before it: the GY trigger excludes it (printed "except the effect of 'Unchained Oni of
		# Shara'") and consumes the flag.
		CustomDuelOps.mark_hopt(duel, p, 3998)
		var sh_hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3998)
		if sh_hi < 0:
			return
		CustomDuelOps.discard_hand_slot(duel, p, sh_hi)
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 3, true, func(sh_fi: int) -> void:
			CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, sh_fi, p, true, false)
			CustomDuelOps.set_pflag_net(duel, p, "shara_own_destroy", 1)
			var sh_title: String = CustomDuelOps.lang_text("شارا: دمّر بطاقة تسيطر عليها", "Shara: destruye una carta que controles", "Oni of Shara: destroy 1 card you control")
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == (p & 1) and idx != 0, true, false, func(sh_pick: Dictionary) -> void:
				CustomDuelOps.destroy_zone(duel, p, int(sh_pick["z"])), sh_title))
		return
	if cid == 4003:
		# Sharvara: the target is destroyed first, then this card is Special Summoned from the hand. If the destroy was
		# replaced the summon still happens - the printed text says "destroy it, and if you do", and the tree has no way
		# to ask destroy_zone's answer at this point, so the summon is unconditional. Stated, not hidden.
		CustomDuelOps.mark_hopt(duel, p, 4003)
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == (p & 1) and idx != 0 and (not CustomDuelOps.is_face_up(d, pl, zz) or (zz < 5 and CustomDuelOps.monster_race(d, idx) == 3)), true, false, func(sv_pick: Dictionary) -> void:
			CustomDuelOps.destroy_zone(duel, p, int(sv_pick["z"]))
			var sv_hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 4003)
			if sv_hi >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, sv_hi, p, true, false))
		return
	if cid == 4004:
		# Kamra: up to three of your own cards are destroyed, the card is Special Summoned, and then the effects the
		# printed text grants are applied per ORIGINAL TYPE of what was destroyed. The types are read BEFORE the first
		# destroy: destroy_zone empties the zone, so a type read afterwards reads nothing.
		CustomDuelOps.mark_hopt(duel, p, 4004)
		var km_n: int = 0
		for km_z in 11:
			if CustomDuelOps.zone_idx(duel, p, km_z) != 0:
				km_n += 1
		if km_n <= 0:
			return
		var km_take: int = mini(3, km_n)
		CustomDuelOps.pick_zones_then(duel, p, func(d, pl, zz, idx): return pl == (p & 1) and idx != 0, km_take, false, func(km_picks: Array) -> void:
			var km_types: Array = []
			for km_pk in km_picks:
				var km_idx: int = CustomDuelOps.zone_idx(duel, p, int(km_pk[1]))
				if km_idx != 0:
					km_types.append(CustomDuelOps.ctype(duel, km_idx))
			for km_pk2 in km_picks:
				CustomDuelOps.destroy_zone(duel, p, int(km_pk2[1]))
			var km_hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 4004)
			if km_hi >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, km_hi, p, true, false)
			for km_t in km_types:
				if km_t == 0x16:
					# Spell destroyed: "Change 1 monster's battle position." Any face-up monster on either side.
					CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return zz < 5 and idx != 0 and CustomDuelOps.is_face_up(d, pl, zz), true, true, func(kp_pick: Dictionary) -> void:
						var kp_p: int = int(kp_pick["p"])
						var kp_z: int = int(kp_pick["z"])
						CustomDuelOps.change_position(duel, kp_p, kp_z, 1 if CustomDuelOps.is_atk_pos(duel, kp_p, kp_z) else 0))
				elif km_t == 0x15:
					# Trap destroyed: "Destroy 1 other card on the field."
					var kt_title: String = CustomDuelOps.lang_text("كامرا: دمّر بطاقة أخرى في الملعب", "Kamra: destruye otra carta en el campo", "Kamra: destroy 1 other card on the field")
					CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return idx != 0, true, true, func(kt_pick: Dictionary) -> void:
						CustomDuelOps.destroy_zone(duel, int(kt_pick["p"]), int(kt_pick["z"])), kt_title)
				else:
					# Monster destroyed: "Draw 1 card."
					CustomDuelOps.draw(duel, p, 1))
		return
	if cid == 3999:
		# Stone Sweeper: the discard is the COST and it is THIS card, so the card is found by id and discarded before
		# the search window opens - the order The Tricky's arm uses for its own discard.
		CustomDuelOps.mark_hopt(duel, p, 3999)
		var sts_hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3999)
		if sts_hi < 0:
			return
		CustomDuelOps.discard_hand_slot(duel, p, sts_hi)
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _i): return _eb_tuner_row(d, idx), true, func(sts_di: int) -> void:
			CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, sts_di)
			CustomDuelOps.shuffle_deck(duel, p))
		return
	if cid == 3981:
		# Chacu Challhua: half the DEF this card has on the field, dealt to the opponent, and then this card may not
		# attack for the rest of the turn (the cannot_attack_turn zone flag custom_card_effects.gd:1821 reads).
		CustomDuelOps.mark_hopt(duel, p, 3981)
		var cc_def: int = CustomDuelOps.eff_def(duel, p, z)
		if cc_def > 0:
			CustomDuelOps.effect_damage_to(duel, 1 - (p & 1), cc_def / 2)
		CustomDuelOps.set_zflag_net(duel, p, z, "cannot_attack_turn", CustomDuelOps.turn_number(duel))
		return
	if cid == 4001:
		# Uru: the Tribute is paid first and the player picks which monster, then the target is picked out of the
		# opponent's face-up monsters, then control moves until the End Phase (change_control's own default).
		CustomDuelOps.mark_hopt(duel, p, 4001)
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == (p & 1) and zz != z and idx != 0, true, false, func(uru_pick: Dictionary) -> void:
			CustomDuelOps.tribute_zone(duel, p, int(uru_pick["z"]))
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == (1 - (p & 1)) and idx != 0 and CustomDuelOps.is_face_up(d, pl, zz), true, true, func(uru_t: Dictionary) -> void:
				CustomDuelOps.change_control(duel, 1 - (p & 1), int(uru_t["z"]), p, true)), CustomDuelOps.lang_text(
			"أورو: اضحِّ بوحش آخر", "Uru: Sacrifica otro monstruo", "Uru: Tribute 1 other monster"))
		return
	if cid == 3979:
		# Rainbow Dragon, TWO clauses. Which one runs is the player's choice, and this is the only place it can be
		# asked: the menu that offered the card carries one bit per card and zone (duel_port_m.gd:1110/:1204), not one
		# per clause. One legal clause runs with no question - which is every single-clause card in the pool, unchanged
		# by construction. Two legal clauses ask, with the same list prompt Dark Coffin uses (custom_effects_traps.gd:1192).
		var rd_c1: bool = _crystal_faceup_count(duel, p) >= 1 and CustomDuelOps.can_hopt(duel, p, 3979, 0)
		var rd_c2: bool = _crystal_in_gy(duel, p) >= 1 and CustomDuelOps.can_hopt(duel, p, 3979, 1)
		if rd_c1 and rd_c2:
			var rd_labels: Array = [
				CustomDuelOps.lang_text("ارسل جميع وحوش الكريستال إلى المقبرة", "Envia los monstruos Cristal al Cementerio",
					"Send all face-up Crystal Beast monsters to the GY"),
				CustomDuelOps.lang_text("انف جميع وحوش الكريستال من المقبرة واخلط الميدان", "Destierra los Cristal del Cementerio y baraja el Campo",
					"Banish all Crystal Beast monsters from the GY; shuffle all cards on the field into the Deck")]
			CustomDuelOps.ask_pick(duel, p,
				CustomDuelOps.lang_text("تنين قوس قزح: اختر تاثيرا", "Dragon Arcoiris: elige un efecto", "Rainbow Dragon: choose an effect"),
				rd_labels, [0, 1], func(rd_tok: Variant) -> void:
					_run_3979_clause(duel, p, z, int(rd_tok)))
			return
		_run_3979_clause(duel, p, z, 0 if rd_c1 else 1)
		return
	if cid == 3980:
		# Rainbow Dark Dragon clause 1. No pick: the printed text says "all other DARK monsters", so the effect takes
		# every one it can see. Field first, highest zone first, then the GY highest index first, because each banish
		# shifts the indexes below it and going high-to-low means an earlier removal cannot skip a later card. The ATK
		# gain counts what actually left (banish_zone and banish_from_pile both answer whether the removal happened),
		# and it is permanent - add_stat_mod's until-end-of-turn flag is passed false.
		CustomDuelOps.mark_hopt(duel, p, 3980)
		var rdd_n: int = 0
		for cz in range(4, -1, -1):
			if cz == z:
				continue
			var ci: int = CustomDuelOps.zone_idx(duel, p, cz)
			if ci == 0 or not CustomDuelOps.is_face_up(duel, p, cz):
				continue
			if not CustomDuelOps.is_monster(duel, ci) or CustomDuelOps.monster_attr(duel, ci) != 2:
				continue
			if CustomDuelOps.banish_zone(duel, p, cz):
				rdd_n += 1
		for gi in range(CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE) - 1, -1, -1):
			var gx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
			if not CustomDuelOps.is_monster(duel, gx) or CustomDuelOps.monster_attr(duel, gx) != 2:
				continue
			if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi) > 0:
				rdd_n += 1
		if rdd_n > 0:
			CustomDuelOps.add_stat_mod(duel, p, z, rdd_n * 500, 0, false)
		return
	if cid == 3928: # Crystal Beast Cobalt Eagle: "target 1 face-up "Crystal Beast" card you control; return that
		# target to the top of the Deck". The TARGET is the player's choice, so it is asked rather than taken from the
		# first zone the scan finds - the first version of this clause spun the Eagle itself, which is legal but is not
		# a decision the player made. The candidates are every face-up Crystal Beast card this player controls, in a
		# Monster Zone or in a Spell/Trap zone.
		CustomDuelOps.mark_hopt(duel, p, 3928)
		var ce_pred := func(d, pl: int, zz: int, idx: int) -> bool:
			return pl == (p & 1) and idx != 0 and CustomDuelOps.is_face_up(d, pl, zz) \
				and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.CRYSTAL_BEAST_IDS
		CustomDuelOps.choose_zone_then(duel, p, ce_pred, true, false, func(ce_pick: Dictionary) -> void:
			CustomDuelOps.spin_zone_top(duel, int(ce_pick["p"]), int(ce_pick["z"])), "Crystal Beast to the top of the Deck", false)
		return
	if cid == 3641 and loc == CustomDuelOps.LOC_GRAVE: # Destiny HERO - Celestial clause 2
		# The partner is picked FIRST and read as an id before anything moves, then both cards are banished by id
		# lookup: banishing shifts the pile, so an index read at window time is not an index that is still valid
		# after the first banish. Drawing 2 is the whole effect.
		var cel2_gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3641)
		if cel2_gi >= 0:
			var cel2_run := func() -> void:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, i) -> bool: return i != cel2_gi and CustomDuelOps.raw_id(d, idx) in ExtraCardEffects.DESTINY_HERO_IDS, true, func(pi: int) -> void:
					if pi < 0:
						return
					var partner: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, pi))
					# Necrovalley (2846): the two banishes are one cost, and a refused cost must not leave the draw free.
					# The PARTNER is banished first: it is the half that can be refused on its own, so a refusal there leaves
					# nothing moved and the once-per-turn unspent. The self index is re-found after that banish, because
					# banishing shifts the pile.
					var partner_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, partner)
					if partner_i < 0 or CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, partner_i) <= 0:
						return
					var self_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3641)
					if self_i < 0 or CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, self_i) <= 0:
						return
					# The once-per-turn is spent only now that the whole cost is paid.
					CustomDuelOps.mark_hopt(duel, p, 3641)
					CustomDuelOps.draw(duel, p, 2))
			CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text("استبعاد هذه البطاقة ووحش بطل المصير من المقبرة؟", "Desterrar esta carta y 1 monstruo Destiny HERO del Cementerio?", "Banish this card and 1 Destiny HERO monster from your GY?"), cel2_run)
		return
	if cid == 3708 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Heroic Challenger - Thousand Blades clause 1
		# Discard the Heroic card FIRST (it is the cost), then summon, then turn this card to Defense. The restriction
		# on Special Summoning for the rest of the turn is a named gap at can_activate above; clause 2 ("when you take
		# damage while this card is in your GY") is a second named gap. What the tree HAS: on_battle_damage announces
		# battle damage to a player and is dispatched from CustomCardEffects (3229 uses it), and effect damage carries
		# the "effect_damage_incoming" event a trap gate can read. What it does NOT have is one hook that announces
		# damage of ANY kind to a player, which is what this clause needs with the card sitting in the GY. This line
		# used to say no damage-taken trigger exists at all; that was stale (corrected 2026-12-10 on bec28405).
		if z < 0 or z >= 5:
			return
		var tb_z: int = z
		CustomDuelOps.mark_opt(duel, p, cid, tb_z)
		var tb_hi: int = _thousand_blades_hand(duel, p)
		if tb_hi < 0:
			return
		CustomDuelOps.discard_hand_slot(duel, p, tb_hi, 1)
		var tb_di: int = _thousand_blades_deck(duel, p)
		if tb_di >= 0:
			CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, tb_di, p, true, false)
			CustomDuelOps.change_position(duel, p, tb_z, 1)
		return
	if cid == 3707 and loc == CustomDuelOps.LOC_HAND: # Masked HERO Fountain clause 1
		# Summon the HERO monster in Defense Position. The cost is the reveal, which this engine does not carry as state;
		# the once-per-turn marker is written before the summon so a refused summon cannot be retried.
		CustomDuelOps.mark_opt(duel, p, cid, 0)
		var fh_i: int = _fountain_hero_hand(duel, p)
		if fh_i >= 0:
			CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, fh_i, p, true, true)
	if cid == 3936 and loc == CustomDuelOps.LOC_HAND: # Gruesome Grave Squirmer clause 1
		# The summon lands first and the destroy is offered only if it did: the printed text is "Special Summon this
		# card from your hand, THEN you can destroy ...". A refused summon therefore leaves the once-per-turn unspent.
		var sq_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3936)
		if sq_i < 0:
			return
		var sq_z: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, sq_i, p, true, false)
		if sq_z < 0:
			return
		CustomDuelOps.mark_opt(duel, p, 3936, 0)
		var sq_pred := func(_d, pl: int, zz: int, idx: int) -> bool:
			return pl == (p & 1) and zz < 5 and idx != 0 and CustomDuelOps.raw_id(_d, idx) in YUBEL_MENTION_MONSTERS
		if CustomDuelOps.collect_matching_zones(duel, sq_pred).is_empty():
			return
		# OPTIONAL: the printed text is "then you CAN destroy". cancelable=true is what makes that true - with the
		# default the pick could not be declined and the destroy would be mandatory, which is not what the card says.
		CustomDuelOps.choose_zone_then(duel, p, sq_pred, false, false, func(sq_pk: Dictionary) -> void:
			CustomDuelOps.destroy_zone(duel, int(sq_pk["p"]), int(sq_pk["z"])), "", true)
		return
	if cid == 3936 and loc == CustomDuelOps.LOC_GRAVE: # Gruesome Grave Squirmer clause 2
		var sq_tgt: Array = _squirmer_fiend_target(duel, p)
		var sq_gy: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3936)
		if sq_tgt.is_empty() or sq_gy < 0:
			return
		var sq_loc: int = int(sq_tgt[0])
		var sq_ti: int = int(sq_tgt[1])
		# The banish is the cost and happens first; only then is the once-per-turn spent, so a banish the engine
		# refuses (Necrovalley) leaves the effect usable.
		if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, sq_gy) < 0:
			return
		CustomDuelOps.mark_opt(duel, p, 3936, 1)
		if sq_loc == CustomDuelOps.LOC_GRAVE:
			# The banish shifted the GY pile: the index read before it is stale when the target sat behind the
			# Squirmer. Re-read it now, by the same predicate, rather than trusting the old index.
			var sq_again: Array = _squirmer_fiend_target(duel, p)
			if sq_again.is_empty() or int(sq_again[0]) != CustomDuelOps.LOC_GRAVE:
				return
			sq_ti = int(sq_again[1])
		CustomDuelOps.special_summon_from_pile(duel, p, sq_loc, sq_ti, p, true, false)
		return
	if cid == 3939 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5: # Samsara D Lotus clause 1
		var lo_i: int = _lotus_deck_yubel(duel, p)
		if lo_i < 0:
			return
		# The Tribute is the cost and comes first: if it fails nothing is summoned and the once-per-turn is unspent.
		# The Deck index is read before the Tribute because a Tribute does not touch the Deck. forced_z is the zone
		# the Lotus left: without it the summon lands in the first free zone, which on a full board is a different one.
		if not CustomDuelOps.tribute_zone(duel, p, z):
			return
		CustomDuelOps.mark_opt(duel, p, 3939, 0)
		CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, lo_i, p, true, false, z)
		return
	if cid == 4012 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5: # Dark Beckoning Beast, clause 2
		# The grant carries its kind, so the extra Normal Summon this opens can only be spent on a Fiend with 0
		# ATK/DEF: normal_summon_slot_open refuses every other card at the OFFER, which is the only place a refusal
		# can happen - by the time the summon is committed the descriptor is already being built.
		CustomDuelOps.set_pflag_net(duel, p, "dbb_grant_turn", CustomDuelOps.turn_number(duel))
		CustomDuelOps.grant_normal_summon(duel, p, 1, "fiend_0atk0def")
		return
	if cid == 4017 and loc == CustomDuelOps.LOC_FIELD_MONSTER and z >= 0 and z < 5: # Imperial Bower
		# The Tribute is the cost and lands first; the once-per-turn is spent only if it succeeds, the same order
		# 3939 uses. z is passed down as home_z: the card leaves that zone, so the first knight may be Special
		# Summoned into it.
		if not CustomDuelOps.tribute_zone(duel, p, z):
			return
		CustomDuelOps.mark_hopt(duel, p, 4017)
		_bower_take(duel, p, [], z)
		return
	if cid == 3647 and loc == CustomDuelOps.LOC_HAND: # Heroic Challenger - Swordshield
		# "You can send this card from your hand to the GY while you control a "Heroic" monster; for the rest of this
		# turn, you take no battle damage, also your "Heroic" monsters cannot be destroyed by battle." The send is the
		# cost and lands first. The damage half is the player flag the engine's battle-damage paths already read
		# (Winged Kuriboh's no_battle_damage_turn), and the destruction half is the per-zone indest_battle stamp the
		# battle gates read; both are turn-scoped by the same turn number.
		var sw_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3647)
		if sw_i >= 0:
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, sw_i, p, CustomDuelOps.LOC_GRAVE)
		CustomDuelOps.set_pflag_net(duel, p, "no_battle_damage_turn", CustomDuelOps.turn_number(duel))
		for sw_z in 5:
			var sw_idx: int = CustomDuelOps.zone_idx(duel, p, sw_z)
			if sw_idx != 0 and CustomDuelOps.is_face_up(duel, p, sw_z) and CustomDuelOps.name_matches(duel, sw_idx, "heroic"):
				CustomDuelOps.stamp_indest_battle(duel, p, sw_z)
		return
	# Vision HERO Adoration (3662): the opponent's target loses ATK and DEF equal to my target's ATK.
	# One-shot temp mod at resolution, so it does not follow a later ATK change to my monster (as printed).
	if cid == 3662:
		var opp: int = 1 - p
		CustomDuelOps.mark_hopt(duel, p, 3662)
		var ad_opp_pick := func(d, pl, zz, _idx) -> bool: return pl == opp and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.zone_idx(d, pl, zz) != 0
		CustomDuelOps.choose_zone_then(duel, p, ad_opp_pick, true, true, func(op_pick: Dictionary) -> void:
			_adoration_pick_hero(duel, p, int(op_pick["z"])))
		return
	if cid == 3256 and loc == CustomDuelOps.LOC_HAND: # Masked HERO Furnace, clause 1
		# "You can reveal this card in your hand; add 1 "Mask Change" or "Polymerization" from your Deck to your hand,
		# then discard 1 card." The reveal does not move the card, so it stays in the hand and is a legal discard.
		# "You cannot Special Summon from the Extra Deck the turn you activate this effect, except "HERO" monsters"
		# is NOT enforced. There is no such flag, but the mechanism is present twice over: CustomDuelOps.ss_lock_refuses
		# carries per-turn summon locks with one exception arm per ss_lock_kind, and the Extra-Deck scope is already
		# written in CustomCardEffects.can_special_summon, where 3915 The Seal of Orichalcos refuses loc == LOC_FUSION.
		# What is missing is a kind that reads the source location. This line used to say the tree has no
		# Extra-Deck-only summon lock; stale, corrected 2026-12-11 on dd07cbe7.
		# Clause 2 (Special Summon this card from the GY or hand when a non-FIRE "HERO" Fusion is Special Summoned) IS
		# implemented, in the kind == "special" branch further down this file (:2968): it reads ss_src_loc ==
		# LOC_FUSION as the Fusion Summon discriminator, tests the summoned card for HERO by name, Extra Deck by zone
		# and attribute != FIRE, and arms arm_banish_on_leave for the rider on the copy that lands. This line said
		# NOT implemented until 2026-12-16, after the clause had been built - the note was the stale half, not the
		# code. Armed by zz_3256_clause2_fusion_ss.json (claim plus must-fail twin on a FIRE Fusion).
		CustomDuelOps.mark_opt(duel, p, 3256, 0)
		# The printed restriction is part of USING the effect, so it is written when the effect is used, not when the
		# search resolves: "You cannot Special Summon from the Extra Deck the turn you activate this effect, except
		# "HERO" monsters". Written as the tree's own partial-lock flags (ed_lock_until_turn + ed_lock_kind), which
		# CustomDuelOps.extra_deck_lock_refuses reads at the entry gate and again on the pile route.
		CustomDuelOps.set_pflag_net(duel, p, "ed_lock_until_turn", CustomDuelOps.turn_number(duel))
		CustomDuelOps.set_pflag_net(duel, p, "ed_lock_kind", "hero")
		var fur_i: int = _furnace_deck_index(duel, p)
		if fur_i < 0:
			return
		var fur_pred := func(d, idx, _s) -> bool: return _is_furnace_search(d, idx)
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, fur_pred, true, func(fi: int) -> void:
			if fi < 0:
				return
			CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, fi)
			CustomDuelOps.shuffle_deck(duel, p)
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, func(_d, _i, _s) -> bool: return true, true, func(hi: int) -> void:
				if hi >= 0:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, hi, p, CustomDuelOps.LOC_GRAVE)))
		return
	if cid == 3209 and loc == CustomDuelOps.LOC_HAND: # Destiny HERO - Dreadnought Servant
		# "If you control a "Destiny HERO" monster or a face-up Field Spell: You can Special Summon this card from
		# your hand, then you can destroy 1 card you control, and if you do, add 1 "Polymerization" from your Deck to
		# your hand." Clause 2 (banish this card from the GY when a Level 8 "Destiny HERO" is Special Summoned, then
		# place 1 card the opponent controls on top of the Deck) is implemented in on_summon_or_flip below. This note
		# used to say it was not, on the ground that "no Level 8 Destiny HERO is in the pool" - false when it was
		# written: 3683 Plasma, 3687 Dreadnought Master and 3916 Dreadmaster are all Level 8 and all reachable.
		CustomDuelOps.mark_opt(duel, p, 3209, 0)
		var dhs_i: int = _dhs_hand_index(duel, p)
		if dhs_i < 0 or CustomDuelOps.free_monster_zone(duel, p) < 0:
			return
		var dhs_landed: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, dhs_i, p, true, false)
		if dhs_landed < 0:
			return
		# "then you can destroy 1 card you control" is a real choice, so it is a cancelable pick window: choose_zone
		# alone picks silently and optional_effect does not queue a question in this engine, which together made the
		# card destroy a card the player never chose to destroy. Cancelling the window is the decline, and the add
		# only happens if a card was actually destroyed ("and if you do").
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx) -> bool: return pl == p and zz != dhs_landed and CustomDuelOps.zone_idx(d, pl, zz) != 0, true, false, func(pick: Dictionary) -> void:
			if CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"])):
				var dhs_poly: int = _vyon_poly_deck_index(duel, p)
				if dhs_poly >= 0:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, dhs_poly)
					CustomDuelOps.shuffle_deck(duel, p), "", true)
		return
	if cid == 3612 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Vision HERO Vyon
		# "Once per turn: You can banish 1 "HERO" monster from your GY; add 1 "Polymerization" from your Deck to
		# your hand." Two prints of Polymerization exist (1003 and 1034) and Blazeman already treats them as a pair;
		# searching one only made the card do nothing when the Deck held the other print.
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s) -> bool: return CustomDuelOps.is_hero_name(d, idx), true, func(vyg_i: int) -> void:
			# Necrovalley (2846): the banish is the cost, so a refused banish must not search.
			if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, vyg_i) <= 0:
				return
			# The once-per-turn is spent only now that the cost (the banish) is paid.
			CustomDuelOps.mark_opt(duel, p, 3612)
			var vyp_i: int = _vyon_poly_deck_index(duel, p)
			if vyp_i >= 0:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, vyp_i)
				CustomDuelOps.shuffle_deck(duel, p))
		return
	if CustomLegendary.handles(cid):
		CustomLegendary.resolve(duel, p, cid, loc, z, ctx)
		return
	var opp = 1 - p
	var t = CustomDuelOps.turn_number(duel)
	if cid == 730: # Relinquished (base id): the same move 3683 makes, onto this card. The ATK/DEF gain is read from
		# the link by extra_card_effects, so it is not stamped here.
		CustomDuelOps.mark_opt(duel, p, 730, z)
		CustomDuelOps.choose_zone_then(duel, p, func(_d, pl: int, zz: int, idx: int) -> bool: return pl == 1 - p and zz < 5 and idx != 0 and CustomDuelOps.is_face_up(_d, 1 - p, zz), true, true, func(pick: Dictionary) -> void:
			var pe_t: int = int(pick["z"])
			var pe_idx: int = CustomDuelOps.zone_idx(duel, 1 - p, pe_t)
			var pe_z: int = CustomDuelOps.free_st_zone(duel, p)
			if pe_idx == 0 or pe_z < 0:
				return
			var pe_cid: int = CustomDuelOps.raw_id(duel, pe_idx)
			var pe_tmp: int = duel.m.local(4)
			duel.m.set_u32(pe_tmp, CustomDuelOps.zone_entry(duel, 1 - p, pe_t))
			if CustomDuelOps.is_joey(duel):
				duel.f570790(1 - p, pe_t, 0)
				duel.f5686e0(p, pe_z, pe_tmp, 1)
			else:
				duel.f542c40(1 - p, pe_t)
				duel.f5423a0(p, pe_z - 5, pe_tmp, 1)
			CustomDuelOps.net_rep_monster_to_st(duel, 1 - p, pe_t, p, pe_z, pe_cid)
			CustomDuelOps.net_rep_send_move(duel, 9, p, pe_z, 0, p, 0, false, pe_cid, 0, z)
			CustomDuelOps.link_equip(duel, p, pe_z, p, z)
			CustomDuelOps.set_zflag_net(duel, p, pe_z, "relinquished_equip", true))
		return
	if cid == 3683: # Destiny HERO - Plasma: equip 1 monster the opponent controls to this card, and gain half its
		# ORIGINAL ATK. The move is the precedent at monsters_1.gd:1351-1372 (Millennium-Eyes Illusionist equipping the
		# opponent's monster to Relinquished): the opponent's zone entry is moved into MY S/T zone by the engine's own
		# pair and the equip link points at this card. The ATK is NOT stamped here: extra_card_effects reads the link,
		# so the bonus leaves with the equip instead of outliving it.
		CustomDuelOps.mark_opt(duel, p, 3683, z)
		CustomDuelOps.choose_zone_then(duel, p, func(_d, pl: int, zz: int, idx: int) -> bool: return pl == 1 - p and zz < 5 and idx != 0, true, true, func(pick: Dictionary) -> void:
			var pe_t: int = int(pick["z"])
			var pe_idx: int = CustomDuelOps.zone_idx(duel, 1 - p, pe_t)
			var pe_z: int = CustomDuelOps.free_st_zone(duel, p)
			if pe_idx == 0 or pe_z < 0:
				return
			var pe_cid: int = CustomDuelOps.raw_id(duel, pe_idx)
			var pe_tmp: int = duel.m.local(4)
			duel.m.set_u32(pe_tmp, CustomDuelOps.zone_entry(duel, 1 - p, pe_t))
			if CustomDuelOps.is_joey(duel):
				duel.f570790(1 - p, pe_t, 0)
				duel.f5686e0(p, pe_z, pe_tmp, 1)
			else:
				duel.f542c40(1 - p, pe_t)
				duel.f5423a0(p, pe_z - 5, pe_tmp, 1)
			CustomDuelOps.net_rep_monster_to_st(duel, 1 - p, pe_t, p, pe_z, pe_cid)
			CustomDuelOps.net_rep_send_move(duel, 9, p, pe_z, 0, p, 0, false, pe_cid, 0, z)
			CustomDuelOps.link_equip(duel, p, pe_z, p, z)
			CustomDuelOps.set_zflag_net(duel, p, pe_z, "plasma_equip", true))
		return
	if cid == 3278: # Contrast HERO Chaos: negate 1 face-up card's effects until the end of this turn. The stamp and
		# the expiry are Nebula Neos's shape (3268, pruned in the enforce pass): the zone carries "negated" and a
		# [p, z, turn] record lets the enforce pass erase it once the turn number has moved.
		CustomDuelOps.mark_opt(duel, p, 3278, z)
		CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl: int, zz: int, idx: int) -> bool: return idx != 0 and zz < 10 and CustomDuelOps.is_face_up(_d, _pl, zz), true, true, func(pick: Dictionary) -> void:
			var ctn_p: int = int(pick["p"])
			var ctn_z: int = int(pick["z"])
			CustomDuelOps.set_zflag_net(duel, ctn_p, ctn_z, "negated", true)
			CustomDuelOps.state(duel).get_or_add("contrast_neg", []).append([ctn_p, ctn_z, CustomDuelOps.turn_number(duel)]))
		return
	if cid == 3643 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Destiny HERO - Dunker
		# "You can send 1 "Destiny HERO" card from your hand to the Graveyard; inflict 500 damage to your opponent." Which
		# card is the player's pick, so it is asked; the scored pick is only the no-local-player fallback.
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, _destiny_card_pred(), true, func(dk_i: int) -> void:
			if dk_i < 0:
				return
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, dk_i, p, CustomDuelOps.LOC_GRAVE)
			CustomDuelOps.damage(duel, 1 - p, 500))
		return
	if cid == 3646: # Evil HERO Sinister Necrom: banish this copy from the GY, then Special Summon 1 "Evil HERO" monster
		# from the hand or Deck, except a Sinister Necrom. One card, two piles: the hand is tried first because it is the
		# pile the text names first, and the Deck only when the hand holds no legal target.
		var nr_gy: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3646)
		if nr_gy < 0:
			return
		# Necrovalley (2846): the banish is the cost, so a refused banish must not summon.
		if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, nr_gy) <= 0:
			return
		# Once per turn is spent only now that the cost (the self-banish) has been paid.
		CustomDuelOps.mark_hopt(duel, p, 3646)
		var nr_pred: Callable = _necrom_pred()
		if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, nr_pred, true) >= 0:
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, nr_pred, true, func(nr_h: int) -> void:
				if nr_h >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, nr_h, p, true, false))
		elif CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, nr_pred, true) >= 0:
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, nr_pred, true, func(nr_d: int) -> void:
				if nr_d >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, nr_d, p, true, false)
					CustomDuelOps.shuffle_deck(duel, p))
		return
	if cid == 3905: # Valkyrie Erste clause 2: banish 1 monster from the opponent's GY, then this card's ATK becomes
		# that monster's ORIGINAL ATK until the end of this turn. The original ATK is read BEFORE the banish, because
		# banishing shifts the pile and the index the pick returned stops naming the same card. orig_stat is the card's
		# own prop word, never eff_atk: a boosted monster in the GY contributes its printed number, as the 3687 lane
		# recorded for the same reason.
		if z < 0 or z >= 5:
			return
		var er_z: int = z
		CustomDuelOps.mark_hopt(duel, p, 3905, 1)
		CustomDuelOps.choose_pile_then(duel, opp, CustomDuelOps.LOC_GRAVE, func(d, idx, _i) -> bool: return CustomDuelOps.is_monster(d, idx), true, func(er_i: int) -> void:
			if er_i < 0:
				return
			var er_idx: int = CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, er_i)
			var er_atk: int = CustomDuelOps.orig_stat(duel, er_idx, false)
			if CustomDuelOps.banish_from_pile(duel, opp, CustomDuelOps.LOC_GRAVE, er_i) <= 0:
				return
			CustomDuelOps.set_stat_val(duel, p, er_z, er_atk, -1, true))
		return
	if cid == 3903: # Valkyrie Sechste clause 2: send the top 2 cards of the opponent's Deck to the GY
		CustomDuelOps.mark_hopt(duel, p, 3903, 1)
		CustomDuelOps.mill(duel, 1 - p, 2)
		return
	if cid == 3705: # Evil HERO Infernal Gainer: banish itself, then the TARGET keeps a second attack while it is
		# face-up under this player's control. The grant lives on the target's zone because the card that made it is
		# gone the moment the cost is paid; on_left_field sweeps it off when the granted monster leaves.
		if z < 0 or z >= 5:
			return
		var g45_z: int = z
		CustomDuelOps.mark_hopt(duel, p, 3705)
		CustomDuelOps.choose_zone_then(duel, p, _gainer_pred(p, g45_z), true, false, func(g_tgt) -> void:
			var g45_tz: int = int(g_tgt["z"])
			var g45_tid: int = CustomDuelOps.raw_id(duel, int(g_tgt["idx"]))
			# Pay the cost FIRST and write the grant after. Order matters when the target is another copy of this
			# card: on_left_field sweeps any marker equal to the card that left, so a marker written before the
			# banish would be swept away by this card's own departure.
			CustomDuelOps.banish_zone(duel, p, g45_z)
			# Both writes go through the net setter: a second attack that exists on one screen and not
			# the other is a rules disagreement, not a cosmetic one.
			CustomDuelOps.set_zflag_net(duel, p, g45_tz, "max_attacks", 2)
			CustomDuelOps.set_zflag_net(duel, p, g45_tz, "gainer_grant", g45_tid)
			CustomDuelOps.sync_visuals(duel))
		return
	if cid == 3706 and loc == CustomDuelOps.LOC_FIELD_MONSTER:
		# Hero of the Ashened City clause 2: destroy the targeted Pyro. The "then, if it was Veidos" branch is not written
		# because Veidos and Obsidim are in no table in this tree (named gap at can_activate above).
		CustomDuelOps.mark_opt(duel, p, cid, z)
		CustomDuelOps.choose_zone_then(duel, p, _ashened_pred(p, z), true, false, func(as_pk: Dictionary) -> void:
			CustomDuelOps.destroy_zone(duel, int(as_pk["p"]), int(as_pk["z"])))
		return
	if cid == 3701: # Disguise, the Copycat Hero clause 3: this card's Level becomes the target's until the End Phase
		# The NAME half of the same clause ("its name also becomes the same") is NOT written yet, and the reason is not
		# that the engine lacks a mechanism: CustomDuelOps.name_matches honours state["name_ov"], a turn-scoped
		# per-zone-index override that 3214 Prisma already writes, so every name-based lookup would see the new name.
		# What is missing is a route that makes the rename OBSERVABLE to a cell (scan_names only prints card-table
		# names, and display names still come from the row), and this lane ships a clause only when a cell can drive
		# it. Corrected 2026-12-08: an earlier version of this comment claimed there was no name-override mechanism at
		# all, which was wrong. The Level is written as a turn-scoped override so it EXPIRES, which is what "until the
		# End Phase" needs; monster_level reads the two ints and ignores them once the turn number has moved on.
		if z < 0 or z >= 5:
			return
		var cp_z: int = z
		CustomDuelOps.mark_hopt(duel, p, 3701)
		CustomDuelOps.choose_zone_then(duel, p, _copycat_pred(p, cp_z), true, false, func(cp_tgt) -> void:
			var cp_lv: int = CustomDuelOps.monster_level(duel, int(cp_tgt["idx"]))
			if cp_lv < 1:
				return
			# A Level that exists on one screen and not the other changes what a card can be tributed
			# for, so both halves travel.
			CustomDuelOps.set_zflag_net(duel, p, cp_z, "set_level_to_turn_lv", cp_lv)
			CustomDuelOps.set_zflag_net(duel, p, cp_z, "set_level_to_turn_no", CustomDuelOps.turn_number(duel))
			CustomDuelOps.sync_visuals(duel))
		return
	if cid == 3622: # Destiny HERO - Malicious: banish this copy from the GY, then Special Summon a copy from the Deck
		var ml_gy: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3622)
		if ml_gy < 0:
			return
		# Necrovalley (2846): the banish is the cost, so a refused banish must not Special Summon.
		if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, ml_gy) <= 0:
			return
		var ml_dk: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3622)
		if ml_dk >= 0:
			CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, ml_dk, p)
			CustomDuelOps.shuffle_deck(duel, p)
		return
	if cid == 3151 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Plasma Vice
		var pv_after := func() -> void:
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.is_atk_pos(d, pl, zz), true, true, func(pick) -> void: CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"])))
		CustomDuelOps.discard_cost(duel, p, pv_after)
		return
	if cid == 3205 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Wild Wingman
		CustomDuelOps.discard_cost(duel, p, func() -> void:
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx) -> bool:
				return zz >= 5 and zz <= 10 and CustomDuelOps.zone_idx(d, pl, zz) != 0,
				false, true, func(pk: Dictionary) -> void: CustomDuelOps.destroy_zone(duel, int(pk["p"]), int(pk["z"]))))
		return
	if cid == 3270 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Ice Edge, clause 2
		# The discard is the cost and it is paid FIRST, so a player with nothing to discard never reaches the grant.
		# The grant is the engine's own "may attack directly this turn" zone flag: can_direct_attack in this file
		# already reads it, and duel_port_m.gd f571600 - the predicate the battle machine actually calls - ORs that
		# function in, so no battle code changes. 3210 Glow Neos writes the same key from its own Monster branch.
		# Stamped with the turn number, so it expires with the turn and can never outlive it.
		CustomDuelOps.mark_opt(duel, p, 3270, z)
		CustomDuelOps.discard_cost(duel, p, func() -> void:
			CustomDuelOps.set_zflag_net(duel, p, z, "direct_atk_turn", CustomDuelOps.turn_number(duel)))
		return
	if cid == 3258 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Destiny HERO - Dangerous: discard 1 -> send 1 "Destiny HERO" from the hand or Deck to the GY, then +200 ATK per Destiny HERO in the GY
		CustomDuelOps.mark_opt(duel, p, cid, z)
		var dg_pred := func(d, idx, _s) -> bool: return CustomDuelOps.name_matches(d, idx, "destiny hero")
		CustomDuelOps.discard_cost(duel, p, func() -> void:
			# The send reads the hand AFTER the discard (a discarded Destiny HERO is a legal target), then the Deck.
			var dg_loc: int = CustomDuelOps.LOC_HAND
			if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, dg_pred, true) < 0:
				dg_loc = CustomDuelOps.LOC_DECK
			CustomDuelOps.choose_pile_then(duel, p, dg_loc, dg_pred, true, func(dg_i: int) -> void:
				if dg_i < 0:
					return
				CustomDuelOps.move_pile_card(duel, p, dg_loc, dg_i, p, CustomDuelOps.LOC_GRAVE)
				if dg_loc == CustomDuelOps.LOC_DECK:
					CustomDuelOps.shuffle_deck(duel, p)
				var dg_n: int = 0
				for dg_gi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
					if CustomDuelOps.name_matches(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, dg_gi), "destiny hero"):
						dg_n += 1
				# The amount is fixed when the effect resolves, the way the printed text reads, and it expires with the turn.
				CustomDuelOps.state(duel).get_or_add("dangerous_eot", {})[str(p)] = {"turn": CustomDuelOps.turn_number(duel), "delta": 200 * dg_n}))
		return
	if cid == 3210 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Glow Neos
		CustomDuelOps.mark_opt(duel, p, cid, z)
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx) -> bool:
			return pl == opp and CustomDuelOps.zone_idx(d, pl, zz) != 0 and CustomDuelOps.is_face_up(d, pl, zz),
			false, true, func(pk: Dictionary) -> void:
				var gz: int = int(pk["z"])
				var gidx: int = CustomDuelOps.zone_idx(duel, opp, gz)
				# The rider is decided by the destroyed card's type, so it is read before the destruction.
				var g_mon: bool = gz < 5 and CustomDuelOps.is_monster(duel, gidx)
				var g_trap: bool = gz >= 5 and CustomDuelOps.is_trap(duel, gidx)
				CustomDuelOps.destroy_zone(duel, opp, gz)
				if g_mon:
					CustomDuelOps.set_zflag_net(duel, p, z, "no_atk_turn", CustomDuelOps.turn_number(duel))
				elif g_trap:
					CustomDuelOps.change_position(duel, p, z, 1, 1)
				else:
					CustomDuelOps.set_zflag_net(duel, p, z, "direct_atk_turn", CustomDuelOps.turn_number(duel)))
		return
	if cid == 3221 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Storm Neos
		CustomDuelOps.mark_opt(duel, p, cid, z)
		# Both sides, S/T zones only (5..9), and the Field Spell zone (10) is NOT a Spell/Trap zone in this engine.
		for sn_p in 2:
			for sn_z in range(9, 4, -1):
				if CustomDuelOps.zone_idx(duel, sn_p, sn_z) != 0:
					CustomDuelOps.destroy_zone(duel, sn_p, sn_z)
		return
	if cid == 3222 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Aqua Neos
		CustomDuelOps.mark_opt(duel, p, cid, z)
		CustomDuelOps.discard_cost(duel, p, func() -> void: _destroy_random_from_hand(duel, opp))
		return
	if cid == 3223 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Dark Neos
		CustomDuelOps.mark_opt(duel, p, cid, z)
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx) -> bool:
			return zz < 5 and CustomDuelOps.zone_idx(d, pl, zz) != 0 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.is_monster(d, idx) and _is_effect_monster(d, idx),
			false, true, func(pk: Dictionary) -> void:
				var dn_p: int = int(pk["p"])
				var dn_z: int = int(pk["z"])
				CustomDuelOps.set_zflag_net(duel, dn_p, dn_z, "negated", true)
				# The source is remembered so on_continuous_enforce can lift the negation when Dark Neos leaves.
				CustomDuelOps.state(duel)["darkneos"] = {"src_p": p, "src_z": z, "tgt_p": dn_p, "tgt_z": dn_z})
		return
	if cid == 3224 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Grand Neos
		if OS.get_environment("DIAG3224") != "":
			print("DIAG3224 resolve p=%d z=%d opp=%d" % [p, z, opp])
		CustomDuelOps.mark_opt(duel, p, cid, z)
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx) -> bool:
			return pl == opp and zz < 5 and CustomDuelOps.zone_idx(d, pl, zz) != 0,
			false, true, func(pk: Dictionary) -> void: CustomDuelOps.bounce_zone(duel, int(pk["p"]), int(pk["z"])))
		return
	if cid == 3225 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Chaos Neos
		CustomDuelOps.mark_opt(duel, p, cid, z)
		# Three flips are one toss, so Second Coin Toss (2726) offers one re-roll and a taken re-roll redoes all three.
		# Branching on three synchronous coin_toss calls could not offer anything: the flips were already spent.
		var cn_apply := func(cn_flips: Array) -> void:
			var cn_heads: int = 0
			for cn_f in cn_flips:
				cn_heads += int(cn_f)
			if cn_heads >= 3:
				for cn_z in range(4, -1, -1):
					if CustomDuelOps.zone_idx(duel, opp, cn_z) != 0:
						CustomDuelOps.destroy_zone(duel, opp, cn_z)
			elif cn_heads == 2:
				for cn_z2 in 5:
					if CustomDuelOps.zone_idx(duel, opp, cn_z2) != 0 and CustomDuelOps.is_face_up(duel, opp, cn_z2):
						CustomDuelOps.set_zflag_net(duel, opp, cn_z2, "negated", true)
				CustomDuelOps.state(duel).get_or_add("chaos_neg", []).append([opp, CustomDuelOps.turn_number(duel)])
			elif cn_heads == 1:
				for cn_z3 in range(4, -1, -1):
					if CustomDuelOps.zone_idx(duel, p, cn_z3) != 0:
						CustomDuelOps.bounce_zone(duel, p, cn_z3)
		CustomDuelOps.coin_toss_n_then(duel, p, 3, cn_apply)
		return
	if cid == 3228 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Marine Neos
		CustomDuelOps.mark_opt(duel, p, cid, z)
		_destroy_random_from_hand(duel, opp)
		return
	if cid == 3214 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Prisma
		CustomDuelOps.mark_opt(duel, p, cid, z)
		var pr_i: int = _prisma_material_index(duel, p)
		if pr_i >= 0:
			var pr_mat: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, pr_i))
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, pr_i, p, CustomDuelOps.LOC_GRAVE)
			CustomDuelOps.shuffle_deck(duel, p)
			# "this card's name becomes the sent monster's until the End Phase": recorded per card index and read by
			# CustomDuelOps.name_matches, so every name-based lookup sees the new name for the rest of the turn.
			CustomDuelOps.state(duel).get_or_add("name_ov", {})[CustomDuelOps.zone_idx(duel, p, z)] = [pr_mat, CustomDuelOps.turn_number(duel)]
		return
	if cid == 3227 and loc == CustomDuelOps.LOC_HAND: # Elemental HERO Honest Neos, first effect
		CustomDuelOps.mark_opt(duel, p, cid, 0)
		var hn_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3227)
		if hn_i >= 0:
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, hn_i, p, CustomDuelOps.LOC_GRAVE)
		var hn_pred := func(d, pl, zz, idx) -> bool:
			return zz < 5 and idx != 0 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.is_hero_name(d, idx)
		CustomDuelOps.choose_zone_then(duel, p, hn_pred, false, true, func(pick: Dictionary) -> void:
			CustomDuelOps.add_stat_mod(duel, int(pick["p"]), int(pick["z"]), 2500, 0, true), "", true)
		return
	if cid == 3227 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Honest Neos, second effect
		CustomDuelOps.mark_opt(duel, p, cid, 1)
		var hn2_i: int = _hero_pile_index(duel, p, CustomDuelOps.LOC_HAND, cid)
		if hn2_i >= 0:
			var hn2_atk: int = CustomDuelOps.base_atk(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hn2_i))
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, hn2_i, p, CustomDuelOps.LOC_GRAVE)
			CustomDuelOps.add_stat_mod(duel, p, z, hn2_atk, 0, true)
		return
	if cid == 3212 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Spirit of Neos
		CustomDuelOps.mark_opt(duel, p, cid, z)
		CustomDuelOps.spin_zone(duel, p, z, false)
		var sn_i: int = _spirit_normal_hero_index(duel, p)
		if sn_i >= 0:
			CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, sn_i, p, true, false)
			CustomDuelOps.shuffle_deck(duel, p)
		return
	if cid == 3293 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Neo Space Connector, clause 2: Tribute this card, then Special Summon the target from the GY in Defense Position
		CustomDuelOps.mark_opt(duel, p, cid, 1)
		if _neo_space_gy_index(duel, p) < 0:
			return
		# The Tribute is the cost and it is paid before the target is picked: a refused Tribute must not summon
		# anything. The summoned monster then takes the FIRST FREE zone, not the zone the Tribute freed: the engine's
		# zone word still holds the tributed card until the command queue drains, and monster_zone_usable reads that
		# word, so the freed zone is not usable yet even when it is handed over as forced_z. Placement, not effect -
		# and a full field is already covered by special_summon_from_pile's core_tribute_pending deferral.
		if not CustomDuelOps.tribute_zone(duel, p, z):
			return
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, _neo_space_pred, false, func(ns_gi: int) -> void:
			if ns_gi >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, ns_gi, p, true, true))
		return
	if cid == 3265 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Divine Neos
		CustomDuelOps.mark_opt(duel, p, cid, z)
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s) -> bool:
			return _is_neos_name(d, idx) and CustomDuelOps.is_monster(d, idx), false, func(di: int) -> void:
				if di >= 0 and CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, di) > 0:
					CustomDuelOps.add_stat_mod(duel, p, z, 500, 0, true))
		return
	if cid == 3203 and loc == CustomDuelOps.LOC_FIELD_MONSTER: # Elemental HERO Terra Firma
		var tf_pred := func(d, pl, zz, idx) -> bool:
			return pl == p and zz < 5 and zz != z and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.is_face_up(d, pl, zz)
		var tf_run := func(pick: Dictionary) -> void:
			var tf_atk: int = CustomDuelOps.eff_atk(duel, p, int(pick["z"]))
			CustomDuelOps.tribute_zone(duel, p, int(pick["z"]))
			CustomDuelOps.add_stat_mod(duel, p, z, tf_atk, 0, true)
		CustomDuelOps.choose_zone_then(duel, p, tf_pred, false, false, tf_run, "", true)
		return
	if cid == 2974 and loc == CustomDuelOps.LOC_FIELD_ST: # Kiryu: Tribute itself so the equipped monster can attack directly
		var khost := CustomDuelOps.union_host_zone(duel, p, z)
		if khost >= 0 and CustomDuelOps.can_opt(duel, p, cid, z):
			CustomDuelOps.mark_opt(duel, p, cid, z)
			CustomDuelOps.net_set_zflag(duel, p, khost, CustomDuelOps.ZF_DIRECT_ATK, t)
			CustomDuelOps.send_zone_to_gy(duel, p, z)
		return
	if cid in FLIP_DOWN_CYCLE_IDS and loc == CustomDuelOps.LOC_FIELD_MONSTER:
		CustomDuelOps.mark_opt(duel, p, cid, z)
		CustomDuelOps.change_position(duel, p, z, 1, 0)
		if cid == 2841: # Wandering Mummy: shuffle face-down monsters
			pass
		return
	if UNION_PAIR_PAIR_MATCH(cid):
		CustomDuelOps.mark_opt(duel, p, cid, z)
		if loc == CustomDuelOps.LOC_FIELD_MONSTER:
			var tz = _find_union_host(duel, p, z, cid)
			var eq_z = CustomDuelOps.free_st_zone(duel, p)
			if tz >= 0 and eq_z >= 0:
				var tmp: int = duel.m.local(4)
				duel.m.set_u32(tmp, CustomDuelOps.zone_entry(duel, p, z))
				if CustomDuelOps.is_joey(duel):
					duel.f570790(p, z, 0)
					duel.f5686e0(p, eq_z, tmp, 1)
				else:
					duel.f542c40(p, z)
					duel.f5423a0(p, eq_z - 5, tmp, 1)
				# El rival recibe el traslado (op 10) y el enlace (op 9); su copia dejaba la carta en la zona de monstruo.
				CustomDuelOps.net_rep_send_zone_move(duel, p, z, p, eq_z, cid, true, false)
				CustomDuelOps.link_equip(duel, p, eq_z, p, tz)
				CustomDuelOps.net_set_zflag(duel, p, eq_z, CustomDuelOps.ZF_UNION_EQUIPPED, 1)
		elif loc == CustomDuelOps.LOC_FIELD_ST:
			# Unequip = Special Summon from the S/T zone: same primitive as the other unions (move + summon animation, op 10 to the rival).
			CustomDuelOps.special_summon_from_st(duel, p, z)
		return
	match cid:
		3241, 3246: # Neo-Spacian Aqua Dolphin / Marine Dolphin
			# Order: discard (the cost) first, then the once-per-turn is spent, then the look. The look is a real pick
			# over the opponent's hand - pick_pile_then asks the player which of those cards it is - and the scoring
			# pick is only the no-local-player fallback. The ATK test is against the chosen card's PRINTED ATK (it sits
			# in a hand, where nothing modifies it) and against the highest face-up ATK I control, which includes this
			# card itself because it is a monster I control.
			var dl_self: int = cid
			var dl_z: int = z
			var dl_opp: int = opp
			var dl_any := func(_d, _idx, _i) -> bool: return true
			var dl_mon := func(d, idx, _i) -> bool: return CustomDuelOps.is_monster(d, idx)
			var dl_pick := func(pi: int) -> void:
				if pi < 0:
					return
				var dl_ch: int = CustomDuelOps.pile_idx(duel, dl_opp, CustomDuelOps.LOC_HAND, pi)
				var dl_atk: int = CustomDuelOps.base_atk(duel, dl_ch)
				var dl_mine: int = 0
				for dl_mz in 5:
					if CustomDuelOps.zone_idx(duel, p, dl_mz) != 0 and CustomDuelOps.is_face_up(duel, p, dl_mz):
						dl_mine = maxi(dl_mine, CustomDuelOps.eff_atk(duel, p, dl_mz))
				if dl_mine >= dl_atk:
					CustomDuelOps.move_pile_card(duel, dl_opp, CustomDuelOps.LOC_HAND, pi, dl_opp, CustomDuelOps.LOC_GRAVE)
					CustomDuelOps.damage(duel, dl_opp, 500)
				else:
					CustomDuelOps.damage(duel, p, 500)
			var dl_discard := func(di: int) -> void:
				if di < 0:
					return
				CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, di, p, CustomDuelOps.LOC_GRAVE)
				CustomDuelOps.mark_opt(duel, p, dl_self, dl_z)
				CustomDuelOps.pick_pile_then(duel, p, dl_opp, CustomDuelOps.LOC_HAND, dl_mon, true, dl_pick, CustomDuelOps.lang_text("اختر وحشا من يد الخصم", "Elige un monstruo de la mano del rival", "Choose 1 monster in the opponent's hand"))
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, dl_any, true, dl_discard)
		3242: # Neo-Spacian Air Hummingbird
			# The hand size is read HERE, at resolution, not at activation: the opponent's hand at resolution is what
			# the printed clause pays for. 500 per card, and the count is not cached in a flag, so a second
			# activation in the same turn pays the new number.
			var ah_n: int = CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND)
			CustomDuelOps.mark_opt(duel, p, 3242, z)
			if ah_n > 0:
				CustomDuelOps.heal(duel, p, ah_n * 500)
		3243: # Neo-Spacian Dark Panther
			# PRINTED (assets/cards/extra_cards.json): "Once per turn: You can target 1 face-up monster your opponent
			# controls; until the End Phase, this card's name becomes that monster's original name, also replace this
			# effect with that monster's original effects (if any)."
			# The binding is written on THIS zone and read by three readers that share one predicate: can_activate and
			# resolve_chain_link through CustomLegendary.copied_effect_cid, and name_matches through
			# CustomDuelOps.copy_binding. The copied name and the copied dispatch therefore cannot disagree.
			# SCOPE, stated rather than implied: only FIELD-ACTIVATED effects are copied. Triggered and continuous
			# effects are not - Hermos's scope, inherited deliberately, and the reason this is a partial implementation
			# of a clause that prints "effects" with no qualifier.
			# REACH, stated for the same reason: dispatch is by id into GDScript modules, so a copied card whose effect
			# is a row in the pck's native effect table (id < 2500 and not in NATIVE_OVERRIDES) has no arm to dispatch to
			# and copies nothing. The six IDS lists hold 898 numeric entries, the base pack is 1114 rows and the custom
			# pool 840: the custom half is the copyable half.
			# EXPIRY: "until the End Phase" is expiry "end_phase", swept by clear_end_phase_copy_bindings at the top
			# of this file's on_end_phase.
			var dp_z: int = z
			CustomDuelOps.mark_opt(duel, p, 3243, dp_z)
			var dp_on_pick := func(pick: Dictionary) -> void:
				if dp_z < 0 or dp_z >= 5 or CustomDuelOps.zone_id(duel, p, dp_z) != 3243:
					return
				var dp_tgt: int = CustomDuelOps.zone_id(duel, int(pick["p"]), int(pick["z"]))
				if dp_tgt > 0:
					CustomDuelOps.set_copy_binding(duel, p, dp_z, dp_tgt, CustomDuelOps.turn_number(duel))
			CustomDuelOps.choose_zone_then(duel, p, _panther_copy_filter(opp), false, false, dp_on_pick,
				CustomDuelOps.lang_text("اختر وحشا مكشوفا للخصم", "Elige un monstruo boca arriba del rival", "Choose 1 face-up monster your opponent controls"))
		3174: # Elemental HERO Blazeman: send an Elemental HERO from the Deck to the GY, copy its Attribute and ATK/DEF
			var bz_t: int = CustomDuelOps.turn_number(duel)
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.raw_id(d, idx) != 3174, true, func(bz_i: int) -> void:
				if bz_i >= 0 and CustomDuelOps.zone_idx(duel, p, z) != 0:
					CustomDuelOps.set_pflag_net(duel, p, "blazeman_turn", bz_t)
					CustomDuelOps.set_pflag_net(duel, p, "ss_fusion_only_turn", bz_t)
					var bz_src: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, bz_i)
					var bz_atk: int = CustomDuelOps.base_atk(duel, bz_src)
					var bz_def: int = CustomDuelOps.base_def(duel, bz_src)
					var bz_attr: int = CustomDuelOps.monster_attr(duel, bz_src)
					var bz_cur_atk: int = CustomDuelOps.eff_atk(duel, p, z)
					var bz_cur_def: int = CustomDuelOps.eff_def(duel, p, z)
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, bz_i, p, CustomDuelOps.LOC_GRAVE)
					CustomDuelOps.shuffle_deck(duel, p)
					CustomDuelOps.add_stat_mod(duel, p, z, bz_atk - bz_cur_atk, bz_def - bz_cur_def, true)
					var bz_ov: Dictionary = CustomDuelOps.state(duel).get_or_add("attr_ov", {})
					bz_ov[CustomDuelOps.zone_idx(duel, p, z)] = [bz_attr, bz_t])
		3166: # Elemental HERO Captain Gold
			var cg_h: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3166)
			var cg_d: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2645)
			if cg_h >= 0 and cg_d >= 0:
				CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, cg_h, p, CustomDuelOps.LOC_GRAVE)
				cg_d = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 2645)
				if cg_d >= 0:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, cg_d)
					CustomDuelOps.shuffle_deck(duel, p)
		3140: # Black Metal Dragon
			var bmd_self: int = z if loc == CustomDuelOps.LOC_FIELD_MONSTER else CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3140)
			var bmd_t: int = _bmd_target(duel, p, z if loc == CustomDuelOps.LOC_FIELD_MONSTER else -1)
			if bmd_self >= 0 and bmd_t >= 0:
				_equip_monster_to(duel, p, loc, bmd_self, bmd_t)
		3136: # Black Dragon's Chick
			CustomDuelOps.send_zone_to_gy(duel, p, z)
			CustomDuelOps.after_queue(duel, func() -> void:
				var ch_flt := func(d, idx, _i) -> bool: return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.NATIVE_RED_EYES
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, ch_flt, true, func(ch_i: int) -> void:
					if ch_i >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, ch_i, p, true, false)))
		3239: # Heroic Challenger - Morning Star clause 3: GY -> Special Summon itself, but negate its effects.
			# The printed clause negates THIS summon's effects, so the "negated" zone flag is written on the zone it
			# lands in - the flag the effect paths already read (custom_effects_monsters_1.gd:770, :3181 and the
			# Monsters2 readers) and the enforce pass prunes. The once-per-turn here is slot 1, separate from the
			# hand summon's slot 0.
			CustomDuelOps.mark_hopt(duel, p, 3239, 1)
			var ms_gi: int = int(ctx.get("pile_i", -1))
			var ms_z: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, ms_gi, p, true, false)
			if ms_z >= 0:
				CustomDuelOps.set_zflag_net(duel, p, ms_z, "negated", true)
		3138: # The Black Stone of Legend
			CustomDuelOps.mark_hopt(duel, p, 3138)
			if loc == CustomDuelOps.LOC_FIELD_MONSTER:
				CustomDuelOps.tribute_zone(duel, p, z)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, _stone_pred(), true, func(bs_i: int) -> void:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, bs_i, p, true, false)
					CustomDuelOps.shuffle_deck(duel, p))
			else:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, i): return _stone_pred().call(d, idx, i) and CustomDuelOps.raw_id(d, idx) != 3138, true, func(bs_g: int) -> void:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, bs_g, p, CustomDuelOps.LOC_DECK)
					CustomDuelOps.shuffle_deck(duel, p)
					var bs_s: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3138)
					if bs_s >= 0:
						CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, bs_s))
		3139: # Red-Eyes Black Meteor Dragon
			if loc == CustomDuelOps.LOC_HAND:
				CustomDuelOps.mark_hopt(duel, p, 3139)
				# The player picks the Level 5+ Normal Monster (hand or Deck); then the Level of this card goes up by 1.
				var mt_flt := func(d, idx, _i) -> bool: return CustomDuelOps.is_normal_monster(d, idx) and CustomDuelOps.monster_level(d, idx) >= 5
				var mt_after := func() -> void:
					CustomDuelOps.after_queue(duel, func() -> void:
						var mt_h: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3139)
						if mt_h >= 0:
							var mt_z: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, mt_h, p, true, false)
							if mt_z >= 0:
								var mt_zf: Dictionary = CustomDuelOps.zflags(duel, p, mt_z)
								CustomDuelOps.set_zflag_net(duel, p, mt_z, "lv_bonus", int(mt_zf.get("lv_bonus", 0)) + 1))
				var mt_hand := func() -> void:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, mt_flt, false, func(i: int) -> void:
						CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, i, p, CustomDuelOps.LOC_GRAVE)
						mt_after.call(), true)
				var mt_deck := func() -> void:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, mt_flt, false, func(i: int) -> void:
						CustomDuelOps.send_from_deck_to_gy(duel, p, i)
						mt_after.call(), true)
				var mt_has_h: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, mt_flt, false) >= 0
				var mt_has_d: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, mt_flt, false) >= 0
				if mt_has_h and mt_has_d:
					CustomDuelOps.optional_one_of(duel, p, [
						CustomDuelOps.lang_text("إرسال وحش عادي من اليد؟", "¿Enviar un monstruo Normal de la mano?", "Send a Normal Monster from your hand?"),
						CustomDuelOps.lang_text("إرسال وحش عادي من الدك؟", "¿Enviar un monstruo Normal del Deck?", "Send a Normal Monster from your Deck?")], [mt_hand, mt_deck], 0)
				elif mt_has_h:
					mt_hand.call()
				elif mt_has_d:
					mt_deck.call()
			else:
				var mt_g := CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3139)
				# The search cannot resolve unless this copy actually paid its banish cost.
				if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, mt_g) <= 0:
					return
				CustomDuelOps.mark_hopt(duel, p, 13139)
				var mt_title := CustomDuelOps.lang_text("اختر مكان إضافة دمج العين الحمراء", "Elige de dónde añadir Fusión de Ojos Rojos", "Choose where to add Red-Eyes Fusion from")
				CustomDuelOps.choose_named_deck_or_gy(duel, p, 3176, mt_title, func(src: int, i: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, src, i))
		2823: # Gravekeeper's Watcher
			var hi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2823)
			if hi >= 0:
				CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, hi, p, CustomDuelOps.LOC_GRAVE)
				CustomDuelOps.negate_chain_entry(duel, int(ctx.get("target_entry", -1)), true)
		2847: # Charm of Shabti
			var hi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2847)
			if hi >= 0:
				CustomDuelOps.discard_hand_slot(duel, p, hi, 1)
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.zone_id(duel, p, zz) in CustomDuelOps.GRAVEKEEPER_IDS:
						CustomDuelOps.set_zflag_net(duel, p, zz, "indest_battle", CustomDuelOps.turn_number(duel))
		2884: # Great Dezard -> Tribute -> SS Fushioh Richie
			CustomDuelOps.tribute_zone(duel, p, z)
			for srcloc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
				var fi = CustomDuelOps.find_pile_index_by_id(duel, p, srcloc, 2833)
				if fi >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, srcloc, fi, p, true, false)
					break
		2891: # Gravekeeper's Cannonholder
			# "Tribute 1 Gravekeeper's monster, except Cannonholder": the player picks which one.
			var gk_pred := func(d, pl, zz, idx) -> bool:
				return pl == p and zz < 5 and zz != z and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.GRAVEKEEPER_IDS and CustomDuelOps.raw_id(d, idx) != 2891
			var gk_run := func(pick: Dictionary) -> void:
				CustomDuelOps.tribute_zone(duel, p, int(pick["z"]))
				CustomDuelOps.damage(duel, opp, 700, false)
			CustomDuelOps.choose_zone_then(duel, p, gk_pred, false, false, gk_run, "", true)
		2899: # Magical Marionette
			if CustomDuelOps.get_counter(duel, p, z, "spell") >= 2:
				# The cost (2 Spell Counters) is paid when the target is chosen, so Cancel pays nothing.
				var pick_run471 := func(pick) -> void:
					CustomDuelOps.add_counter(duel, p, z, "spell", -2)
					CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, zz, _idx): return zz < 5, true, true, pick_run471, "", true)
		2911: # Union Rider
			var ur_run := func(pick: Dictionary) -> void:
				var eq_z = CustomDuelOps.free_st_zone(duel, p)
				if eq_z < 0:
					return
				var ur_cid: int = CustomDuelOps.zone_id(duel, opp, int(pick["z"]))
				var tmp: int = duel.m.local(4)
				duel.m.set_u32(tmp, CustomDuelOps.zone_entry(duel, opp, int(pick["z"])))
				if CustomDuelOps.is_joey(duel):
					duel.f570790(opp, int(pick["z"]), 0)
					duel.f5686e0(p, eq_z, tmp, 1)
				else:
					duel.f542c40(opp, int(pick["z"]))
					duel.f5423a0(p, eq_z - 5, tmp, 1)
				# El rival recibe el traslado (op 10) y el enlace (op 9): sin ellos la carta se queda en su zona y aqui se copia.
				CustomDuelOps.net_rep_send_zone_move(duel, opp, int(pick["z"]), p, eq_z, ur_cid, true, false)
				CustomDuelOps.link_equip(duel, p, eq_z, p, z)
				CustomDuelOps.net_rep_send_move(duel, 9, p, eq_z, 0, p, 0, false, ur_cid, 0, z)
				CustomDuelOps.set_zflag_net(duel, p, eq_z, "union_stolen", true)
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, idx): return pl == opp and zz < 5 and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.UNION_IDS, true, true, ur_run)
		2925: # Tribe-Infecting Virus
			if CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0:
				var tv_after := func() -> void:
					# c33184167: "declare 1 Monster Type"; destroy all face-up monsters of that Type on the field.
					var tv_run := func(target_race: int) -> void:
						for pl in 2:
							for zz in 5:
								var idx = CustomDuelOps.zone_idx(duel, pl, zz)
								if idx != 0 and CustomDuelOps.is_face_up(duel, pl, zz) and CustomDuelOps.monster_race(duel, idx) == target_race:
									CustomDuelOps.destroy_zone(duel, pl, zz)
					var tv_title: String = CustomDuelOps.lang_text("فيروس: أعلن نوع وحش", "Virus: declara un Tipo de monstruo", "Tribe-Infecting Virus: declare a Monster Type")
					if not CustomDuelOps.ask_declare_race(duel, p, tv_title, tv_run):
						# No screen (CPU/replay/headless): the Type of the strongest face-up opponent monster, else of any monster.
						var pick = CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true)
						if pick.is_empty():
							pick = CustomDuelOps.choose_zone(duel, p, func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true)
						if not pick.is_empty():
							tv_run.call(CustomDuelOps.monster_race(duel, int(pick["idx"])))
				CustomDuelOps.discard_cost(duel, p, tv_after)
		2935: # Roulette Barrel
			CustomDuelOps.mark_opt(duel, p, 2935, z)
			var r1 = CustomDuelOps.dice_roll(duel, p)
			var r2 = CustomDuelOps.dice_roll(duel, p)
			var pred_rb = func(d, pl, zz, idx):
				var lv = CustomDuelOps.monster_level(d, idx)
				return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and (lv == r1 or lv == r2)
			var pick_run509 := func(pick) -> void:
				CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"]))
			CustomDuelOps.choose_zone_then(duel, p, pred_rb, true, true, pick_run509)
		2936, 2970: # Skilled White / Dark Magician
			CustomDuelOps.tribute_zone(duel, p, z)
			var targets = [CustomDuelOps.NATIVE_BUSTER_BLADER] if cid == 2936 else CustomDuelOps.NATIVE_DARK_MAGICIAN
			for srcloc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE]:
				var idx_i = _find_any_in_piles(duel, p, [srcloc], targets)
				if idx_i >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, srcloc, idx_i, p, true, false)
					break
		2962: # Royal Magical Library
			if CustomDuelOps.get_counter(duel, p, z, "spell") >= 3:
				CustomDuelOps.add_counter(duel, p, z, "spell", -3)
				CustomDuelOps.draw(duel, p, 1)
		2965:
			CustomDuelOps.negate_chain_entry(duel, int(ctx.get("target_entry", -1)), false)
		3944:
			# Arcana Knight Joker. The entry is negated FIRST and the cost is paid second, which is the reverse of the
			# printed order: the negate is a flag on the chain entry the response is aimed at (ctx["target_entry"],
			# the field 2965 above already reads), and paying the discard first would let anything the discard itself
			# triggers resolve against an entry that has not been marked yet. destroy_card is false - this card negates
			# the effect and destroys nothing, unlike the counter-traps that share negate_chain_entry.
			CustomDuelOps.negate_chain_entry(duel, int(ctx.get("target_entry", -1)), false)
			CustomDuelOps.mark_opt(duel, p, 3944, z)
			var akj_m2: bool = bool(ctx.get("is_monster", false))
			var akj_s2: bool = bool(ctx.get("is_spell", false))
			var akj_flt2 := func(d, idx, _s) -> bool:
				if akj_m2:
					return CustomDuelOps.is_monster(d, idx)
				if akj_s2:
					return CustomDuelOps.is_spell(d, idx)
				return CustomDuelOps.is_trap(d, idx)
			var akj_cand: Array[int] = CustomDuelOps.matching_pile_indices(duel, p, CustomDuelOps.LOC_HAND, akj_flt2)
			var akj_pay := func(akj_slot) -> void:
				CustomDuelOps.discard_hand_slot(duel, p, int(akj_slot), 1)
			if akj_cand.size() == 1:
				# ONE LEGAL PAYER IS NOT A QUESTION, AND ASKING IT IS HOW THE COST GOES UNPAID (2026-12-19). ask_pick
				# returns FALSE for a single candidate WITHOUT calling the callback (custom_duel_ops.gd:7966-7970), so the ask
				# cannot open - and ask_or_queue then QUEUES it behind a busy screen (:8256-8266) instead of reporting nobody to
				# ask. The queue is drained later and a question whose board has moved is dropped, so the effect resolved and the
				# cost never did: measured on this card's own cell, "ASK QUEUED p0" then "PUMP drain optional_prompts (1 queued)"
				# with the hand unchanged and the link negated. discard_cost carries the same short-circuit for the same reason
				# (:8077-8080, "one legal candidate opens no window ... so the candidate is taken here"). The tree-wide half - a
				# REQUIRED cost that is deferrable at all - is its own row and is NOT fixed by this line.
				akj_pay.call(int(akj_cand[0]))
			elif not akj_cand.is_empty():
				var akj_title: String = CustomDuelOps.lang_text("أركينا نايت جوكر: اختر بطاقة من نفس النوع لتتخلص منها", "Arcana Knight Joker: elige una carta del mismo tipo para descartar", "Arcana Knight Joker: choose a card of the same type to discard")
				if not CustomDuelOps.ask_or_queue(duel, p, func() -> bool: return CustomDuelOps.ask_hand_pick(duel, p, akj_title, akj_flt2, akj_pay)):
					# No local player to ask (CPU, network, replay): pay with a legal candidate rather than with hand slot 0, the
					# fallback discard_cost was fixed to use on 2026-12-18.
					akj_pay.call(int(akj_cand[0]))
		2966: # Paladin of White Dragon
			CustomDuelOps.tribute_zone(duel, p, z)
			for srcloc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
				var bi = _find_any_in_piles(duel, p, [srcloc], CustomDuelOps.NATIVE_BLUE_EYES)
				if bi >= 0:
					var bz = CustomDuelOps.special_summon_from_pile(duel, p, srcloc, bi, p, true, false)
					if bz >= 0:
						CustomDuelOps.net_set_zflag(duel, p, bz, CustomDuelOps.ZF_CANNOT_ATK, t)
					break
		2995: # Guardian Ceal
			var st = CustomDuelOps.state(duel)
			for ek in st["equip_links"].keys():
				var link: Dictionary = st["equip_links"][ek]
				if int(link.get("target_p", -1)) == p and int(link.get("target_z", -1)) == z:
					var parts := str(ek).split(":")
					CustomDuelOps.send_zone_to_gy(duel, int(parts[0]), int(parts[1]))
					CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, func(pick: Dictionary) -> void:
						CustomDuelOps.destroy_zone(duel, opp, int(pick["z"])))
					break
		2997: # Sasuke Samurai #2
			CustomDuelOps.mark_opt(duel, p, 2997, z)
			if CustomDuelOps.pay_lp(duel, p, 800):
				CustomDuelOps.net_set_pflag(duel, 0, CustomDuelOps.PF_LOCKED_ST, t)
				CustomDuelOps.net_set_pflag(duel, 1, CustomDuelOps.PF_LOCKED_ST, t)
		3046: # Legendary Flame Lord
			if CustomDuelOps.get_counter(duel, p, z, "spell") >= 3:
				CustomDuelOps.add_counter(duel, p, z, "spell", -3)
				for pl in 2:
					for zz in 5:
						if not (pl == p and zz == z) and CustomDuelOps.zone_idx(duel, pl, zz) != 0:
							CustomDuelOps.destroy_zone(duel, pl, zz)
		3084: # Dark Master - Zorc
			CustomDuelOps.mark_opt(duel, p, 3084, z)
			var r = CustomDuelOps.dice_roll(duel, p)
			if r <= 2:
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
						CustomDuelOps.destroy_zone(duel, opp, zz)
			elif r <= 5:
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, func(pick: Dictionary) -> void:
					CustomDuelOps.destroy_zone(duel, opp, int(pick["z"])))
			else:
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, p, zz) != 0:
						CustomDuelOps.destroy_zone(duel, p, zz)
		3100: # Freed the Brave Wanderer
			var my_atk = CustomDuelOps.eff_atk(duel, p, z)
			var lis = _collect_attr_indices_in_gy(duel, p, 1)
			if lis.size() >= 2:
				# The player picks which 2 LIGHT monsters to banish, then the target.
				var fr_flt := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_attr(d, idx) == 1
				var pick_run581 := func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"]))
				var fr_target := func() -> void:
					CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.eff_atk(d, pl, zz) > my_atk, true, true, pick_run581)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, fr_flt, false, func(g1: int) -> void:
					# Necrovalley (2846): "banish 2 LIGHT monsters from your Graveyard to target" - the banishes are
					# the cost, so a refused banish stops the effect instead of destroying the target for free.
					if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, g1) <= 0:
						return
					CustomDuelOps.after_queue(duel, func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, fr_flt, false, func(g2: int) -> void:
							if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, g2) <= 0:
								return
							# Once per turn is spent only now that both banishes (the cost) have been paid.
							CustomDuelOps.mark_opt(duel, p, 3100, z)
							CustomDuelOps.after_queue(duel, fr_target))))
		3122: # Levia-Dragon - Daedalus
			var uz = CustomDuelOps.find_zone_of_id(duel, p, CustomDuelOps.NATIVE_UMI, true)
			if uz < 0: uz = CustomDuelOps.find_zone_of_id(duel, p, 2697, true)
			if uz >= 0:
				CustomDuelOps.send_zone_to_gy(duel, p, uz)
				for pl in 2:
					for zz in 11:
						if not (pl == p and zz == z) and CustomDuelOps.zone_idx(duel, pl, zz) != 0:
							CustomDuelOps.destroy_zone(duel, pl, zz)


## Joey anota el ATK original de los monstruos ofrendados al pagarlos (`last_tribute_atks`). Si esta anotado, el
## ATK de Maju Garzett (suma de 2) / Great Maju Garzett (el doble de 1) se fija ya, sin leer el Cementerio.
static func _garzett_fix_from_tributes(duel, p: int, z: int, cid: int) -> bool:
	# The rival's Garzett: its owner's machine decides the ATK and sends it (op 21); a local value here would be 0 or a guess.
	if CustomDuelOps.net_remote_owner(duel, p):
		return false
	var st: Dictionary = CustomDuelOps.state(duel)
	var rec: Dictionary = st.get("last_tribute_atks", {})
	var atks: Array = rec.get(p & 1, [])
	var need: int = 2 if cid == 2991 else 1
	if atks.size() < need:
		return false
	var total: int = 0
	for k in need:
		total += int(atks[k])
	rec.erase(p & 1)
	var fixed: Dictionary = st.get_or_add("garrzett_fixed", {})
	fixed["%d" % CustomDuelOps.zone_idx(duel, p, z)] = {"cid": cid, "atk": total * 2 if cid == 3030 else total}
	return true


## Cards that print "When/If this card is Fusion Summoned". Dispatched from the fusion_summoned signal that
## CustomCardEffects.on_summon_or_flip raises beside the summon kind, so a native fusion and a custom summon from the
## Fusion pile both reach it. Only the printed clause goes here: a card's riders are separate work.
## The shared effect-driven Extra Deck fusion primitive (custom_fusion_extra.gd).
const FusionExtra := preload("res://duel/core/custom_fusion_extra.gd")

const FUSION_SUMMON_IDS: Array[int] = [3250, 3267, 3233, 3266, 3688]


static func on_fusion_summon(duel, p: int, z: int, cid: int) -> void:
	p &= 1
	# Elemental HERO Liquid Soldier (3271), clause 2: "If this card is used as Fusion Material for a "HERO"
	# monster, and sent to the GY or banished: You can draw 2 cards, then discard 1 card." It fires for the
	# MATERIAL, not for the summoned card, so it is read from fused_ids (written by _note_fusion_materials before
	# this hook runs, keyed by the summoned zone) and it does not care which HERO fusion arrived - only that the
	# fusion was a HERO and that this card was one of its materials. The card has already left the field, so its
	# own copy is looked for in the GY or the banished pile, which is the "sent to the GY or banished" half.
	# The once-per-turn is shared with clause 1 ("You can only use 1 "Elemental HERO Liquid Soldier" effect per
	# turn"): both clauses take can_opt/mark_opt on slot 0, so one copy cannot use both in the same turn.
	if not CustomDuelOps.is_skill_drain_active(duel) and CustomDuelOps.can_opt(duel, p, 3271, 0) \
			and CustomDuelOps.is_hero_name(duel, CustomDuelOps.zone_idx(duel, p, z)):
		var ls_mats: Array = CustomDuelOps.state(duel).get("fused_ids", {}).get(CustomDuelOps.fusion_key(p, z), [])
		var ls_used := false
		for ls_mi in ls_mats:
			if CustomDuelOps.raw_id(duel, int(ls_mi)) == 3271:
				ls_used = true
				break
		if ls_used and (CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3271) >= 0 \
				or CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_BANISH, 3271) >= 0):
			CustomDuelOps.optional_effect(duel, p, 3271, func() -> void:
				CustomDuelOps.mark_opt(duel, p, 3271, 0)
				CustomDuelOps.draw(duel, p, 2)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND,
					func(_d, _i, _s) -> bool: return true, true,
					func(ls_hi: int) -> void:
						CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, ls_hi, p, CustomDuelOps.LOC_GRAVE)))
	if not (cid in FUSION_SUMMON_IDS) or CustomDuelOps.is_skill_drain_active(duel):
		return
	var opp: int = 1 - p
	match cid:
		3233: # Yubel - The Loving Defender Forever: "If this card is Fusion Summoned: You can inflict 500 damage to
			# your opponent for each material used." The count is the materials actually used (state written by
			# _note_fusion_materials, take_fusion_check as the fallback), never a constant.
			var lv_n: int = int(CustomDuelOps.state(duel).get("fused_count", {}).get(CustomDuelOps.fusion_key(p, z), 0))
			if lv_n <= 0:
				lv_n = CustomDuelOps.take_fusion_check(duel, p, cid).size()
			if lv_n > 0 and int(CustomDuelOps.pflags(duel, p).get("loving_burn_turn", -1)) != CustomDuelOps.turn_number(duel):
				CustomDuelOps.set_pflag_net(duel, p, "loving_burn_turn", CustomDuelOps.turn_number(duel))
				CustomDuelOps.damage(duel, opp, 500 * lv_n)
		3267: # Elemental HERO Gaia: target 1 face-up monster the opponent controls; until the End Phase its ATK is
			# halved and this card gains that amount. The pick is the first face-up monster, left to right, so the
			# cell is deterministic.
			for zz in 5:
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz):
					var ga: int = CustomDuelOps.eff_atk(duel, opp, zz)
					var ghalf: int = ga / 2
					CustomDuelOps.set_stat_val(duel, opp, zz, ghalf, -1, true)
					CustomDuelOps.add_stat_mod(duel, p, z, ga - ghalf, 0, true)
					break
		3266: # Elemental HERO Electrum: "When this card is Fusion Summoned: Shuffle all banished cards into the
			# Deck(s)." Both banished piles, each shuffled after its cards are back in the Deck.
			for ep in 2:
				var ep_guard: int = 0
				while CustomDuelOps.pile_count(duel, ep, CustomDuelOps.LOC_BANISH) > 0 and ep_guard < 64:
					ep_guard += 1
					if CustomDuelOps.move_pile_card(duel, ep, CustomDuelOps.LOC_BANISH, 0, ep, CustomDuelOps.LOC_DECK) <= 0:
						break
				CustomDuelOps.shuffle_deck(duel, ep)
		3250: # Elemental HERO Great Tornado: halve the ATK and DEF of every face-up monster the opponent controls.
			for zz in 5:
				if CustomDuelOps.zone_idx(duel, opp, zz) != 0 and CustomDuelOps.is_face_up(duel, opp, zz):
					CustomDuelOps.set_stat_val(duel, opp, zz, CustomDuelOps.eff_atk(duel, opp, zz) / 2, CustomDuelOps.eff_def(duel, opp, zz) / 2, false)
		3688: # Destiny HERO - Dusktopia clause 1: the shared primitive, hand plus its own face-up field, materials to the GY.
			FusionExtra.resolve(duel, p, FusionExtra.pool_recipe, [CustomDuelOps.LOC_HAND], CustomDuelOps.LOC_GRAVE)


## How many MONSTERS p holds in the GY. 3281's clause counts monsters, not cards: a GY full of Spells pays nothing.
static func _gy_monster_count(duel, p: int) -> int:
	var n: int = 0
	for i in CustomDuelOps.pile_count(duel, p & 1, CustomDuelOps.LOC_GRAVE):
		if CustomDuelOps.is_monster(duel, CustomDuelOps.pile_idx(duel, p & 1, CustomDuelOps.LOC_GRAVE, i)):
			n += 1
	return n


## 3281 clause 1, the shuffle half: "shuffle 5 monsters from your GY into the Deck". WHICH five is the player's
## choice, so the card asks five times, one card at a time, and never picks for the player; each answer moves the
## card and the Deck is shuffled once at the end (a shuffle per card would be the same Deck, five times over).
## `left` is how many picks remain; `done` runs after the fifth card is in the Deck.
## A pick that comes back -1 (no legal candidate left) ends the shuffle short instead of choosing a card the player
## did not name; the gate above counts five monsters, so on a legal board this arm is not reached with fewer.
static func _3281_shuffle_gy(duel, p: int, left: int, done: Callable) -> void:
	p &= 1
	if left <= 0:
		CustomDuelOps.shuffle_deck(duel, p)
		done.call()
		return
	var pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx)
	CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, pred, true, func(gi: int) -> void:
		if gi < 0:
			CustomDuelOps.shuffle_deck(duel, p)
			done.call()
			return
		CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, CustomDuelOps.LOC_DECK)
		_3281_shuffle_gy(duel, p, left - 1, done))
## Gruesome Grave Squirmer (3936) and Samsara D Lotus (3939) name "Yubel" in their text, so they are the cards
## that "mentions it" means here: the five Yubel monsters in the pool plus the two Yubel-support monsters in the
## sixteen-card set. A card that mentions the name is a text property of the card row, and the pool is the place
## this tree can read it from - not the display name, which would miss Phantom of Yubel.
const YUBEL_MENTION_MONSTERS := [3230, 3231, 3232, 3233, 3234, 3936, 3939]
## Samsara D Lotus (3939) clause 1: the Deck index of the first "Yubel" monster, or -1 when the Deck has none. The set
## is the module's existing YUBEL_NAME_IDS (the name test), not YUBEL_MENTION_MONSTERS: the printed text says a "Yubel"
## MONSTER, while 3936 and 3939 sit in the mention list only because their TEXT names Yubel.
static func _lotus_deck_yubel(duel, p: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p & 1, CustomDuelOps.LOC_DECK):
		var idx = CustomDuelOps.pile_idx(duel, p & 1, CustomDuelOps.LOC_DECK, i)
		if idx != 0 and CustomDuelOps.raw_id(duel, idx) in YUBEL_NAME_IDS:
			return i
	return -1


## Imperial Bower (4017) names three cards; the row is the card, so the ids are the card: 3947 Queen's Knight,
## 3948 Jack's Knight, 3949 King's Knight.
const BOWER_KNIGHTS: Array[int] = [3947, 3948, 3949]


## Dark Beckoning Beast (4012) clause 2: the pile index of a Fiend with 0 ATK/DEF in `p`'s hand, or -1.
static func _dbb_hand_fiend(duel, p: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p & 1, CustomDuelOps.LOC_HAND):
		var idx: int = CustomDuelOps.pile_idx(duel, p & 1, CustomDuelOps.LOC_HAND, i)
		if idx == 0:
			continue
		if CustomDuelOps.monster_race(duel, idx) == 3 and CustomDuelOps.base_atk(duel, idx) == 0 and CustomDuelOps.base_def(duel, idx) == 0:
			return i
	return -1


## Dark Beckoning Beast (4012) search set: the three Sacred Beasts themselves plus every row whose printed
## English text names one of them. Derived 2026-12-24 by reading descriptions.eng for every row of
## assets/cards/extra_cards.json for the three names - the same method YUBEL_MENTION_IDS records above - with
## 4012 itself excluded, because its own text names all three and the printed clause excepts it.
const DBB_TARGET_IDS: Array[int] = [2589, 2624, 2677, 2513, 2514, 2525, 2548, 2576, 2594, 2595, 2625, 3938]


static func _dbb_target(duel, idx: int) -> bool:
	return CustomDuelOps.raw_id(duel, idx) in DBB_TARGET_IDS


## Whether the Deck holds a legal search target at all. Checked before the offer: an optional effect offered
## with nothing to find is a question whose answer costs the once-per-turn for nothing.
static func _dbb_has_target(duel, p: int) -> bool:
	for i in CustomDuelOps.pile_count(duel, p & 1, CustomDuelOps.LOC_DECK):
		var idx: int = CustomDuelOps.pile_idx(duel, p & 1, CustomDuelOps.LOC_DECK, i)
		if idx != 0 and CustomDuelOps.raw_id(duel, idx) in DBB_TARGET_IDS:
			return true
	return false


## The DISTINCT knight ids the Deck still holds. "2 different monsters" means two NAMES, so three copies of one
## knight do not satisfy the printed clause and this count says so.
static func _bower_knights(duel, p: int) -> Array:
	var out: Array = []
	for k in BOWER_KNIGHTS:
		if CustomDuelOps.find_pile_index_by_id(duel, p & 1, CustomDuelOps.LOC_DECK, k) >= 0:
			out.append(k)
	return out


## One pick per card, then the printed "either add to your hand or Special Summon" for THAT card: the clause
## lets each of the two go to a different place, so the question is asked per card and not once for both. A seat
## with nobody behind it answers row 0 (add to hand) through ask_pick's own CPU branch.
static func _bower_take(duel, p: int, taken: Array, home_z: int) -> void:
	if taken.size() >= 2:
		return
	var cand := func(d, idx, _i) -> bool:
		var k: int = CustomDuelOps.raw_id(d, idx)
		return (k in BOWER_KNIGHTS) and not (k in taken)
	if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, cand, true) < 0:
		return
	CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, cand, true, func(slot: int) -> void:
		var k2: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, slot))
		var title: String = CustomDuelOps.lang_text("الخدم الملكي: أضف البطاقة إلى يدك أم استدعها بشكل خاص؟",
				"Imperial Bower: ¿a la mano o Invocación Especial?", "Imperial Bower: add to hand, or Special Summon?")
		var labels: Array = [CustomDuelOps.lang_text("أضف إلى يدك", "A la mano", "Add to hand"),
				CustomDuelOps.lang_text("استدعِ بشكل خاص", "Invocación Especial", "Special Summon")]
		CustomDuelOps.ask_pick(duel, p, title, labels, [0, 1], func(choice: Variant) -> void:
			if int(choice) == 1 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var fz: int = home_z if CustomDuelOps.zone_idx(duel, p, home_z) == 0 else -1
				CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, slot, p, true, false, fz)
				CustomDuelOps.shuffle_deck(duel, p)
			else:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, slot)
			var nxt: Array = taken.duplicate()
			nxt.append(k2)
			_bower_take(duel, p, nxt, home_z)))


## Samsara D Lotus (3939) clause 3 condition. The OFFICIAL text reads if you control the card named exactly Yubel (3230),
## not the archetype, while clause 1 says a Yubel monster. Two different reads, and the difference is load-bearing:
## 3232 Spirit of Yubel satisfies clause 1 and does NOT satisfy clause 3. Verified against the printed English text on
## yugipedia 2026-12-12.
static func _lotus_controls_yubel(duel, p: int) -> bool:
	return CustomDuelOps.find_zone_of_id(duel, p & 1, 3230, true) >= 0
## Gruesome Grave Squirmer (3936) clause 2: the first legal target for "1 Fiend monster with 0 ATK/DEF from your hand
## or GY, except 'Gruesome Grave Squirmer'", as [loc, pile_index], or [] when there is none. Hand is searched before GY
## because the printed text lists hand first; the pick between several legal targets is a NAMED GAP (the first match is
## taken, like every other first-match search in this module).
static func _squirmer_fiend_target(duel, p: int) -> Array:
	for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE]:
		for i in CustomDuelOps.pile_count(duel, p & 1, loc):
			var idx = CustomDuelOps.pile_idx(duel, p & 1, loc, i)
			if idx == 0 or CustomDuelOps.raw_id(duel, idx) == 3936:
				continue
			if not CustomDuelOps.is_monster(duel, idx) or CustomDuelOps.monster_race(duel, idx) != 3:
				continue
			if CustomDuelOps.orig_stat(duel, idx, false) != 0 or CustomDuelOps.orig_stat(duel, idx, true) != 0:
				continue
			return [loc, i]
	return []


## Gruesome Grave Squirmer (3936): "If you control a Fiend monster (Quick Effect): You can Special Summon this
## card from your hand". The Squirmer itself is in the hand, not on the field, so it cannot satisfy its own gate.
static func _squirmer_fiend_ctl(duel, p: int) -> bool:
	for z in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.is_face_up(duel, p, z):
			if CustomDuelOps.monster_race(duel, idx) == 3:  # 3 = Fiend (race_label)
				return true
	return false


## Nobleman-Eater Bug (3945): "FLIP: Destroy 2 monsters on the field." The candidates are offered opponent's
## monsters first, then the controller's other monsters, then this card itself last. The printed text does not
## exclude itself, but the first candidate is what a headless or CPU seat takes, and a flip that auto-destroys
## its own monster is not the effect anybody asked for. A second call after the first destruction re-reads the
## board, so a zone that is now empty is never offered twice.
static func _neb_cands(duel, p: int, self_z: int) -> Array:
	var out: Array = []
	for z in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, 1 - p, z)
		if idx != 0 and CustomDuelOps.is_monster(duel, idx):
			out.append({"p": 1 - p, "z": z, "idx": idx})
	for z in 5:
		if z == self_z:
			continue
		var idx: int = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and CustomDuelOps.is_monster(duel, idx):
			out.append({"p": p, "z": z, "idx": idx})
	var sidx: int = CustomDuelOps.zone_idx(duel, p, self_z)
	if sidx != 0 and CustomDuelOps.is_monster(duel, sidx):
		out.append({"p": p, "z": self_z, "idx": sidx})
	return out


static func _neb_step(duel, p: int, self_z: int, left: int) -> void:
	var cands: Array = _neb_cands(duel, p, self_z)
	# BOTH TARGETS ARE TAKEN FROM ONE READ OF THE BOARD. Destroying one and then re-reading looked right and was
	# measured wrong (2026-12-12): destroy_zone settles after the call returns, so the second step still saw the
	# first monster in its zone and spent its destroy on it again - p1 kept one monster and the GY held one card.
	var take: int = min(left, cands.size())
	for k in take:
		CustomDuelOps.destroy_zone(duel, int(cands[k]["p"]), int(cands[k]["z"]))


static func on_summon_or_flip(duel, p: int, z: int, cid: int, kind: String) -> void:
	p &= 1
	if cid == 4008 and kind == "normal":
		# Wiraqocha Rasca: "If this card is Normal Summoned: Target 1 to 3 cards you control, but not more than your
		# opponent has in their hand; shuffle them into the Deck, then discard the same number of random cards from
		# their hand (or as many as possible), and if you do, this card gains 1000 ATK for each card discarded by
		# this effect." MANDATORY, so the question is HOW MANY and not whether. The cap is the smallest of 3, the
		# cards you control and the opponent's hand size - the printed "but not more than your opponent has in their
		# hand" is a cap on the target count, so a player holding 1 card can only be hit for 1.
		var wr_cap: int = mini(3, mini(_wr_own_count(duel, p), CustomDuelOps.pile_count(duel, 1 - p, CustomDuelOps.LOC_HAND)))
		if wr_cap > 0:
			_wr_ask_count(duel, p, z, wr_cap)
	if cid == 4005 and (kind == "normal" or kind == "special"):
		# Ground Keeper: "If this card is Normal or Special Summoned: You can Special Summon 1 Level 5 or lower
		# 'Earthbound' monster from your Deck or GY, except 'Earthbound Prisoner Ground Keeper', also you cannot
		# Special Summon from the Extra Deck for the rest of this turn, except Fusion or Synchro Monsters." Optional
		# and once per turn; the Extra Deck lock is the same NAMED GAP 3999's can_activate arm records.
		if CustomDuelOps.can_hopt(duel, p, 4005):
			CustomDuelOps.optional_effect(duel, p, 4005, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 4005)
				_gk_ss(duel, p))
	if cid == 4006 and (kind == "normal" or kind == "special"):
		# Line Walker: "If this card is Normal or Special Summoned: You can add 1 'Earthbound Prison' or 'Harmonic
		# Synchro Fusion' from your Deck or GY to your hand." Harmonic Synchro Fusion is in no table in this tree; see
		# _lw_add for the gap note. Its second effect (banish this card from the GY, shuffle an opponent's Extra-Deck
		# Special Summon back into the Deck) is NOT written: this tree records no per-zone "was Special Summoned from
		# the Extra Deck" marker to test the target with, and the follow-up gives the OPPONENT a Special Summon out of
		# their Extra Deck by name, which no route here reaches. Named, not silently dropped.
		if CustomDuelOps.can_hopt(duel, p, 4006):
			CustomDuelOps.optional_effect(duel, p, 4006, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 4006)
				_lw_add(duel, p))
	# Elemental HERO Shining Neos Wingman (3220): "If this card is Special Summoned: You can destroy cards your
	# opponent controls up to the number of different Attributes among the monsters on the field." The count is the
	# number of DISTINCT attributes among the face-up monsters on BOTH sides at resolution (attr 0 is a non-monster
	# and is not counted), and the candidate zones are read ONCE into a list before any destruction: destroying one
	# and re-reading looked right and was measured wrong for 3268's rider (destroy_zone settles after the call
	# returns), so the loop walks the list it took. "Up to" is the player's: each pick is cancelable and a cancel
	# stops the rest.
	if cid == 3220 and kind == "special" and not CustomDuelOps.is_skill_drain_active(duel) and CustomDuelOps.can_hopt(duel, p, 3220):
		var snw_opp: int = 1 - p
		var snw_attrs: Dictionary = {}
		for snw_side in 2:
			for snw_z in 5:
				var snw_i: int = CustomDuelOps.zone_idx(duel, snw_side, snw_z)
				if snw_i == 0 or not CustomDuelOps.is_face_up(duel, snw_side, snw_z):
					continue
				var snw_a: int = CustomDuelOps.monster_attr(duel, snw_i)
				if snw_a > 0:
					snw_attrs[snw_a] = true
		var snw_n: int = snw_attrs.size()
		var snw_cands: Array = []
		for snw_cz in 10:
			if CustomDuelOps.zone_idx(duel, snw_opp, snw_cz) != 0:
				snw_cands.append(snw_cz)
		if snw_n > 0 and not snw_cands.is_empty():
			CustomDuelOps.optional_effect(duel, p, 3220, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 3220)
				var snw_left: int = mini(snw_n, snw_cands.size())
				for _snw_k in snw_left:
					var snw_pick: Dictionary = CustomDuelOps.choose_zone(duel, p, func(_d, pl, zz, _i): return pl == snw_opp and (snw_cands as Array).has(zz) and CustomDuelOps.zone_idx(_d, pl, zz) != 0, true, true)
					if snw_pick.is_empty():
						break
					var snw_z2: int = int(snw_pick["z"])
					snw_cands.erase(snw_z2)
					CustomDuelOps.destroy_zone(duel, snw_opp, snw_z2))
	# King's Knight (3949): "When this card is Normal Summoned while you control 'Queen's Knight': You can
	# Special Summon 1 'Jack's Knight' from your Deck." The condition reads the FIELD BY ID (3947 is Queen's
	# Knight), not by name: the text names a card and the row is that card. Optional, Deck only, and the
	# summon needs a free monster zone - a summon that comes back -1 would otherwise be a silent no-op.
	if cid == 3949 and kind == "normal":
		if CustomDuelOps.has_faceup_id(duel, p, 3947) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
			var kk_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3948)
			if kk_i >= 0:
				var kk_go: Callable = func() -> void:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, kk_i, p, true, false)
					CustomDuelOps.shuffle_deck(duel, p)
				CustomDuelOps.optional_effect(duel, p, 3949, kk_go)
	# Dark Beckoning Beast (4012): "When this card is Normal Summoned: You can add 1 'Uria, Lord of Searing Flames',
	# 'Hamon, Lord of Striking Thunder', or 'Raviel, Lord of Phantasms', OR 1 card that specifically lists any of
	# those cards in its text, from your Deck to your hand, except 'Dark Beckoning Beast'." The target set is
	# DERIVED from the pool by reading every row's printed English text (the method YUBEL_MENTION_IDS records),
	# not typed from memory: DBB_TARGET_IDS below. NAMED GAP, the card's SECOND clause: "During your Main Phase,
	# you can Normal Summon 1 Fiend monster with 0 ATK/DEF in addition to your Normal Summon/Set."
	# CustomDuelOps.grant_normal_summon exists and would open the extra summon, but it opens it for ANY monster:
	# the grant carries no kind and spend_normal_summon_slot is called from the summon descriptor builders with no
	# card id, so nothing can refuse an 1800 ATK Warrior using it. Writing the grant here would be a WRONG effect,
	# not a partial one, so it is not written.
	if cid == 4012 and kind == "normal":
		if CustomDuelOps.can_hopt(duel, p, 4012) and _dbb_has_target(duel, p):
			var dbb_go: Callable = func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 4012)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK,
						func(d, idx, _i): return _dbb_target(d, idx), true, func(slot: int) -> void:
							CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, slot))
			CustomDuelOps.optional_effect(duel, p, 4012, dbb_go)
	# Nobleman-Eater Bug (3945): "FLIP: Destroy 2 monsters on the field." See _neb_cands for the order the
	# two picks are offered in and why the card itself is last.
	if cid == 3945 and kind == "flip_summon":
		_neb_step(duel, p, z, 2)
	# Crystal Beast Sapphire Pegasus (3925): "When this card is Summoned: You can place 1 'Crystal Beast' monster from
	# your hand, Deck, or GY, face-up in your Spell & Trap Zone as a Continuous Spell." The text says "you can", so it is
	# a CHOICE (optional_effect, which applies it without asking only where nobody can be asked). The three piles are
	# searched in the order the text lists them.
	# Crystal Beast Ruby Carbuncle (3924): "When this card is Special Summoned: You can Special Summon as many
	# 'Crystal Beast' Monster Cards as possible from your Spell & Trap Zones." "You can" makes it a choice, and it is
	# the clause that takes the mark back out: each marked zone holding a Crystal Beast is summoned and its mark cleared.
	if cid == 3924 and kind == "special" and not CustomDuelOps.net_remote_owner(duel, p):
		var cb_marked: Array = []
		for cbz in range(5, 10):
			if CustomDuelOps.is_continuous_spell_in_st(duel, p, cbz) \
					and CustomDuelOps.raw_id(duel, CustomDuelOps.zone_idx(duel, p, cbz)) in CustomDuelOps.CRYSTAL_BEAST_IDS:
				cb_marked.append(cbz)
		if not cb_marked.is_empty():
			CustomDuelOps.optional_effect(duel, p, 3924, func() -> void:
				for cbz2 in cb_marked:
					if CustomDuelOps.free_monster_zone(duel, p) < 0:
						break
					CustomDuelOps.special_summon_from_st(duel, p, int(cbz2)))
	if cid == 3925 and not CustomDuelOps.net_remote_owner(duel, p) and CustomDuelOps.free_st_zone(duel, p) >= 0 \
			and not CustomDuelOps.is_skill_drain_active(duel):
		var cb_src: int = -1
		var cb_loc: int = -1
		for cbl in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE]:
			var cbi: int = _find_any_in_piles(duel, p, [cbl], CustomDuelOps.CRYSTAL_BEAST_IDS)
			if cbi >= 0:
				cb_src = cbi
				cb_loc = int(cbl)
				break
		if cb_src >= 0:
			CustomDuelOps.optional_effect(duel, p, 3925, func() -> void:
				var cz: int = CustomDuelOps.set_st_from_pile(duel, p, cb_loc, cb_src, p, true)
				if cz >= 5:
					CustomDuelOps.mark_continuous_spell(duel, p, cz, -1))
	var opp = 1 - p
	var t = CustomDuelOps.turn_number(duel)
	var zf = CustomDuelOps.zflags(duel, p, z)
	CustomDuelOps.set_zflag_net(duel, p, z, "summoned_turn", t)

	# Destiny HERO - Dreadnought Servant (3209) clause 2: "If you Special Summon a Level 8 'Destiny HERO' monster(s)
	# (except during the Damage Step): You can banish this card from your GY, then target 1 card your opponent
	# controls; place it on top of the Deck. You can only use each effect of this card once per turn." The Level 8
	# Destiny HEROs in the pool are 3683 Plasma, 3687 Dreadnought Master and 3916 Dreadmaster
	# (assets/cards/extra_cards.json). The note that used to sit at can_activate said no Level 8 Destiny HERO was in
	# the pool and that a branch here would be dead code; that was false, and it suppressed this clause.
	if kind == "special" and cid in [3683, 3687, 3916] and not CustomDuelOps.net_remote_owner(duel, p) \
			and not CustomDuelOps.is_skill_drain_active(duel) and CustomDuelOps.can_hopt(duel, p, 3209, 1) \
			and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3209) >= 0 \
			and not CustomDuelOps.collect_matching_zones(duel, _dhs_opp_pred(opp)).is_empty():
		CustomDuelOps.optional_effect(duel, p, 3209, func() -> void:
			var dhs_gy: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3209)
			if dhs_gy < 0:
				return
			CustomDuelOps.mark_hopt(duel, p, 3209, 1)
			CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, dhs_gy)
			# "target 1 card your opponent controls" - any of their cards, monster zones and S/T zones both.
			# Cancelable: a target that has left the field by resolution means the effect does nothing.
			# "place it on top of the Deck": spin_zone_top, because neither of spin_zone's two paths inserts at the top.
			var dhs_place := func(pk: Dictionary) -> void:
				CustomDuelOps.spin_zone_top(duel, int(pk["p"]), int(pk["z"]))
			CustomDuelOps.choose_zone_then(duel, p, _dhs_opp_pred(opp), true, true, dhs_place, "", true))
	# Heroic Challenger - Clasp Sword (3238): "When this card is Special Summoned by the effect of a 'Heroic Challenger'
	# monster: You can add 1 'Heroic Challenger' monster from your Deck to your hand. You can only use the effect of
	# 'Heroic Challenger - Clasp Sword' once per turn." The trigger is DEPENDENT on who summoned it, so it reads
	# CustomDuelOps.summon_source, which answers "id" for the card whose effect placed this one; a zone-gain hook on its
	# own cannot tell a Heroic Challenger summon from any other. An "unknown" source (a native summoner the tree cannot
	# name) answers false, so this refuses rather than guessing - the direction that reader documents for its callers.
	if cid == 3238 and kind == "special" and not CustomDuelOps.net_remote_owner(duel, p) and CustomDuelOps.can_hopt(duel, p, 3238):
		var cs_src: Dictionary = CustomDuelOps.summon_source(duel, p, z)
		var cs_ok := false
		if str(cs_src.get("state", "")) == "id":
			var cs_by: int = int(cs_src.get("cid", 0))
			var cs_idx: int = CustomDuelOps.card_idx(duel, cs_by)
			cs_ok = cs_idx != 0 and CustomDuelOps.name_matches(duel, cs_idx, "heroic challenger")
		if cs_ok:
			var cs_pick: int = -1
			for cs_i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK):
				var cs_di: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, cs_i)
				if cs_di != 0 and CustomDuelOps.is_monster(duel, cs_di) and CustomDuelOps.name_matches(duel, cs_di, "heroic challenger"):
					cs_pick = cs_i
					break
			if cs_pick >= 0:
				var cs_add: Callable = func() -> void:
					CustomDuelOps.mark_hopt(duel, p, 3238)
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, cs_pick)
				if not CustomDuelOps.ask_optional(duel, p, CustomDuelOps.effect_prompt(duel, 3238), cs_add):
					cs_add.call()
	# Valkyrie Erste (3905) clause 1: "If this card is Special Summoned from your hand by a Spell effect: You can
	# target 1 "Mischief of the Time Goddess" in your GY; add it to your hand. You can only use each effect of
	# "Valkyrie Erste" once per turn." TWO conditions, and the second is the half no reader could answer before
	# summon_source existed: the PILE is ss_src_loc == LOC_HAND, written by the summon that performed it, and the
	# CAUSE is summon_source answering state == "id" for a card whose own pool row is a Spell. A pile-only gate would
	# offer the search for a hand Special Summon by a MONSTER effect, which is the arm ERSTE-1-CONTROL-CAUSE measures.
	# An "unknown" source - a native summoner this tree cannot name - refuses rather than guesses, the direction
	# summon_source documents for its callers and the same refusal 3238 above makes. Slot 0: the card's two printed
	# effects are once-per-turn each and clause 2 (the ATK copy) already owns slot 1.
	if cid == 3905 and kind == "special" and CustomDuelOps.can_hopt(duel, p, 3905, 0) \
			and int(CustomDuelOps.state(duel).get("ss_src_loc", -1)) == CustomDuelOps.LOC_HAND:
		var er_by_spell := false
		var er_src: Dictionary = CustomDuelOps.summon_source(duel, p, z)
		if str(er_src.get("state", "")) == "id":
			var er_by_idx: int = CustomDuelOps.card_idx(duel, int(er_src.get("cid", 0)))
			er_by_spell = er_by_idx != 0 and CustomDuelOps.is_spell(duel, er_by_idx)
		# "target 1": one card in the pool carries that name (3910), so the target is named rather than picked. With
		# none in the GY the effect is not offered and the once-per-turn is not spent.
		if er_by_spell and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3910) >= 0:
			CustomDuelOps.optional_effect(duel, p, 3905, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 3905, 0)
				var mt_gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3910)
				if mt_gi >= 0:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, mt_gi))
	if cid == 3916 and kind == "special":
		# Destiny HERO - Dreadmaster clause 2: "After this card is Special Summoned, for the rest of this turn,
		# 'Destiny HERO' monsters you control cannot be destroyed, also you take no battle damage from battles
		# involving them." ONE player flag holds the turn number, and every read compares it against the current
		# turn, so nothing has to clear it at the end phase.
		CustomDuelOps.set_pflag_net(duel, p, "dreadmaster_turn", t)
	# 3256 Masked HERO Furnace clause 2: "If you Special Summon a non-FIRE 'HERO' Fusion Monster(s) (except during the
	# Damage Step): You can Special Summon this card from your GY (if it was there when the Summon resolved), or hand
	# (even if not), but banish it when it leaves the field."
	# ss_src_loc == LOC_FUSION is the Fusion Summon discriminator, measured: a real Fusion Summon reads 12 at this hook
	# and the same card revived by Monster Reborn reads 14, so the same comparison refuses a revival. FIRE is 4, from
	# monster_attr = (prop >> 29) & 7 over all 867 pool rows. The rider is armed on the copy that lands.
	if kind == "special" and cid != 3256 \
			and int(CustomDuelOps.state(duel).get("ss_src_loc", -1)) == CustomDuelOps.LOC_FUSION \
			and CustomDuelOps.can_opt(duel, p, 3256, 1):
		var fu_idx = CustomDuelOps.zone_idx(duel, p, z)
		if fu_idx != 0 and CustomDuelOps.is_extra_deck_monster(duel, fu_idx) \
				and CustomDuelOps.name_matches(duel, fu_idx, "hero") \
				and CustomDuelOps.monster_attr(duel, fu_idx) != 4 \
				and (CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3256) >= 0 \
					or CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3256) >= 0):
			CustomDuelOps.optional_effect(duel, p, 3256, func() -> void:
				CustomDuelOps.mark_opt(duel, p, 3256, 1)
				var fu_gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3256)
				var fu_loc = CustomDuelOps.LOC_GRAVE
				if fu_gi < 0:
					fu_gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3256)
					fu_loc = CustomDuelOps.LOC_HAND
				if fu_gi >= 0:
					var fu_nz = CustomDuelOps.special_summon_from_pile(duel, p, fu_loc, fu_gi, p, true, false)
					if fu_nz >= 0:
						CustomDuelOps.arm_banish_on_leave(duel, p, 3256))
	if cid == 3628 and kind == "special" and int(CustomDuelOps.state(duel).get("ss_src_loc", -1)) == CustomDuelOps.LOC_GRAVE and not bool(CustomDuelOps.pflags(duel, p).get("disk_cmd_used", false)):
		# Destiny HERO - Disk Commander clause 2: "If this card is Special Summoned from the GY: You can draw 2
		# cards. You can only use this effect of "Destiny HERO - Disk Commander" once per Duel." ss_src_loc is the
		# source pile special_summon_from_pile records for exactly this kind of trigger (Molten Zombie 3092 reads it
		# the same way). The limit is per DUEL, not per turn, so it is a player flag that survives the whole duel
		# rather than a hopt mark; the flag is what the cell proves by summoning twice in one duel.
		CustomDuelOps.optional_effect(duel, p, 3628, func() -> void:
			CustomDuelOps.set_pflag_net(duel, p, "disk_cmd_used", true)
			CustomDuelOps.draw(duel, p, 2))
	if cid == 3281 and kind == "special" \
			and int(CustomDuelOps.state(duel).get("ss_src_loc", -1)) == CustomDuelOps.LOC_FUSION \
			and not CustomDuelOps.is_skill_drain_active(duel) \
			and CustomDuelOps.can_hopt(duel, p, 3281) \
			and _gy_monster_count(duel, p) >= 5 \
			and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) >= 2:
		# Favorite HERO Shining Flare Wingman clause 1: "If this card is Special Summoned from the Extra Deck: You
		# can shuffle 5 monsters from your GY into the Deck, then draw 2 cards, and if you do, this card gains 1000
		# ATK. You can only use this effect of 'Favorite HERO Shining Flare Wingman' once per turn."
		# ss_src_loc == LOC_FUSION is the Extra Deck source, the same read 3256 and 3628 use for their own "from the
		# Extra Deck" / "from the GY" gates: it is written per summon by special_summon_from_pile and by the engine's
		# own summon path (duel_port_a.gd:684), so a revival from the GY reads 14 and does not fire this arm. The
		# engine's bit-14 record (is_fusion_summon) is NOT used here: it means "properly summoned", it persists after
		# the card leaves the field, and custom_card_effects.gd:890-915 already records that it is stamped by routes
		# that fused nothing.
		# WHICH five is the player's choice, so it is asked five times (see _3281_shuffle_gy). The whole clause is
		# declined by a "no" and nothing is spent: the hopt mark is inside the body.
		# Gate: five MONSTERS in the GY (the printed count) and two cards left in the Deck to draw. A board that cannot
		# pay is not offered the question at all rather than offered and then half-resolved.
		var wf_z: int = z
		CustomDuelOps.optional_effect(duel, p, 3281, func() -> void:
			CustomDuelOps.mark_hopt(duel, p, 3281)
			_3281_shuffle_gy(duel, p, 5, func() -> void:
				CustomDuelOps.draw(duel, p, 2)
				# The +1000 belongs to the card that was summoned. The answer can arrive a frame after the trigger
				# asked, so the zone is re-read instead of trusting the captured one.
				if CustomDuelOps.zone_id(duel, p, wf_z) == 3281:
					CustomDuelOps.add_stat_mod(duel, p, wf_z, 1000, 0, false)))
	# Valkyrie Erda's GATE ("Special Summoned by the effect of a 'Valkyrie' card") is NOT written here. Measured on
	# 2026-12-09: inside a chained summon - Monster Reborn revives Sigrun, Sigrun's trigger summons Erda - the
	# hook-time read answers state=id cid=1008, the OUTER resolving card, so a gate read from summon_source at this
	# hook names the wrong card. The flag is written by the Valkyrie card's own summon route instead, through
	# note_valkyrie_summon, where the card that does the summoning is the code that is running.
	if cid == 3904 and (kind == "normal" or kind == "special") and CustomDuelOps.can_hopt(duel, p, 3904, 1):
		# Valkyrie Sigrun clause 2: "If this card is Normal or Special Summoned: You can Special Summon 1 Level 8 or
		# lower "Valkyrie" monster from your hand or GY." Slot 1; slot 0 is clause 1, the hand ignition, which is a
		# NAMED GAP (see the note in docs/lane-valkyrie-2026-12-09.md). "From your hand or GY" is one pool in the
		# printed text, so the gate asks the hand first and the GY second and the summon happens from the pile the
		# player picked. Sigrun itself is Level 9, so the level bound already refuses a second copy; the id check is
		# kept anyway because "1 Valkyrie monster" is the object of the effect and this card is not a legal target.
		var sig_pred := func(d, idx, _i) -> bool:
			var sid: int = CustomDuelOps.raw_id(d, idx)
			return sid != 3904 and sid in VALKYRIE_MONSTER_IDS and CustomDuelOps.monster_level(d, idx) <= 8
		var sig_loc: int = CustomDuelOps.LOC_HAND
		if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, sig_pred, true) < 0:
			sig_loc = CustomDuelOps.LOC_GRAVE
			if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, sig_pred, true) < 0:
				return
		var sig_src: int = sig_loc
		CustomDuelOps.optional_effect(duel, p, 3904, func() -> void:
			CustomDuelOps.mark_hopt(duel, p, 3904, 1)
			CustomDuelOps.choose_pile_then(duel, p, sig_src, sig_pred, true, func(sig_i: int) -> void:
				if sig_i >= 0:
					note_valkyrie_summon(duel, p, CustomDuelOps.special_summon_from_pile(duel, p, sig_src, sig_i, p))))
	if cid == 3903 and kind == "special" and CustomDuelOps.can_hopt(duel, p, 3903, 0):
		# Valkyrie Sechste clause 1: "If this card is Special Summoned: You can Special Summon 1 "Valkyrie" monster
		# from your Deck, except "Valkyrie Sechste"." Deck only, as printed; the excluded card is this one, so the
		# filter drops 3903 rather than trusting the pool to have no second copy. The gate is "there is one to
		# name": with no other Valkyrie in the Deck the effect is not offered and the once-per-turn is not spent.
		var sec_pred := func(d, idx, _i) -> bool:
			var sid: int = CustomDuelOps.raw_id(d, idx)
			return sid != 3903 and sid in VALKYRIE_MONSTER_IDS
		if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, sec_pred, true) >= 0:
			CustomDuelOps.optional_effect(duel, p, 3903, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 3903, 0)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, sec_pred, true, func(sec_i: int) -> void:
					if sec_i >= 0:
						note_valkyrie_summon(duel, p, CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, sec_i, p))
						CustomDuelOps.shuffle_deck(duel, p)))
	if cid == 3907 and (kind == "normal" or kind == "special") and CustomDuelOps.can_hopt(duel, p, 3907, 0):
		# Valkyrie Zweite clause 1: "If this card is Normal or Special Summoned: You can target 1 face-up monster your
		# opponent controls; destroy it." The gate is "there is one to name"; which one is the player's pick, offered
		# through choose_zone_then so the options are the cards on the field and not a bare index.
		var zw_any := false
		for zw_oz in 5:
			if CustomDuelOps.is_face_up(duel, opp, zw_oz) and CustomDuelOps.zone_idx(duel, opp, zw_oz) != 0:
				zw_any = true
				break
		if zw_any:
			var zw_pick := func(d, pl, zz, idx) -> bool: return pl == opp and CustomDuelOps.is_face_up(d, pl, zz) and idx != 0
			CustomDuelOps.optional_effect(duel, p, 3907, func() -> void:
				CustomDuelOps.choose_zone_then(duel, p, zw_pick, true, false, func(pk: Dictionary) -> void:
					CustomDuelOps.mark_hopt(duel, p, 3907, 0)
					CustomDuelOps.destroy_zone(duel, int(pk["p"]), int(pk["z"]))))
	if cid == 3239 and (kind == "normal" or kind == "special") and CustomDuelOps.can_hopt(duel, p, 3239):
		# Heroic Challenger - Morning Star: "If this card is Normal or Special Summoned: You can add 1 "Heroic"
		# Spell/Trap from your Deck to your hand." The Heroic S/T in the pool are Heroic Envoy (3185) and Heroic
		# Chance (3659); the pick is the player's through the list window. A Deck with neither does nothing.
		var ms_pred := func(d, idx, _s) -> bool: return CustomDuelOps.raw_id(d, idx) in [3185, 3659]
		if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, ms_pred, true) >= 0:
			CustomDuelOps.optional_effect(duel, p, 3239, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 3239)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, ms_pred, true, func(ms_i: int) -> void:
					if ms_i >= 0:
						CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, ms_i)
						CustomDuelOps.shuffle_deck(duel, p)))
	if cid == 3182 and kind == "special" and CustomDuelOps.can_hopt(duel, p, 3182, 1) \
			and not CustomDuelOps.is_skill_drain_active(duel) and not bool(zf.get("negated", false)):
		# Elemental HERO Sunrise (3182): "If this card is Special Summoned: You can add 1 "Miracle Fusion" from your
		# Deck to your hand." Slot 1 of the card's two printed once-per-turn effects (the attack-declared destroy is
		# slot 0). The trigger is the printed "Special Summoned", so it rides kind == "special" and is not limited to a
		# Fusion Summon. Deck only, as printed: a copy in the GY is not a legal pick, and with no copy in the Deck the
		# effect never becomes activatable and the once-per-turn mark is not spent.
		var mf_pred := func(d, idx, _s) -> bool: return CustomDuelOps.raw_id(d, idx) == 2615
		var mf_di: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, mf_pred, true)
		if mf_di >= 0:
			CustomDuelOps.optional_effect(duel, p, 3182, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 3182, 1)
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, mf_di))
	# The two printed clauses are "each effect ... once per turn", so clause 2 needs its OWN slot. Sharing slot 0 with
	# clause 1 (custom_effects_monsters_2.gd:925/978) meant a Dusk Crow that arrived by its own banish-a-HERO Special
	# Summon had already spent the marker, so the add was never offered - the card's printed line could not be played.
	if cid == 3249 and (kind == "normal" or kind == "special") and CustomDuelOps.can_hopt(duel, p, 3249, 1):
		# Masked HERO Dusk Crow clause 2: "add 1 "Masked HERO" monster from your Deck or GY to your hand, except
		# "Masked HERO Dusk Crow"". The printed "or" is a CHOICE, so when both piles hold a legal target the player
		# is asked which, and the fallback only applies when one pile qualifies. This branch used to set the source to
		# the Deck whenever the Deck had a target and never ask, which is the same defect Elemental HERO Ocean had with
		# field-versus-GY, and its comment cited 3154 Woodsman as the shape to copy while the body did the opposite of
		# what Woodsman does (Woodsman ASKS). The pick inside the chosen pile stays the player's through the list
		# window. Armed by zz_3249_deck_or_gy.json, whose first cell goes red before this change and whose second proves
		# the single-pile fallback.
		var dc_add_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.raw_id(d, idx) != 3249 and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.MASKED_HERO_IDS
		var dc_has_deck: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, dc_add_pred, true) >= 0
		var dc_has_gy: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, dc_add_pred, true) >= 0
		if dc_has_deck or dc_has_gy:
			CustomDuelOps.optional_effect(duel, p, 3249, func() -> void:
				if not CustomDuelOps.can_hopt(duel, p, 3249, 1):
					return
				var dc_take := func(dc_loc: int) -> void:
					if not CustomDuelOps.can_hopt(duel, p, 3249, 1):
						return
					CustomDuelOps.choose_pile_then(duel, p, dc_loc, dc_add_pred, true, func(dc_j: int) -> void:
						if dc_j >= 0:
							CustomDuelOps.mark_hopt(duel, p, 3249, 1)
							CustomDuelOps.add_from_pile_to_hand(duel, p, dc_loc, dc_j)
							if dc_loc == CustomDuelOps.LOC_DECK:
								CustomDuelOps.shuffle_deck(duel, p))
				if dc_has_deck and dc_has_gy:
					var dc_title := CustomDuelOps.lang_text("اختر مكان بطاقة البطل المقنع", "Elige de dónde añadir el monstruo Masked HERO", "Choose where to add the Masked HERO from")
					var dc_labels := [CustomDuelOps.lang_text("مجموعتك", "Tu Deck", "Your Deck"), CustomDuelOps.lang_text("مقبرتك", "Tu Cementerio", "Your Graveyard")]
					if CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
						return CustomDuelOps.ask_pick(duel, p, dc_title, dc_labels, [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE], dc_take)):
						return
				dc_take.call(CustomDuelOps.LOC_DECK if dc_has_deck else CustomDuelOps.LOC_GRAVE))
	if cid == 3257 and (kind == "normal" or kind == "special" or kind == "tribute") and CustomDuelOps.can_hopt(duel, p, 3257):
		# Vision HERO Gravito, clause 1 only: "If this card is Normal or Special Summoned: You can target 1 of your
		# banished "HERO" monsters; add it to your hand."
		# Clause 2 is NOT implemented: "You can Tribute this card, then target 2 "Vision HERO" Monster Cards in your
		# Spell & Trap Zone; Special Summon them". The state it needs DOES exist: CustomDuelOps.set_st_from_pile puts
		# a monster card face-up in the Spell & Trap zone (LOC_FIELD_ST), the Millennium monsters
		# 2578/2586/2601/2633/2634 already live there, and _millennium_st_summon brings one back out of it (the
		# can_activate arm for those five ids in CustomEffectsMonsters1). What is missing is the pick over two such
		# cards. This line used to say the tree has no trap-zone monster state; stale, corrected 2026-12-11 on
		# dd07cbe7.
		var grv_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_hero_name(d, idx)
		if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_BANISH, grv_pred, true) >= 0:
			CustomDuelOps.optional_effect(duel, p, 3257, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 3257)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_BANISH, grv_pred, true, func(gi: int) -> void:
					if gi >= 0:
						CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_BANISH, gi, p, CustomDuelOps.LOC_HAND)))
	if cid == 3612 and (kind == "normal" or kind == "tribute" or kind == "special") and CustomDuelOps.can_hopt(duel, p, 3612):
		# Vision HERO Vyon: "If this card is Normal or Special Summoned: You can send 1 "HERO" monster from your
		# Deck to the GY." The pick is the player's; choose_pile_then opens the list window and the first entry is
		# only the no-local-player fallback. A Deck with no HERO monster does nothing, which is the clause.
		var vyon_deck_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_hero_name(d, idx) and not CustomDuelOps.is_extra_deck_monster(d, idx)
		if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, vyon_deck_pred, true) >= 0:
			CustomDuelOps.optional_effect(duel, p, 3612, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 3612)
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, vyon_deck_pred, true, func(vy_i: int) -> void:
					CustomDuelOps.send_from_deck_to_gy(duel, p, vy_i)
					CustomDuelOps.shuffle_deck(duel, p)))
	if cid == 3687 and kind == "special" and not CustomDuelOps.is_skill_drain_active(duel) and not CustomDuelOps.net_remote_owner(duel, p):
		# Destiny HERO - Dreadnought Master, clause 3: "If this card is Special Summoned: You can add 2 cards from
		# your Deck to your hand, that are 'Destiny HERO' monsters and/or mention a 'Destiny HERO' monster by name."
		# Two OR arms, and both are needed: a Destiny HERO MONSTER (DESTINY_HERO_IDS, the same list spec_match reads),
		# or any card, monster or not, whose printed text names one in the "Destiny HERO - <name>" form. The text arm
		# is CardDB.names_a_destiny_hero, which matches the ENGLISH text and answers false for a card that only says
		# "a 'Destiny HERO' monster" generically - so a generic-archetype card is not addable through it.
		# "You can add 2" is up to 2: the second window only opens while a legal card is still in the Deck after the
		# first pick, and the Deck is shuffled once, after both. Trigger is kind == "special", which both the
		# Polymerization route and any later Special Summon raise, because the card says "If this card is
		# Special Summoned" and does not name the method.
		var dn_pred := func(d, idx, _s) -> bool:
			var rid: int = CustomDuelOps.raw_id(d, idx)
			if rid <= 0:
				return false
			if CustomDuelOps.is_monster(d, idx) and rid in ExtraCardEffects.DESTINY_HERO_IDS:
				return true
			return _names_a_destiny_hero(duel, idx)
		if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, dn_pred, true) >= 0:
			CustomDuelOps.optional_effect(duel, p, 3687, func() -> void:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, dn_pred, true, func(dn_i: int) -> void:
					if dn_i < 0:
						return
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, dn_i)
					if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, dn_pred, true) < 0:
						CustomDuelOps.shuffle_deck(duel, p)
						return
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, dn_pred, true, func(dn_j: int) -> void:
						if dn_j >= 0:
							CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, dn_j)
						CustomDuelOps.shuffle_deck(duel, p))))
	if CustomLegendary.handles(cid):
		CustomLegendary.on_summon(duel, p, z, cid, kind)
	if cid == 3212 and kind == "special" and not CustomDuelOps.is_skill_drain_active(duel) and not CustomDuelOps.net_remote_owner(duel, p):
		# Elemental HERO Spirit of Neos: "If this card is Special Summoned: You can add from your Deck to your hand 1
		# 'Polymerization' or 1 Spell/Trap that mentions an 'Elemental HERO' monster's card name."
		# BOTH halves are implemented now. The Polymerization half is the pair the tree treats as Polymerization
		# (1003 and 1034). The second half was a NAMED GAP on "the tree has no card-text lookup"; that lookup exists
		# as CardDB.mentions_an_elemental_hero_name, which matches the printed English card NAME (not the bare
		# archetype phrase), so the arm is decided from the card's own text. The pick between a Polymerization and
		# such a Spell/Trap is the player's, through the list window, the same shape as the 3239 search.
		var sn_pred := func(d, idx, _s) -> bool:
			var rid: int = CustomDuelOps.raw_id(d, idx)
			if rid == CustomDuelOps.NATIVE_POLYMERIZATION or rid == 1034:
				return true
			if not (CustomDuelOps.is_spell(d, idx) or CustomDuelOps.is_trap(d, idx)):
				return false
			return _mentions_an_elemental_hero_name(duel, idx)
		if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, sn_pred, true) >= 0:
			CustomDuelOps.optional_effect(duel, p, 3212, func() -> void:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, sn_pred, true, func(sn_i: int) -> void:
					if sn_i >= 0:
						CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, sn_i)
						CustomDuelOps.shuffle_deck(duel, p)))
	if cid == 3251 and kind == "special" and not CustomDuelOps.is_skill_drain_active(duel) and not CustomDuelOps.net_remote_owner(duel, p):
		# Elemental HERO Clay Guardian: "If this card is Special Summoned: You can Special Summon 1 'Elemental HERO'
		# monster from your Deck, then if your opponent controls a card, you can inflict 400 damage to your opponent
		# for each." The Extra Deck restriction the same clause prints is NOT enforced: there is no such flag, but
		# the mechanism is not missing. CustomDuelOps.ss_lock_refuses is the per-turn summon lock with one exception
		# arm per ss_lock_kind, and an Extra-Deck-scoped refusal is already written for 3915 The Seal of Orichalcos
		# in CustomCardEffects.can_special_summon (loc == LOC_FUSION). What is missing is a kind that reads the source
		# location. Corrected 2026-12-11 on dd07cbe7.
		var cg_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS
		if CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, cg_pred, true) >= 0:
			CustomDuelOps.optional_effect(duel, p, 3251, func() -> void:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, cg_pred, true, func(ci: int) -> void:
					if ci < 0:
						return
					var cg_z: int = CustomDuelOps.free_monster_zone(duel, p)
					if cg_z < 0:
						return
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, ci, p, true, false)
					var cg_n: int = CustomDuelOps.total_field_cards(duel, 1 - p)
					if cg_n > 0:
						CustomDuelOps.damage(duel, 1 - p, 400 * cg_n, false)))
	if cid in [3264, 3268] and kind == "special" and not CustomDuelOps.is_skill_drain_active(duel) and not CustomDuelOps.net_remote_owner(duel, p) \
			and int(CustomDuelOps.state(duel).get("ss_src_loc", -1)) == CustomDuelOps.LOC_FUSION:
		# "If this card is Special Summoned from the Extra Deck" - the contact fusion lands through
		# special_summon_from_pile with loc = LOC_FUSION, which is what ss_src_loc holds during this hook.
		if cid == 3268: # Nebula Neos: draw cards equal to the number of cards the opponent controls, then negate 1 face-up card
			var nb_n: int = CustomDuelOps.total_field_cards(duel, 1 - p)
			if nb_n > 0:
				CustomDuelOps.draw(duel, p, nb_n)
			var nb_any := func(d, pl, zz, _idx) -> bool:
				return CustomDuelOps.zone_idx(d, pl, zz) != 0 and CustomDuelOps.is_face_up(d, pl, zz)
			if not CustomDuelOps.choose_zone(duel, p, nb_any, false, true).is_empty():
				CustomDuelOps.choose_zone_then(duel, p, nb_any, false, true, func(pk: Dictionary) -> void:
					CustomDuelOps.set_zflag_net(duel, int(pk["p"]), int(pk["z"]), "negated", true)
					CustomDuelOps.state(duel).get_or_add("nebula_neg", []).append([int(pk["p"]), int(pk["z"]), CustomDuelOps.turn_number(duel)]))
		# 3264 Cosmo Neos: "your opponent cannot activate cards, also cards your opponent controls cannot activate
		# their effects" for the rest of the turn is NOT implemented: the tree has a Spell/Trap-only lock
		# (cannot_activate_st_until_turn) and no general activation lock. Named gap, see the rig notes.
	if cid == 3235 and kind == "special" and not CustomDuelOps.is_skill_drain_active(duel):
		# Elemental HERO Necroid Shaman: "When this card is Special Summoned: Target 1 monster your opponent
		# controls; destroy that target, then Special Summon 1 monster from your opponent's Graveyard to their
		# side of the field." The target is the first face-up monster, left to right, so the cell is
		# deterministic. The revive is a SECOND step: if the opponent's Graveyard holds no monster the
		# destruction still happens and nothing is revived, which is the clause, not a failure.
		var nc_target: int = -1
		for nz in 5:
			if CustomDuelOps.zone_idx(duel, opp, nz) != 0 and CustomDuelOps.is_face_up(duel, opp, nz):
				nc_target = nz
				break
		if nc_target >= 0:
			CustomDuelOps.destroy_zone(duel, opp, nc_target)
			var nc_rev: int = -1
			for nj in CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_GRAVE):
				var nei: int = CustomDuelOps.pile_idx(duel, opp, CustomDuelOps.LOC_GRAVE, nj)
				if nei != 0 and not CustomDuelOps.is_spell(duel, nei) and not CustomDuelOps.is_trap(duel, nei):
					nc_rev = nj
					break
			if nc_rev >= 0:
				# No free-zone precondition here: special_summon_from_pile defers itself when the zone the
				# destruction freed is still held by the engine's queue, and a guard here turned that deferral
				# into a silent skip (measured: the target was destroyed and nothing revived).
				CustomDuelOps.special_summon_from_pile(duel, opp, CustomDuelOps.LOC_GRAVE, nc_rev, opp, true, false)
	if cid == 3232 and kind == "special": # Spirit of Yubel: add-or-Set a "Yubel"-mentioning Spell/Trap
		_sy_add_or_set(duel, p)
	if cid == 3179 or cid == 3180: # Ojama King / Ojama Knight: lock Monster Zones of the opponent
		CustomOjama.on_summon(duel, p, z, cid, kind)
	CustomOjama.on_summon_blue_red(duel, p, cid, kind)  # Ojama Red (3253): Normal Summon only
	# Elemental HERO Blazeman: add Polymerization. Two ids print as "Polymerization" (1003 and 1034) and the code
	# treats them as a pair elsewhere (Wroughtweiler's Polymerization filter accepts either). Searching 1003 only
	# made the card do nothing when the deck held the 1034 print (measured 2026-12-07: no prompt asked at all).
	var bz_poly := func() -> int:
		for bz_id in [1003, 1034]:
			var bz_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, bz_id)
			if bz_i >= 0:
				return bz_i
		return -1
	if cid == 3174 and (kind == "normal" or kind == "tribute" or kind == "special") and not CustomDuelOps.is_skill_drain_active(duel) and int(CustomDuelOps.pflags(duel, p).get("blazeman_turn", -1)) != t:
		if (bz_poly.call() as int) >= 0:
			CustomDuelOps.optional_effect(duel, p, cid, func() -> void:
				var bp_i: int = bz_poly.call()
				if bp_i >= 0 and int(CustomDuelOps.pflags(duel, p).get("blazeman_turn", -1)) != t:
					CustomDuelOps.set_pflag_net(duel, p, "blazeman_turn", t)
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, bp_i)
					CustomDuelOps.shuffle_deck(duel, p))
	if cid == 3695 and kind == "special": # Evil HERO Dead-End Prison: the once-per-turn for its hand Special Summon
		CustomDuelOps.set_pflag_net(duel, p, "dep_prison_turn", t)
	if cid == 3618 and kind == "special": # Evil HERO Vicious Claws: the once-per-turn for its hand Special Summon
		CustomDuelOps.set_pflag_net(duel, p, "vclaws_turn", t)
	if cid == 3613 and (kind == "normal" or kind == "special") and not CustomDuelOps.is_skill_drain_active(duel) and CustomDuelOps.can_hopt(duel, p, 3613, 0): # Destiny HERO - Drilldark
		# "If this card is Normal or Special Summoned: You can Special Summon 1 'Destiny HERO' monster from your hand with
		# ATK less than or equal to this card's ATK on the field." The ATK is read on the field (eff_atk), so a boost or a
		# shrink changes what it may take; the hand card is compared by its own ATK. Once per turn on its own name.
		var dd_atk: int = CustomDuelOps.eff_atk(duel, p, z)
		var dd_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "destiny hero") and CustomDuelOps.base_atk(d, idx) <= dd_atk
		if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, dd_pred, true) >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
			CustomDuelOps.optional_effect(duel, p, 3613, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 3613, 0)
				# Which Destiny HERO is the player's choice, so it is asked; the scored pick is the no-local-player fallback.
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, dd_pred, true, func(dd_i: int) -> void:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, dd_i, p, true, false)))
	if cid == 3709 and kind == "special" and not CustomDuelOps.is_skill_drain_active(duel) \
			and CustomDuelOps.can_hopt(duel, p, 3709, 0): # Destiny HERO - Drawhand clause 1
		# "If this card is Special Summoned by the effect of a 'HERO' monster: You can make each player draw 1 card."
		# The test is WHICH EFFECT did the summoning, not what was summoned: effect_source_id names the resolving card
		# and HERO_IDS is the engine's own HERO list. A Special Summon by a non-HERO effect leaves it false, and that is
		# the control cell - the same board with the same card, one clause differing.
		var dh_src: int = int(CustomDuelOps.state(duel).get("effect_source_id", -1))
		if dh_src > 0 and CustomDuelOps.is_hero_cid(dh_src):
			CustomDuelOps.optional_effect(duel, p, 3709, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 3709, 0)
				CustomDuelOps.draw(duel, p, 1)
				CustomDuelOps.draw(duel, opp, 1))
	if cid == 3703 and (kind == "normal" or kind == "special") and not CustomDuelOps.is_skill_drain_active(duel) \
			and CustomDuelOps.can_hopt(duel, p, 3703, 1):
		# Heroic Challenger - Knuckle Sword clause 2: "If this card is Normal or Special Summoned: You can target 1
		# other Warrior monster you control with a Level; the Level of that monster or this card becomes the Level of
		# the other, also you cannot declare an attack for the rest of this turn, except with Xyz Monsters."
		# The lock is part of THIS effect, not of the summon: declining the prompt leaves the turn's attacks alone,
		# which is what the control cell measures. Race 15 is Warrior in this table (ctype, prop bits 20-24).
		# The direction is the player's, offered as two prompts inside the target callback, so neither direction is
		# chosen for them.
		var ks_pred := func(d, pl, zz, idx) -> bool:
			return pl == p and zz != z and CustomDuelOps.is_face_up(d, pl, zz) \
				and CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 15 \
				and CustomDuelOps.monster_level(d, idx) >= 1
		if not CustomDuelOps.choose_zone(duel, p, ks_pred, true, false).is_empty():
			CustomDuelOps.optional_effect(duel, p, 3703, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 3703, 1)
				CustomDuelOps.choose_zone_then(duel, p, ks_pred, true, false, func(ks_tgt) -> void:
					var ks_tz: int = int(ks_tgt["z"])
					var ks_my_lv: int = CustomDuelOps.monster_level(duel, CustomDuelOps.zone_idx(duel, p, z))
					var ks_tg_lv: int = CustomDuelOps.monster_level(duel, int(ks_tgt["idx"]))
					# The card lets the PLAYER pick the direction: "the Level of that monster or this card becomes the
					# Level of the other". Both directions are offered as prompts, so neither is chosen for the player,
					# and the lock is set whichever way the Levels went - it belongs to using the effect, not to a
					# direction.
					var ks_lock := func() -> void:
						CustomDuelOps.set_pflag_net(duel, p, "only_xyz_attack_turn", t)
					var ks_take := func() -> void: # the target becomes this card's Level
						CustomDuelOps.set_zflag_net(duel, p, ks_tz, "set_level_to", ks_my_lv)
						ks_lock.call()
						CustomDuelOps.sync_visuals(duel)
					var ks_give := func() -> void: # this card becomes the target's Level
						CustomDuelOps.set_zflag_net(duel, p, z, "set_level_to", ks_tg_lv)
						ks_lock.call()
						CustomDuelOps.sync_visuals(duel)
					CustomDuelOps.optional_one_of(duel, p,
						[CustomDuelOps.lang_text(
							"النصل القاطع: هل يصبح مستوى الوحش المستهدف بمستوى هذه البطاقة؟",
							"Knuckle Sword: ¿el monstruo objetivo toma el Nivel de esta carta?",
							"Knuckle Sword: does the target monster take this card's Level?"),
						CustomDuelOps.lang_text(
							"النصل القاطع: هل تصبح هذه البطاقة بمستوى الوحش المستهدف؟",
							"Knuckle Sword: ¿esta carta toma el Nivel del monstruo objetivo?",
							"Knuckle Sword: does this card take the target monster's Level?")],
						[ks_take, ks_give], 0)))
	if cid == 3638 and kind == "normal" and not CustomDuelOps.is_skill_drain_active(duel) and CustomDuelOps.can_hopt(duel, p, 3638):
		# Heroic Challenger - Double Lance: "When this card is Normal Summoned: You can Special Summon 1 "Heroic
		# Challenger - Double Lance" from your hand or Graveyard in face-up Defense Position." The two material
		# restrictions the card also prints (no Synchro material at all, Xyz material only for a Warrior) are flags that
		# do nothing in this tree: there is no Synchro Summon and no Xyz Summon, so nothing can consult them.
		var dl_pred := func(d, idx, _s) -> bool: return CustomDuelOps.raw_id(d, idx) == 3638
		var dl_hand: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, dl_pred, true) >= 0
		var dl_gy: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, dl_pred, true) >= 0
		if (dl_hand or dl_gy) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
			CustomDuelOps.optional_effect(duel, p, 3638, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 3638)
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, dl_pred, true) >= 0:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, dl_pred, true, func(dl_i: int) -> void:
						if dl_i >= 0:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, dl_i, p, true, true))
				elif CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, dl_pred, true) >= 0:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, dl_pred, true, func(dl_g: int) -> void:
						if dl_g >= 0:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, dl_g, p, true, true)))
	if cid == 3617 and kind == "special": # Evil HERO Toxic Bubble
		# The once-per-turn for its hand Special Summon is recorded when the summon lands, not inside
		# can_special_summon: the engine asks that gate again before placing the card, and marking it there refused the
		# summon the cell had just been allowed (the same trap 3695's note records).
		# Then: "If this card is Special Summoned, and you control a Fusion Monster that must be Special Summoned with
		# "Dark Fusion": You can draw 2 cards." The pool's two such Fusions are 3666 Lightning Golem and 3653 Inferno Wing.
		CustomDuelOps.set_pflag_net(duel, p, "toxic_turn", t)
		if CustomDuelOps.can_hopt(duel, p, 3617, 1) \
				and (CustomDuelOps.has_faceup_id(duel, p, 3666) or CustomDuelOps.has_faceup_id(duel, p, 3653)):
			CustomDuelOps.optional_effect(duel, p, 3617, func() -> void:
				CustomDuelOps.mark_hopt(duel, p, 3617, 1)
				CustomDuelOps.draw(duel, p, 2))
	if cid == 3187 and kind == "special": # Elemental HERO Shadow Mist, clause 1: "If this card is Special Summoned: You can add 1 "Change" Quick-Play Spell Card from your Deck to your hand."
		# ONE counter for both clauses: the card prints "You can only use 1 Shadow Mist effect per turn", so the slot
		# clause 2 marks is the slot read here. Two counters would let a player use both in one turn.
		if CustomDuelOps.can_hopt(duel, p, 3187) and not CustomDuelOps.is_skill_drain_active(duel):
			var sm_ss_fi: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.is_change_quickplay_idx(d, idx), true)
			if sm_ss_fi >= 0:
				var sm_ss_add: Callable = func() -> void:
					CustomDuelOps.mark_hopt(duel, p, 3187)
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, sm_ss_fi)
					CustomDuelOps.shuffle_deck(duel, p)
				if not CustomDuelOps.ask_optional(duel, p, CustomDuelOps.effect_prompt(duel, 3187), sm_ss_add):
					sm_ss_add.call()
	if cid == 3273 and kind == "normal" and not CustomDuelOps.is_skill_drain_active(duel): # Elemental HERO Solid Soldier
		var ss_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "hero") and CustomDuelOps.monster_level(d, idx) <= 4
		if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, ss_pred, true) >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
			CustomDuelOps.optional_effect(duel, p, 3273, func() -> void:
				# Which HERO is the player's choice, so it is asked; the scored pick is only the no-local-player fallback.
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, ss_pred, true, func(ss_i: int) -> void:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, ss_i, p, true, false)))
	if cid == 3271 and kind == "normal" and not CustomDuelOps.is_skill_drain_active(duel): # Elemental HERO Liquid Soldier
		# Clause 1 shares its once-per-turn with clause 2 (custom_effects_monsters_2 on_fusion_summon): one copy
		# cannot both revive a HERO and draw off being a Fusion Material in the same turn.
		var ls_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "hero") and CustomDuelOps.monster_level(d, idx) <= 4 and CustomDuelOps.raw_id(d, idx) != 3271
		if CustomDuelOps.can_opt(duel, p, 3271, 0) and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, ls_pred, true) >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
			CustomDuelOps.optional_effect(duel, p, 3271, func() -> void:
				CustomDuelOps.mark_opt(duel, p, 3271, 0)
				# Same rule as Solid Soldier: the card is the player's pick, asked, scored pick as fallback only.
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, ls_pred, true, func(ls_i: int) -> void:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, ls_i, p, true, false)))
	if cid == 3293 and kind == "normal" and not CustomDuelOps.is_skill_drain_active(duel): # Neo Space Connector
		var ns_ids: Array = NEO_SPACE_TARGET_IDS
		var ns_pred := func(d, idx, _s) -> bool: return CustomDuelOps.raw_id(d, idx) in ns_ids
		if CustomDuelOps.free_monster_zone(duel, p) >= 0 and (CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, ns_pred, true) >= 0 or CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, ns_pred, true) >= 0):
			CustomDuelOps.optional_effect(duel, p, 3293, func() -> void:
				# "from your hand or Deck" is ONE choice over two piles, and the player can go BACK to the pile question
				# from the cards: pile -> cards -> Confirm / Change pile -> pile ... The card is summoned only on Confirm.
				# Closing the card window summons nothing: it never commits a card the player did not choose.
				var ns_again: Array = []
				var ns_summon := func(ns_loc: int, ns_i: int) -> void:
					CustomDuelOps.special_summon_from_pile(duel, p, ns_loc, ns_i, p, true, true)
				var ns_step := func(ns_tries: int) -> void:
					if ns_tries > 8:
						return
					var ns_back := func() -> void: (ns_again[0] as Callable).call(ns_tries + 1)
					var ns_asked: bool = CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("اختر", "Elige", "Choose"),
							["Hand", "Deck"], [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK], func(ns_loc: int) -> void:
						var ns_win: bool = CustomDuelOps.ask_pile_card(duel, p, ns_loc, ns_pred, func(ns_i: int) -> void:
							if ns_i < 0:
								ns_back.call()
								return
							# The pile answer is only legal for a card the text allows: on the network path the peer's row
							# can name a card this card's own filter rejects (measured: the Deck row offered a Trap), and
							# an index is not a permission. A row outside the filter goes back to the pile question.
							if not ns_pred.call(duel, CustomDuelOps.pile_idx(duel, p, ns_loc, ns_i), ns_i):
								ns_back.call()
								return
							var ns_name: String = CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, ns_loc, ns_i)))
							var ns_q: String = CustomDuelOps.lang_text("استدعِ %s؟ نعم = تأكيد، لا = غيّر المجموعة" % ns_name,
									"¿Invocar a %s? Si = confirmar, No = cambiar de pila" % ns_name,
									"Summon %s? Yes = confirm, No = change pile" % ns_name)
							var ns_ok := func() -> void: ns_summon.call(ns_loc, ns_i)
							if not CustomDuelOps.ask_optional(duel, p, ns_q, ns_ok, ns_back):
								ns_ok.call()
						, true)
						if not ns_win:
							# No local player for the cards (CPU / remote / replay): scored pick inside the chosen pile.
							var ns_i3: int = CustomDuelOps.choose_pile_card(duel, p, ns_loc, ns_pred, true)
							if ns_i3 >= 0:
								ns_summon.call(ns_loc, ns_i3))
					if not ns_asked:
						# No local player to ask at all (CPU / remote / replay): scored pick, hand first, then Deck.
						var ns_loc2: int = CustomDuelOps.LOC_HAND if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, ns_pred, true) >= 0 else CustomDuelOps.LOC_DECK
						var ns_i2: int = CustomDuelOps.choose_pile_card(duel, p, ns_loc2, ns_pred, true)
						if ns_i2 >= 0:
							ns_summon.call(ns_loc2, ns_i2)
				ns_again.append(ns_step)
				ns_step.call(0))
	if cid == 3159 and (kind == "normal" or kind == "tribute" or kind == "special") and not CustomDuelOps.is_skill_drain_active(duel): # Elemental HERO Stratos
		var st_z: int = z
		# THE PRINTED WORD IS "HERO", NOT "Elemental HERO" (stored English and Arabic agree). This arm filtered the
		# Deck with ELEMENTAL_HERO_IDS, so a Vision HERO, Destiny HERO or Masked HERO in the Deck was invisible to a
		# clause that may add it: HERO_IDS (custom_duel_ops.gd:37) is the list that matches the text.
		var st_hero_pred := func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.HERO_IDS
		# "You can add 1 'Elemental HERO' monster from your Deck to your hand" is the player's choice of WHICH HERO:
		# this arm used to score the Deck and add the winner (choose_pile_card) with no list window, so the pick was
		# the code's. Measured 2026-12-09 (lane_pick_3159.json, build-135): two cells declaring opposite rows both
		# got 2557 into the hand and the log printed "no list window opened for them". choose_pile_then opens the
		# engine's list and falls back to the scored pick only when there is nobody to ask (CPU, net, replay).
		var st_add := func() -> void:
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, st_hero_pred, true, func(st_i: int) -> void:
				if st_i >= 0:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, st_i)
					CustomDuelOps.shuffle_deck(duel, p))
		var st_destroy := func() -> void:
			var st_n: int = 0
			for hz in 5:
				if hz != st_z and CustomDuelOps.zone_idx(duel, p, hz) != 0 and CustomDuelOps.is_face_up(duel, p, hz) and CustomDuelOps.zone_id(duel, p, hz) in CustomDuelOps.HERO_IDS:
					st_n += 1
			if st_n <= 0:
				return
			# THE CANDIDATES ARE READ ONCE, BEFORE ANY DESTRUCTION (the 3268 rider lesson). destroy_zone settles
			# after it returns, so a predicate that re-reads the board for the second pick finds one card fewer
			# than the player is owed and the printed cap of two silently becomes one - measured 2026-12-14:
			# Stratos plus two Elemental HEROs destroyed ONE of two set cards.
			var st_snap: Array = []
			for sp_p in 2:
				for sp_z in range(5, 10):
					if CustomDuelOps.zone_idx(duel, sp_p, sp_z) != 0:
						st_snap.append([sp_p, sp_z])
			var st_taken: Array = []
			for _k in st_n:
				var st_pick: Dictionary = CustomDuelOps.choose_zone(duel, p, func(_d, pl2, zz, _idx): return zz >= 5 and ([pl2, zz] in st_snap) and not ([pl2, zz] in st_taken), true, true)
				if st_pick.is_empty():
					break
				st_taken.append([int(st_pick["p"]), int(st_pick["z"])])
				CustomDuelOps.destroy_zone(duel, int(st_pick["p"]), int(st_pick["z"]))
		var st_has_st: bool = not CustomDuelOps.choose_zone(duel, p, func(_d, _pl, zz, _idx): return zz >= 5, true, true).is_empty()
		var st_has_hero: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, st_hero_pred, true) >= 0
		var st_q: String = CustomDuelOps.lang_text("ستراتوس: نعم = دمّر السحر/الفخ، لا = أضف وحش بطل من الدك", "Stratos: Si = destruir Magicas/Trampas, No = añadir un HERO del Deck", "Stratos: Yes = destroy Spells/Traps, No = add a HERO from your Deck")
		if st_has_st and st_has_hero:
			if not CustomDuelOps.ask_optional(duel, p, st_q, st_destroy, st_add):
				st_add.call()
		elif st_has_hero:
			CustomDuelOps.optional_effect(duel, p, cid, st_add)
		elif st_has_st:
			CustomDuelOps.optional_effect(duel, p, cid, st_destroy)

	# King Tiger Wanghu (2878) reactive trigger
	var my_atk_now = CustomDuelOps.eff_atk(duel, p, z)
	if (kind == "normal" or kind == "tribute" or kind == "special") and my_atk_now <= 1400:
		if CustomDuelOps.has_faceup_id(duel, 0, 2878) or CustomDuelOps.has_faceup_id(duel, 1, 2878):
			if not CustomDuelOps.is_skill_drain_active(duel):
				CustomDuelOps.destroy_zone(duel, p, z)
				return

	# Reactive Insect Princess forces opponent Insect monsters to ATK position
	if CustomDuelOps.has_faceup_id(duel, opp, 3123) and CustomDuelOps.monster_race(duel, CustomDuelOps.zone_idx(duel, p, z)) == 10:
		CustomDuelOps.change_position(duel, p, z, 0, -1)

	if CustomDuelOps.is_skill_drain_active(duel):
		return
	# "If this card is Summoned" effects: being flipped face-up (attack/effect) is not a Summon (Ignis EVENT_SUMMON_SUCCESS
	# / SPSUMMON_SUCCESS / FLIP_SUMMON_SUCCESS only). Elma: "Normal or Special Summoned" excludes Flip Summon too.
	if kind == "flipped" and cid in [2817, 2848, 2886, 2903, 3025, 3097]:
		return
	if cid == 3062 and (kind == "flipped" or kind == "flip_summon"):
		return

	if cid == 3026 and kind == "tribute":
		# Remember the monster Tributed for this Summon (consumed by on_destroyed below).
		var tr_ids: Array = CustomDuelOps.state(duel).get("last_tribute_ids", {}).get(p, [])
		CustomDuelOps.set_pflag_net(duel, p, "tryce_tribute_id", int(tr_ids[0]) if tr_ids.size() > 0 else 0)

	match cid:
		2800: # Dice Jar FLIP
			if kind == "flip_summon" or kind == "flipped":
				var r0 = CustomDuelOps.dice_roll(duel, 0)
				var r1 = CustomDuelOps.dice_roll(duel, 1)
				var guard = 0
				while r0 == r1 and guard < 12:
					r0 = CustomDuelOps.dice_roll(duel, 0)
					r1 = CustomDuelOps.dice_roll(duel, 1)
					guard += 1
				if r0 < r1:
					CustomDuelOps.damage(duel, 0, 6000 if r1 == 6 else r1 * 500, false)
				elif r1 < r0:
					CustomDuelOps.damage(duel, 1, 6000 if r0 == 6 else r0 * 500, false)
		2805: # Jowls of Dark Demise FLIP
			if kind == "flip_summon" or kind == "flipped":
				var pick_run633 := func(pick) -> void:
					# La concesion va en la zona de ORIGEN antes del cambio de control: el movimiento del motor
					# (duel_port_c.gd:1175 -> move_zone_state) se lleva el estado de la zona al destino y antes
					# BORRA la clave del destino, asi que escribirlo en el destino aqui se pierde (medido: la
					# escritura en el destino nunca llego a can_direct_attack).
					var sz633: int = int(pick["z"])
					CustomDuelOps.set_zflag_net(duel, opp, sz633, "direct_atk_turn", t)
					var nz = CustomDuelOps.change_control(duel, opp, sz633, p, true)
					if nz < 0:
						CustomDuelOps.set_zflag_net(duel, opp, sz633, "direct_atk_turn", -1)
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, pick_run633)
		2812: # Swarm of Scarabs: Flip Summon destroy 1 monster
			if kind == "flip_summon":
				var pick_run640 := func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, opp, int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, pick_run640)
		2814: # Royal Keeper: flipped -> +300 ATK/DEF until EP
			# c16509093: if it was attacked, the boost resolves after damage calculation (applied in on_battle_end).
			var rk_bn: Dictionary = CustomDuelOps.state(duel).get("battle_now", {})
			if kind == "flipped" and not rk_bn.is_empty() and int(rk_bn.get("dp", -1)) == (p & 1) and int(rk_bn.get("dz", -1)) == z \
					and int(rk_bn.get("turn", -1)) == CustomDuelOps.turn_number(duel) and not bool(rk_bn.get("ended", false)):
				CustomDuelOps.set_zflag_net(duel, p, z, "rk_pending_turn", CustomDuelOps.turn_number(duel))
			elif kind == "flip_summon" or kind == "flipped":
				CustomDuelOps.add_stat_mod(duel, p, z, 300, 300, true)
		2817: # Byser Shock: Summoned -> bounce all Set cards
			for pl in 2:
				for zz in 11:
					if CustomDuelOps.zone_idx(duel, pl, zz) != 0 and not CustomDuelOps.is_face_up(duel, pl, zz):
						CustomDuelOps.bounce_zone(duel, pl, zz)
		2818, 2819: # Owl of Luck / Cat of Ill Omen FLIP
			if kind == "flip_summon" or kind == "flipped":
				var pred_owl = func(d, idx, _s):
					if cid == 2818:
						return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.csub(d, idx) == 2
					return CustomDuelOps.is_trap(d, idx)
				# Ignis c23927567/c24140059: the player SELECTS the card; under Necrovalley they may add it to the hand
				# instead (Yes/No), otherwise shuffle and place it on top of the Deck.
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, pred_owl, true, func(si: int) -> void:
					# La carta elegida se fija ANTES de barajar: despues de barajar, el indice si
					# apunta a otra carta y se movia una cualquiera a la parte de arriba.
					var owl_pick: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, si))
					var owl_top := func() -> void:
						CustomDuelOps.shuffle_deck(duel, p)
						var ti: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, owl_pick)
						if ti >= 0:
							CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, ti, p, CustomDuelOps.LOC_DECK)
					if CustomDuelOps.is_necrovalley_active(duel):
						var owl_card: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, si))
						var owl_hand := func() -> void:
							var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, owl_card)
							if hi >= 0:
								CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, hi)
						if not CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text("هل تضيفها إلى يدك؟", "¿Añadirla a tu mano?", "Add it to your hand?"), owl_hand, owl_top):
							owl_top.call()
					else:
						owl_top.call())
		2820: # Gravekeeper's Spy FLIP: SS GK w/ <=1500 ATK
			if (kind == "flip_summon" or kind == "flipped") and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.GRAVEKEEPER_IDS and CustomDuelOps.base_atk(d, idx) <= 1500, true, func(di: int) -> void:
					if CustomDuelOps.free_monster_zone(duel, p) >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, di, p, true, false))
		2826: # Gravekeeper's Guard FLIP: bounce 1 opp monster
			if kind == "flip_summon" or kind == "flipped":
				var pick_run670 := func(pick) -> void:
					CustomDuelOps.bounce_zone(duel, opp, int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, pick_run670)
		2833: # Fushioh Richie flipped: SS 1 Zombie from GY
			if (kind == "flip_summon" or kind == "flipped") and not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.monster_race(d, idx) == 2, true, func(gi: int) -> void:
					if CustomDuelOps.free_monster_zone(duel, p) >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, true, false))
		2835: # Guardian Sphinx Flip Summon -> bounce all opp monsters
			if kind == "flip_summon":
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
						CustomDuelOps.bounce_zone(duel, opp, zz)
		2839: # Swarm of Locusts Flip Summon -> destroy 1 opp S/T
			if kind == "flip_summon":
				var pick_run685 := func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, opp, int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz >= 5, true, true, pick_run685)
		2842: # Poison Mummy FLIP: 500 dmg
			if kind == "flip_summon" or kind == "flipped":
				CustomDuelOps.damage(duel, opp, 500, false)
		2848: # Gravekeeper's Curse: 500 dmg
			CustomDuelOps.damage(duel, opp, 500, false)
		2855: # Gravekeeper's Chief: Tribute Summon -> SS GK from GY
			if kind == "tribute" and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				# c62473983: "You can target 1 Gravekeeper's monster in your GY; Special Summon it" (optional, the player picks).
				var gc_pred := func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.GRAVEKEEPER_IDS
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, gc_pred, true) >= 0:
					CustomDuelOps.optional_effect(duel, p, 2855, func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, gc_pred, true, func(gi: int) -> void:
							if CustomDuelOps.free_monster_zone(duel, p) >= 0:
								CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, true, false)))
		2865: # Moisture Creature: 3-Tribute Summon -> destroy all opp S/T
			# The clause fires on the LANDING that the optional third Tribute paid for, and the record of that choice is
			# consumed here rather than read from a durable zone flag: a flag can outlive the summon it describes (a
			# negated summon leaves it on a zone holding no 2865), and then a later two-Tribute summon into that zone
			# would destroy the opponent's S/T with nothing paid. state["t2865"] is set by the 0x60 third pick, which
			# only an answered offer reaches, and erased the moment it is used, so it cannot go stale.
			if kind == "tribute" and bool(CustomDuelOps.state(duel).get("t2865", false)):
				CustomDuelOps.state(duel).erase("t2865")
				for zz in 5:
					if CustomDuelOps.zone_idx(duel, opp, zz + 5) != 0:
						CustomDuelOps.destroy_zone(duel, opp, zz + 5)
				if CustomDuelOps.zone_idx(duel, opp, 10) != 0:
					CustomDuelOps.destroy_zone(duel, opp, 10)
		2882: # Cobra Jar FLIP -> Poisonous Snake Token (1200/1200)
			if kind == "flip_summon" or kind == "flipped":
				var tz = CustomDuelOps.spawn_token(duel, p, 0, false, 1200, 1200)
				if tz >= 0:
					CustomDuelOps.set_zflag_net(duel, p, tz, "poisonous_snake_token", true)
		2885: # Dark Dust Spirit: destroy all other face-up monsters
			for pl in 2:
				for zz in 5:
					if not (pl == p and zz == z) and CustomDuelOps.zone_idx(duel, pl, zz) != 0 and CustomDuelOps.is_face_up(duel, pl, zz):
						CustomDuelOps.destroy_zone(duel, pl, zz)
			CustomDuelOps.set_zflag_net(duel, p, z, "spirit_return_turn", t)
		2886: # Dark Jeroid: -800 ATK to 1 face-up monster
			var pick_run717 := func(pick) -> void:
				CustomDuelOps.add_stat_mod(duel, int(pick["p"]), int(pick["z"]), -800, 0, false)
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, pick_run717)
		2898: # Magical Plant Mandragola FLIP: +1 Spell Counter on each eligible card
			if kind == "flip_summon" or kind == "flipped":
				for pl in 2:
					for zz in 11:
						if CustomDuelOps.can_hold_spell_counter(duel, pl, zz):
							CustomDuelOps.add_counter(duel, pl, zz, "spell", 1)
		2900: # Dark Cat with White Tail FLIP: bounce 2 opp + 1 yours
			if kind == "flip_summon" or kind == "flipped":
				# The mandatory flip still occurs; an incomplete target set applies no return.
				if CustomDuelOps.count_monsters(duel, opp) < 2 or CustomDuelOps.count_monsters(duel, p) < 1:
					return
				var dc_mine := func() -> void:
					CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == p and zz < 5, false, false, func(mine: Dictionary) -> void:
						CustomDuelOps.bounce_zone(duel, int(mine["p"]), int(mine["z"])))
				var dc_second := func(first_z: int) -> void:
					CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5 and zz != first_z, true, true, func(second: Dictionary) -> void:
						CustomDuelOps.bounce_zone(duel, int(second["p"]), int(second["z"]))
						dc_mine.call())
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, func(first: Dictionary) -> void:
					CustomDuelOps.bounce_zone(duel, int(first["p"]), int(first["z"]))
					dc_second.call(int(first["z"])))
		2903: # Apprentice Magician: Summoned -> +1 Spell Counter
			var pick_run737 := func(pick) -> void:
				CustomDuelOps.add_counter(duel, int(pick["p"]), int(pick["z"]), "spell", 1)
			CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx): return CustomDuelOps.can_hold_spell_counter(d, pl, zz), false, false, pick_run737)
		2905: # Decayed Commander: Normal -> SS Zombie Tiger from hand
			if kind == "normal" and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2941) >= 0:
					var dc_run := func() -> void:
						var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2941)
						if hi >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p, true, false)
					CustomDuelOps.optional_effect(duel, p, 2905, dc_run)
		2923: # Magical Merchant FLIP: mill until S/T, add it to hand
			if kind == "flip_summon" or kind == "flipped":
				while CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK) > 0:
					var top_i: int = 0 # the top of the Deck is pile index 0 (f542520 inserts at 0, draw takes 0)
					var idx = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, top_i)
					if CustomDuelOps.is_spell(duel, idx) or CustomDuelOps.is_trap(duel, idx):
						CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, top_i)
						break
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, top_i, p, CustomDuelOps.LOC_GRAVE)
		2933: # Old Vindictive Magician FLIP: destroy 1 opp monster
			if kind == "flip_summon" or kind == "flipped":
				var pick_run759 := func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, opp, int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, pick_run759)
		2937: # Vampiric Orchis: Normal -> SS Des Dendle from hand
			if kind == "normal" and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2914) >= 0:
					var vo_run := func() -> void:
						var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 2914)
						if hi >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p, true, false)
					CustomDuelOps.optional_effect(duel, p, 2937, vo_run)
		2960: # Des Koala FLIP: 400 * opp hand
			if kind == "flip_summon" or kind == "flipped":
				CustomDuelOps.damage(duel, opp, CustomDuelOps.pile_count(duel, opp, CustomDuelOps.LOC_HAND) * 400, false)
		2967: # Dimension Jar FLIP: banish up to 3 from each GY
			if (kind == "flip_summon" or kind == "flipped") and not CustomDuelOps.is_necrovalley_active(duel):
				# c73414375: BOTH players MAY remove up to 3 monsters from their opponent's Graveyard. Each player is asked per card.
				var jar_flt := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx)
				var jar_step: Array = [null]
				jar_step[0] = func(pl: int, k: int) -> void:
					var next_pl := func() -> void:
						if pl == 0:
							(jar_step[0] as Callable).call(1, 0)
					var jar_gy: int = 1 - pl
					if k >= 3 or CustomDuelOps.choose_pile_card(duel, jar_gy, CustomDuelOps.LOC_GRAVE, jar_flt, true) < 0:
						next_pl.call()
						return
					var jar_yes := func() -> void:
						CustomDuelOps.pick_pile_then(duel, pl, jar_gy, CustomDuelOps.LOC_GRAVE, jar_flt, true, func(gi: int) -> void:
							CustomDuelOps.banish_from_pile(duel, jar_gy, CustomDuelOps.LOC_GRAVE, gi)
							CustomDuelOps.after_queue(duel, func() -> void: (jar_step[0] as Callable).call(pl, k + 1)))
					var jar_text: String = CustomDuelOps.lang_text("إزالة وحش من مقبرة الخصم؟", "¿Retirar un monstruo del Cementerio rival?", "Remove a monster from your opponent's Graveyard?")
					if not CustomDuelOps.ask_optional(duel, pl, jar_text, jar_yes, next_pl):
						# No screen (CPU/replay/headless): the old automatic behaviour, up to the remaining cards.
						var jar_ix: Array[int] = CustomDuelOps.matching_pile_indices(duel, jar_gy, CustomDuelOps.LOC_GRAVE, jar_flt)
						jar_ix.sort()
						jar_ix.reverse()
						for jar_k in mini(3 - k, jar_ix.size()):
							CustomDuelOps.banish_from_pile(duel, jar_gy, CustomDuelOps.LOC_GRAVE, jar_ix[jar_k])
						next_pl.call()
				(jar_step[0] as Callable).call(0, 0)
		3025: # Cyber Raider: Summoned -> destroy 1 Equip Card, or equip 1 Equip Card to this card
			var cr_links: Dictionary = CustomDuelOps.state(duel)["equip_links"]
			var cr_pred := func(_d, pl, zz, _idx): return zz >= 5 and zz < 10 and cr_links.has("%d:%d" % [pl, zz])
			var cr_pred_own := func(_d, pl, zz, _idx): return pl == p and zz >= 5 and zz < 10 and cr_links.has("%d:%d" % [pl, zz]) and not (int(cr_links["%d:%d" % [pl, zz]]["target_p"]) == p and int(cr_links["%d:%d" % [pl, zz]]["target_z"]) == z)
			var cr_destroy := func() -> void:
				CustomDuelOps.choose_zone_then(duel, p, cr_pred, true, true, func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"])))
			var cr_equip := func() -> void:
				CustomDuelOps.choose_zone_then(duel, p, cr_pred_own, true, true, func(pick) -> void:
					CustomDuelOps.link_equip(duel, int(pick["p"]), int(pick["z"]), p, z))
			var cr_has: bool = not CustomDuelOps.choose_zone(duel, p, cr_pred, true, true).is_empty()
			var cr_has_own: bool = not CustomDuelOps.choose_zone(duel, p, cr_pred_own, true, true).is_empty()
			var cr_texts: Array = [
				CustomDuelOps.lang_text("رايدر السايبر: دمّر بطاقة تجهيز؟", "Cyber Raider: ¿destruir 1 carta de Equipo?", "Cyber Raider: destroy 1 Equip Card?"),
				CustomDuelOps.lang_text("رايدر السايبر: جهّز بطاقة تجهيز بهذه البطاقة؟", "Cyber Raider: ¿equipar 1 carta de Equipo a esta carta?", "Cyber Raider: equip 1 Equip Card to this card?")]
			if cr_has and cr_has_own:
				CustomDuelOps.optional_one_of(duel, p, cr_texts, [cr_destroy, cr_equip], 0)
			elif cr_has:
				cr_destroy.call()
		3259: # Subterror Behemoth Phospheroglacier FLIP: send 1 card from the Deck to the GY
			# Clause 1 only. Clause 2 needs a hook on every flip-face-down, which no card here provides yet
			# - named gap - and NOT the same shape as 3256 clause 2, which is implemented at :2968 and is the model for what this needs. Clause 3 is the FLIP_DOWN_CYCLE_IDS entry below.
			if (kind == "flip_summon" or kind == "flipped") and CustomDuelOps.can_hopt(duel, p, 3259):
				CustomDuelOps.optional_effect(duel, p, 3259, func() -> void:
					CustomDuelOps.mark_hopt(duel, p, 3259)
					CustomDuelOps.mill(duel, p, 1, 1))
		3059: # Iron Blacksmith Kotetsu FLIP: add 1 Equip Spell from Deck
			if kind == "flip_summon" or kind == "flipped":
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.csub(d, idx) == 3, true, func(ei: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, ei))
		3062: # Guardian Elma: Summoned -> equip 1 Equip Spell from GY
			if not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_st_zone(duel, p) >= 0:
				# "You can target 1 appropriate Equip Spell Card in your Graveyard": the player chooses which one.
				var el_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.csub(d, idx) == 3
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, el_pred, true) >= 0:
					var el_z: int = z
					var el_run := func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, el_pred, true, func(gi: int) -> void:
							if gi < 0:
								return
							var eq_z = CustomDuelOps.set_st_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, true)
							if eq_z >= 5:
								CustomDuelOps.link_equip(duel, p, eq_z, p, el_z))
					CustomDuelOps.optional_effect(duel, p, 3062, el_run)
		3065: # Des Feral Imp FLIP: shuffle 1 from GY into Deck
			if (kind == "flip_summon" or kind == "flipped") and not CustomDuelOps.is_necrovalley_active(duel):
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(_d, _idx, _s): return true, true, func(gi: int) -> void:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, CustomDuelOps.LOC_DECK)
					CustomDuelOps.shuffle_deck(duel, p))
		3069: # Arsenal Summoner FLIP: add 1 Guardian card
			if kind == "flip_summon" or kind == "flipped":
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.GUARDIAN_IDS and CustomDuelOps.raw_id(d, idx) not in CustomDuelOps.ARSENAL_SUMMONER_EXCLUDED, true, func(gi: int) -> void:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, gi))
		3088: # Don Turtle: Normal/Flip Summon -> SS Don Turtles from hand
			if (kind == "normal" or kind == "tribute" or kind == "flip_summon") and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3088) >= 0:
				var dt_run := func() -> void:
					while CustomDuelOps.free_monster_zone(duel, p) >= 0:
						var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, 3088)
						if hi < 0:
							break
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p, true, false)
				CustomDuelOps.optional_effect(duel, p, 3088, dt_run)
		3614: # Hero Kid: "When this card is Special Summoned: You can Special Summon any number of
			# 'Hero Kid'(s) from your Deck." "ANY NUMBER" IS THE PLAYER'S NUMBER, so this asks once PER COPY and
			# summons at most one: the copy it summons is itself Special Summoned and raises this same hook, and
			# its own window is the next question. That is what makes the count the player's.
			# The loop that used to stand here summoned every remaining copy on ONE yes and never asked again
			# (measured 2026-12-13: two copies in the Deck, answers [1,0], four Hero Kids on the field and the
			# declared NO landing on a window that had nothing left to refuse). Gating that loop would not have
			# been enough either: the copies it summoned re-raise this hook, so the count was produced twice.
			if kind == "special":
				var hk_pred := func(d, idx, _s) -> bool: return CustomDuelOps.raw_id(d, idx) == 3614
				if CustomDuelOps.free_monster_zone(duel, p) >= 0 and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, hk_pred, true) >= 0:
					CustomDuelOps.optional_effect(duel, p, 3614, func() -> void:
						var hk_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, 3614)
						if hk_i >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, hk_i, p, true, false))
		3089: # Stealth Bird: Flip Summon -> 1000 dmg
			if kind == "flip_summon":
				CustomDuelOps.damage(duel, opp, 1000, false)
		3092: # Molten Zombie: SS from GY -> draw 1
			if kind == "special":
				var mz_loc: int = int(CustomDuelOps.state(duel).get("ss_src_loc", CustomDuelOps.LOC_GRAVE))
				CustomDuelOps.state(duel).erase("ss_src_loc")
				if mz_loc == CustomDuelOps.LOC_GRAVE:
					CustomDuelOps.draw(duel, p, 1)
		3097: # Granadora: Summoned -> +1000 LP
			CustomDuelOps.heal(duel, p, 1000)
		3098: # Crimson Ninja FLIP: destroy 1 Trap on field
			if kind == "flip_summon" or kind == "flipped":
				var pick_run827 := func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(d, _pl, zz, idx): return zz >= 5 and CustomDuelOps.is_trap(d, idx), false, true, pick_run827)
		3116: # Sacred Crane: SS -> draw 1
			if kind == "special":
				CustomDuelOps.draw(duel, p, 1)
		3123: # Insect Princess: Summon -> opp Insects ATK pos
			for zz in 5:
				var idx = CustomDuelOps.zone_idx(duel, opp, zz)
				if idx != 0 and CustomDuelOps.is_face_up(duel, opp, zz) and CustomDuelOps.monster_race(duel, idx) == 10:
					CustomDuelOps.change_position(duel, opp, zz, 0, -1)
		2991: # Maju Garzett: ATK = combined original ATK of the 2 Tributed monsters
			if kind == "normal" or kind == "tribute" or kind == "normal_summon":
				if not _garzett_fix_from_tributes(duel, p, z, 2991):
					CustomDuelOps.set_zflag_net(duel, p, z, "garrzett_pending", 2)
					CustomDuelOps.state(duel).get_or_add("garrzett_need", {})[str(CustomDuelOps.zone_idx(duel, p, z))] = 2
		3030: # Great Maju Garzett: ATK = 2x original ATK of the 1 Tributed monster
			if kind == "normal" or kind == "tribute" or kind == "normal_summon":
				if not _garzett_fix_from_tributes(duel, p, z, 3030):
					CustomDuelOps.set_zflag_net(duel, p, z, "garrzett_pending", 1)
					CustomDuelOps.state(duel).get_or_add("garrzett_need", {})[str(CustomDuelOps.zone_idx(duel, p, z))] = 1
		3128: # Chopman: Flip Summon -> equip 1 Equip Spell from GY
			if kind == "flip_summon" and not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_st_zone(duel, p) >= 0:
				# "you can equip 1 Equip Spell Card in your Graveyard to this card": optional, the player chooses which one.
				var ch_pred := func(d, idx, _s): return CustomDuelOps.is_spell(d, idx) and CustomDuelOps.csub(d, idx) == 3
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, ch_pred, true) >= 0:
					var ch_run := func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, ch_pred, true, func(gi: int) -> void:
							if gi < 0 or CustomDuelOps.free_st_zone(duel, p) < 0 or CustomDuelOps.zone_id(duel, p, z) != 3128:
								return
							var eq_z: int = CustomDuelOps.set_st_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, true)
							if eq_z >= 5:
								CustomDuelOps.link_equip(duel, p, eq_z, p, z))
					CustomDuelOps.optional_effect(duel, p, 3128, ch_run)


static func on_attack_declare(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> bool:
	atk_p &= 1
	def_p &= 1
	var cid = CustomDuelOps.zone_id(duel, atk_p, atk_z)
	if not can_attack(duel, atk_p, atk_z, cid):
		return false
	# Crystal Beast Amber Mammoth (3926): "When another face-up "Crystal Beast" monster you control is targeted for an
	# attack: You can make this card the attack target instead." "You can" makes it a choice, so it is asked. The redirect
	# is the register write the engine reads back on the next declaration pass - the same one patrician_redirect makes -
	# so the defender really changes and the battle that follows is fought against the Mammoth.
	if def_z >= 0 and def_z < 5 and not CustomDuelOps.is_skill_drain_active(duel):
		var mm_idx: int = CustomDuelOps.zone_idx(duel, def_p, def_z)
		if mm_idx != 0 and CustomDuelOps.is_face_up(duel, def_p, def_z) \
				and CustomDuelOps.raw_id(duel, mm_idx) in CustomDuelOps.CRYSTAL_BEAST_IDS:
			for mm_z in 5:
				if mm_z == def_z or not CustomDuelOps.is_face_up(duel, def_p, mm_z):
					continue
				if CustomDuelOps.zone_id(duel, def_p, mm_z) != 3926:
					continue
				if CustomDuelOps.can_hopt(duel, def_p, 3926):
					var mm_tz: int = mm_z
					CustomDuelOps.optional_effect(duel, def_p, 3926, func() -> void:
						var mm_v: int = duel.m.u32(0xa57840)
						duel.m.set_u32(0xa57840, (mm_v & ~(7 << 11)) | ((mm_tz & 7) << 11))
						var mm_bn: Dictionary = CustomDuelOps.state(duel).get("battle_now", {})
						if mm_bn.has("dz"):
							mm_bn["dz"] = mm_tz)
				break
	# Heroic Challenger - Spartan (3657): once per turn, when an opponent's monster declares an attack, this card
	# gains ATK equal to the original ATK of another face-up "Heroic" monster its controller controls, until the
	# end of the Battle Phase. Spartan is on the defending side.
	if def_z >= 0 and not CustomDuelOps.is_skill_drain_active(duel):
		var sp_z: int = -1
		for sp_sz in 5:
			if CustomDuelOps.is_face_up(duel, def_p, sp_sz) and CustomDuelOps.zone_id(duel, def_p, sp_sz) == 3657:
				sp_z = sp_sz
				break
		if sp_z >= 0 and CustomDuelOps.can_opt(duel, def_p, 3657, sp_z * 10 + 1):
			var sp_other: int = -1
			for sp_oz in 5:
				if sp_oz == sp_z or not CustomDuelOps.is_face_up(duel, def_p, sp_oz):
					continue
				var sp_oidx: int = CustomDuelOps.zone_idx(duel, def_p, sp_oz)
				if sp_oidx != 0 and CustomDuelOps.name_matches(duel, sp_oidx, "heroic"):
					sp_other = sp_oz
					break
			if sp_other >= 0:
				CustomDuelOps.mark_opt(duel, def_p, 3657, sp_z * 10 + 1)
				CustomDuelOps.add_battle_atk(duel, def_p, sp_z, CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, def_p, sp_other)))
	# Valkyrie Brunhilde (3906): "When an opponent's monster declares an attack: You can make this card lose exactly
	# 1000 DEF, and if you do, your "Valkyrie" monsters cannot be destroyed by battle this turn." The DEF is paid INSIDE
	# the optional body, so a "no" costs nothing; the gate is only that Brunhilde is face-up on the defending side and
	# can actually pay 1000 DEF. The protection is stamped as the TURN NUMBER in indest_battle, which
	# indest_battle_holds reads as "this turn only", so it expires by itself and needs no cleanup pass. It goes through
	# set_zflag_net because a RESOLUTION sets it, not the enforce pass (see the comment at the top of on_continuous_enforce).
	if not CustomDuelOps.is_skill_drain_active(duel):
		var bh_z: int = -1
		for bh_sz in 5:
			if CustomDuelOps.is_face_up(duel, def_p, bh_sz) and CustomDuelOps.zone_id(duel, def_p, bh_sz) == 3906:
				bh_z = bh_sz
				break
		if bh_z >= 0:
			# No "DEF >= 1000" gate: the card prints no such condition, and a monster whose DEF is already low must
			# still be offered the choice. What the rules add is the floor: DEF does not go below 0, so the loss is
			# clamped to what the card actually has instead of being refused.
			var bh_cost: int = min(1000, CustomDuelOps.eff_def(duel, def_p, bh_z))
			CustomDuelOps.optional_effect(duel, def_p, 3906, func() -> void:
				CustomDuelOps.add_stat_mod(duel, def_p, bh_z, 0, -bh_cost, false)
				var bh_t: int = CustomDuelOps.turn_number(duel)
				for bh_vz in 5:
					if CustomDuelOps.is_face_up(duel, def_p, bh_vz) and CustomDuelOps.name_matches(duel, CustomDuelOps.zone_idx(duel, def_p, bh_vz), "valkyrie"):
						CustomDuelOps.set_zflag_net(duel, def_p, bh_vz, "indest_battle", bh_t))
	if cid == 3641: # Destiny HERO - Celestial clause 1: "When this card declares an attack: You can target 1 face-up
		# Spell your opponent controls; destroy it, and if you do, inflict 500 damage to your opponent." The gate is
		# "is there a face-up Spell on their field", which is what makes the window open; which one is the pick. The
		# 500 is inside the destroy's own result, so a Spell that survives (a destruction that was refused) takes no
		# burn with it, which is the "and if you do" the text prints.
		var cel_can: bool = false
		for cel_z in range(5, 10):
			if CustomDuelOps.is_face_up(duel, def_p, cel_z) and (CustomDuelOps.is_spell(duel, CustomDuelOps.zone_idx(duel, def_p, cel_z)) \
					or CustomDuelOps.is_continuous_spell_in_st(duel, def_p, cel_z)):
				cel_can = true
				break
		if cel_can:
			var cel_pick := func(pk: Dictionary) -> void:
				if CustomDuelOps.destroy_zone(duel, int(pk["p"]), int(pk["z"])):
					CustomDuelOps.damage(duel, def_p, 500, false)
			var cel_run := func() -> void:
				CustomDuelOps.choose_zone_then(duel, atk_p, func(d, pl, zz, idx): return pl == def_p and zz >= 5 and zz < 10 and CustomDuelOps.is_face_up(d, pl, zz) and (CustomDuelOps.is_spell(d, idx) or CustomDuelOps.is_continuous_spell_in_st(d, pl, zz)), true, true, cel_pick)
			CustomDuelOps.optional_effect(duel, atk_p, 3641, cel_run)
	if cid == 2822 and CustomDuelOps.is_necrovalley_active(duel): # Gravekeeper's Assailant ("Necrovalley" on either side of the field)
		if not CustomDuelOps.choose_zone(duel, atk_p, func(d, pl, zz, _idx): return pl == def_p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true).is_empty():
			# El jugador elige el objetivo (voz 44513859): choose_zone_then abre la lista de
			# candidatos y solo cae al primero cuando no hay nada que preguntar.
			var ga_run := func() -> void:
				CustomDuelOps.choose_zone_then(duel, atk_p, func(d, pl, zz, _idx): return pl == def_p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true, func(pk: Dictionary) -> void:
					var cur_def: bool = not CustomDuelOps.is_atk_pos(duel, def_p, int(pk["z"]))
					CustomDuelOps.change_position(duel, def_p, int(pk["z"]), 0 if cur_def else 1, -1))
			CustomDuelOps.optional_effect(duel, atk_p, 2822, ga_run)
	# Elemental HERO Grandmerge (3215): "it cannot attack monsters with an equal or lower Level than it."
	if cid == 3215 and def_z >= 0:
		var gm_def: int = CustomDuelOps.zone_idx(duel, def_p, def_z)
		if gm_def != 0 and CustomDuelOps.monster_level(duel, gm_def) <= CustomDuelOps.monster_level(duel, CustomDuelOps.zone_idx(duel, atk_p, atk_z)):
			return false
	# Elemental HERO Core (3263): "Once per turn, when this card is targeted for an attack: You can make this
	# card's ATK become double its current ATK until the end of the Damage Step." The doubled value is pushed as a
	# Damage-Step-only mod and taken back in on_battle_end, the same shape Inferno (3202) uses.
	if def_z >= 0 and CustomDuelOps.zone_id(duel, def_p, def_z) == 3263 and CustomDuelOps.can_hopt(duel, def_p, 3263, 0) \
			and not CustomDuelOps.is_skill_drain_active(duel) and not bool(CustomDuelOps.zflags(duel, def_p, def_z).get("negated", false)):
		var core_cur: int = CustomDuelOps.eff_atk(duel, def_p, def_z)
		if core_cur > 0:
			CustomDuelOps.mark_hopt(duel, def_p, 3263, 0)
			CustomDuelOps.add_stat_mod(duel, def_p, def_z, core_cur, 0, true)
			CustomDuelOps.state(duel)["core_ds"] = "%d:%d" % [def_p, def_z]
	# Elemental HERO Sunrise (3182): "When an attack is declared involving another 'HERO' monster you control: You
	# can target 1 card on the field; destroy it." The attacker itself must not be Sunrise, and the HERO check is
	# on the attacking monster.
	var sr_src_z: int = -1
	for srz in 5:
		if srz != atk_z and CustomDuelOps.zone_idx(duel, atk_p, srz) != 0 and CustomDuelOps.is_face_up(duel, atk_p, srz) \
				and CustomDuelOps.zone_id(duel, atk_p, srz) == 3182 and not bool(CustomDuelOps.zflags(duel, atk_p, srz).get("negated", false)):
			sr_src_z = srz
			break
	if sr_src_z >= 0 and cid != 3182 and CustomDuelOps.is_hero_name(duel, CustomDuelOps.zone_idx(duel, atk_p, atk_z)) \
			and CustomDuelOps.can_hopt(duel, atk_p, 3182, 0) and not CustomDuelOps.is_skill_drain_active(duel):
		var sr_any := func(d, pl, zz, _idx) -> bool:
			return CustomDuelOps.zone_idx(d, pl, zz) != 0 and (zz >= 5 or CustomDuelOps.is_face_up(d, pl, zz))
		if not CustomDuelOps.choose_zone(duel, atk_p, sr_any, false, true).is_empty():
			CustomDuelOps.mark_hopt(duel, atk_p, 3182, 0)
			CustomDuelOps.choose_zone_then(duel, atk_p, sr_any, false, true, func(pk: Dictionary) -> void:
				CustomDuelOps.destroy_zone(duel, int(pk["p"]), int(pk["z"])))
	if def_z >= 0 and CustomDuelOps.zone_id(duel, def_p, def_z) in CustomLegendary.KNIGHTS:
		CustomLegendary.on_targeted_for_attack(duel, def_p, def_z, CustomDuelOps.zone_id(duel, def_p, def_z))
	if def_z >= 0 and CustomDuelOps.zone_id(duel, def_p, def_z) == 3157 and CustomDuelOps.is_face_up(duel, def_p, def_z) and _knospe_active(duel, def_p, def_z) and not CustomDuelOps.is_skill_drain_active(duel):
		return false # Elemental HERO Knospe cannot be targeted for an attack
	if (cid == 2813 or cid == 2966) and def_z >= 0 and not CustomDuelOps.is_face_up(duel, def_p, def_z) and not CustomDuelOps.is_atk_pos(duel, def_p, def_z):
		CustomDuelOps.destroy_zone(duel, def_p, def_z)
	if cid == 2811 and def_z >= 0 and not CustomDuelOps.is_face_up(duel, def_p, def_z):
		CustomDuelOps.set_stat_val(duel, atk_p, atk_z, 2400, -1, true)
	# Spirit of Yubel (3232): "When an opponent's monster declares an attack: You can Special Summon this card from
	# your hand." Once per turn (slot 1; the add-or-Set clause is slot 2). The card waits in the attacked player's
	# hand, so its owner is 1 - atk_p.
	var sy_p: int = 1 - atk_p
	if CustomDuelOps.can_hopt(duel, sy_p, 3232, 1) and not CustomDuelOps.is_skill_drain_active(duel) \
			and CustomDuelOps.find_pile_index_by_id(duel, sy_p, CustomDuelOps.LOC_HAND, 3232) >= 0 \
			and CustomDuelOps.free_monster_zone(duel, sy_p) >= 0:
		CustomDuelOps.ask_optional(duel, sy_p, CustomDuelOps.lang_text(
			"روح يوبيل: هل تريد استدعاءها استدعاء خاصا من يدك؟",
			"Espíritu de Yubel: ¿Invocarla por Procedimiento Especial desde tu mano?",
			"Spirit of Yubel: Special Summon this card from your hand?"),
			func() -> void:
				if not CustomDuelOps.can_hopt(duel, sy_p, 3232, 1):
					return
				CustomDuelOps.mark_hopt(duel, sy_p, 3232, 1)
				var sy_i: int = CustomDuelOps.find_pile_index_by_id(duel, sy_p, CustomDuelOps.LOC_HAND, 3232)
				if sy_i >= 0:
					CustomDuelOps.special_summon_from_pile(duel, sy_p, CustomDuelOps.LOC_HAND, sy_i, sy_p, true, false))
	# Elemental HERO Spirit of Neos (3212): "When an opponent's monster declares an attack: You can Special Summon this
	# card from your hand in Defense Position, and if you do, it cannot be destroyed by battle." Owner is 1 - atk_p, the
	# same shape as Spirit of Yubel above, plus the Defense Position and the battle-indestructible flag on the zone it
	# lands in. Once per turn, slot 2: the Main Phase ignition (custom_effects_monsters_2.gd:537) and the "if Special
	# Summoned" Deck search (:1139) are this card's other two effects and are separate once-per-turn entries.
	# MEASURED 2026-12-08 with a probe cell that is not in the corpus: the harness's attack_declare op now calls
	# CustomCardEffects.on_attack_declare, which reaches this layer, so a cell CAN fire a Monsters2 attack trigger.
	# p1 declares a direct attack with 2561, p0 holds 3212 and "answers": [1] accepts the prompt: yugi and kaiba put
	# 3212 on p0's field and the cell is green. joey stays red with the same probe and it is not settled whether that
	# is this branch or the probe's player space, since a Joey cell writes its expect in engine player space and its
	# declarations in adapter space.
	var sn_p: int = 1 - atk_p
	if CustomDuelOps.can_hopt(duel, sn_p, 3212, 2) and not CustomDuelOps.is_skill_drain_active(duel) \
			and CustomDuelOps.find_pile_index_by_id(duel, sn_p, CustomDuelOps.LOC_HAND, 3212) >= 0 \
			and CustomDuelOps.free_monster_zone(duel, sn_p) >= 0:
		CustomDuelOps.ask_optional(duel, sn_p, CustomDuelOps.lang_text(
			"بطل العناصر روح نيو: هل تريد استدعاءها استدعاء خاصا من يدك في وضع الدفاع؟",
			"Espíritu de Neos: ¿Invocarla por Procedimiento Especial desde tu mano en Posición de Defensa?",
			"Spirit of Neos: Special Summon this card from your hand in Defense Position?"),
			func() -> void:
				if not CustomDuelOps.can_hopt(duel, sn_p, 3212, 2):
					return
				CustomDuelOps.mark_hopt(duel, sn_p, 3212, 2)
				var sn_i: int = CustomDuelOps.find_pile_index_by_id(duel, sn_p, CustomDuelOps.LOC_HAND, 3212)
				if sn_i >= 0:
					var sn_z: int = CustomDuelOps.special_summon_from_pile(duel, sn_p, CustomDuelOps.LOC_HAND, sn_i, sn_p, true, true)
					if sn_z >= 0:
						# "and if you do, it cannot be destroyed by battle": the flag on_damage_calc and the destroy path read.
						CustomDuelOps.set_zflag_net(duel, sn_p, sn_z, "indest_battle", true))
	# Neo-Spacian Glow Moss (3240): "If this card attacks or is attacked: Your opponent draws 1 card and shows it, then,
	# based on its type apply this effect. Monster: End the Battle Phase of this turn. Spell: If this card is attacking,
	# you can change it to a direct attack instead. Trap: Change this card to Defense Position."
	# The trigger fires on either side of the battle, and the DRAW is not optional and sits behind no prompt: it happens
	# before the type is known. The card the type is read from is the TOP OF THE DECK, read BEFORE the draw: MEASURED
	# 2026-12-10, draw() does not put the card in the hand pile until a later frame, so a read of the hand after the call
	# found nothing while the after-state showed the hand grown by one. Each cell forces that top card, so the arm that
	# runs is the forced one and the read is measured rather than assumed. The Spell arm is a NAMED GAP: at declaration
	# the attack already names a target, and this tree has no retarget primitive, so "change it to a direct attack" cannot
	# be done from here without inventing a battle state the engine does not have. The Spell cell asserts the draw and
	# that neither other arm fired.
	if not CustomDuelOps.is_skill_drain_active(duel):
		for gm_p in [atk_p, def_p]:
			var gm_z: int = atk_z if gm_p == atk_p else def_z
			if gm_z < 0 or gm_z >= 5:
				continue
			if CustomDuelOps.zone_id(duel, gm_p, gm_z) != 3240:
				continue
			# "if this card attacks or is attacked" - it has to be a battle against a monster, so when Glow Moss is the
			# attacker there must be a defender in a monster zone; when it is the defender the attacker is that zone.
			if gm_p == atk_p and not (def_z >= 0 and def_z < 5 and CustomDuelOps.zone_idx(duel, def_p, def_z) != 0):
				continue
			var gm_opp: int = 1 - gm_p
			var gm_zc: int = gm_z
			# The card the type is read from is the TOP OF THE DECK, read BEFORE the draw. MEASURED 2026-12-10: draw()
			# here does not put the card in the hand pile until a later frame, so every read that looked at the hand
			# after the call found nothing - the last-entry read and the before/after difference read both came back
			# empty (DIAG drawn_idx=0 raw=0 while the after-state showed the hand at 6). The deck top is the card the
			# draw will take, and it is readable in the same frame.
			var gm_i: int = 0
			if CustomDuelOps.pile_count(duel, gm_opp, CustomDuelOps.LOC_DECK) > 0:
				gm_i = CustomDuelOps.pile_idx(duel, gm_opp, CustomDuelOps.LOC_DECK, 0)
			CustomDuelOps.draw(duel, gm_opp, 1)
			if gm_i == 0:
				continue
			if CustomDuelOps.is_monster(duel, gm_i):
				# MEASURED 2026-12-10: end_battle_phase alone returns TRUE (phase was BP) and the attack STILL resolves -
				# Glow Moss destroyed, 2000 to its controller. The phase change does not retract a battle the engine has
				# already committed; negate_attack is the primitive that releases the attacker (0x35) and closes the
				# battle (0x37), and the facility's own comment at custom_duel_ops.gd:2327 says the two belong together:
				# "after negate_attack the opponent can declare a second attack in the same Battle Phase". Ending the
				# Battle Phase is what makes the negation stick for the rest of the turn, so the arm issues both.
				CustomDuelOps.negate_attack(duel, gm_p, atk_p, atk_z)
				CustomDuelOps.end_battle_phase(duel, gm_p)
			elif CustomDuelOps.is_trap(duel, gm_i):
				CustomDuelOps.change_position(duel, gm_p, gm_zc, 1)

	# Favorite HERO Flame Wingman (3280): "When an attack is declared involving this card and a monster with 2200 or
	# more ATK: You can make this card gain 1000 ATK, then you can Special Summon 1 Level 4 or lower monster from your
	# hand in Defense Position." Two printed "you can"s, so both are choices: the +1000 is asked first and the Summon
	# second, inside the same optional body. The gain is PERMANENT (add_stat_mod until_ep=false) because the text
	# prints no duration, and the once-per-turn is the card's own ("You can only use each effect ... once per turn"),
	# spent inside the body so a "no" costs nothing. The 2200 is read as effective ATK at declaration, which is what
	# the declaration sees.
	# CLAUSE 1 ONLY. The card's second printed clause - "If a monster(s) was destroyed by battle this turn (Quick
	# Effect): You can Fusion Summon 1 Fusion Monster from your Extra Deck, using monsters from your hand or field" -
	# is NOT IMPLEMENTED. It needs a Quick Effect window in the opponent's turn and a Fusion Summon driven from a
	# battle-destruction record; neither is written here, so the clause does nothing at all rather than something
	# wrong. The card is not complete until that clause has code and a cell of its own.
	if not CustomDuelOps.is_skill_drain_active(duel):
		for fw_i in 2:
			var fw_p: int = atk_p if fw_i == 0 else def_p
			var fw_z: int = atk_z if fw_i == 0 else def_z
			var fw_op: int = def_p if fw_i == 0 else atk_p
			var fw_oz: int = def_z if fw_i == 0 else atk_z
			if fw_z < 0 or fw_z >= 5 or CustomDuelOps.zone_id(duel, fw_p, fw_z) != FAVORITE_HERO_FLAME_WINGMAN:
				continue
			if not CustomDuelOps.is_face_up(duel, fw_p, fw_z):
				continue
			if fw_oz < 0 or fw_oz >= 5 or CustomDuelOps.zone_idx(duel, fw_op, fw_oz) == 0:
				continue
			if CustomDuelOps.eff_atk(duel, fw_op, fw_oz) < 2200:
				continue
			if not CustomDuelOps.can_hopt(duel, fw_p, FAVORITE_HERO_FLAME_WINGMAN):
				continue
			var fw_self: int = fw_z
			CustomDuelOps.optional_effect(duel, fw_p, FAVORITE_HERO_FLAME_WINGMAN, func() -> void:
				CustomDuelOps.mark_hopt(duel, fw_p, FAVORITE_HERO_FLAME_WINGMAN)
				CustomDuelOps.add_stat_mod(duel, fw_p, fw_self, 1000, 0, false)
				var fw_hi: int = CustomDuelOps.choose_pile_card(duel, fw_p, CustomDuelOps.LOC_HAND, func(d, idx, _i): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_level(d, idx) <= 4, true)
				if fw_hi >= 0:
					CustomDuelOps.special_summon_from_pile(duel, fw_p, CustomDuelOps.LOC_HAND, fw_hi, fw_p, true, true))

	return true


static func on_damage_calc(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> void:
	atk_p &= 1
	def_p &= 1
	if def_z >= 0 and def_z < 5 and CustomDuelOps.zone_id(duel, atk_p, atk_z) == 4000:
		# Ccapac Apu: "If this card destroys an opponent's monster by battle: Inflict damage to your opponent equal to
		# the destroyed monster's original ATK." The destroyed card has left its zone by the time on_battle_end runs,
		# so its printed ATK is captured HERE, before the destruction, and read back there.
		var ca_idx: int = CustomDuelOps.zone_idx(duel, def_p, def_z)
		if ca_idx != 0:
			CustomDuelOps.set_pflag_net(duel, atk_p, "eb_ca_atk", CustomDuelOps.orig_stat(duel, ca_idx, false))
			CustomDuelOps.set_pflag_net(duel, atk_p, "eb_ca_z", def_z)
			CustomDuelOps.set_pflag_net(duel, atk_p, "eb_ca_turn", CustomDuelOps.turn_number(duel))
	CustomLegendary.on_damage_calc(duel, atk_p, atk_z, def_p, def_z)
	var acid = CustomDuelOps.zone_id(duel, atk_p, atk_z)
	var dcid = CustomDuelOps.zone_id(duel, def_p, def_z) if def_z >= 0 else 0
	# Valkyrie Zweite clause 2: "After damage calculation, if this card battled: You can target 1 Continuous Spell
	# in your GY; add it to your hand. You can only use each effect of 'Valkyrie Zweite' once per turn." The hook is
	# on_damage_calc, not on_battle_end: it fires once per battle whatever the damage was, and both ids are still in
	# their zones here, so a Zweite that loses the battle still has its identity. That is not the literal paper
	# timing and it is written down as such. Slot 1 is this clause; slot 0 is the summon trigger.
	for zw2_p in [atk_p, def_p]:
		var zw2_z: int = atk_z if zw2_p == atk_p else def_z
		if zw2_z < 0 or zw2_z >= 5 or CustomDuelOps.zone_id(duel, zw2_p, zw2_z) != 3907:
			continue
		if not CustomDuelOps.can_hopt(duel, zw2_p, 3907, 1):
			continue
		var zw2_any := false
		for zw2_i in CustomDuelOps.pile_count(duel, zw2_p, CustomDuelOps.LOC_GRAVE):
			if _is_continuous_spell_row(duel, CustomDuelOps.pile_idx(duel, zw2_p, CustomDuelOps.LOC_GRAVE, zw2_i)):
				zw2_any = true
				break
		if zw2_any:
			var zw2_owner: int = zw2_p
			CustomDuelOps.optional_effect(duel, zw2_owner, 3907, func() -> void:
				CustomDuelOps.choose_pile_then(duel, zw2_owner, CustomDuelOps.LOC_GRAVE, func(d, idx, _i) -> bool: return _is_continuous_spell_row(d, idx), true, func(pi: int) -> void:
					if pi < 0:
						return
					CustomDuelOps.mark_hopt(duel, zw2_owner, 3907, 1)
					CustomDuelOps.add_from_pile_to_hand(duel, zw2_owner, CustomDuelOps.LOC_GRAVE, pi)))
	if acid == 3034 and def_z >= 0: # Mirage Knight
		CustomDuelOps.add_battle_atk(duel, atk_p, atk_z, CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, def_p, def_z)))
	if dcid == 3034:
		CustomDuelOps.add_battle_atk(duel, def_p, def_z, CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, atk_p, atk_z)))
	# Elemental HERO Inferno (3202): if it battles a WATER monster it gains 1000 ATK during the Damage Step only,
	# whichever side it is on. WATER is 3 in the attribute field (see the A Legendary Ocean note in custom_duel_ops).
	if acid == 3202 and def_z >= 0 and CustomDuelOps.monster_attr(duel, CustomDuelOps.zone_idx(duel, def_p, def_z)) == 3:
		CustomDuelOps.add_stat_mod(duel, atk_p, atk_z, 1000, 0, true)
		CustomDuelOps.state(duel)["inferno_ds"] = "%d:%d" % [atk_p, atk_z]
	if dcid == 3202 and CustomDuelOps.monster_attr(duel, CustomDuelOps.zone_idx(duel, atk_p, atk_z)) == 3:
		CustomDuelOps.add_stat_mod(duel, def_p, def_z, 1000, 0, true)
		CustomDuelOps.state(duel)["inferno_ds"] = "%d:%d" % [def_p, def_z]
	# Crystal Beast Topaz Tiger (3929): "If this card attacks an opponent's monster, it gains 400 ATK during the Damage
	# Step only." It is the ATTACKER only - a Tiger that is attacked does not gain it, so this is the acid branch alone
	# and there is no mirror of it, unlike Inferno above. The 400 is taken back in on_battle_end by the same mechanism.
	if acid == 3929 and def_z >= 0 and not CustomDuelOps.is_skill_drain_active(duel):
		CustomDuelOps.add_stat_mod(duel, atk_p, atk_z, 400, 0, true)
		CustomDuelOps.state(duel)["tiger_ds"] = "%d:%d" % [atk_p, atk_z]
	# Neo-Spacian Grand Mole (3244): "At the start of the Damage Step, if this card battles an opponent's monster: You
	# can return both the opponent's monster and this card to the hand." on_damage_calc is the earliest battle hook
	# this tree has and both cards are still in their zones here, so both can be returned and the battle then has
	# nothing left to calculate. That is not the literal start of the Damage Step; it is the hook that exists, and it
	# is written down rather than assumed. Whichever side Grand Mole is on, the OTHER zone is the one it battles.
	for gm_p in [atk_p, def_p]:
		var gm_z: int = atk_z if gm_p == atk_p else def_z
		var gm_oz: int = def_z if gm_p == atk_p else atk_z
		if gm_z < 0 or gm_z >= 5 or gm_oz < 0 or gm_oz >= 5:
			continue
		if CustomDuelOps.zone_id(duel, gm_p, gm_z) != 3244:
			continue
		if CustomDuelOps.zone_idx(duel, 1 - gm_p, gm_oz) == 0:
			continue
		var gm_owner: int = gm_p
		var gm_sz: int = gm_z
		var gm_tz: int = gm_oz
		CustomDuelOps.optional_effect(duel, gm_owner, 3244, func() -> void:
			# Both bounces are unconditional once the player says yes: the card returns both monsters, not one.
			CustomDuelOps.bounce_zone(duel, gm_owner, gm_sz)
			CustomDuelOps.bounce_zone(duel, 1 - gm_owner, gm_tz))
	if dcid == 2983 and CustomDuelOps.turn_player(duel) == atk_p: # Cat's Ear Tribe
		CustomDuelOps.add_battle_atk(duel, atk_p, atk_z, 200 - CustomDuelOps.eff_atk(duel, atk_p, atk_z))
	if dcid == 2987 and CustomDuelOps.is_atk_pos(duel, def_p, def_z): # Reflect Bounder
		CustomDuelOps.damage(duel, atk_p, CustomDuelOps.eff_atk(duel, atk_p, atk_z), false)
		CustomDuelOps.set_zflag_net(duel, def_p, def_z, "reflect_bounder_pop", true)
	if acid == 3036 and def_z >= 0: # Different Dimension Dragon: cannot be destroyed by battle with <=1900 ATK monster
		CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "indest_battle", CustomDuelOps.eff_atk(duel, def_p, def_z) <= 1900)
	if dcid == 3036:
		CustomDuelOps.set_zflag_net(duel, def_p, def_z, "indest_battle", CustomDuelOps.eff_atk(duel, atk_p, atk_z) <= 1900)
	if acid == 3038 and def_z >= 0: # Kaiser Glider: cannot be destroyed by battle with a monster that has the same ATK
		CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "indest_battle", CustomDuelOps.eff_atk(duel, def_p, def_z) == CustomDuelOps.eff_atk(duel, atk_p, atk_z))
	if dcid == 3038:
		CustomDuelOps.set_zflag_net(duel, def_p, def_z, "indest_battle", CustomDuelOps.eff_atk(duel, atk_p, atk_z) == CustomDuelOps.eff_atk(duel, def_p, def_z))


## Heroic Challenger - Thousand Blades (3708) clause 2 hangs here, on the single announcement of damage taken
## (CustomCardEffects.on_damage_taken). Its own gap note said the tree had battle damage and effect damage but no
## single hook for "you took damage"; this is that hook's reader side. The hook covers custom effect damage and both
## battle routes, and NOT the 39 native LP subtractions in the ports, so this clause does not fire on those yet.
static func on_damage_taken(duel, p: int, amount: int, _is_battle: bool) -> void:
	if amount <= 0 or CustomDuelOps.net_remote_owner(duel, p) or CustomDuelOps.is_skill_drain_active(duel):
		return
	# "When you take damage while this card is in your Graveyard: You can Special Summon this card in Attack
	# Position. You can only use this effect of 'Heroic Challenger - Thousand Blades' once per turn." Once per
	# TURN, and its own slot: the field ignition above is slot 0 on this card, this is slot 1.
	if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3708) >= 0 \
			and CustomDuelOps.can_hopt(duel, p, 3708, 1) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
		CustomDuelOps.optional_effect(duel, p, 3708, func() -> void:
			var tb_gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3708)
			if tb_gi < 0:
				return
			CustomDuelOps.mark_hopt(duel, p, 3708, 1)
			# "in Attack Position" is the printed position: face up, not defense.
			CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, tb_gi, p, true, false))


static func on_battle_damage(duel, dmg_p: int, dmg_z: int, opp_p: int, amount: int, is_direct: bool) -> void:
	if amount <= 0:
		return
	var cid = CustomDuelOps.zone_id(duel, dmg_p, dmg_z)
	var t = CustomDuelOps.turn_number(duel)
	match cid:
		3229: # Heroic Challenger - Assault Halberd: "When this card inflicts battle damage to your opponent: You can
			# add 1 "Heroic" card from your Deck to your hand." Any Heroic card, monster or Spell/Trap, so the predicate is
			# the printed name; the pick is the player's through the list window.
			if not CustomDuelOps.is_skill_drain_active(duel):
				var ah_pred := func(d, idx, _s) -> bool: return CustomDuelOps.name_matches(d, idx, "heroic")
				if CustomDuelOps.choose_pile_card(duel, dmg_p, CustomDuelOps.LOC_DECK, ah_pred, true) >= 0:
					CustomDuelOps.optional_effect(duel, dmg_p, 3229, func() -> void:
						CustomDuelOps.choose_pile_then(duel, dmg_p, CustomDuelOps.LOC_DECK, ah_pred, true, func(ah_i: int) -> void:
							if ah_i >= 0:
								CustomDuelOps.add_from_pile_to_hand(duel, dmg_p, CustomDuelOps.LOC_DECK, ah_i)
								CustomDuelOps.shuffle_deck(duel, dmg_p)))
		3270: # Elemental HERO Ice Edge: direct-attack battle damage -> destroy 1 Set card in the opponent's S/T zone
			if is_direct and not CustomDuelOps.is_skill_drain_active(duel):
				var ie_flt := func(d, pl, zz, idx) -> bool:
					return pl == (opp_p & 1) and zz >= 5 and zz <= 9 and idx != 0 and not CustomDuelOps.is_face_up(d, pl, zz)
				# "destroy 1 Set card": WHICH Set card is the player's choice. One question, not two: the list of Set
				# cards IS the effect's question, and its Cancel is the printed "you can" decline. Asking it directly
				# (not inside an Activate? callback) is what lets the window open instead of falling through to the
				# scored first-Set-card pick, which used to fire with a human sitting in front of the screen.
				if not CustomDuelOps.choose_zone(duel, dmg_p, ie_flt, true, true).is_empty():
					var ie_q: String = CustomDuelOps.lang_text("إيس إيدج: أي بطاقة مقلوبة ستُدمَّر؟", "Ice Edge: ¿qué carta boca abajo destruir?", "Ice Edge: which Set card do you destroy?")
					CustomDuelOps.choose_zone_then(duel, dmg_p, ie_flt, true, true, func(ie_pick: Dictionary) -> void:
						if not ie_pick.is_empty():
							CustomDuelOps.destroy_zone(duel, int(ie_pick["p"]), int(ie_pick["z"])), ie_q, true)
		3272: # Elemental HERO Poison Rose: each time it inflicts Battle Damage, +200 ATK / -200 DEF
			if not CustomDuelOps.is_skill_drain_active(duel):
				CustomDuelOps.add_stat_mod(duel, dmg_p, dmg_z, 200, -200, false)
		3201: # Elemental HERO Voltic: battle damage -> Special Summon 1 banished "Elemental HERO" monster
			if not CustomDuelOps.is_skill_drain_active(duel):
				var vl_flt := func(d, idx, _s) -> bool: return CustomDuelOps.name_matches(d, idx, "elemental hero")
				if CustomDuelOps.choose_pile_card(duel, dmg_p, CustomDuelOps.LOC_BANISH, vl_flt, true) >= 0 and CustomDuelOps.free_monster_zone(duel, dmg_p) >= 0:
					CustomDuelOps.optional_effect(duel, dmg_p, 3201, func() -> void:
						# The banished monster is the player's choice, so it is asked, not scored. choose_pile_then asks and
						# falls back to the scored pick only when there is no local player to ask (the remote/CPU path).
						CustomDuelOps.choose_pile_then(duel, dmg_p, CustomDuelOps.LOC_BANISH, vl_flt, true, func(vl_i: int) -> void:
							CustomDuelOps.special_summon_from_pile(duel, dmg_p, CustomDuelOps.LOC_BANISH, vl_i, dmg_p, true, false)))
		3157: # Elemental HERO Knospe: +100 ATK / -100 DEF each time it inflicts Battle Damage
			if not CustomDuelOps.is_skill_drain_active(duel):
				CustomDuelOps.add_stat_mod(duel, dmg_p, dmg_z, 100, -100, false)
		2836: # Dark Scorpion Burglars: opp sends 1 Spell from Deck to GY
			var si = CustomDuelOps.choose_pile_card(duel, opp_p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return CustomDuelOps.is_spell(d, idx), false)
			if si >= 0:
				CustomDuelOps.send_from_deck_to_gy(duel, opp_p, si)
		2861: # Mucus Yolk: next Standby +1000 ATK
			# Turn numbers count every turn of both players: the controller's next Standby Phase is t + 2 on its own turn.
			CustomDuelOps.schedule_delayed(duel, t + (2 if CustomDuelOps.turn_player(duel) == (dmg_p & 1) else 1), CustomDuelOps.PHASE_SP, dmg_p, 2861, "mucus_boost", {"z": dmg_z})
		2881: # Reaper on the Nightmare: direct -> discard 1 random
			if is_direct:
				CustomDuelOps.discard_random(duel, opp_p, 1)
		2894: # Cliff the Trap Remover
			var cl_can := not CustomDuelOps.choose_zone(duel, dmg_p, func(_d, _pl, zz, _idx): return zz >= 5, true, true).is_empty()
			var cl_a := func() -> void:
				CustomDuelOps.choose_zone_then(duel, dmg_p, func(_d, _pl, zz, _idx): return zz >= 5, true, true, func(pk: Dictionary) -> void:
					CustomDuelOps.destroy_zone(duel, int(pk["p"]), int(pk["z"])), "", true)
			var cl_b := func() -> void:
				CustomDuelOps.mill(duel, opp_p, 2, 1)
			var cl_texts: Array = [
				CustomDuelOps.lang_text("هل تريد تدمير بطاقة سحر/فخ على الملعب؟", "¿Destruir 1 carta de Magia/Trampa del campo?", "Destroy 1 Spell/Trap Card on the field?"),
				CustomDuelOps.lang_text("هل تريد إرسال أول بطاقتين من مجموعة الخصم إلى المقبرة؟", "¿Enviar las 2 cartas de arriba del Deck del rival al Cementerio?", "Send the top 2 cards of your opponent's Deck to the Graveyard?")]
			if not cl_can:
				CustomDuelOps.optional_text(duel, dmg_p, str(cl_texts[1]), cl_b)
			else:
				CustomDuelOps.optional_one_of(duel, dmg_p, cl_texts, [cl_a, cl_b], 0)
		2905: # Decayed Commander: direct -> discard 1 random
			if is_direct:
				CustomDuelOps.discard_random(duel, opp_p, 1)
		2906: # Great Phantom Thief: discard matching card in hand
			var gp_cb := func(decl: int) -> void:
				var gp_n: int = CustomDuelOps.pile_count(duel, opp_p, CustomDuelOps.LOC_HAND)
				if gp_n <= 0:
					return
				# Sin eleccion (CPU, red, cerrar la pantalla): se "declara" el nombre de la primera carta.
				var gp_id: int = decl if decl >= 0 else CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, opp_p, CustomDuelOps.LOC_HAND, 0))
				for gp_i in range(gp_n - 1, -1, -1):
					if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, opp_p, CustomDuelOps.LOC_HAND, gp_i)) == gp_id:
						CustomDuelOps.discard_hand_slot(duel, opp_p, gp_i, 1)
			if not CustomDuelOps.ask_declare(duel, dmg_p, CustomDuelOps.lang_text("لص الطيف العظيم: أعلن اسم بطاقة", "Gran Ladrón Fantasma: declara el nombre de una carta", "Great Phantom Thief: declare a card name"), "name", gp_cb):
				gp_cb.call(-1)
		3027: # Mefist: discard 1 random
			CustomDuelOps.discard_random(duel, opp_p, 1)
		3032: # Dark Scorpion - Gorg the Strong
			var gg_pick := CustomDuelOps.choose_zone(duel, dmg_p, func(_d, pl, zz, _idx): return pl == opp_p and zz < 5, true, true)
			var gg_a := func() -> void:
				var pk := CustomDuelOps.choose_zone(duel, dmg_p, func(_d, pl, zz, _idx): return pl == opp_p and zz < 5, true, true)
				if not pk.is_empty():
					CustomDuelOps.spin_zone(duel, opp_p, int(pk["z"]), false)
			var gg_b := func() -> void:
				CustomDuelOps.mill(duel, opp_p, 1, 1)
			var gg_texts: Array = [
				CustomDuelOps.lang_text("هل تريد إعادة وحش من الخصم إلى أعلى المجموعة؟", "¿Devolver 1 monstruo del rival al tope del Deck?", "Return 1 monster your opponent controls to the top of the Deck?"),
				CustomDuelOps.lang_text("هل تريد إرسال أول بطاقة من مجموعة الخصم إلى المقبرة؟", "¿Enviar la carta de arriba del Deck del rival al Cementerio?", "Send the top card of your opponent's Deck to the Graveyard?")]
			if gg_pick.is_empty():
				CustomDuelOps.optional_text(duel, dmg_p, str(gg_texts[1]), gg_b)
			else:
				CustomDuelOps.optional_one_of(duel, dmg_p, gg_texts, [gg_a, gg_b], 0)
		3049: # Dark Scorpion - Chick the Yellow
			var dsc_pred := func(_d, _pl, zz, _idx): return zz < 10
			var dsc_top_nm: String = ""
			if CustomDuelOps.pile_count(duel, opp_p, CustomDuelOps.LOC_DECK) > 0:
				dsc_top_nm = CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, opp_p, CustomDuelOps.LOC_DECK, 0)))
			var dsc_a := func() -> void:
				CustomDuelOps.choose_zone_then(duel, dmg_p, dsc_pred, true, true, func(pk: Dictionary) -> void:
					CustomDuelOps.bounce_zone(duel, int(pk["p"]), int(pk["z"])), "", true)
			var dsc_b := func() -> void:
				var dn: int = CustomDuelOps.pile_count(duel, opp_p, CustomDuelOps.LOC_DECK)
				if dn > 0:
					var top_i: int = 0 # top of the Deck is index 0
					# "Look at the top card": el jugador tiene que ver de que carta decide, asi que el nombre
					# va en las dos preguntas. dsc_top_nm ya se calculo arriba.
					var keep := func() -> void:
						pass
					var to_bottom := func() -> void:
						CustomDuelOps.move_pile_card(duel, opp_p, CustomDuelOps.LOC_DECK, top_i, opp_p, CustomDuelOps.LOC_DECK, true)
					CustomDuelOps.optional_one_of(duel, dmg_p, [
						CustomDuelOps.lang_text("البطاقة العليا: %s — اتركها في الأعلى؟" % dsc_top_nm, "Carta de arriba: %s — ¿dejarla arriba?" % dsc_top_nm, "Top card: %s — leave it on top?" % dsc_top_nm),
						CustomDuelOps.lang_text("ضع %s في الأسفل؟" % dsc_top_nm, "¿Poner %s abajo?" % dsc_top_nm, "Put %s on the bottom?" % dsc_top_nm)], [keep, to_bottom], 0)
			var dsc_texts: Array = [
				CustomDuelOps.lang_text("هل تريد إعادة بطاقة من الملعب إلى اليد؟", "¿Devolver 1 carta del campo a la mano?", "Return 1 card on the field to the hand?"),
				CustomDuelOps.lang_text("هل تريد النظر إلى أول بطاقة من مجموعة الخصم؟ (%s)" % dsc_top_nm, "¿Mirar la carta de arriba del Deck rival? (%s)" % dsc_top_nm, "Look at the top card of your opponent's Deck? (%s)" % dsc_top_nm)]
			if CustomDuelOps.choose_zone(duel, dmg_p, dsc_pred, true, true).is_empty():
				CustomDuelOps.optional_text(duel, dmg_p, str(dsc_texts[1]), dsc_b)
			else:
				CustomDuelOps.optional_one_of(duel, dmg_p, dsc_texts, [dsc_a, dsc_b], 0)
		3061: # Dark Scorpion - Meanae the Thorn
			var dm_pred := func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.DARK_SCORPION_IDS
			var dm_deck := func() -> void:
				CustomDuelOps.choose_pile_then(duel, dmg_p, CustomDuelOps.LOC_DECK, dm_pred, true, func(di: int) -> void:
					if di >= 0:
						CustomDuelOps.add_from_pile_to_hand(duel, dmg_p, CustomDuelOps.LOC_DECK, di))
			var dm_gy := func() -> void:
				CustomDuelOps.choose_pile_then(duel, dmg_p, CustomDuelOps.LOC_GRAVE, dm_pred, true, func(gi2: int) -> void:
					if gi2 >= 0:
						CustomDuelOps.add_from_pile_to_hand(duel, dmg_p, CustomDuelOps.LOC_GRAVE, gi2))
			var dm_has_deck: bool = CustomDuelOps.choose_pile_card(duel, dmg_p, CustomDuelOps.LOC_DECK, dm_pred, true) >= 0
			var dm_has_gy: bool = CustomDuelOps.choose_pile_card(duel, dmg_p, CustomDuelOps.LOC_GRAVE, dm_pred, true) >= 0 and not CustomDuelOps.is_necrovalley_active(duel)
			var dm_texts: Array = [
				CustomDuelOps.lang_text("هل تريد إضافة «عقرب مظلم» من المجموعة إلى اليد؟", "¿Añadir 1 \"Dark Scorpion\" del Deck a la mano?", "Add 1 \"Dark Scorpion\" from your Deck to your hand?"),
				CustomDuelOps.lang_text("هل تريد إضافة «عقرب مظلم» من المقبرة إلى اليد؟", "¿Añadir 1 \"Dark Scorpion\" del Cementerio a la mano?", "Add 1 \"Dark Scorpion\" from your Graveyard to your hand?")]
			if dm_has_deck and dm_has_gy:
				CustomDuelOps.optional_one_of(duel, dmg_p, dm_texts, [dm_deck, dm_gy], 0)
			elif dm_has_deck:
				CustomDuelOps.optional_effect(duel, dmg_p, 3061, dm_deck)
			elif dm_has_gy:
				CustomDuelOps.optional_effect(duel, dmg_p, 3061, dm_gy)


## Winged Sage Falcos (2883): "You can place that monster on top of their Deck." Called from the battle hook when
## the destroyed card is already in the GY, and from on_continuous_enforce once a deferred offer's card arrives.
static func _falcos_offer(duel, atk_p: int, def_p: int, dcid: int) -> void:
	var fa_run := func() -> void:
		var gi: int = CustomDuelOps.find_pile_index_by_id(duel, def_p, CustomDuelOps.LOC_GRAVE, dcid)
		if gi >= 0:
			CustomDuelOps.move_pile_card(duel, def_p, CustomDuelOps.LOC_GRAVE, gi, def_p, CustomDuelOps.LOC_DECK)
	CustomDuelOps.optional_effect(duel, atk_p, 2883, fa_run)


static func _jackal_offer(duel, atk_p: int, def_p: int, dcid: int) -> void:
	var jk_run := func() -> void:
		var gi: int = CustomDuelOps.find_pile_index_by_id(duel, def_p, CustomDuelOps.LOC_GRAVE, dcid)
		if gi >= 0:
			CustomDuelOps.move_pile_card(duel, def_p, CustomDuelOps.LOC_GRAVE, gi, def_p, CustomDuelOps.LOC_DECK)
	CustomDuelOps.optional_effect(duel, atk_p, 2889, jk_run)


## Yubel - The Loving Defender Forever (3233): "At the end of the Damage Step, if this card battled an opponent's
## monster: Inflict damage to your opponent equal to that opponent's monster's ATK, and if you do, banish that monster."
## Both seats are checked because the card can attack or be attacked, and it only acts while the opponent's monster is
## still on the field: if that monster was destroyed by the battle there is nothing to banish.
static func _loving_ds_end(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> void:
	if CustomDuelOps.is_skill_drain_active(duel):
		return
	for pr in [[atk_p, atk_z, def_p, def_z], [def_p, def_z, atk_p, atk_z]]:
		var mp: int = int(pr[0]) & 1
		var mz: int = int(pr[1])
		var fp: int = int(pr[2]) & 1
		var fz: int = int(pr[3])
		if mz < 0 or mz > 4 or fz < 0 or fz > 4 or mp == fp:
			continue
		if CustomDuelOps.zone_id(duel, mp, mz) != 3233 or not CustomDuelOps.is_face_up(duel, mp, mz):
			continue
		if CustomDuelOps.zone_idx(duel, fp, fz) == 0:
			continue
		var amt: int = CustomDuelOps.eff_atk(duel, fp, fz)
		if amt <= 0:
			continue
		CustomDuelOps.damage(duel, fp, amt)
		CustomDuelOps.banish_zone(duel, fp, fz)
		return


static func on_battle_end(duel, atk_p: int, atk_z: int, def_p: int, def_z: int, atk_destroyed: bool, def_destroyed: bool) -> void:
	_loving_ds_end(duel, atk_p, atk_z, def_p, def_z)
	if def_destroyed and not atk_destroyed and CustomDuelOps.zone_id(duel, atk_p & 1, atk_z) == 4000:
		# Ccapac Apu's burn, from the number on_damage_calc captured before the monster left the field.
		var ca_pf: Dictionary = CustomDuelOps.pflags(duel, atk_p & 1)
		if int(ca_pf.get("eb_ca_turn", -1)) == CustomDuelOps.turn_number(duel) and int(ca_pf.get("eb_ca_z", -1)) == def_z:
			CustomDuelOps.effect_damage_to(duel, def_p & 1, int(ca_pf.get("eb_ca_atk", 0)))
	# Neos Wiseman (3296): "At the end of the Damage Step, if this card battled an opponent's monster: Inflict damage
	# to your opponent equal to the ATK of the monster it battled, and you gain Life Points equal to that monster's
	# DEF." The battled monster may already be in the GY by the time this runs, so both stats come from the battle
	# record the engine filled at damage calculation, not from the zone.
	# The side that was destroyed is already out of its zone, so its card index comes from battle_rec; a side still on
	# the field is read from its zone, which is what lets the hook be driven directly (battle_end) as well as by a real
	# battle.
	var nw_rec: Dictionary = CustomDuelOps.state(duel).get("battle_rec", {})
	var nw_a: int = 0
	var nw_d: int = 0
	if atk_z >= 0 and atk_z < 5:
		nw_a = CustomDuelOps.zone_idx(duel, atk_p & 1, atk_z)
	if def_z >= 0 and def_z < 5:
		nw_d = CustomDuelOps.zone_idx(duel, def_p & 1, def_z)
	if nw_a == 0:
		nw_a = int(nw_rec.get("atk_idx", 0))
	if nw_d == 0:
		nw_d = int(nw_rec.get("def_idx", 0))
	if nw_a != 0 and nw_d != 0:
		if CustomDuelOps.raw_id(duel, nw_a) == 3296:
			_wiseman_burn(duel, atk_p & 1, nw_d)
		elif CustomDuelOps.raw_id(duel, nw_d) == 3296:
			_wiseman_burn(duel, def_p & 1, nw_a)
	if not CustomDuelOps.is_skill_drain_active(duel):
		# Elemental HERO Neo Bubbleman (3206): "Destroy an opponent's monster that battles this card at the end of the
		# Damage Step." The monster it battled is the opponent's; if the battle already destroyed it, it is out of its
		# zone and the helper no-ops, so this hook is safe to drive directly (battle_end) and in a real battle.
		if nw_a != 0 and CustomDuelOps.raw_id(duel, nw_a) == 3206:
			_nb_destroy_battled(duel, def_p & 1, def_z)
		elif nw_d != 0 and CustomDuelOps.raw_id(duel, nw_d) == 3206:
			_nb_destroy_battled(duel, atk_p & 1, atk_z)
	# Elemental HERO Inferno (3202): its 1000 is Damage Step only, so the entry add_stat_mod pushed is taken back
	# here rather than living to the End Phase. temp_atk/temp_def hold [delta, turn] pairs, newest last.
	var ids_st: Dictionary = CustomDuelOps.state(duel)
	var ids_k: String = str(ids_st.get("inferno_ds", ""))
	if ids_k != "":
		ids_st.erase("inferno_ds")
		for ids_pile in ["temp_atk", "temp_def"]:
			var ids_all: Dictionary = ids_st.get(ids_pile, {})
			var ids_arr: Array = ids_all.get(ids_k, [])
			if not ids_arr.is_empty():
				ids_arr.pop_back()
	# Crystal Beast Topaz Tiger (3929): its 400 is Damage Step only, taken back here exactly like Inferno's 1000.
	var tig_st: Dictionary = CustomDuelOps.state(duel)
	var tig_k: String = str(tig_st.get("tiger_ds", ""))
	if tig_k != "":
		tig_st.erase("tiger_ds")
		for tig_pile in ["temp_atk", "temp_def"]:
			var tig_all: Dictionary = tig_st.get(tig_pile, {})
			var tig_arr: Array = tig_all.get(tig_k, [])
			if not tig_arr.is_empty():
				tig_arr.pop_back()
	var acid = CustomDuelOps.zone_id(duel, atk_p, atk_z)
	var dcid = CustomDuelOps.zone_id(duel, def_p, def_z) if def_z >= 0 else 0
	if acid == 3184 and not CustomDuelOps.is_skill_drain_active(duel):
		# Elemental HERO Darkbright: "If this card attacks, change it to Defense Position at the end of the
		# Damage Step." This hook is the end of the battle, which is where the engine offers it.
		CustomDuelOps.change_position(duel, atk_p, atk_z, 1, 1)
	# Kelbek (3039) / Hyper Hammerhead (3087): the bounce does not depend on the defender surviving, but
	# the engine has already cleared a destroyed defender's zone, so dcid reads 0. Recover the destroyed
	# defender's id from the battle record (set just before this hook) for that branch only.
	var dcid_rec: int = dcid
	if dcid == 0 and def_z >= 0 and def_destroyed:
		var br_rec: Dictionary = CustomDuelOps.state(duel).get("battle_rec", {})
		if int(br_rec.get("def_idx", 0)) != 0:
			dcid_rec = CustomDuelOps.raw_id(duel, int(br_rec["def_idx"]))
	# Elemental HERO Core (3263): take back the Damage-Step-only doubling pushed at attack declare.
	var core_k: String = str(CustomDuelOps.state(duel).get("core_ds", ""))
	if core_k != "":
		CustomDuelOps.state(duel).erase("core_ds")
		for core_pile in ["temp_atk", "temp_def"]:
			var core_all: Dictionary = CustomDuelOps.state(duel).get(core_pile, {})
			var core_arr: Array = core_all.get(core_k, [])
			if not core_arr.is_empty():
				core_arr.pop_back()
	# Elemental HERO Core: "At the end of the Battle Phase, if this card battled: You can target 1 monster on the
	# field; destroy it." The flag is left here and consumed by apply_bp_end_positions, which the scene calls when
	# the Battle Phase ends.
	# battled_turn is resolution-set, not derived: it is written once per battle, by the machine that ran the
	# battle, so it has to travel. set_zflag_net writes it here and sends it by name (op 23); the peer applies it
	# unless it already holds the key, which is the echo rule. Its reader (apply_bp_end_positions) compares it
	# against its own turn_number(), and the op-23 turn normalisation is what keeps that comparison true on both.
	if not CustomDuelOps.is_skill_drain_active(duel):
		if acid == 3263:
			CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "battled_turn", CustomDuelOps.turn_number(duel))
		if def_z >= 0 and dcid == 3263:
			CustomDuelOps.set_zflag_net(duel, def_p, def_z, "battled_turn", CustomDuelOps.turn_number(duel))
	# Elemental HERO Nova Master (3213): "If this card destroys an opponent's monster by battle: Draw 1 card."
	if acid == 3213 and def_destroyed and not CustomDuelOps.is_skill_drain_active(duel):
		CustomDuelOps.draw(duel, atk_p, 1)
	# Masked HERO Divine Wind (3685): "When this card destroys an opponent's monster by battle: Draw 1 card."
	if acid == 3685 and def_destroyed and not CustomDuelOps.is_skill_drain_active(duel):
		CustomDuelOps.draw(duel, atk_p, 1)
	# Elemental HERO Shining Neos Wingman (3220): "If this card destroys a monster by battle: Inflict damage to your
	# opponent equal to that monster's original ATK." The destroyed zone is already clear, so its RECORD INDEX comes
	# from the battle record - base_atk reads an index, not a card id, which is the 3183/3653 lesson below.
	if acid == 3220 and def_destroyed and not CustomDuelOps.is_skill_drain_active(duel):
		var snw_idx: int = 0
		if def_z >= 0 and def_z < 5:
			snw_idx = CustomDuelOps.zone_idx(duel, def_p & 1, def_z)
		if snw_idx == 0:
			snw_idx = int(CustomDuelOps.state(duel).get("battle_rec", {}).get("def_idx", 0))
		if snw_idx != 0:
			var snw_burn: int = CustomDuelOps.base_atk(duel, snw_idx)
			if snw_burn > 0:
				CustomDuelOps.damage(duel, def_p & 1, snw_burn, false)
	# Elemental HERO Brave Neos (3262): "When this card destroys an opponent's monster by battle: You can add 1
	# Spell/Trap from your Deck to your hand that specifically lists the card 'Elemental HERO Neos' in its text."
	# The add is optional and the candidate set is NEOS_LISTERS_3262, read off the pool's own text; an empty set means
	# no window opens at all, which is the filter half of the clause and not a missing prompt.
	if acid == 3262 and def_destroyed and not CustomDuelOps.is_skill_drain_active(duel):
		var bn_pred := func(d, idx, _s) -> bool: return CustomDuelOps.raw_id(d, idx) in NEOS_LISTERS_3262
		if CustomDuelOps.choose_pile_card(duel, atk_p, CustomDuelOps.LOC_DECK, bn_pred, true) >= 0:
			CustomDuelOps.optional_effect(duel, atk_p, 3262, func() -> void:
				CustomDuelOps.choose_pile_then(duel, atk_p, CustomDuelOps.LOC_DECK, bn_pred, true, func(bi: int) -> void:
					if bi >= 0:
						CustomDuelOps.add_from_pile_to_hand(duel, atk_p, CustomDuelOps.LOC_DECK, bi)))
	# Destiny HERO - Dread Servant (3694): "When this card is destroyed by battle and sent to the GY: You can
	# target 1 Spell/Trap you control; destroy that target." It can be the attacker or the defender, and the
	# target is its controller's choice, taken through the engine's own zone picker; with no picker available
	# (headless, CPU) choose_zone takes the first zone, which is the same fallback every other picker here uses.
	if not CustomDuelOps.is_skill_drain_active(duel):
		var dsv_p: int = -1
		if atk_destroyed and acid == 3694:
			dsv_p = atk_p
		elif def_destroyed and dcid_rec == 3694:
			dsv_p = def_p
		if dsv_p >= 0:
			CustomDuelOps.optional_effect(duel, dsv_p, 3694, func() -> void:
				# "target 1 Spell/Trap YOU CONTROL": the controller is part of the filter, not a preference.
				# choose_zone always walks both sides and only penalises the disfavoured one (custom_duel_ops.gd:3335,
				# :3366), so without this the empty own row fell through to the opponent's (measured, dread_st_side DS-A/DS-C).
				var dsv_ch: Dictionary = CustomDuelOps.choose_zone(duel, dsv_p, func(_d, pl, zz, _i): return pl == dsv_p and zz >= 5 and zz <= 9 and CustomDuelOps.zone_idx(_d, pl, zz) != 0, true, false)
				if not dsv_ch.is_empty():
					CustomDuelOps.destroy_zone(duel, int(dsv_ch["p"]), int(dsv_ch["z"])))
	# Wake Up Your Elemental HERO (3183): "After damage calculation, if this card battled a monster: Destroy that
	# monster, and if you do, inflict damage to your opponent equal to its original ATK." The defender may already
	# be gone from the battle itself, so its id comes from dcid_rec and the burn is read from the card table.
	if acid == 3183 and def_z >= 0 and dcid_rec != 0 and not CustomDuelOps.is_skill_drain_active(duel):
		# The burn amount is the battled monster's ORIGINAL ATK, which base_atk reads from a card RECORD INDEX.
		# dcid_rec above is a card ID (zone_id/raw_id), so passing it here read an unrelated record and the burn came
		# out 0: measured 2026-12-09 (lane hero 25-34, lane_hero2534_i.json) with the opponent staying at 8000 on both
		# boards, def_destroyed false and true. The index comes from the zone while the monster is still there, and from
		# battle_rec when the battle already cleared it, the same recovery the Kelbek branch above uses.
		var wu_idx: int = 0
		if def_z >= 0 and def_z < 5:
			wu_idx = CustomDuelOps.zone_idx(duel, def_p & 1, def_z)
		if wu_idx == 0:
			wu_idx = int(CustomDuelOps.state(duel).get("battle_rec", {}).get("def_idx", 0))
		var wu_burn: int = CustomDuelOps.base_atk(duel, wu_idx) if wu_idx != 0 else 0
		var wu_destroyed: bool = def_destroyed
		if not def_destroyed and CustomDuelOps.zone_idx(duel, def_p, def_z) != 0:
			wu_destroyed = CustomDuelOps.destroy_zone(duel, def_p, def_z)
		if wu_destroyed:
			CustomDuelOps.damage(duel, def_p, wu_burn, false)
	# Elemental HERO Grandmerge (3215): "When this card destroys an opponent's monster by battle: You can Tribute
	# this card; Special Summon 1 'Elemental HERO' Fusion Monster from your Extra Deck, ignoring its Summoning
	# conditions." The Extra Deck is the Fusion pile (LOC_FUSION).
	if acid == 3215 and def_destroyed and not CustomDuelOps.is_skill_drain_active(duel) \
			and CustomDuelOps.zone_idx(duel, atk_p, atk_z) != 0 and CustomDuelOps.free_monster_zone(duel, atk_p) >= 0:
		var gm_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_extra_deck_monster(d, idx) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS
		if CustomDuelOps.choose_pile_card(duel, atk_p, CustomDuelOps.LOC_FUSION, gm_pred, true) >= 0:
			CustomDuelOps.optional_effect(duel, atk_p, 3215, func() -> void:
				if CustomDuelOps.zone_idx(duel, atk_p, atk_z) == 0:
					return
				CustomDuelOps.tribute_zone(duel, atk_p, atk_z)
				if CustomDuelOps.free_monster_zone(duel, atk_p) < 0:
					return
				CustomDuelOps.choose_pile_then(duel, atk_p, CustomDuelOps.LOC_FUSION, gm_pred, true, func(gi: int) -> void:
					if gi >= 0:
						CustomDuelOps.special_summon_from_pile(duel, atk_p, CustomDuelOps.LOC_FUSION, gi, atk_p, true, false, -1, true)))
	# Evil HERO Inferno Wing (3653): "When this card destroys a monster by battle and sends it to the GY:
	# Inflict damage to your opponent equal to either the ATK or DEF (whichever is higher) of the destroyed
	# monster in the GY." The destroyed zone is already clear, so the card index comes from the battle record.
	if acid == 3653 and def_destroyed and def_z >= 0 and not CustomDuelOps.is_skill_drain_active(duel):
		var iw_idx: int = CustomDuelOps.zone_idx(duel, def_p, def_z)
		if iw_idx == 0:
			iw_idx = int(CustomDuelOps.state(duel).get("battle_rec", {}).get("def_idx", 0))
		if iw_idx != 0:
			var iw_dmg: int = maxi(CustomDuelOps.base_atk(duel, iw_idx), CustomDuelOps.base_def(duel, iw_idx))
			if iw_dmg > 0:
				CustomDuelOps.damage(duel, def_p, iw_dmg, false)
	var t = CustomDuelOps.turn_number(duel)
	var rk_bn2: Dictionary = CustomDuelOps.state(duel).get("battle_now", {})
	if not rk_bn2.is_empty():
		rk_bn2["ended"] = true
	if dcid == 2814 and def_z >= 0 and def_z < 5 and not def_destroyed \
			and int(CustomDuelOps.zflags(duel, def_p, def_z).get("rk_pending_turn", -1)) == t:
		CustomDuelOps.set_zflag_net(duel, def_p, def_z, "rk_pending_turn", -1)
		CustomDuelOps.add_stat_mod(duel, def_p, def_z, 300, 300, true)
	if acid in [3034] or dcid in [3034]: # Mirage Knight battled -> banish EP
		if acid == 3034:
			CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "mirage_banish_turn", t)
		if dcid == 3034 and def_z >= 0:
			CustomDuelOps.set_zflag_net(duel, def_p, def_z, "mirage_banish_turn", t)
	for mm_side2 in [[atk_p, atk_z], [def_p, def_z]]: # Maiden 2601: its per-battle indestructibility ends with the battle
		if mm_side2[1] >= 0 and mm_side2[1] < 5:
			var mm_zf2: Dictionary = CustomDuelOps.zflags(duel, mm_side2[0], mm_side2[1])
			if mm_zf2.has("mm2601_battle"):
				mm_zf2.erase("mm2601_battle")
				if mm_zf2.get("indest_battle", false) is int:
					mm_zf2.erase("indest_battle")
	if acid == 2969: # Giant Orc: DEF at the END of the Battle Phase (applied by apply_bp_end_positions), then locked
		CustomDuelOps.set_zflag_net(duel, atk_p, atk_z, "orc_def_pending_turn", t)
	if dcid == 2987 and bool(CustomDuelOps.zflags(duel, def_p, def_z).get("reflect_bounder_pop", false)):
		CustomDuelOps.destroy_zone(duel, def_p, def_z)
	# Hyper Hammerhead / Kelbek: the bounce does not depend on the card itself surviving
	if def_z >= 0:
		if acid == 3087 and not def_destroyed:
			CustomDuelOps.bounce_zone(duel, def_p, def_z)
		elif dcid_rec == 3087 and not atk_destroyed:
			CustomDuelOps.bounce_zone(duel, atk_p, atk_z)
		elif (dcid_rec == 3039 or (dcid == 0 and int(CustomDuelOps.state(duel).get("battle_rec", {}).get("def_idx", 0)) != 0 and CustomDuelOps.raw_id(duel, int(CustomDuelOps.state(duel).get("battle_rec", {}).get("def_idx", 0))) == 3039)) and not atk_destroyed:
			# Kelbek: "after damage calculation" the bounce also applies when Kelbek was destroyed (its zone is already empty).
			CustomDuelOps.bounce_zone(duel, atk_p, atk_z)
	if def_z >= 0 and not atk_destroyed and not def_destroyed:
		if (dcid == 3019 or dcid == 2874) and not CustomDuelOps.is_atk_pos(duel, def_p, def_z):
			if CustomDuelOps.eff_def(duel, def_p, def_z) > CustomDuelOps.eff_atk(duel, atk_p, atk_z):
				CustomDuelOps.destroy_zone(duel, atk_p, atk_z)
	# Getsu Fuhma: the engine has already cleared a destroyed monster's zone, so read its id from the battle record.
	var gf_rec: Dictionary = CustomDuelOps.state(duel).get("battle_rec", {})
	var gf_acid: int = acid if acid != 0 else (CustomDuelOps.raw_id(duel, int(gf_rec.get("atk_idx", 0))) if int(gf_rec.get("atk_idx", 0)) != 0 else 0)
	var gf_dcid: int = dcid if dcid != 0 or def_z < 0 else (CustomDuelOps.raw_id(duel, int(gf_rec.get("def_idx", 0))) if int(gf_rec.get("def_idx", 0)) != 0 else 0)
	if (gf_acid == 3109 or gf_dcid == 3109) and def_z >= 0: # Getsu Fuhma destroys Fiend/Zombie
		var target_p = def_p if gf_acid == 3109 else atk_p
		var target_z = def_z if gf_acid == 3109 else atk_z
		var target_idx: int = CustomDuelOps.zone_idx(duel, target_p, target_z)
		if target_idx != 0 and CustomDuelOps.monster_race(duel, target_idx) in [3, 2]:
			CustomDuelOps.destroy_zone(duel, target_p, target_z)
	if atk_destroyed and acid == 2850 and def_z >= 0 and CustomDuelOps.zone_idx(duel, def_p, def_z) != 0 and not CustomDuelOps.is_skill_drain_active(duel):
		CustomDuelOps.destroy_zone(duel, def_p, def_z) # Yomi Ship attacked and was destroyed by that monster
	if def_destroyed and def_z >= 0:
		var def_idx = CustomDuelOps.zone_idx(duel, def_p, def_z)
		if def_idx == 0: # the engine already cleared the destroyed monster's zone: use the battle record
			def_idx = int(CustomDuelOps.state(duel).get("battle_rec", {}).get("def_idx", 0))
			if dcid == 0 and def_idx != 0:
				dcid = CustomDuelOps.raw_id(duel, def_idx)
		if dcid == 2850 and not CustomDuelOps.is_skill_drain_active(duel): # Yomi Ship: destroy the monster that destroyed it
			if CustomDuelOps.zone_idx(duel, atk_p, atk_z) != 0:
				CustomDuelOps.destroy_zone(duel, atk_p, atk_z)
		if acid == 3145: # Elemental HERO Steam Healer: gain LP equal to the destroyed monster's ATK
			CustomDuelOps.heal(duel, atk_p, CustomDuelOps.base_atk(duel, def_idx))
		if acid == 2843: # Timeater: skip opp next MP1
			CustomDuelOps.set_pflag_net(duel, def_p, "skip_mp1_turn", t + 1)
		if acid == 2883 and CustomDuelOps.is_atk_pos(duel, def_p, def_z): # Winged Sage Falcos
			# Printed text: "When this card destroys an opponent's face-up Attack Position monster by battle and sends
			# it to their Graveyard: You can place that monster on top of their Deck." The Core engine sends a
			# battle-destroyed monster to the GY AFTER these hooks run, so the old branch looked in the Graveyard
			# first, found nothing and never built the offer at all (measured: no window, p1.grave.has:2555 true,
			# p1.decktop unchanged). Same ordering as 2889 just below, which already does it right: offer now when
			# the card is already there, otherwise record it and offer when it arrives.
			if CustomDuelOps.find_pile_index_by_id(duel, def_p, CustomDuelOps.LOC_GRAVE, dcid) >= 0:
				_falcos_offer(duel, atk_p, def_p, dcid)
			else:
				CustomDuelOps.state(duel).get_or_add("fa_pending", {})[str(atk_p)] = {"dp": def_p, "cid": dcid, "gy": CustomDuelOps.pile_count(duel, def_p, CustomDuelOps.LOC_GRAVE), "t": t}
		if acid == 2884: # Great Dezard increment kill count
			var dzf = CustomDuelOps.zflags(duel, atk_p, atk_z)
			dzf["dezard_kills"] = int(dzf.get("dezard_kills", 0)) + 1
		if acid == 2889: # Mystical Knight of Jackal
			if CustomDuelOps.find_pile_index_by_id(duel, def_p, CustomDuelOps.LOC_GRAVE, dcid) >= 0:
				_jackal_offer(duel, atk_p, def_p, dcid)
			else:
				# Destroyed by battle: the card is not in the GY yet, so the offer is made when it gets there.
				CustomDuelOps.state(duel).get_or_add("jk_pending", {})[str(atk_p)] = {"dp": def_p, "cid": dcid, "gy": CustomDuelOps.pile_count(duel, def_p, CustomDuelOps.LOC_GRAVE), "t": t}
		if acid == 2938: # Helping Robo for Combat: draw 1 then return 1 to bottom
			if CustomDuelOps.draw(duel, atk_p, 1) > 0 and CustomDuelOps.pile_count(duel, atk_p, CustomDuelOps.LOC_HAND) > 0:
				# "return 1 card from your hand to the bottom of the Deck": the player picks it (it used to be hand slot 0).
				CustomDuelOps.choose_pile_then(duel, atk_p, CustomDuelOps.LOC_HAND, func(_d, _idx, _i) -> bool: return true, false, func(hi: int) -> void:
					CustomDuelOps.move_pile_card(duel, atk_p, CustomDuelOps.LOC_HAND, hi, atk_p, CustomDuelOps.LOC_DECK, true))
		if acid == 2942: # D.D. Crazy Beast: the monster it destroys by battle is removed from play
			# Printed text: "A monster that this card destroys as a result of battle is removed from play." The code
			# agreed with the text and still did nothing: it looked the destroyed card up in the Graveyard before the
			# engine had sent it there, so the branch never banished anything (measured: p1.grave.has:2555 true,
			# p1.banish.has:2555 false). banish_destroyed_from_gy keeps the banish and applies it once the card lands -
			# the same route 2544 and 2710 take, and the ordering 2889 orders by hand.
			if dcid > 0:
				CustomDuelOps.banish_destroyed_from_gy(duel, def_p, dcid)
		if acid == 3060: # Guardian Baou +1000 ATK
			CustomDuelOps.add_stat_mod(duel, atk_p, atk_z, 1000, 0, false)
		if acid == 3071 and not CustomDuelOps.is_atk_pos(duel, def_p, def_z): # Shinato burn = orig ATK
			CustomDuelOps.damage(duel, def_p, CustomDuelOps.base_atk(duel, def_idx), false)
		if acid == 3085: # Fenrir: skip opp next Draw Phase
			CustomDuelOps.set_pflag_net(duel, def_p, "skip_dp_turn", t + 1)
		if acid == 3123 and CustomDuelOps.monster_race(duel, def_idx) == 10: # Insect Princess +500 ATK
			CustomDuelOps.add_stat_mod(duel, atk_p, atk_z, 500, 0, false)


	# Masked HERO Dian (3625): "When this card destroys an opponent's monster by battle and sends it to the GY: You can
	# Special Summon 1 Level 4 or lower 'HERO' monster from your Deck." The destroyed defender's zone is already empty by
	# the time this hook runs, so the hook keys on the destruction flag and the attacker's id, not on the defender's zone.
	if def_destroyed and acid == 3625 and (def_p & 1) != (atk_p & 1) and not CustomDuelOps.is_skill_drain_active(duel) \
			and not bool(CustomDuelOps.zflags(duel, atk_p, atk_z).get("negated", false)) and CustomDuelOps.free_monster_zone(duel, atk_p) >= 0:
		var dn_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "hero") and CustomDuelOps.monster_level(d, idx) <= 4
		if CustomDuelOps.choose_pile_card(duel, atk_p, CustomDuelOps.LOC_DECK, dn_pred, true) >= 0:
			CustomDuelOps.optional_effect(duel, atk_p, 3625, func() -> void:
				# Which HERO is the player's choice, so it is asked; the scored pick is the no-local-player fallback.
				CustomDuelOps.choose_pile_then(duel, atk_p, CustomDuelOps.LOC_DECK, dn_pred, true, func(dn_i: int) -> void:
					CustomDuelOps.special_summon_from_pile(duel, atk_p, CustomDuelOps.LOC_DECK, dn_i, atk_p, true, false)))


## Spell/Trap cards in the pool whose printed text mentions "Yubel". The 2026-12-07 line that stood here said
## "all 816 rows were searched and NO Spell or Trap prints it" - superseded 2026-12-16: the pack is 942 rows
## and four of them print it (see below). The old conclusion was true of the pack it measured and false of this one.
# FILLED 2026-12-16: the four Spell/Trap rows in the pack whose printed text names "Yubel" are 3937 Nightmare
## Pain, 3940 Eternal Favorite, 3941 Nightmare Throne and 3953 Mature Chronicle. The table was empty while all four
## shipped, so the clause answered false for every card and the effect could never offer anything - armed by
## zz_3232_yubel_mention.json, whose claim cell was red on the empty table and green after it.

const YUBEL_MENTIONING_ST: Array[int] = [3937, 3940, 3941, 3953]

## Cards whose name IS "Yubel": 3230 Yubel, 3231 Yubel - Terror Incarnate and 3234 Yubel - The Ultimate Nightmare
## (both of the latter print "This card's name becomes 'Yubel'"). 3232 Spirit of Yubel is NOT one of them, so a
## substring match on "yubel" wrongly let 3232 revive itself (measured 2026-12-07: E3 went green with 3232 back on
## the field).
const YUBEL_NAME_IDS: Array[int] = [3230, 3231, 3234]


## 3916 Destiny HERO - Dreadmaster CLAUSE 1: "If this card is Special Summoned by 'Clock Tower Prison': Destroy all
## monsters you control, except 'Destiny HERO' monsters, also, after that, you can Special Summon up to 2 'Destiny HERO'
## monsters from your GY."
##
## THE GATE IS THE CALL SITE, NOT THE MARK. Clock Tower Prison's own summon (custom_effects_spells.gd) is the only route
## the print names and the only caller of this function, so an ordinary Special Summon runs no clause 1 because nothing
## looks at it. The mark is one-shot state, not a condition: the summon writes it, this function reads it and erases it
## before returning, so a Dreadmaster that later lands in the same zone by another route cannot fire the clause off a
## stale flag. The failed-summon case is the one place the mark is an independent variable - a summon that came back -1
## writes nothing, and a cell can assert that no mark was left behind.
##
## ORDER IS THE PRINT'S: destroy first, then the summon. "also, after that, you can Special Summon" - the destroyed
## monsters are gone before the GY pick is offered, which matters because the pick reads the GY.
const DREADMASTER_CTP_MARK := "dreadmaster_ctp"


static func dreadmaster_ctp_clause1(duel, p: int, z: int) -> void:
	p &= 1
	if z < 0 or z >= 5:
		return
	if not bool(CustomDuelOps.zflags(duel, p, z).get(DREADMASTER_CTP_MARK, false)):
		return
	# The mark is consumed before any destruction or prompt, so no early return and no cancelled pick can leave it behind.
	CustomDuelOps.zflags(duel, p, z).erase(DREADMASTER_CTP_MARK)
	# (a) "Destroy all monsters you control, except 'Destiny HERO' monsters." Dreadmaster is a Destiny HERO, so it stays
	# on its own; every other zone goes through destroy_zone, the same call every other destruction uses.
	for zz in 5:
		if zz == z:
			continue
		var idx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if idx == 0:
			continue
		if CustomDuelOps.raw_id(duel, idx) in ExtraCardEffects.DESTINY_HERO_IDS:
			continue
		CustomDuelOps.destroy_zone(duel, p, zz)
	# (b) "also, after that, you can Special Summon up to 2 'Destiny HERO' monsters from your GY."
	_dreadmaster_gy_pick(duel, p, 2)


## "UP TO 2" IS A PLAYER CHOICE, not an automatic pick: one cancelable prompt per monster, and the second prompt is only
## offered while a Monster Zone is free. A player who declines gets no summon, and declining the first ends the clause -
## that is what "up to" means, and every pick in this project is the player's.
static func _dreadmaster_gy_pick(duel, p: int, remaining: int) -> void:
	if remaining <= 0:
		return
	if CustomDuelOps.free_monster_zone(duel, p) < 0:
		return
	var flt: Callable = func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) in ExtraCardEffects.DESTINY_HERO_IDS
	# pick_pile_then is the only prompt here and it returns by itself when nothing in the GY matches, so one pick is one
	# question - choose_pile_card inside it is a silent legality scan and never asks.
	CustomDuelOps.pick_pile_then(duel, p, p, CustomDuelOps.LOC_GRAVE, flt, true, func(gi: int) -> void:
		if gi < 0:
			return
		CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, p)
		_dreadmaster_gy_pick(duel, p, remaining - 1), CustomDuelOps.lang_text("اختر وحش Destiny HERO من مقبرتك", "Elige un monstruo Destiny HERO de tu Cementerio", "Choose a Destiny HERO monster in your GY"), true)


## 3232: "If this card is Special Summoned: You can add 1 'Yubel'-mentioning Spell/Trap from your Deck to your hand,
## or Set it." Once per turn, hopt slot 2 (slot 1 is the attack-declaration summon).
static func _sy_add_or_set(duel, p: int) -> void:
	p &= 1
	if CustomDuelOps.is_skill_drain_active(duel) or not CustomDuelOps.can_hopt(duel, p, 3232, 2):
		return
	var pred := func(d, idx, _s) -> bool:
		var rid: int = CustomDuelOps.raw_id(d, idx)
		return rid in YUBEL_MENTIONING_ST and (CustomDuelOps.is_spell(d, idx) or CustomDuelOps.is_trap(d, idx))
	if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, pred, false) < 0:
		return
	var take := func(mode: int) -> void:
		if not CustomDuelOps.can_hopt(duel, p, 3232, 2):
			return
		var di: int = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, pred, false)
		if di < 0:
			return
		CustomDuelOps.mark_hopt(duel, p, 3232, 2)
		if mode == 1 and CustomDuelOps.free_st_zone(duel, p) >= 0:
			CustomDuelOps.set_st_from_pile(duel, p, CustomDuelOps.LOC_DECK, di, p, false)
		else:
			CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, di)
	CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text(
		"روح يوبيل: هل تريد إضافة بطاقة سحر/فخ تذكر يوبل من المجموعة؟",
		"Espíritu de Yubel: ¿añadir 1 Mágica/Trampa que mencione a Yubel del Deck?",
		"Spirit of Yubel: add 1 Yubel-mentioning Spell/Trap from your Deck?"),
		func() -> void:
			CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("إلى اليد أم تُوضع؟", "¿A la mano o Colocada?", "Add to hand, or Set it?"),
				[CustomDuelOps.lang_text("إلى اليد", "A la mano", "Add to hand"), CustomDuelOps.lang_text("توضع", "Colocada", "Set it")],
				[0, 1], func(tok) -> void: take.call(int(tok))))


## 3232: "If this card is destroyed: You can Special Summon 1 of your 'Yubel' that is banished or in your hand, Deck,
## or GY." The predicate is the NAME, not a fixed id, and ss_route_ok still applies, so 3231 and 3234 are refused
## unless their own named card is the one summoning: today this clause can legally reach 3230 and another 3232.
static func _yubel_ss_any(duel, p: int, locs: Array) -> void:
	p &= 1
	if CustomDuelOps.free_monster_zone(duel, p) < 0:
		return
	var pred := func(d, idx, _s) -> bool:
		var rid: int = CustomDuelOps.raw_id(d, idx)
		return rid in YUBEL_NAME_IDS and CustomDuelOps.ss_route_ok(d, rid)
	# Card-text order, first legal copy: the clause is a single optional pick out of four public piles, and the
	# deterministic first match keeps one prompt per clause. MEASURED 2026-12-07: 3231/3234 in the GY are skipped by
	# ss_route_ok (their own procedures only allow being summoned by 3230/3231), so the reachable targets today are
	# 3230 and another 3232.
	for l in locs:
		var i: int = CustomDuelOps.choose_pile_card(duel, p, int(l), pred, false)
		if i >= 0:
			CustomDuelOps.special_summon_from_pile(duel, p, int(l), i, p, true, false)
			return


## Yubel (3230) and Yubel - Terror Incarnate (3231) both print "Special Summon 1 ... from your hand, Deck, or GY":
## the location is the player's choice when more than one holds a copy, and the only candidate otherwise.
static func _yubel_loc_label(loc: int) -> String:
	match loc:
		CustomDuelOps.LOC_HAND:
			return CustomDuelOps.lang_text("اليد", "Mano", "Hand")
		CustomDuelOps.LOC_DECK:
			return CustomDuelOps.lang_text("المجموعة", "Deck", "Deck")
		CustomDuelOps.LOC_GRAVE:
			return CustomDuelOps.lang_text("المقبرة", "Cementerio", "GY")
	return str(loc)


static func _yubel_ss_pred(ss_cid: int) -> Callable:
	# A raw id, not is_monster(): 3234 is a Fusion Monster and is_monster() is false for those.
	return func(d, idx, _s) -> bool: return CustomDuelOps.raw_id(d, idx) == ss_cid


static func _yubel_ss_available(duel, p: int, ss_cid: int) -> bool:
	var pred: Callable = _yubel_ss_pred(ss_cid)
	for l in [CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
		if CustomDuelOps.choose_pile_card(duel, p, l, pred, false) >= 0:
			return true
	return false


static func _yubel_ss_take(duel, p: int, loc: int, ss_cid: int) -> void:
	var i: int = CustomDuelOps.choose_pile_card(duel, p, loc, _yubel_ss_pred(ss_cid), false)
	if i < 0:
		return
	# The named card's own effect is the one route the summon procedure allows (CustomDuelOps.ss_route_ok).
	CustomDuelOps.state(duel)["yubel_ss_src"] = int(CustomDuelOps.NAMED_SS_BY.get(ss_cid, 0))
	CustomDuelOps.special_summon_from_pile(duel, p, loc, i, p, true, false)
	CustomDuelOps.state(duel).erase("yubel_ss_src")
	if loc == CustomDuelOps.LOC_DECK:
		CustomDuelOps.shuffle_deck(duel, p)


## "Special Summon 1 <ss_cid> from your hand, Deck, or GY." The player picks the location, ONE legal location
## included (his rule of 2026-12-20): ask_pick is a mandatory selection, so a closed window reopens instead of
## taking the scoring pick, and only a seat with nobody behind it (CPU, net, replay, headless) summons straight.
static func _yubel_ss_from_hand_deck_gy(duel, p: int, ss_cid: int) -> void:
	p &= 1
	if CustomDuelOps.free_monster_zone(duel, p) < 0:
		return
	var pred: Callable = _yubel_ss_pred(ss_cid)
	var locs: Array = []
	for l in [CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
		if CustomDuelOps.choose_pile_card(duel, p, l, pred, false) >= 0:
			locs.append(l)
	if locs.is_empty():
		return
	# ONE LEGAL LOCATION IS STILL A QUESTION (his rule of 2026-12-20): this used to summon from locs[0] with no
	# window whenever one pile held the copy, so the card answered "from your hand, Deck, or GY" on the player's
	# behalf. The count no longer decides; ask_or_queue keeps the question when the screen is busy and returns false
	# only when nobody is owed it (CPU, net, replay, headless), which is where the automatic branch belongs.
	var labels: Array = []
	for l in locs:
		labels.append(_yubel_loc_label(int(l)))
	var take := func(tok) -> void:
		_yubel_ss_take(duel, p, int(tok), ss_cid)
	var asked: bool = CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
		return CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("من أين تستدعي استدعاء خاصا؟", "¿De dónde Invocas por Procedimiento Especial?", "Special Summon from where?"), labels, locs.duplicate(), take))
	if not asked:
		take.call(locs[0])


## A card p controlled left the field: destroyed, sent, banished, returned to the hand/Deck or Tributed. Called from
## CustomCardEffects.on_destroyed (every destroy, battle or effect) and from the exit primitives in CustomDuelOps.
## Yubel - Terror Incarnate (3231): "When this face-up card leaves the field: You can Special Summon 1 'Yubel - The
## Ultimate Nightmare' from your hand, Deck, or GY." GAP: a face-down 3231 (only reachable through a flip-down effect,
## since the card cannot be Normal Set) also fires this, because the zone is already empty when the hook is told.
static func on_left_field(duel, p: int, left_cid: int) -> void:
	if left_cid == 3997:
		# Aslla piscu: "When this face-up card leaves the field, except by its own effect: Destroy as many face-up
		# monsters your opponent controls as possible, and if you do, inflict 800 damage to your opponent for each
		# monster destroyed." Mandatory. The damage counts the cards destroy_zone actually destroyed, not the cards it
		# tried to destroy. The printed "except by its own effect" is the one condition this hook cannot see, so the
		# self-destruct clause below stamps eb_self_left on its owner before it fires and that stamp is consumed here:
		# a card that left by its own no-Field-Spell clause does not burn. One stamp per turn is enough because the
		# clause destroys at most one card.
		var ap_owner: int = int(p) & 1
		if int(CustomDuelOps.pflags(duel, ap_owner).get("eb_self_left", -1)) == CustomDuelOps.turn_number(duel):
			CustomDuelOps.set_pflag_net(duel, ap_owner, "eb_self_left", -1)
			return
		var ap_opp: int = ap_owner ^ 1
		var ap_n: int = 0
		for ap_z in 5:
			if CustomDuelOps.zone_idx(duel, ap_opp, ap_z) != 0 and CustomDuelOps.is_face_up(duel, ap_opp, ap_z):
				if CustomDuelOps.destroy_zone(duel, ap_opp, ap_z):
					ap_n += 1
		if ap_n > 0:
			CustomDuelOps.effect_damage_to(duel, ap_opp, ap_n * 800)
	# Evil HERO Infernal Gainer (3705, plan row 3645): the second attack it grants sits on the TARGET's zone, so it is swept off
	# here when the granted monster leaves the field - otherwise the next monster summoned into that zone inherits a
	# second attack it never earned. This runs for every card, ahead of the 3231 early return below.
	for g45_gz in 5:
		var g45_gzf: Dictionary = CustomDuelOps.zflags(duel, int(p) & 1, g45_gz)
		if int(g45_gzf.get("gainer_grant", 0)) == left_cid:
			g45_gzf.erase("gainer_grant")
			g45_gzf.erase("max_attacks")
	if left_cid == 3709 and int(CustomDuelOps.pflags(duel, p & 1).get("drawhand_revived", 0)) == 1:
		# "but banish it when it leaves the field" - the rider on clause 2's revive. The flag is set when THIS card's
		# own effect put a copy on the field and cleared here, so a Drawhand that was Normal Summoned, or revived by
		# something else, leaves the field normally. The mark is a player flag rather than a zone flag because the zone
		# is already empty by the time this hook runs; with two copies of the card on the field the flag cannot say
		# which one left, and that is a named limit rather than a silent guess.
		# The banish itself happens when the card LANDS in the GY (on_sent_to_gy), not here: this hook runs with the
		# zone already empty and the card still in transit, so a pile search here found nothing and the revived copy
		# stayed in the Graveyard (measured: cell 3 of hero97_drawhand.json read grave.has:3709 true).
		CustomDuelOps.set_pflag_net(duel, p & 1, "drawhand_revived", 0)
	if left_cid == 3260:
		# Elemental HERO Absolute Zero: "If this card leaves the field: Destroy all monsters your opponent
		# controls." Mandatory, so no window; and it resolves after the card has left the field, so Skill Drain cannot
		# negate it - the same reason the 3231 branch below carries no drain gate. EVERY monster the opponent controls
		# goes, face-up or face-down, so the loop reads the zone index and not the position or the face-up flag.
		var az_opp: int = (int(p) & 1) ^ 1
		for az_z in 5:
			if CustomDuelOps.zone_idx(duel, az_opp, az_z) != 0:
				CustomDuelOps.destroy_zone(duel, az_opp, az_z)
	if left_cid != 3231:
		return
	p &= 1
	# 3231's trigger resolves after the card has left the field, so Skill Drain cannot negate it: no drain gate.
	if not _yubel_ss_available(duel, p, 3234):
		return
	CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text(
		"يوبل - التجسيد المرعب: هل تريد استدعاء خاصا لـ يوبل - الكابوس الأقصى من اليد أو المجموعة أو المقبرة؟",
		"Yubel - Terror Incarnate: ¿Invocar por Procedimiento Especial a Yubel - La Pesadilla Definitiva de la mano, Deck o Cementerio?",
		"Yubel - Terror Incarnate: Special Summon 1 Yubel - The Ultimate Nightmare from your hand, Deck, or GY?"),
		func() -> void:
			_yubel_ss_from_hand_deck_gy(duel, p, 3234))


## 3183 Wake Up Your Elemental HERO: "If this Fusion Summoned card is destroyed". The marker is written by
## CustomDuelOps.special_summon_from_pile in the same block that sets the engine's own Fusion-Summoned bit (0x4000),
## so a copy placed by a fixture, revived, or Special Summoned by another card's effect carries no marker.
## destroy_zone records the zone it is destroying; the battle route (duel_port_m.gd:1446) passes no zone, so that
## path falls back to the per-(card, player) tally the summon writes. LIMIT (named): with two copies on the field
## the marker cannot say which one was destroyed - the same class of limit as 3709's rider note.
static func _wu_fusion_summoned(duel, p: int) -> bool:
	var dmz: Array = CustomDuelOps.state(duel).get("destroying_monster_zone", [])
	if dmz.size() == 2 and int(dmz[0]) == (p & 1) \
			and bool(CustomDuelOps.zflags(duel, p & 1, int(dmz[1])).get("fusion_summoned", false)):
		return true
	var tk: String = "3183:%d" % (p & 1)
	var tally: Dictionary = CustomDuelOps.state(duel).get_or_add("fusion_summoned_tally", {})
	if int(tally.get(tk, 0)) > 0:
		tally[tk] = int(tally.get(tk, 0)) - 1
		return true
	return false


## The Dark Magicians (3934): one of its two named cards as (location, index), hand first, then GY, then Deck.
## Returns (-1, -1) when the card is in none of the three.
static func _dm_find(duel, p: int, want: int) -> Vector2i:
	var pred := func(d, idx, _i): return CustomDuelOps.raw_id(d, idx) == want
	for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_DECK]:
		var i: int = CustomDuelOps.choose_pile_card(duel, p, int(loc), pred, false)
		if i >= 0:
			return Vector2i(int(loc), i)
	return Vector2i(-1, -1)


## 3982 Rakea clause B: every "Unchained" monster in the hand or Deck except Rakea itself, as [loc, pile index]
## rows for choose_rows_then. Name-matched with the same instrument 3988's handler uses ("unchained"), because the
## pool's Unchained cards are not a contiguous id block (3982/3998/4003/4004 are the four in it).
static func _rakea_rows(duel, p: int) -> Array:
	var rows: Array = []
	for rk_loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
		for rk_i in CustomDuelOps.pile_count(duel, p, int(rk_loc)):
			var rk_idx: int = CustomDuelOps.pile_idx(duel, p, int(rk_loc), rk_i)
			if rk_idx != 0 and CustomDuelOps.is_monster(duel, rk_idx) \
					and CustomDuelOps.raw_id(duel, rk_idx) != 3982 \
					and CustomDuelOps.name_matches(duel, rk_idx, "unchained"):
				rows.append([int(rk_loc), rk_i])
	return rows


static func on_destroyed(duel, p: int, cid: int, by_battle: bool, opp_effect: bool, _was_tributed_for_p: int, destruction: Dictionary = {}) -> void:
	# 2026-12-17 Unchained batch. Both arms live in helpers so their early returns cannot skip the rest of this hook.
	if cid != 3998:
		# Oni of Shara's GY trigger: any card destroyed on the field, by battle or by card effect, arms it.
		_shara_gy_trigger(duel, int(p) & 1)
	if cid == 4004 and not by_battle:
		# Kamra's second clause is "destroyed by CARD EFFECT", so a battle destruction does not arm it.
		_kamra_wipe(duel, int(p) & 1)
	if cid == 4007 and not by_battle and int(_was_tributed_for_p) < 0:
		# Ccarayhua: "If this card is destroyed by a card effect, except by its own effect: Destroy all cards on the
		# field." MANDATORY, so no ask. Three exclusions, each read here because this is the only hook that carries
		# them: a battle destruction is not a card effect (by_battle); a Tribute is not a destruction
		# (was_tributed_for_p); and "its own effect" is the no-Field-Spell self-destruct, which stamps eb_self_left on
		# its owner before it fires (on_continuous_enforce below). The stamp is consumed here so it cannot silence a
		# later destruction in the same turn - the shape 3997's on_left_field arm already uses for the same phrase.
		# "all cards" is both sides, Monster Zones 0-4 AND Spell/Trap Zones 5-9; destroy_zone is asked per zone so the
		# engine's own protection rules (indestructibility, Skill Drain) still decide each card.
		var cc_owner: int = int(p) & 1
		if int(CustomDuelOps.pflags(duel, cc_owner).get("eb_self_left", -1)) == CustomDuelOps.turn_number(duel):
			CustomDuelOps.set_pflag_net(duel, cc_owner, "eb_self_left", -1)
		else:
			CustomDuelOps.after_queue(duel, func() -> void:
				for cc_p in 2:
					for cc_z in 10:
						if CustomDuelOps.zone_idx(duel, cc_p, cc_z) != 0:
							CustomDuelOps.destroy_zone(duel, cc_p, cc_z))

	# 3982 Unchained Twins - Rakea, second clause: "If this card on the field is destroyed by card effect, except
	# 'Unchained Twins - Rakea', or by battle: You can Special Summon 1 'Unchained' monster from your hand or Deck,
	# except 'Unchained Twins - Rakea'. You can only use each effect of 'Unchained Twins - Rakea' once per turn."
	# BOTH destruction routes are the printed trigger (by card effect OR by battle), so by_battle is not filtered
	# here - unlike 4004 above, which is card-effect only. A Tribute is not a destruction, so it IS filtered, the
	# same guard 4007 above carries.
	# "EXCEPT 'UNCHAINED TWINS - RAKEA'" is the card's own effect, and that clause does not exist yet: Rakea's first
	# clause (target 1 card you control; destroy it) has no handler, so Rakea cannot destroy itself by its own effect
	# and the exclusion cannot fire today. NAMED GAP, not an approximation: the patch that lands clause A must stamp a
	# suppression flag read here, the shape 4007's own-effect stamp (eb_self_left) already uses.
	# ONCE PER TURN is this clause's own counter, kept apart from clause A's (which has none yet). It is set inside
	# the resolved body, so a declined prompt does not spend it.
	# THE ASK WAITS FOR THE GY (destroyed_optional): the zone->GY move this destruction queued would otherwise take
	# the monster this clause summons, the reason 2870/2903/3141 use the same instrument.
	if cid == 3982 and int(_was_tributed_for_p) < 0 \
			and int(CustomDuelOps.pflags(duel, p).get("rakea_ss_turn", -1)) != CustomDuelOps.turn_number(duel) \
			and CustomDuelOps.free_monster_zone(duel, p) >= 0:
		if not _rakea_rows(duel, p).is_empty():
			var rk_body := func() -> void:
				CustomDuelOps.set_pflag_net(duel, p, "rakea_ss_turn", CustomDuelOps.turn_number(duel))
				var rk_rows: Array = _rakea_rows(duel, p)
				var rk_take := func(rk_loc: int, rk_ix: int) -> void:
					if CustomDuelOps.special_summon_from_pile(duel, p, rk_loc, rk_ix, p, true, false) >= 0 \
							and rk_loc == CustomDuelOps.LOC_DECK:
						# A Summon out of the Deck leaves the rest of the order known: shuffle, like every other search.
						CustomDuelOps.shuffle_deck(duel, p)
				CustomDuelOps.choose_rows_then(duel, p, rk_rows, CustomDuelOps.effect_prompt(duel, 3982), rk_take)
			CustomDuelOps.destroyed_optional(duel, p, 3982, by_battle, rk_body)
	# Evil HERO Vicious Claws (3618) clause 2: "If a monster(s) you control is destroyed by battle or card effect,
	# while this card is in your GY: You can Special Summon this card, then if you have a monster that mentions
	# 'Dark Fusion' in your GY, you can destroy 1 card on the field. You can only use this effect of 'Evil HERO
	# Vicious Claws' once per Duel." Once per DUEL, so a pflag and not the once-per-turn table. The trigger is this
	# player's monster being destroyed, which is the event this hook already carries - the same hook 3263 uses to
	# summon from the GY.
	# The Dark Magicians (3934): "If this card is destroyed: You can Special Summon both 1 'Dark Magician' and 1
	# 'Dark Magician Girl' from your hand, Deck, and/or GY." Offered only when BOTH are findable, because the card says
	# "both": a board with one of the two is not the printed effect and offering it would let the player summon half a
	# clause. Sources are tried hand, then GY, then Deck, the shape _meteor_cost above already uses for a two-pile find.
	if cid == 3934 and not CustomDuelOps.net_remote_owner(duel, p) and not CustomDuelOps.is_skill_drain_active(duel) \
			and CustomDuelOps.free_monster_zone(duel, p) >= 0 \
			and _dm_find(duel, p, 34).x >= 0 and _dm_find(duel, p, 759).x >= 0:
		CustomDuelOps.optional_effect(duel, p, 3934, func() -> void:
			var dk_a: Vector2i = _dm_find(duel, p, 34)
			if dk_a.x >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, dk_a.x, dk_a.y, p, true, false)
			var dk_b: Vector2i = _dm_find(duel, p, 759)
			if dk_b.x >= 0:
				CustomDuelOps.special_summon_from_pile(duel, p, dk_b.x, dk_b.y, p, true, false))
	if not CustomDuelOps.net_remote_owner(duel, p) and not CustomDuelOps.is_skill_drain_active(duel) \
			and int(CustomDuelOps.pflags(duel, p).get("vclaws_duel_used", 0)) == 0 \
			and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3618) >= 0 \
			and CustomDuelOps.free_monster_zone(duel, p) >= 0:
		CustomDuelOps.optional_effect(duel, p, 3618, func() -> void:
			var vc_gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3618)
			if vc_gi < 0:
				return
			CustomDuelOps.set_pflag_net(duel, p, "vclaws_duel_used", 1)
			var vc_z: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, vc_gi, p, true, false)
			if vc_z < 0:
				return
			# "then if you have a monster that mentions 'Dark Fusion' in your GY, you can destroy 1 card on the field":
			# the tree's existing reading of that phrase is DARK_FUSION_LISTERS_M1, the list the Dark Calling code
			# uses. Cancelable, because the destroy is a "you can".
			var vc_df := false
			for vc_i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
				if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, vc_i)) in CustomEffectsMonsters1.DARK_FUSION_LISTERS_M1:
					vc_df = true
					break
			if vc_df:
				var vc_pred := func(_d, _pl, zz, _idx): return zz < 10
				var vc_kill := func(pk: Dictionary) -> void:
					CustomDuelOps.destroy_zone(duel, int(pk["p"]), int(pk["z"]))
				CustomDuelOps.choose_zone_then(duel, p, vc_pred, true, false, vc_kill, "", true))
	# The invariant describes this destruction, not any older copy of the card.
	if not destruction.is_empty() and int(destruction.gy_slot) >= 0:
		var inv_state := CustomDuelOps.state(duel)
		inv_state["invariant_gy_at_hook"] = int(inv_state.get("invariant_gy_at_hook", 0)) + 1
		print("  !! INVARIANT GY-AT-HOOK VIOLATED: card=", cid, " p=", p, " event=", destruction.id, " already committed before on_destroyed")
	# Skill Drain negates "the effects of all face-up monsters while they are face-up on the field" (2644). Every
	# branch below is a trigger that resolves AFTER the card has been destroyed and sent to the GY, so the card is
	# not on the field when its effect applies and Skill Drain cannot negate it. Those branches are deliberately
	# not gated on drain; the branches in this file that DO act while the card is face-up still are.
	if cid == 3183 and CustomDuelOps.free_monster_zone(duel, p) >= 0 \
			and _wu_fusion_summoned(duel, p):
		# Wake Up Your Elemental HERO: "If this Fusion Summoned card is destroyed: Special Summon 1 Warrior monster
		# from your hand or Deck." Warrior is race 15. Hand first, then Deck, one pick.
		var wd_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 15
		if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, wd_pred, true) >= 0:
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, wd_pred, true, func(wi: int) -> void:
				if wi >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, wi, p, true, false))
		elif CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, wd_pred, true) >= 0:
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, wd_pred, true, func(wi2: int) -> void:
				if wi2 >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, wi2, p, true, false))
	if cid == 3263 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
		# Elemental HERO Core: "When this card is destroyed by battle or card effect: You can target 1 Level 8 or
		# lower 'Elemental HERO' Fusion Monster in your Graveyard; Special Summon it, ignoring its Summoning
		# conditions." Ignoring conditions is the engine's own flag on special_summon_from_pile.
		var co_pred := func(d, idx, _s) -> bool:
			return CustomDuelOps.is_extra_deck_monster(d, idx) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.monster_level(d, idx) <= 8
		if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, co_pred, true) >= 0:
			CustomDuelOps.optional_effect(duel, p, 3263, func() -> void:
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, co_pred, true, func(ci: int) -> void:
					if ci >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, ci, p, true, false, -1, true)))
	p &= 1
	var opp = 1 - p
	# Pandemonium (3078): an Archfiend destroyed and sent to the GY, except by battle -> owner adds a lower-Level Archfiend from the Deck
	# Pandemonium (3078) is a Field SPELL, so its trigger is not a monster's effect and Skill Drain does not touch it:
	# the drain term that used to sit in this condition is why the Archfiend search never happened under drain.
	# MEASURED 2026-12-10, drain_spell_effects_probe arm 7.
	if not by_battle and cid in CustomDuelOps.ARCHFIEND_IDS and (CustomDuelOps.has_faceup_id(duel, 0, 3078) or CustomDuelOps.has_faceup_id(duel, 1, 3078)):
		var pd_gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, cid)
		var pd_lv: int = -1
		if pd_gi >= 0:
			pd_lv = CustomDuelOps.monster_level(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, pd_gi))
		else:
			pd_lv = int(CustomDuelOps.state(duel).get("destroyed_levels", {}).get(str(p * 10000 + cid), -1))
		if pd_lv >= 0:
			var pd_pred := func(d, idx, _s): return CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ARCHFIEND_IDS and CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_level(d, idx) < pd_lv
			if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, pd_pred, true) >= 0:
				CustomDuelOps.optional_effect(duel, p, 3078, func() -> void:
					# "add 1 Archfiend monster with a lower Level than the destroyed card from your Deck to your hand" is the
					# player's choice of WHICH Archfiend. This body used to score the Deck and add the winner with no list
					# window; choose_pile_then opens the engine's list and keeps the scored pick only when there is nobody to
					# ask (CPU, net, replay). Cell: lane_pick_3078.json.
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, pd_pred, true, func(pd_di: int) -> void:
						if pd_di >= 0:
							CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, pd_di)
							CustomDuelOps.shuffle_deck(duel, p)))
	match cid:
		3230: # Yubel: "When this face-up card is destroyed and sent to the GY, except by its own effect: You can
			# Special Summon 1 'Yubel - Terror Incarnate' from your hand, Deck, or GY." Its own End Phase
			# tribute-or-destroy clause destroys this card itself and that destruction is excluded: the arm marks the
			# card in yubel_own_destroy before it calls destroy_zone and the mark is consumed here.
			var yu_own: Array = CustomDuelOps.state(duel).get("yubel_own_destroy", [])
			var yu_by_self: bool = yu_own.size() == 2 and int(yu_own[0]) == 3230 and int(yu_own[1]) == CustomDuelOps.turn_number(duel)
			if yu_by_self:
				CustomDuelOps.state(duel).erase("yubel_own_destroy")
			elif _yubel_ss_available(duel, p, 3231):
				CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text(
					"يوبل: هل تريد استدعاء خاصا لـ يوبل - التجسيد المرعب من اليد أو المجموعة أو المقبرة؟",
					"Yubel: ¿Invocar por Procedimiento Especial a Yubel - El Terror Encarnado de la mano, Deck o Cementerio?",
					"Yubel: Special Summon 1 Yubel - Terror Incarnate from your hand, Deck, or GY?"),
					func() -> void:
						_yubel_ss_from_hand_deck_gy(duel, p, 3231))
		3232: # Spirit of Yubel: "If this card is destroyed: You can Special Summon 1 of your 'Yubel' that is banished
			# or in your hand, Deck, or GY."
			CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text(
				"روح يوبيل: هل تريد استدعاء يوبل من البطاقات المستبعدة أو اليد أو المجموعة أو المقبرة؟",
				"Espíritu de Yubel: ¿Invocar por Procedimiento Especial a un Yubel desterrado o en la mano, Deck o Cementerio?",
				"Spirit of Yubel: Special Summon 1 of your Yubel that is banished or in your hand, Deck, or GY?"),
				func() -> void:
					_yubel_ss_any(duel, p, [CustomDuelOps.LOC_BANISH, CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]))
		3184: # Elemental HERO Darkbright: "If this card is destroyed by battle and sent to the Graveyard: Target 1
			# monster your opponent controls; destroy that target." The predicate reads a raw id rather than
			# is_monster(), which is false for Fusion Monsters (a legal target here).
			if by_battle:
				var db_pred := func(d, pl, zz, idx) -> bool: return pl == opp and zz < 5 and CustomDuelOps.raw_id(d, idx) != 0
				CustomDuelOps.choose_zone_then(duel, p, db_pred, true, true, func(pick) -> void:
					if not pick.is_empty():
						CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"])))
		3512: # Timaeus the Knight of Destiny: destroyed by battle -> may Special Summon 3 Legendary Knights
			CustomLegendary.on_knight_of_destiny_destroyed(duel, p, by_battle)
		3187: # Elemental HERO Shadow Mist: sent to the GY -> the player may add 1 "HERO" monster from the Deck to the hand
			# Sent to the GY is the trigger: the card is in the Graveyard when this resolves, so it is not a face-up
			# monster and Skill Drain has nothing to negate. A2 removed this gate; the 3187 "Change" lift (1d593d17)
			# rewrote this branch and put it back, which is why the class census has to be re-run after a rewrite.
			if CustomDuelOps.can_hopt(duel, p, 3187):
				# (except another copy of this card). The player picks: choose_pile_then, never the scored pick, because the
				# text gives the choice to the player.
				var sm_flt := func(d, idx, _s) -> bool:
					var hr: int = CustomDuelOps.raw_id(d, idx)
					return CustomDuelOps.is_monster(d, idx) and hr != 3187 and CustomDuelOps.is_hero_cid(hr)
				var sm_add: Callable = func() -> void:
					# The card printed ONE limit for both effects; this clause shipped with none until 2026-12-10.
					CustomDuelOps.mark_hopt(duel, p, 3187)
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, sm_flt, false, func(di: int) -> void:
						if di >= 0:
							CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, di)
							CustomDuelOps.shuffle_deck(duel, p))
				# The text says "you can": the player is offered the add, not handed it. The CPU/net/replay path has no
				# local choice, and ask_or_queue runs the body there, so those arms are unchanged.
				# The card is in the Graveyard and no candidate is in the Deck: opening the "activate?" window here
				# is a dead dialog the player has to dismiss. The predicate is the same one the add uses.
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, sm_flt, false) >= 0:
					CustomDuelOps.optional_effect(duel, p, 3187, sm_add)
		3269: # Elemental HERO Flash: only the battle-destroyed copy that actually reaches its owner's GY.
			if by_battle and not destruction.is_empty():
				destruction["on_gy"] = func(rec: Dictionary) -> void: _flash_offer(duel, rec)
		3315: # Wroughtweiler: destroyed by battle and sent to the GY -> add 1 "Elemental HERO" card and 1 "Polymerization"
			if by_battle:
				var wr_hero := func(d, idx, _s) -> bool: return CustomDuelOps.name_matches(d, idx, "elemental hero")
				var wr_poly := func(d, idx, _s) -> bool:
					var wr_pc: int = CustomDuelOps.raw_id(d, idx)
					return wr_pc == CustomDuelOps.NATIVE_POLYMERIZATION or wr_pc == 1034
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, wr_hero, true) >= 0:
					# The index the callback receives IS the player's pick: re-querying with choose_pile_card here
					# would hand back the scoring pick (highest ATK) and silently discard what he clicked.
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, wr_hero, true, func(wh: int) -> void:
						if wh >= 0:
							CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, wh))
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, wr_poly, true) >= 0:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, wr_poly, true, func(wp: int) -> void:
						if wp >= 0:
							CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, wp))
		3942: # Masked Dragon: "When this card is destroyed by battle and sent to the Graveyard: You can Special
			# Summon 1 Dragon-Type monster with 1500 or less ATK from your Deck." Battle only - the text says so, and an
			# effect destruction must not fire it. Deck only, race 1 is Dragon, and the ceiling is the ORIGINAL printed
			# ATK (base_atk), because the condition reads the card and not the board. Same deferred-until-grave shape as
			# 3141: the destruction is still settling when this runs, so the summon waits for the card to arrive.
			if by_battle and not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var md_flt := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 1 and CustomDuelOps.base_atk(d, idx) <= 1500 and CustomDuelOps.raw_id(d, idx) != 3942
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, md_flt, true) >= 0:
					var md_summon: Callable = func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, md_flt, true, func(md_di: int) -> void:
							if md_di < 0:
								return
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, md_di, p, true, false)
							CustomDuelOps.shuffle_deck(duel, p))
					CustomDuelOps.defer_until_grave(duel, p, 3942, func() -> void: CustomDuelOps.optional_effect(duel, p, 3942, md_summon))
		3141: # Red-Eyes Baby Dragon: destroyed by battle -> SS a Red-Eyes from the Deck, equip itself to it
			if by_battle and not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var bb_flt := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "red-eyes") and CustomDuelOps.monster_level(d, idx) <= 7 and CustomDuelOps.raw_id(d, idx) != 3141
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, bb_flt, true) >= 0:
					var bb_summon: Callable = func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, bb_flt, true, func(bb_di: int) -> void:
							if bb_di < 0:
								return
							var bb_nz: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, bb_di, p, true, false)
							CustomDuelOps.shuffle_deck(duel, p)
							var bb_gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3141)
							if bb_nz >= 0 and bb_gi >= 0:
								_equip_monster_to(duel, p, CustomDuelOps.LOC_GRAVE, bb_gi, bb_nz)
							elif bb_nz >= 0:
								# Destroyed by battle: the card is not in the GY yet, so the equip is finished when it gets there
								CustomDuelOps.state(duel).get_or_add("bb_pending", {})[str(p)] = bb_nz)
					# Same queued zone->GY race as 2870: the summoned Red-Eyes would be taken by it. Same shape as 2870 too:
					# destroyed_optional keeps the wait on the owner's machine and sends the command from the resolver.
					CustomDuelOps.destroyed_optional(duel, p, 3141, by_battle, bb_summon)
		3133: # Red-Eyes Alternative Black Dragon: SS a Level 7 or lower Red-Eyes from the GY
			if (by_battle or opp_effect) and not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var alt_flt := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "red-eyes") and CustomDuelOps.monster_level(d, idx) <= 7 and CustomDuelOps.raw_id(d, idx) != 3133 and CustomDuelOps.raw_id(d, idx) != 2627
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, alt_flt, true) >= 0:
					var alt_summon: Callable = func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, alt_flt, true, func(alt_gi: int) -> void:
							if alt_gi < 0:
								return
							var alt_rid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, alt_gi))
							var alt_nz: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, alt_gi, p, true, false)
							if alt_nz >= 0 and alt_rid in CustomDuelOps.NATIVE_RED_EYES:
								# Its original ATK becomes doubled.
								var alt_atk: int = CustomDuelOps.base_atk(duel, CustomDuelOps.zone_idx(duel, p, alt_nz))
								CustomDuelOps.add_stat_mod(duel, p, alt_nz, alt_atk, 0, false))
					CustomDuelOps.optional_effect(duel, p, 3133, alt_summon)
		2803: # Newdoria
			if by_battle:
				var pick_run1069 := func(pick) -> void:
					CustomDuelOps.destroy_zone(duel, int(pick["p"]), int(pick["z"]))
				CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, zz, _idx): return zz < 5, true, true, pick_run1069)
		2844: # Birdface: efecto opcional ("puedes")
			if by_battle:
				# "add 1 'Harpie Lady' from your Deck to your hand" is a NAME search, not an id lookup: the engine's own
				# equality test (f541c10) pairs 61 Harpie Lady with 1249 Cyber Harpie, so both are legal answers, and the
				# player chooses which copy when there is more than one. It used to look up NATIVE_HARPIE_LADY (61) with
				# find_pile_index_by_id, which took the first 61 in deck order and could not see 1249 at all.
				var birdface_flt := func(d, idx, _s) -> bool: return CustomDuelOps.name_matches(d, idx, "harpie lady")
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, birdface_flt, true) >= 0:
					var birdface_take: Callable = func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, birdface_flt, true, func(bf_i: int) -> void:
							if bf_i >= 0:
								CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, bf_i))
					if not CustomDuelOps.ask_optional(duel, p, CustomDuelOps.effect_prompt(duel, 2844), birdface_take):
						birdface_take.call()
		2850: # Yomi Ship: "Destroy the monster that destroyed this card" is resolved in on_battle_end (it needs the attacker).
			pass
		2866: # Helpoemer: at end of opp BP discard 1 random
			if by_battle:
				# "End of your opponent's Battle Phase": if it died on its own controller's turn, that is the next turn.
				CustomDuelOps.schedule_delayed(duel, CustomDuelOps.turn_number(duel) + (1 if CustomDuelOps.turn_player(duel) == (p & 1) else 0), CustomDuelOps.PHASE_M2, p, 2866, "helpoemer_discard", {})
		2870: # Pyramid Turtle: SS Zombie <= 2000 DEF from Deck; efecto opcional ("puedes")
			if by_battle and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				# "You can Special Summon 1 Zombie monster with 2000 or less DEF from your Deck": optional, and the
				# player chooses which Zombie (the automatic pick always took the highest ATK one).
				var turtle_flt := func(d, idx, _s) -> bool: return CustomDuelOps.monster_race(d, idx) == 2 and CustomDuelOps.base_def(d, idx) <= 2000
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, turtle_flt, true) >= 0:
					var turtle_summon: Callable = func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, turtle_flt, true, func(zi: int) -> void:
							if zi >= 0 and CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, zi, p, true, false) >= 0:
								# A search from the Deck leaves the rest of the order known: shuffle like the other searches.
								CustomDuelOps.shuffle_deck(duel, p))
					# The destroyed card's own queued zone->GY move would take the summoned Zombie: wait until it is in the GY (on the
					# owner's machine, where that move happens). On the machine resolving a REMOTE Turtle the wait can never finish,
					# so destroyed_optional asks now and the ask travels to the owner as a command.
					CustomDuelOps.destroyed_optional(duel, p, 2870, by_battle, turtle_summon)
		2877: # Kryuel: "toss a coin and call it. If you call it right, destroy 1 monster on your opponent's side"
			if by_battle:
				# The card's printed text asks the player to CALL the face, so the call window comes first
				# (coin_toss_call_then) and the branch is right/wrong (coin_call_right), not the raw face. The face
				# the player called survives Second Coin Toss (2726): the re-roll is offered inside coin_toss_then and
				# changes the coin, never the call, so the consequence still waits for the toss that counts.
				var kryuel_after_toss := func(_coin: int) -> void:
					if not CustomDuelOps.coin_call_right(duel):
						return
					var pick_run1098 := func(pick) -> void:
						CustomDuelOps.destroy_zone(duel, opp, int(pick["z"]))
					CustomDuelOps.choose_zone_then(duel, p, func(_d, pl, zz, _idx): return pl == opp and zz < 5, true, true, pick_run1098)
				CustomDuelOps.coin_toss_call_then(duel, p, kryuel_after_toss)
		2903: # Apprentice Magician: SS Lv<=2 Spellcaster FD DEF
			if by_battle and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				# "You can Special Summon 1 Level 2 or lower Spellcaster from your Deck": optional, the player picks.
				var ap_flt := func(d, idx, _s) -> bool: return CustomDuelOps.monster_race(d, idx) == 18 and CustomDuelOps.monster_level(d, idx) <= 2
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, ap_flt, true) >= 0:
					var ap_run := func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, ap_flt, true, func(si: int) -> void:
							CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_DECK, si, p, false, true))
					# The destroyed card's own zone->GY move is still queued here: summoning now would put the
					# replacement in the zone that move is about to empty, and the move takes it to the GY. Same shape as 2870:
					# destroyed_optional keeps the wait on the owner's machine and sends the command from the resolver.
					CustomDuelOps.destroyed_optional(duel, p, 2903, by_battle, ap_run)
		2931: # Pixie Knight: Spell from GY to top of Deck
			if by_battle and not CustomDuelOps.is_necrovalley_active(duel):
				# c35429292: the OPPONENT selects the Spell in the owner's GY.
				CustomDuelOps.pick_pile_then(duel, opp, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.is_spell(d, idx), false, func(si: int) -> void:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, si, p, CustomDuelOps.LOC_DECK),
					CustomDuelOps.lang_text("اختر بطاقة سحر من مقبرة الخصم", "Elige una Magia del Cementerio rival", "Choose a Spell in your opponent's GY"))
		3026: # Guardian Tryce: destroyed and sent to the GY -> SS the monster Tributed for its Tribute Summon (from the GY)
			var tr_id: int = int(CustomDuelOps.pflags(duel, p).get("tryce_tribute_id", 0))
			CustomDuelOps.set_pflag_net(duel, p, "tryce_tribute_id", 0)
			if tr_id > 0 and not CustomDuelOps.is_necrovalley_active(duel) and not CustomDuelOps.net_remote_owner(duel, p) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var tr_gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, tr_id)
				if tr_gi >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, tr_gi, p, true, false)
		3000: # Dark Flare Knight: SS Mirage Knight from hand or Deck
			if by_battle and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				# c13722870: mandatory (no "You can").
				for srcloc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
					var mi = CustomDuelOps.find_pile_index_by_id(duel, p, srcloc, 3034)
					if mi >= 0:
						CustomDuelOps.special_summon_from_pile(duel, p, srcloc, mi, p, true, false)
						break
		3001: # Agido: roll die SS Fairy of matching Lv from GY
			if by_battle and not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var droll = CustomDuelOps.dice_roll(duel, p)
				var pred_agido = func(d, idx, _s):
					var lv = CustomDuelOps.monster_level(d, idx)
					return CustomDuelOps.monster_race(d, idx) == 17 and (lv == droll or (droll == 6 and lv >= 6))
				var fi = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, pred_agido, true)
				if fi >= 0:
					var agido_summon: Callable = func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, pred_agido, true, func(si: int) -> void:
							if si >= 0:
								CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, si, p, true, false))
					CustomDuelOps.optional_effect(duel, p, 3001, agido_summon)
		3038: # Kaiser Glider: bounce 1 monster
			var pick_run1131 := func(pick) -> void:
				CustomDuelOps.bounce_zone(duel, int(pick["p"]), int(pick["z"]))
			CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, zz, _idx): return zz < 5, true, true, pick_run1131)
		3064: # Keldo: shuffle 2 from opp GY into Deck
			if by_battle and not CustomDuelOps.is_necrovalley_active(duel):
				# Mandatory "Target 2 cards in your opponent's GY": the player picks them (second pick after the first moved).
				var kd_flt := func(_d, _idx, _s) -> bool: return true
				CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_GRAVE, kd_flt, true, func(g1: int) -> void:
					CustomDuelOps.move_pile_card(duel, opp, CustomDuelOps.LOC_GRAVE, g1, opp, CustomDuelOps.LOC_DECK)
					CustomDuelOps.pick_pile_then(duel, p, opp, CustomDuelOps.LOC_GRAVE, kd_flt, true, func(g2: int) -> void:
						CustomDuelOps.move_pile_card(duel, opp, CustomDuelOps.LOC_GRAVE, g2, opp, CustomDuelOps.LOC_DECK)
						CustomDuelOps.shuffle_deck(duel, opp)))
		3097: # Granadora: take 2000 dmg
			CustomDuelOps.damage(duel, p, 2000, false)
		3002: # Zolga destroyed: not a Tribute (see on_sent_to_gy)
			CustomDuelOps.set_pflag_net(duel, p, "zolga_destroyed", true)
		3126: # Balloon Lizard: counters x 400 damage to the controller of the card that destroyed it
			var bl_counters: Dictionary = CustomDuelOps.state(duel)["counters"]
			var bl_key: String = ""
			for bl_z in 5:
				var bl_k: String = "%d:%d:balloon" % [p, bl_z]
				if int(bl_counters.get(bl_k, 0)) > 0 and (CustomDuelOps.zone_idx(duel, p, bl_z) == 0 or CustomDuelOps.zone_id(duel, p, bl_z) == 3126):
					bl_key = bl_k
					if CustomDuelOps.zone_idx(duel, p, bl_z) == 0:
						break
			if bl_key != "":
				var bl_n: int = int(bl_counters[bl_key])
				bl_counters.erase(bl_key)
				CustomDuelOps.damage(duel, opp if (by_battle or opp_effect) else p, bl_n * 400, false)
		3127: # Lord Poison: SS Plant from GY except Lord Poison
			if by_battle and not CustomDuelOps.is_necrovalley_active(duel) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				# Mandatory "Target 1 Plant monster in your GY, except Lord Poison": the player picks it.
				CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.monster_race(d, idx) == 13 and CustomDuelOps.raw_id(d, idx) != 3127, true, func(pi: int) -> void:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, pi, p, true, false))


## 3204 The Shining: add up to `left` banished Elemental HERO monsters to the hand, one pick at a time.
## The second pick is offered only while a legal target remains, which is what "up to 2" means here.
static func _the_shining_pick(duel, p: int, left: int) -> void:
	if left <= 0:
		return
	var ts_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS
	if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_BANISH, ts_pred, true) < 0:
		return
	CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_BANISH, ts_pred, true, func(ts_i: int) -> void:
		if ts_i < 0:
			return
		CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_BANISH, ts_i)
		_the_shining_pick(duel, p, left - 1))


static func on_sent_to_gy(duel, p: int, cid: int, from_loc: int, opp_effect: bool) -> void:
	p &= 1
	if cid == 4003:
		# Sharvara: "If this card is sent to the GY: You can Set 1 'Unchained' Spell/Trap directly from your Deck."
		_sharvara_set(duel, p)
	var opp = 1 - p
	# Ojamagic (3255, a Spell): reached through this hook because CustomCardEffects.on_sent_to_gy and the
	# harness card_event "sent_gy" both route here. Fires once, from the hand or the field only.
	if cid == CustomOjama.MAGIC:
		CustomOjama.ojamagic_sent_to_gy(duel, p, from_loc)
	match cid:
		3707: # Masked HERO Fountain clause 2: "If this card is sent to the GY by card effect, or to activate a card
			# effect: You can Set 1 "Mask Change" from your Deck or GY." Mask Change is 3697 (kind 0, a Spell, custom).
			# The route is this hook: on Core the battle path does not reach it (custom_card_effects.gd:1454-1456 says
			# the battle deaths go to the trap hook), so everything that arrives here was sent by a card effect - which
			# is the printed condition. Slot 1: clause 1 is the hand reveal-and-summon on slot 0.
			if CustomDuelOps.can_hopt(duel, p, 3707, 1):
				var mc_pred := func(d, idx, _s) -> bool: return CustomDuelOps.raw_id(d, idx) == 3697
				var mc_has_deck: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, mc_pred, true) >= 0
				var mc_has_gy: bool = CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, mc_pred, true) >= 0
				var mc_set := func(mc_loc: int) -> void:
					CustomDuelOps.choose_pile_then(duel, p, mc_loc, mc_pred, true, func(mc_i: int) -> void:
						if mc_i >= 0:
							CustomDuelOps.set_st_from_pile(duel, p, mc_loc, mc_i, p, false))
				var mc_body := func() -> void:
					if not CustomDuelOps.can_hopt(duel, p, 3707, 1):
						return
					CustomDuelOps.mark_hopt(duel, p, 3707, 1)
					if mc_has_deck and mc_has_gy:
						var mc_title := CustomDuelOps.lang_text("اختر مكان تغيير القناع", "Elige de dónde poner Cambio de Máscara", "Choose where to Set Mask Change from")
						var mc_labels := [CustomDuelOps.lang_text("مجموعتك", "Tu Deck", "Your Deck"), CustomDuelOps.lang_text("مقبرتك", "Tu Cementerio", "Your Graveyard")]
						if CustomDuelOps.ask_or_queue(duel, p, func() -> bool:
							return CustomDuelOps.ask_pick(duel, p, mc_title, mc_labels, [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE], mc_set)):
							return
					mc_set.call(CustomDuelOps.LOC_DECK if mc_has_deck else CustomDuelOps.LOC_GRAVE)
				if mc_has_deck or mc_has_gy:
					CustomDuelOps.optional_effect(duel, p, 3707, mc_body)
		3709: # Destiny HERO - Drawhand clause 2: "During the next Standby Phase after this card was sent to the GY"
			# Rider: "but banish it when it leaves the field". IMPLEMENTED - this note said NAMED GAP until 2026-12-16 and
			# was wrong on both halves. The arming happens in _execute_delayed "revive_drawhand"
			# (CustomDuelOps.arm_banish_on_leave(duel, p, 3709)), and the redirect is consulted by the write itself
			# (duel_prims.gd f544300 -> banishes_on_leave_entry), which covers every route into the Graveyard including
			# battle, with the 0x79 removal handler beside it for the animation. Measured, not inferred: the destroy
			# route in hero97_drawhand.json (cell 3) and the battle route in hero97_bol_battle2.json (cell 1), both
			# GREEN. The arming is a COUNT keyed by (player, card id), so two copies of 3709 under one player share it -
			# that is why the key is a count rather than a flag, and it is unmeasured.
			# What the old note had right: the arming cannot be done from HERE. The engine's destroy route puts the
			# card in the Graveyard AFTER this hook runs (measured: grave_count=0 and find_pile_index_by_id -1 at hook
			# time, and the same again from after_queue), so this hook schedules the revive and the revive arms the
			# rider. The destruction-replacement entry (CustomDuelOps.destruction_replacement_picks /
			# replace_destruction) covers the other shape: a destruction PREVENTED by banishing from the Graveyard,
			# not a destroyed card sent elsewhere.
			# The schedule is the card's own turn only (schedule_delayed_on_turn_of), because "the next Standby Phase"
			# is the controller's, and a plain turn counter cannot tell whose Standby it is.
			CustomDuelOps.schedule_delayed_on_turn_of(duel, CustomDuelOps.turn_number(duel) + 1, CustomDuelOps.PHASE_SP, p, 3709, "revive_drawhand", {})
		3204: # Elemental HERO The Shining: "When this card is sent from the field to the Graveyard: You can target up to 2
			# of your banished Elemental HERO monsters; add those targets to your hand." "Up to 2" is one optional
			# activation and then up to two picks: the second pick is only offered while a legal target is left.
			# Implemented 2026-12-09 (lane hero 25-34); before this the clause had no handler anywhere and
			# lane_hero2534_gaps.json held the declared red that showed it.
			if from_loc < 11:
				var ts_pred := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.raw_id(d, idx) in CustomDuelOps.ELEMENTAL_HERO_IDS
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_BANISH, ts_pred, true) >= 0:
					CustomDuelOps.optional_effect(duel, p, 3204, func() -> void:
						_the_shining_pick(duel, p, 2))
		3140: # Black Metal Dragon: sent from the field to the GY -> add a Red-Eyes card from the Deck
			if from_loc < 11:
				var bm_flt := func(d, idx, _s) -> bool: return CustomDuelOps.name_matches(d, idx, "red-eyes")
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, bm_flt, true) >= 0:
					var bm_add: Callable = func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, bm_flt, true, func(bm_i: int) -> void:
							if bm_i >= 0:
								CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, bm_i))
					CustomDuelOps.optional_effect(duel, p, 3140, bm_add)
		3141: # Red-Eyes Baby Dragon: sent to the GY while equipped -> add a Level 1 Dragon
			var bbp: Dictionary = CustomDuelOps.state(duel).get("bb_pending", {})
			if from_loc < 5 and bbp.has(str(p)):
				var bbp_z: int = int(bbp[str(p)])
				bbp.erase(str(p))
				var bbp_gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 3141)
				if bbp_gi >= 0 and CustomDuelOps.zone_idx(duel, p, bbp_z) != 0:
					_equip_monster_to(duel, p, CustomDuelOps.LOC_GRAVE, bbp_gi, bbp_z)
			if from_loc == CustomDuelOps.LOC_FIELD_ST:
				var bd_flt := func(d, idx, _s) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == 1 and CustomDuelOps.monster_level(d, idx) == 1 and CustomDuelOps.raw_id(d, idx) != 3141
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, bd_flt, true) >= 0:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, bd_flt, true, func(bd_i: int) -> void:
						if bd_i >= 0:
							CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, bd_i), true)
				elif CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, bd_flt, true) >= 0:
					CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, bd_flt, true, func(bd_i: int) -> void:
						if bd_i >= 0:
							CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, bd_i), true)
		2908: # Neko Mane King: during opp turn if sent to GY by opp effect -> End Phase
			if opp_effect and CustomDuelOps.turn_player(duel) == opp:
				CustomDuelOps.set_pflag_net(duel, opp, "force_ep_turn", CustomDuelOps.turn_number(duel))
		2996: # Outstanding Dog Marron: shuffle into Deck
			var gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, 2996)
			if gi >= 0:
				CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, CustomDuelOps.LOC_DECK)
				CustomDuelOps.shuffle_deck(duel, p)
		3002: # Zolga: only when Tributed for a Tribute Summon. on_destroyed runs first for destruction (battle or effect),
			# so a destroyed Zolga must not gain the 2000 LP.
			if from_loc < 5:
				var zg_pf: Dictionary = CustomDuelOps.pflags(duel, p)
				if bool(zg_pf.get("zolga_destroyed", false)):
					zg_pf["zolga_destroyed"] = false
				else:
					CustomDuelOps.heal(duel, p, 2000)
		3020, 3056: # Fear from the Dark / Despair from the Dark: opp effect -> SS
			if opp_effect and (from_loc == CustomDuelOps.LOC_HAND or from_loc == CustomDuelOps.LOC_DECK) and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, cid)
				if gi >= 0:
					CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, true, false)
		3090: # D.D. Scout Plane banished tracking handled via banish scan on EP
			pass
		3115: # Pinch Hopper: sent from field to GY -> SS Insect from hand
			if from_loc < 11 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
				var ph_pred := func(d, idx, _s): return CustomDuelOps.monster_race(d, idx) == 10
				if CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_HAND, ph_pred, true) >= 0:
					var ph_run := func() -> void:
						CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, ph_pred, true, func(hi: int) -> void:
							if hi >= 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
								CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p, true, false))
					CustomDuelOps.optional_effect(duel, p, 3115, ph_run)


static func on_spell_resolved(duel, _cast_p: int) -> void:
	if CustomDuelOps.is_skill_drain_active(duel):
		return
	var cast_p = _cast_p & 1
	var gy_n = CustomDuelOps.pile_count(duel, cast_p, CustomDuelOps.LOC_GRAVE)
	var is_pot = gy_n > 0 and CustomDuelOps.name_matches(duel, CustomDuelOps.pile_idx(duel, cast_p, CustomDuelOps.LOC_GRAVE, gy_n - 1), "pot of greed")
	for pl in 2:
		for z in 5:
			if CustomDuelOps.zone_idx(duel, pl, z) == 0 or not CustomDuelOps.is_face_up(duel, pl, z):
				continue
			var cid = CustomDuelOps.zone_id(duel, pl, z)
			if cid in [2899, 3046]:
				CustomDuelOps.add_counter(duel, pl, z, "spell", 1)
			elif cid in [2936, 2962, 2970]:
				if CustomDuelOps.get_counter(duel, pl, z, "spell") < 3:
					CustomDuelOps.add_counter(duel, pl, z, "spell", 1)
			elif cid == 3093 and is_pot and CustomDuelOps.is_atk_pos(duel, pl, z): # Spirit of the Pot of Greed: Pot of Greed activator draws 1 extra card
				CustomDuelOps.draw(duel, cast_p, 1)


static func on_standby_tick(duel, turn_p: int) -> void:
	turn_p &= 1
	var opp = 1 - turn_p
	var t = CustomDuelOps.turn_number(duel)
	# Earthbound Immortal Chacu Challhua (3981): "While this card is in Defense Position, your opponent cannot conduct
	# their Battle Phase." Armed at the OPPONENT's own Standby Phase and for that turn, because duel_port_m.gd:197
	# CLEARS skip_bp_turn when it reads it - a value written once and left would be consumed by the first Battle Phase
	# it stopped and never re-armed. LIMIT, stated rather than papered over: a Chacu switched to Defense Position
	# during the opponent's own turn, after their Standby Phase, does not arm it for that turn.
	for cc_p in 2:
		if cc_p == turn_p:
			continue
		for cc_z in 5:
			if CustomDuelOps.zone_id(duel, cc_p, cc_z) == 3981 and CustomDuelOps.is_face_up(duel, cc_p, cc_z) \
					and not CustomDuelOps.is_atk_pos(duel, cc_p, cc_z) and not CustomDuelOps.is_skill_drain_active(duel):
				CustomDuelOps.set_pflag_net(duel, turn_p, "skip_bp_turn", t)
	# 3704 Destiny HERO - Double Dude: "During your Standby Phase, if this card is in your GY: You can Special Summon
	# 2 "Double Dude Tokens" (Warrior/DARK/Level 4/ATK 1000/DEF 1000) to your side of the field. You cannot Special
	# Summon other monsters the turn you activate this effect." Optional, so it is offered and the answer decides.
	# The pack carries no card row for a Double Dude Token (only Ojama Token 1924 exists), so the two tokens follow
	# Cobra Jar (2882): token slot 0 with the printed 1000/1000 and a zone flag naming them. Their Type, Attribute and
	# Level are the slot's, NOT the printed Warrior/DARK/Level 4, so any effect that reads Type, Attribute or Level
	# of these tokens reads the slot's. The printed lock ("you cannot Special Summon other monsters the turn you
	# activate this effect") is NOT enforced, but special_locked is the wrong place to look for the reason: it is the
	# hand-menu gate. The gate a summon actually passes is CustomDuelOps.ss_lock_refuses, which enforces per-turn
	# locks by ss_lock_kind with one exception arm per kind, and cannot_summon_until_turn is already its
	# no-exception case. A lock for this card is a writer and a kind, not a new engine mechanism. Corrected
	# 2026-12-11 on dd07cbe7.
	# Double Dude 3704: "if this card is in your Graveyard" - the effect applies from the GY, so no drain gate.
	if CustomDuelOps.free_monster_zone(duel, turn_p) >= 0 \
			and CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_GRAVE, 3704) >= 0 \
			and CustomDuelOps.can_hopt(duel, turn_p, 3704, 1):
		CustomDuelOps.optional_effect(duel, turn_p, 3704, func() -> void:
			CustomDuelOps.mark_hopt(duel, turn_p, 3704, 1)
			for dd_i in 2:
				var dd_z: int = CustomDuelOps.spawn_token(duel, turn_p, 0, false, 1000, 1000)
				if dd_z < 0:
					break
				CustomDuelOps.set_zflag_net(duel, turn_p, dd_z, "double_dude_token", true))
	# 3627 Destiny HERO - Departed: "During your Standby Phase, if this card is in your Graveyard: Special Summon it
	# in face-up Attack Position to your opponent's side of the field." Mandatory, so no dialog. Its two banish riders
	# ("destroyed by battle: banish it instead" and "a card effect would send it from the hand or Deck: banish it
	# instead") are NOT implemented: the tree has no replacement for a hand/Deck send and the battle half is per-card
	# glue in on_destroyed that nothing here can reach without inventing a hook.
	# Departed 3627: "if this card is in your Graveyard" - the effect applies from the GY, so no drain gate.
	var dp_i: int = CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_GRAVE, 3627)
	if dp_i >= 0 and CustomDuelOps.free_monster_zone(duel, opp) >= 0:
		CustomDuelOps.special_summon_from_pile(duel, turn_p, CustomDuelOps.LOC_GRAVE, dp_i, opp, true, false)
	# 3626 Destiny HERO - Captain Tenacious: "During your Standby Phase: You can Special Summon 1 "Destiny HERO"
	# monster from your GY that was destroyed by battle since your last Standby Phase, if you controlled this face-up
	# card when it was destroyed." The battle-death record (bd_gy) is kept per player, not per watcher, so the last
	# clause is read as "this card is face-up on your field now": nothing in the tree records which face-up cards a
	# player had at the moment of a death, and adding that state for one card would be a new engine mechanism. The
	# record entry is cleared when the summon happens, so one death cannot be used twice.
	if not CustomDuelOps.is_skill_drain_active(duel):
		var ct_up := false
		for ct_z in 5:
			if CustomDuelOps.zone_id(duel, turn_p, ct_z) == 3626 and CustomDuelOps.is_face_up(duel, turn_p, ct_z):
				ct_up = true
		if ct_up and CustomDuelOps.free_monster_zone(duel, turn_p) >= 0:
			var ct_pred := func(d, idx, _s) -> bool:
				return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "destiny hero") \
					and CustomDuelOps.was_battle_destroyed(d, turn_p, CustomDuelOps.raw_id(d, idx))
			if CustomDuelOps.choose_pile_card(duel, turn_p, CustomDuelOps.LOC_GRAVE, ct_pred, true) >= 0:
				CustomDuelOps.optional_effect(duel, turn_p, 3626, func() -> void:
					CustomDuelOps.choose_pile_then(duel, turn_p, CustomDuelOps.LOC_GRAVE, ct_pred, true, func(ct_t: int) -> void:
						if ct_t < 0:
							return
						var ct_cid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, turn_p, CustomDuelOps.LOC_GRAVE, ct_t))
						if CustomDuelOps.special_summon_from_pile(duel, turn_p, CustomDuelOps.LOC_GRAVE, ct_t, turn_p, true, false) >= 0:
							CustomDuelOps.clear_battle_destroyed(duel, turn_p, ct_cid)))
	# 3633 Destiny HERO - Fear Monger: "During your Standby Phase, if this card was destroyed by battle and sent to the
	# GY since your last Standby Phase: You can Special Summon 1 "Destiny HERO" monster from your GY, except "Destiny
	# HERO - Fear Monger"." Optional, so it is offered; with no local player the scored pick takes the first Destiny
	# HERO that is not another Fear Monger. The card stays in the GY: it summons another monster, not itself.
	# Fear Monger 3633 was destroyed by battle and is in the GY when this resolves: no drain gate.
	if CustomDuelOps.was_battle_destroyed(duel, turn_p, 3633):
		var fmg_i: int = CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_GRAVE, 3633)
		if fmg_i >= 0 and CustomDuelOps.free_monster_zone(duel, turn_p) >= 0:
			var fmg_pred := func(d, idx, _s) -> bool:
				return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "destiny hero") and CustomDuelOps.raw_id(d, idx) != 3633
			if CustomDuelOps.choose_pile_card(duel, turn_p, CustomDuelOps.LOC_GRAVE, fmg_pred, true) >= 0:
				CustomDuelOps.optional_effect(duel, turn_p, 3633, func() -> void:
					CustomDuelOps.choose_pile_then(duel, turn_p, CustomDuelOps.LOC_GRAVE, fmg_pred, true, func(fmg_t: int) -> void:
						if fmg_t < 0:
							return
						if CustomDuelOps.special_summon_from_pile(duel, turn_p, CustomDuelOps.LOC_GRAVE, fmg_t, turn_p, true, false) >= 0:
							CustomDuelOps.clear_battle_destroyed(duel, turn_p, 3633)))
	# 3689 Destiny HERO - Defender: "During each of the opponent's Standby Phases: the opponent draws 1
	# card, while this card is in face-up Defense Position." Mandatory, so no dialog and no optional_effect.
	if not CustomDuelOps.is_skill_drain_active(duel):
		for dz in 5:
			if CustomDuelOps.zone_idx(duel, opp, dz) == 0 or not CustomDuelOps.is_face_up(duel, opp, dz):
				continue
			if CustomDuelOps.zone_id(duel, opp, dz) == 3689 and not CustomDuelOps.is_atk_pos(duel, opp, dz):
				CustomDuelOps.draw(duel, turn_p, 1)
				break
	# Armor Exe (2895): also during the OPPONENT's Standby Phase its controller removes a Spell Counter or it is destroyed.
	if not CustomDuelOps.is_skill_drain_active(duel):
		for az in 5:
			if CustomDuelOps.zone_idx(duel, opp, az) != 0 and CustomDuelOps.is_face_up(duel, opp, az) and CustomDuelOps.zone_id(duel, opp, az) == 2895:
				if not CustomDuelOps.remove_spell_counters(duel, opp, 1):
					CustomDuelOps.destroy_zone(duel, opp, az)
	for z in 5:
		if CustomDuelOps.zone_idx(duel, turn_p, z) == 0 or not CustomDuelOps.is_face_up(duel, turn_p, z):
			continue
		var cid = CustomDuelOps.zone_id(duel, turn_p, z)
		if cid == 3154 and not CustomDuelOps.is_skill_drain_active(duel) and CustomDuelOps.can_opt(duel, turn_p, 3154, z): # Elemental HERO Woodsman: add "Polymerization" from Deck or GY
			var wz: int = z
			var w_deck := CustomDuelOps.LOC_DECK
			var w_gy := CustomDuelOps.LOC_GRAVE
			var w_has_deck := CustomDuelOps.find_pile_index_by_id(duel, turn_p, w_deck, 1003) >= 0
			var w_has_gy := CustomDuelOps.find_pile_index_by_id(duel, turn_p, w_gy, 1003) >= 0
			var woodsman_body := func() -> void:
				if not CustomDuelOps.can_opt(duel, turn_p, 3154, wz):
					return
				var w_take := func(wloc: int) -> void:
					if not CustomDuelOps.can_opt(duel, turn_p, 3154, wz):
						return
					var wi: int = CustomDuelOps.find_pile_index_by_id(duel, turn_p, wloc, 1003)
					if wi >= 0:
						CustomDuelOps.mark_opt(duel, turn_p, 3154, wz)
						CustomDuelOps.add_from_pile_to_hand(duel, turn_p, wloc, wi)
				if w_has_deck and w_has_gy:
					var title := CustomDuelOps.lang_text("اختر مكان البوليمرة", "Elige de dónde añadir Polimerización", "Choose where to add Polymerization from")
					var labels := [CustomDuelOps.lang_text("مجموعتك", "Tu Deck", "Your Deck"), CustomDuelOps.lang_text("مقبرتك", "Tu Cementerio", "Your Graveyard")]
					if CustomDuelOps.ask_or_queue(duel, turn_p, func() -> bool:
						return CustomDuelOps.ask_pick(duel, turn_p, title, labels, [w_deck, w_gy], w_take)):
						return
				w_take.call(w_deck if w_has_deck else w_gy)
			if w_has_deck or w_has_gy:
				CustomDuelOps.optional_effect(duel, turn_p, cid, woodsman_body)
		if cid == 3158 and not CustomDuelOps.is_skill_drain_active(duel) and CustomDuelOps.can_opt(duel, turn_p, 3158, z): # Elemental HERO Ocean: return 1 HERO from the field or GY to the hand
			var oc_z: int = z
			var oc_gy_pred := func(d, idx, _s): return CustomDuelOps.is_hero_name(d, idx)
			var oc_field_pred := func(d, pl, zz, idx): return pl == turn_p and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.is_hero_name(d, idx)
			var oc_has_gy: bool = CustomDuelOps.choose_pile_card(duel, turn_p, CustomDuelOps.LOC_GRAVE, oc_gy_pred, true) >= 0
			var oc_has_field: bool = not CustomDuelOps.choose_zone(duel, turn_p, oc_field_pred, false, false).is_empty()
			var oc_pick_gy := func() -> void:
				CustomDuelOps.choose_pile_then(duel, turn_p, CustomDuelOps.LOC_GRAVE, oc_gy_pred, true, func(oc_i: int) -> void:
					if oc_i >= 0:
						CustomDuelOps.add_from_pile_to_hand(duel, turn_p, CustomDuelOps.LOC_GRAVE, oc_i))
			var oc_pick_field := func() -> void:
				CustomDuelOps.choose_zone_then(duel, turn_p, oc_field_pred, false, false, func(pick) -> void:
					CustomDuelOps.bounce_zone(duel, turn_p, int(pick["z"])))
			var oc_body := func() -> void:
				if not CustomDuelOps.can_opt(duel, turn_p, 3158, oc_z):
					return
				CustomDuelOps.mark_opt(duel, turn_p, 3158, oc_z)
				# Do not let candidates in one location hide candidates in the other. Keep the existing target pickers.
				if oc_has_gy and oc_has_field:
					var title := CustomDuelOps.lang_text("اختر مكان الوحش المستهدف", "Elige dónde está el monstruo objetivo", "Choose the target monster's location")
					var labels := [CustomDuelOps.lang_text("مقبرتك", "Tu Cementerio", "Your Graveyard"), CustomDuelOps.lang_text("ملعبك", "Tu Campo", "Your field")]
					var choose_loc := func(gy) -> void:
						if gy:
							oc_pick_gy.call()
						else:
							oc_pick_field.call()
					if CustomDuelOps.ask_or_queue(duel, turn_p, func() -> bool:
						return CustomDuelOps.ask_pick(duel, turn_p, title, labels, [true, false], choose_loc)):
						return
				if oc_has_gy:
					oc_pick_gy.call()
				elif oc_has_field:
					oc_pick_field.call()
			if oc_has_gy or oc_has_field:
				CustomDuelOps.optional_effect(duel, turn_p, cid, oc_body)
		if ARCHFIEND_UPKEEP.has(cid):
			var cost := int(ARCHFIEND_UPKEEP[cid])
			if CustomDuelOps.has_faceup_id(duel, turn_p, 3078) or CustomDuelOps.has_faceup_id(duel, opp, 3078):
				pass # Pandemonium waives Standby LP cost
			elif CustomDuelOps.can_pay_lp(duel, turn_p, cost):
				CustomDuelOps.pay_lp(duel, turn_p, cost)
				# Battle-Scarred (3077): el rival paga la misma cantidad por ese monstruo.
				if CustomDuelOps.has_faceup_id(duel, turn_p, 3077) and CustomDuelOps.union_equipped_to(duel, turn_p, z, 3077): # the Trap is controlled by the Archfiend's owner
					if CustomDuelOps.can_pay_lp(duel, opp, cost):
						CustomDuelOps.pay_lp(duel, opp, cost)
			else:
				CustomDuelOps.destroy_zone(duel, turn_p, z)
				continue
		if CustomDuelOps.is_skill_drain_active(duel):
			continue
		match cid:
			2849: # A Man with Wdjat (passive reveal)
				pass
			2895: # Armor Exe: remove 1 Spell Counter or destroy
				if not CustomDuelOps.remove_spell_counters(duel, turn_p, 1):
					CustomDuelOps.destroy_zone(duel, turn_p, z)
			2968: # Amazoness Blowpiper: opp monster -500 ATK until EP
				var pick = CustomDuelOps.choose_zone(duel, turn_p, func(d, pl, zz, _idx): return pl == opp and zz < 5 and CustomDuelOps.is_face_up(d, pl, zz), true, true)
				if not pick.is_empty():
					CustomDuelOps.add_stat_mod(duel, opp, int(pick["z"]), -500, 0, true)
			2990: # Infernalqueen Archfiend: once per turn, you can pay 500 LP to have THIS card gain 1000 ATK until the end of the turn
				# Optional and paid: the player is asked, declining does nothing, and the 500 is charged once on accept.
				# The upkeep at ARCHFIEND_UPKEEP (:1997) is a separate, mandatory cost and is not touched by this branch.
				if CustomDuelOps.can_opt(duel, turn_p, 2990, z) and CustomDuelOps.can_pay_lp(duel, turn_p, 500):
					CustomDuelOps.optional_effect(duel, turn_p, 2990, func() -> void:
						if not CustomDuelOps.can_opt(duel, turn_p, 2990, z):
							return
						CustomDuelOps.mark_opt(duel, turn_p, 2990, z)
						CustomDuelOps.pay_lp(duel, turn_p, 500)
						CustomDuelOps.add_stat_mod(duel, turn_p, z, 1000, 0, true))
			3126: # Balloon Lizard: +1 counter
				CustomDuelOps.add_counter(duel, turn_p, z, "balloon", 1)


static func on_end_phase(duel, turn_p: int) -> void:
	turn_p &= 1
	# Samsara D Lotus (3939) clause 3: "During your End Phase, if you control 'Yubel' and this card is in your GY:
	# You can add this card to your hand, or Special Summon it."
	# OPTIONAL, and asked as ONE choice: the printed "or" is a single decision with a decline, so it is a two-row list
	# with cancel_none (Cancel = the effect is not used), the shape 3232 already uses for "to the hand, or Set it".
	# The condition is read here, when the effect is activated; it is NOT re-read inside the answer callback, because a
	# queued answer arrives after this hook returns and Yubel itself leaves the field in this same window when its
	# controller has nothing to Tribute - re-reading there refused a legal effect. What IS re-read is the card's own GY
	# position, since other end-phase work can move piles before the answer lands.
	if CustomDuelOps.can_opt(duel, turn_p, 3939, 1) and not CustomDuelOps.is_skill_drain_active(duel) \
			and _lotus_controls_yubel(duel, turn_p) \
			and CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_GRAVE, 3939) >= 0:
		var lotus_take := func(mode: int) -> void:
			var li: int = CustomDuelOps.find_pile_index_by_id(duel, turn_p, CustomDuelOps.LOC_GRAVE, 3939)
			if li < 0:
				return
			if mode == 1 and CustomDuelOps.free_monster_zone(duel, turn_p) >= 0:
				CustomDuelOps.mark_opt(duel, turn_p, 3939, 1)
				CustomDuelOps.special_summon_from_pile(duel, turn_p, CustomDuelOps.LOC_GRAVE, li, turn_p, true, false)
			else:
				CustomDuelOps.mark_opt(duel, turn_p, 3939, 1)
				CustomDuelOps.add_from_pile_to_hand(duel, turn_p, CustomDuelOps.LOC_GRAVE, li)
		CustomDuelOps.ask_pick(duel, turn_p,
				CustomDuelOps.lang_text("لوتس سمسارا المتجدد: إلى اليد أم استدعاء خاص؟", "Lotus Samsara: ¿a la mano o Invocación Especial?", "Samsara D Lotus: add it to your hand, or Special Summon it?"),
				[CustomDuelOps.lang_text("أضفها إلى يدك", "Añadir a la mano", "Add it to your hand"),
				CustomDuelOps.lang_text("استدعها استدعاء خاصا", "Invocación Especial", "Special Summon it")],
				[0, 1], func(tok) -> void: lotus_take.call(int(tok)), 0, true)
	# Copy bindings with the "end_phase" expiry stop here (3243 Dark Panther: "until the End Phase"). Both routes reach
	# this hook - CustomCardEffects.on_phase_tick's PHASE_EP branch and the harness's st_native end_phase step - so the
	# cell and production clear at the same place. The SWEEP ends the copy; no cell may rely on a turn comparison.
	CustomDuelOps.clear_end_phase_copy_bindings(duel)
	var t = CustomDuelOps.turn_number(duel)
	for pl in 2:
		for z in range(4, -1, -1):
			if CustomDuelOps.zone_idx(duel, pl, z) == 0:
				continue
			var cid = CustomDuelOps.zone_id(duel, pl, z)
			var zf = CustomDuelOps.zflags(duel, pl, z)
			if cid in CONTACT_FUSION_EP_RETURN and CustomDuelOps.is_face_up(duel, pl, z) and not CustomDuelOps.is_skill_drain_active(duel) and not bool(zf.get("negated", false)):
				_cf_end_phase_return(duel, pl, z, cid)
				continue
			if pl == turn_p and int(zf.get("fake_hero_turn", -1)) == t and not (CustomDuelOps.zone_idx(duel, pl, z) == 0):
				CustomDuelOps.bounce_zone(duel, pl, z) # Fake Hero: returns to the hand in the End Phase
				continue
			if cid == 3153 and pl == turn_p and CustomDuelOps.is_face_up(duel, pl, z) and not CustomDuelOps.is_skill_drain_active(duel) and not bool(zf.get("negated", false)): # Elemental HERO Lady Heat
				var lh_n: int = 0
				for lz in 5:
					if CustomDuelOps.zone_idx(duel, pl, lz) != 0 and CustomDuelOps.is_face_up(duel, pl, lz) and CustomDuelOps.zone_id(duel, pl, lz) in CustomDuelOps.ELEMENTAL_HERO_IDS:
						lh_n += 1
				if lh_n > 0:
					CustomDuelOps.damage(duel, 1 - pl, 200 * lh_n, false)
			if zf.has("indest_battle") and not (zf["indest_battle"] is bool):
				zf.erase("indest_battle")
			if cid == 3034 and int(zf.get("mirage_banish_turn", -1)) == t:
				CustomDuelOps.banish_zone(duel, pl, z)
				continue
			# Spirit monsters return to the hand on the End Phase of the turn they were Normal Summoned or
			# flipped face-up; Spiritual Energy Settle Machine (2788) keeps them on the field.
			if cid in [2885] and int(zf.get("spirit_return_turn", -1)) == t:
				if not CustomDuelOps.has_faceup_id(duel, pl, 2788):
					CustomDuelOps.bounce_zone(duel, pl, z)
					CustomEffectsTraps.on_spirit_returned(duel, pl)
					continue
			if pl == turn_p:
				if cid == 3070: # Berserk Dragon: -500 ATK
					CustomDuelOps.add_stat_mod(duel, pl, z, -500, 0, false)
				elif cid == 3074: # Little-Winguard: toggle to DEF if low ATK
					var lw_p: int = pl
					var lw_z: int = z
					CustomDuelOps.optional_effect(duel, lw_p, 3074, func() -> void:
						CustomDuelOps.change_position(duel, lw_p, lw_z, 0 if not CustomDuelOps.is_atk_pos(duel, lw_p, lw_z) else 1, -1))
				elif cid == 3231: # Yubel - Terror Incarnate: "During your End Phase: Destroy all other monsters on the field."
					if CustomDuelOps.is_face_up(duel, pl, z) and not CustomDuelOps.is_skill_drain_active(duel) and not bool(zf.get("negated", false)):
						for dp in 2:
							for dz in 5:
								if dp == (pl & 1) and dz == z:
									continue
								if CustomDuelOps.zone_idx(duel, dp, dz) != 0:
									CustomDuelOps.destroy_zone(duel, dp, dz)
				elif cid == 3230: # Yubel: "During your End Phase: Tribute 1 other monster or destroy this card."
					# Mandatory. With another monster to offer the player chooses yes (Tribute one) or no (Yubel dies);
					# with nothing to offer there is no question and the card destroys itself.
					if CustomDuelOps.is_face_up(duel, pl, z) and not CustomDuelOps.is_skill_drain_active(duel) and not bool(zf.get("negated", false)):
						var yu_p: int = pl
						var yu_z: int = z
						var yu_pred := func(d, _pl, z2, idx) -> bool:
							return z2 < 5 and z2 != yu_z and CustomDuelOps.is_face_up(d, yu_p, z2) and CustomDuelOps.is_monster(d, idx)
						if _collect_monster_zones(duel, yu_p, yu_pred).is_empty():
							CustomDuelOps.state(duel)["yubel_own_destroy"] = [3230, CustomDuelOps.turn_number(duel)]
							CustomDuelOps.destroy_zone(duel, yu_p, yu_z)
						else:
							CustomDuelOps.ask_optional(duel, yu_p, CustomDuelOps.lang_text(
								"يوبل: هل تريد تقديم وحش آخر كقربان؟ (لا = تدمير هذه البطاقة)",
								"Yubel: ¿Ofrendar otro monstruo? (No = destruir esta carta)",
								"Yubel: Tribute 1 other monster? (No = destroy this card)"),
								func() -> void:
									CustomDuelOps.choose_zone_then(duel, yu_p, yu_pred, true, false, func(pick: Dictionary) -> void:
										CustomDuelOps.tribute_zone(duel, int(pick["p"]), int(pick["z"]))),
								func() -> void:
									CustomDuelOps.state(duel)["yubel_own_destroy"] = [3230, CustomDuelOps.turn_number(duel)]
									CustomDuelOps.destroy_zone(duel, yu_p, yu_z))
		# Red-Eyes Wyvern (3142): in your End Phase, if you did not Normal Summon/Set, banish it from the
		# GY to Special Summon a "Red-Eyes" monster from the GY. The current official text has no exclusion for
		# "Red-Eyes B. Chick"; the old print did and the engine carried it until 2026-12-09. Removing the clause
		# is correct on the modern text alone, and the second half landed with it: 3136 is out of RED_EYES_IDS
		# because it is not on the archetype's member list (see the note there), so the filter below no longer
		# offers it. Without that second half the filter would still offer a card that is not a member.
		if pl == turn_p and CustomDuelOps.can_hopt(duel, pl, 3142) and not CustomDuelOps.normal_summon_used(duel, pl) and CustomDuelOps.free_monster_zone(duel, pl) >= 0 and not CustomDuelOps.is_necrovalley_active(duel):
			var wy_gi: int = CustomDuelOps.find_pile_index_by_id(duel, pl, CustomDuelOps.LOC_GRAVE, 3142)
			if wy_gi >= 0 and CustomDuelOps.choose_pile_card(duel, pl, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "red-eyes") and CustomDuelOps.raw_id(d, idx) != 3142) >= 0:
				var wy_run: Callable = func() -> void:
					CustomDuelOps.mark_hopt(duel, pl, 3142)
					var wy_self: int = CustomDuelOps.find_pile_index_by_id(duel, pl, CustomDuelOps.LOC_GRAVE, 3142)
					if wy_self >= 0:
						CustomDuelOps.banish_from_pile(duel, pl, CustomDuelOps.LOC_GRAVE, wy_self)
					# "Special Summon 1 'Red-Eyes' monster from your GY" is the player's choice of WHICH one: this arm
					# used to score the Graveyard and take the winner with no list window. Cell: lane_pick_3142.json.
					CustomDuelOps.choose_pile_then(duel, pl, CustomDuelOps.LOC_GRAVE, func(d, idx, _s): return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.name_matches(d, idx, "red-eyes"), true, func(wy_t: int) -> void:
						if wy_t >= 0:
							CustomDuelOps.special_summon_from_pile(duel, pl, CustomDuelOps.LOC_GRAVE, wy_t, pl, true, false))
				if not CustomDuelOps.ask_optional(duel, pl, CustomDuelOps.effect_prompt(duel, 3142), wy_run):
					wy_run.call()
		# D.D. Scout Plane in Banished -> SS Attack Position
		if CustomDuelOps.free_monster_zone(duel, pl) >= 0 and CustomDuelOps.can_hopt(duel, pl, 3090) and CustomDuelOps.was_banished_this_turn(duel, pl, 3090):
			var bi = CustomDuelOps.find_pile_index_by_id(duel, pl, CustomDuelOps.LOC_BANISH, 3090)
			if bi >= 0:
				CustomDuelOps.mark_hopt(duel, pl, 3090)
				CustomDuelOps.special_summon_from_pile(duel, pl, CustomDuelOps.LOC_BANISH, bi, pl, true, false)


static func on_continuous_enforce(duel) -> void:
	# 2026-12-17: the three Earthbound Immortals added that day print "If there is no face-up Field Spell Card on the
	# field, destroy this card." Mandatory and continuous, so it is re-derived here from replicated board state every
	# pass like the flags below, and the destroy itself is deferred through after_queue so it does not run inside this
	# pass. eb_queued is the "already queued" marker, cleared the moment a Field Spell is up again so a destruction
	# that was replaced is retried on the next pass instead of being forgotten.
	var eb_field: bool = CustomDuelOps.has_faceup_field_spell(duel)
	for eb_p in 2:
		for eb_z in 5:
			if CustomDuelOps.zone_idx(duel, eb_p, eb_z) == 0 or not CustomDuelOps.is_face_up(duel, eb_p, eb_z):
				continue
			if not (CustomDuelOps.zone_id(duel, eb_p, eb_z) in EB_IMMORTAL_IDS):
				continue
			if eb_field:
				CustomDuelOps.zflags(duel, eb_p, eb_z)["eb_queued"] = false
				continue
			if bool(CustomDuelOps.zflags(duel, eb_p, eb_z).get("eb_queued", false)):
				continue
			CustomDuelOps.zflags(duel, eb_p, eb_z)["eb_queued"] = true
			var eb_dp: int = eb_p
			var eb_dz: int = eb_z
			CustomDuelOps.set_pflag_net(duel, eb_dp, "eb_self_left", CustomDuelOps.turn_number(duel))
			CustomDuelOps.after_queue(duel, func() -> void:
				CustomDuelOps.destroy_zone(duel, eb_dp, eb_dz))
	# Earthbound Prisoner Ground Keeper (4005): "'Earthbound' monsters you control cannot be destroyed by battle or card
	# effects while there is a card in a Field Zone." Derived every pass and written locally for the reason the block
	# above records, with the previous set tracked so the flags come off when Ground Keeper or the Field Zone goes -
	# the same shape 3683 Plasma's negation sweep uses. Only the CONTROLLER's monsters are protected: "you control".
	var gk_prev: Dictionary = CustomDuelOps.state(duel).get_or_add("gk_prot", {})
	var gk_now: Dictionary = {}
	var gk_zone: bool = _field_zone_occupied(duel)
	for gk_p in 2:
		var gk_has := false
		for gk_z in 5:
			if CustomDuelOps.zone_id(duel, gk_p, gk_z) == 4005 and CustomDuelOps.is_face_up(duel, gk_p, gk_z) \
					and not CustomDuelOps.is_skill_drain_active(duel):
				gk_has = true
		if not gk_has or not gk_zone:
			continue
		for gk_z2 in 5:
			var gk_i2: int = CustomDuelOps.zone_idx(duel, gk_p, gk_z2)
			if gk_i2 != 0 and CustomDuelOps.is_face_up(duel, gk_p, gk_z2) and CustomDuelOps.name_matches(duel, gk_i2, "earthbound"):
				gk_now["%d:%d" % [gk_p, gk_z2]] = true
	for gk_k in gk_now.keys():
		var gk_a: PackedStringArray = str(gk_k).split(":")
		CustomDuelOps.zflags(duel, int(gk_a[0]), int(gk_a[1]))["indest_battle"] = true
		CustomDuelOps.zflags(duel, int(gk_a[0]), int(gk_a[1]))["indest_effect"] = true
	for gk_k2 in gk_prev.keys():
		if gk_now.has(gk_k2):
			continue
		var gk_b: PackedStringArray = str(gk_k2).split(":")
		CustomDuelOps.zflags(duel, int(gk_b[0]), int(gk_b[1]))["indest_battle"] = false
		CustomDuelOps.zflags(duel, int(gk_b[0]), int(gk_b[1]))["indest_effect"] = false
	gk_prev.clear()
	for gk_k3 in gk_now.keys():
		gk_prev[gk_k3] = true
	# DERIVED FLAGS, WRITTEN LOCALLY ON PURPOSE. Every flag this function sets is recomputed here, from the
	# replicated board state, on both clients, every frame: there is nothing to replicate, and a set_*_net call
	# would put a packet per zone per frame on the wire. So the direct writes below are the design, not a missed
	# send, and tests/flag_write_check.gd (with tests/tools/check_flags.py) exempts this function by name.
	# A flag set from a RESOLUTION - once, by the machine that ran it - does not belong here: that one goes
	# through set_pflag_net / set_zflag_net so the other client learns it.
	# Mystical Knight of Jackal (2889): offer the return once the battle-destroyed card has reached the GY
	var jk_pend: Dictionary = CustomDuelOps.state(duel).get("jk_pending", {})
	for jk_pk in jk_pend.keys():
		var jk_e: Dictionary = jk_pend[jk_pk]
		var jk_dp: int = int(jk_e["dp"])
		if int(jk_e["t"]) != CustomDuelOps.turn_number(duel):
			jk_pend.erase(jk_pk)
			continue
		if CustomDuelOps.pile_count(duel, jk_dp, CustomDuelOps.LOC_GRAVE) > int(jk_e["gy"]) and CustomDuelOps.find_pile_index_by_id(duel, jk_dp, CustomDuelOps.LOC_GRAVE, int(jk_e["cid"])) >= 0:
			jk_pend.erase(jk_pk)
			_jackal_offer(duel, int(jk_pk), jk_dp, int(jk_e["cid"]))
	# Winged Sage Falcos (2883): the same deferral, kept separate from jk_pending so 2889's measured path is not
	# touched. Offer once the battle-destroyed card has reached the GY, same turn only.
	var fa_pend: Dictionary = CustomDuelOps.state(duel).get("fa_pending", {})
	for fa_pk in fa_pend.keys():
		var fa_e: Dictionary = fa_pend[fa_pk]
		var fa_dp: int = int(fa_e["dp"])
		if int(fa_e["t"]) != CustomDuelOps.turn_number(duel):
			fa_pend.erase(fa_pk)
			continue
		if CustomDuelOps.pile_count(duel, fa_dp, CustomDuelOps.LOC_GRAVE) > int(fa_e["gy"]) and CustomDuelOps.find_pile_index_by_id(duel, fa_dp, CustomDuelOps.LOC_GRAVE, int(fa_e["cid"])) >= 0:
			fa_pend.erase(fa_pk)
			_falcos_offer(duel, int(fa_pk), fa_dp, int(fa_e["cid"]))
	# Destiny HERO - Plasma (3683): "Negate the effects of face-up monsters while your opponent controls them." The
	# set is keyed on CONTROL: only the monsters the Plasma controller's OPPONENT controls are negated, so the board
	# that tells the two readings apart is the mixed one (each side has a face-up monster). Recomputed every frame
	# from replicated board state, so it is written locally like the flags above; the zones this card stamped are
	# tracked so they are released when Plasma leaves. A zone another effect also marked negated would be released
	# by that sweep - the tree has one negated flag and no owner on it, which is a limitation of the flag, not of
	# this clause, and it is stated here rather than papered over.
	var pn_prev: Dictionary = CustomDuelOps.state(duel).get_or_add("plasma_neg", {})
	var pn_now: Dictionary = {}
	for pn_p in 2:
		var pn_live := false
		for pn_z in 5:
			if CustomDuelOps.zone_id(duel, pn_p, pn_z) == 3683 and CustomDuelOps.is_face_up(duel, pn_p, pn_z) \
					and not CustomDuelOps.is_skill_drain_active(duel) \
					and not bool(CustomDuelOps.zflags(duel, pn_p, pn_z).get("negated", false)):
				pn_live = true
		if not pn_live:
			continue
		for pn_z2 in 5:
			if CustomDuelOps.zone_idx(duel, 1 - pn_p, pn_z2) != 0 and CustomDuelOps.is_face_up(duel, 1 - pn_p, pn_z2):
				pn_now["%d:%d" % [1 - pn_p, pn_z2]] = true
	for pn_k in pn_now.keys():
		var pn_a: PackedStringArray = str(pn_k).split(":")
		CustomDuelOps.zflags(duel, int(pn_a[0]), int(pn_a[1]))["negated"] = true
	for pn_k2 in pn_prev.keys():
		if pn_now.has(pn_k2):
			continue
		var pn_b: PackedStringArray = str(pn_k2).split(":")
		CustomDuelOps.zflags(duel, int(pn_b[0]), int(pn_b[1]))["negated"] = false
	pn_prev.clear()
	for pn_k3 in pn_now.keys():
		pn_prev[pn_k3] = true
	# Red-Eyes Baby Dragon (3141): finish the equip once the battle-destroyed card has reached the GY
	var bb_pend: Dictionary = CustomDuelOps.state(duel).get("bb_pending", {})
	for bb_pk in bb_pend.keys():
		var bb_pp: int = int(bb_pk)
		var bb_pz: int = int(bb_pend[bb_pk])
		if CustomDuelOps.zone_idx(duel, bb_pp, bb_pz) == 0:
			bb_pend.erase(bb_pk)
			continue
		var bb_pgi: int = CustomDuelOps.find_pile_index_by_id(duel, bb_pp, CustomDuelOps.LOC_GRAVE, 3141)
		if bb_pgi >= 0:
			bb_pend.erase(bb_pk)
			_equip_monster_to(duel, bb_pp, CustomDuelOps.LOC_GRAVE, bb_pgi, bb_pz)
	var sd = CustomDuelOps.is_skill_drain_active(duel)
	for pl in 2:
		var has_watchbear = false
		for z in 5:
			if CustomDuelOps.zone_idx(duel, pl, z) == 0 or not CustomDuelOps.is_face_up(duel, pl, z):
				continue
			var cid = CustomDuelOps.zone_id(duel, pl, z)
			# Masked HERO Vapor (3686): "Cannot be destroyed by card effects." indest_effect is read by the effect
			# destroy path and by native_effect_destroy_blocked, so it covers a custom effect and a native card alike.
			# Skill Drain turns it off, which is why the flag is only written while sd is false.
			if cid == 3686:
				# "Cannot be destroyed by card effects", off while Skill Drain is up. The durable grant is the marker:
				# CustomEffectsMonsters1.on_continuous_enforce owns indest_effect, clears it every pass and re-derives
				# it from sb_indest_marker. The direct set stays so the flag is live on the very frame Vapor appears,
				# because this pass runs AFTER that one and its marker is only read on the next frame.
				CustomDuelOps.zflags(duel, pl, z)["sb_indest_marker"] = not sd
				if not sd:
					CustomDuelOps.zflags(duel, pl, z)["indest_effect"] = true
			# Masked HERO Divine Wind (3685): "Cannot be destroyed by battle. Your opponent can attack with only 1
			# monster during each Battle Phase." The cap is the engine's own per-turn flag, stamped with this turn so
			# it expires by itself, and it is written on the OPPONENT of the card's controller.
			if cid == 3685 and not sd:
				CustomDuelOps.zflags(duel, pl, z)["indest_battle"] = true
				CustomDuelOps.set_pflag_net(duel, 1 - pl, "max_attackers_turn", CustomDuelOps.turn_number(duel))
			if not sd and not CustomDuelOps.is_atk_pos(duel, pl, z) and CustomDuelOps.has_faceup_id(duel, 1 - pl, 3123) and CustomDuelOps.monster_race(duel, CustomDuelOps.zone_idx(duel, pl, z)) == 10:
				CustomDuelOps.cont_position_request(duel, pl, z, 0) # Insect Princess: opposing Insects stay in Attack Position
			if cid == 3125 and not CustomDuelOps.is_atk_pos(duel, pl, z) and not sd:
				CustomDuelOps.destroy_zone(duel, pl, z)
				continue
			if cid == 3166 and not sd: # Captain Gold: destroyed if Skyscraper is not face-up on the field
				var cg_sky: bool = false
				for cg_p in 2:
					if CustomDuelOps.zone_idx(duel, cg_p, 10) != 0 and CustomDuelOps.is_face_up(duel, cg_p, 10) and CustomDuelOps.zone_id(duel, cg_p, 10) == 2645:
						cg_sky = true
				if not cg_sky:
					CustomDuelOps.destroy_zone(duel, pl, z)
					continue
			if cid == 3148: # Elemental HERO Phoenix Enforcer: cannot be destroyed by battle
				# The same predicate battle_indestructible uses for its clause, so the stamped flag and the clause cannot
				# drift apart. This loop already skipped empty and face-down zones and sd is is_skill_drain_active(duel),
				# which is what the predicate asks, so the value written here is the one it wrote before.
				CustomDuelOps.zflags(duel, pl, z)["indest_battle"] = CustomDuelOps.phoenix_enforcer_protected(duel, pl, z)
			if cid == 3150 and not sd:
				CustomDuelOps.zflags(duel, pl, z)["max_attacks"] = 5 # Wildedge: attacks every opponent monster once each
			if cid == 3113 and not sd:
				CustomDuelOps.zflags(duel, pl, z)["max_attacks"] = 2 # Mataza: second attack each Battle Phase
			if cid == 3021 or cid == 3113: # Blindly/Mataza Loyal Goblin: cannot switch control
				CustomDuelOps.zflags(duel, pl, z)["cannot_switch_control"] = not sd
			elif cid == 3036: # Different Dimension Dragon: immune to non-targeting S/T destruction
				CustomDuelOps.zflags(duel, pl, z)["nontarget_st_immune"] = not sd
			elif cid == 3063 and not sd: # Pandemonium Watchbear
				has_watchbear = true
		if CustomDuelOps.zone_idx(duel, pl, 10) != 0 and CustomDuelOps.is_face_up(duel, pl, 10) and CustomDuelOps.zone_id(duel, pl, 10) == 3078:
			# Pandemonium under Pandemonium Watchbear: the marker is the durable grant (read by the Monsters1 pass,
			# which owns indest_effect), the direct set keeps the flag live on this frame.
			CustomDuelOps.zflags(duel, pl, 10)["sb_indest_marker"] = has_watchbear
			CustomDuelOps.zflags(duel, pl, 10)["indest_effect"] = has_watchbear
		# Elemental HERO Clay Guardian (3251): "Other 'Elemental HERO' monsters you control cannot be destroyed by
		# battle or card effects." Written on the other zones while a face-up Clay Guardian is on that side.
		if not sd and CustomDuelOps.has_faceup_id(duel, pl, 3251):
			for gz in 5:
				if CustomDuelOps.zone_idx(duel, pl, gz) == 0 or not CustomDuelOps.is_face_up(duel, pl, gz):
					continue
				var gcid: int = CustomDuelOps.zone_id(duel, pl, gz)
				if gcid != 3251 and gcid in CustomDuelOps.ELEMENTAL_HERO_IDS:
					CustomDuelOps.zflags(duel, pl, gz)["indest_battle"] = true
					CustomDuelOps.zflags(duel, pl, gz)["indest_effect"] = true
		if pl == 0:
			# Elemental HERO Dark Neos (3223): the negation it applied lasts while it is face-up on the field.
			var dn: Dictionary = CustomDuelOps.state(duel).get("darkneos", {})
			if not dn.is_empty():
				var dn_sp: int = int(dn["src_p"])
				var dn_sz: int = int(dn["src_z"])
				var dn_alive: bool = CustomDuelOps.zone_idx(duel, dn_sp, dn_sz) != 0 and CustomDuelOps.is_face_up(duel, dn_sp, dn_sz) \
						and CustomDuelOps.zone_id(duel, dn_sp, dn_sz) == 3223 and not sd
				if not dn_alive:
					CustomDuelOps.zflags(duel, int(dn["tgt_p"]), int(dn["tgt_z"])).erase("negated")
					CustomDuelOps.state(duel).erase("darkneos")
			# Nebula Neos (3268): "negate the effects of 1 face-up card on the field until the end of this turn."
			var nb_list: Array = CustomDuelOps.state(duel).get("nebula_neg", [])
			if not nb_list.is_empty():
				var nb_t: int = CustomDuelOps.turn_number(duel)
				var nb_keep: Array = []
				for nb_e in nb_list:
					if int(nb_e[2]) == nb_t:
						nb_keep.append(nb_e)
					else:
						CustomDuelOps.zflags(duel, int(nb_e[0]), int(nb_e[1])).erase("negated")
				CustomDuelOps.state(duel)["nebula_neg"] = nb_keep
			# Contrast HERO Chaos (3278): the negation lasts until the end of the turn it was applied in.
			var ctn_list: Array = CustomDuelOps.state(duel).get("contrast_neg", [])
			if not ctn_list.is_empty():
				var ctn_t: int = CustomDuelOps.turn_number(duel)
				var ctn_keep: Array = []
				for ctn_e in ctn_list:
					if int(ctn_e[2]) == ctn_t:
						ctn_keep.append(ctn_e)
					else:
						CustomDuelOps.zflags(duel, int(ctn_e[0]), int(ctn_e[1])).erase("negated")
				CustomDuelOps.state(duel)["contrast_neg"] = ctn_keep
			# Chaos Neos (3225): the 2-heads negation lasts only for the turn it was tossed.
			var cn_list: Array = CustomDuelOps.state(duel).get("chaos_neg", [])
			if not cn_list.is_empty():
				var cn_t: int = CustomDuelOps.turn_number(duel)
				for cn_e in cn_list:
					if int(cn_e[1]) != cn_t:
						var cn_p: int = int(cn_e[0])
						for cn_z in 5:
							CustomDuelOps.zflags(duel, cn_p, cn_z).erase("negated")
				CustomDuelOps.state(duel).erase("chaos_neg")


## Valkyrie Erda (3908): "While you control this card that was Special Summoned by the effect of a 'Valkyrie' card,
## all face-up monsters your opponent controls lose 1000 ATK. Any card destroyed by battle or card effect that would be
## sent to your opponent's GY is banished instead." Both clauses hang on the same gate, so the gate is one reader.
## The flag is written by the summon hook (on_summon_or_flip) from summon_source, because the resolving card is gone by
## the time a continuous pass or a destroy asks. A Normal Summon, a revival by Monster Reborn and a hand Special Summon
## by anything that is not a Valkyrie card all leave the card unqualified.
## The writer for Erda's gate: called by every "Valkyrie" card that Special Summons a monster, with the zone the
## summon landed in. Keyed on the id in the zone rather than on the caller, so a Valkyrie card summoning anything
## other than Erda sets nothing, and a second Valkyrie summoner added later only has to call this.
static func note_valkyrie_summon(duel, p: int, z: int) -> void:
	p &= 1
	if z < 0 or z >= 5:
		return
	if CustomDuelOps.zone_id(duel, p, z) == 3908:
		CustomDuelOps.set_zflag_net(duel, p, z, "erda_valk_src", 1)


static func erda_qualifies(duel, p: int, z: int) -> bool:
	p &= 1
	if z < 0 or z >= 5:
		return false
	if CustomDuelOps.zone_id(duel, p, z) != 3908 or not CustomDuelOps.is_face_up(duel, p, z):
		return false
	if CustomDuelOps.is_skill_drain_active(duel) or bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
		return false
	return bool(CustomDuelOps.zflags(duel, p, z).get("erda_valk_src", false))


static func erda_controlled(duel, p: int) -> bool:
	for er_z in 5:
		if erda_qualifies(duel, p, er_z):
			return true
	return false


## Elemental HERO Sunrise (3182): "Monsters you control gain 200 ATK for each different Attribute you control."
## A team-wide buff, so it is NOT inside modify_continuous: that one is only consulted for a card handles()
## accepts, and the monsters it must buff are base-pool cards (2555, 2556...) that no IDS list carries. This is
## called for every face-up monster instead.
static func team_bonus(duel, p: int, z: int, _cid: int, out: Dictionary) -> void:
	p &= 1
	if z < 0 or z >= 5 or CustomDuelOps.is_skill_drain_active(duel):
		return
	if bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
		return
	var sr_src: bool = false
	var sr_attrs: Array = []
	for sz in 5:
		var sz_i: int = CustomDuelOps.zone_idx(duel, p, sz)
		if sz_i == 0 or not CustomDuelOps.is_face_up(duel, p, sz):
			continue
		if CustomDuelOps.zone_id(duel, p, sz) == 3182 and not bool(CustomDuelOps.zflags(duel, p, sz).get("negated", false)):
			sr_src = true
		var sa: int = CustomDuelOps.monster_attr(duel, sz_i)
		if sa != 0 and not sr_attrs.has(sa):
			sr_attrs.append(sa)
	if sr_src and sr_attrs.size() > 0:
		out["atk_delta"] = int(out.get("atk_delta", 0)) + 200 * sr_attrs.size()
	# Valkyrie Erda (3908): "all face-up monsters your opponent controls lose 1000 ATK". Read here for the same reason
	# Sunrise is: the monsters it lands on are the OPPONENT's and are usually in no IDS list, so modify_continuous
	# (consulted only for a card handles() accepts) would never see them. eff_atk floors the result at 0.
	if erda_controlled(duel, 1 - p):
		out["atk_delta"] = int(out.get("atk_delta", 0)) - 1000


## ONE SUM, TWO CARDS. 3687 Dreadnought Master ("total original ATK of other 'Destiny HERO' monsters in your
## field and GY") and 3916 Dreadmaster ("combined original ATK of all other 'Destiny HERO' monsters you control").
## The difference between them is the ARMS, which is the include_grave argument, and which out keys the caller
## writes (3916 sets DEF to the same number, 3687 does not). Everything else is the same arithmetic and lives
## here once: a copy is the member that will disagree in three months.
static func destiny_hero_orig_total(duel, p: int, z: int, include_grave: bool) -> int:
	var total: int = 0
	for dz in 5:
		if dz == z:
			continue
		var dz_i: int = CustomDuelOps.zone_idx(duel, p, dz)
		if dz_i != 0 and CustomDuelOps.is_face_up(duel, p, dz) \
				and CustomDuelOps.raw_id(duel, dz_i) in ExtraCardEffects.DESTINY_HERO_IDS:
			total += CustomDuelOps.orig_stat(duel, dz_i, false)
	if include_grave:
		for dg in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
			var dg_idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, dg)
			if dg_idx != 0 and CustomDuelOps.is_monster(duel, dg_idx) \
					and CustomDuelOps.raw_id(duel, dg_idx) in ExtraCardEffects.DESTINY_HERO_IDS:
				total += CustomDuelOps.orig_stat(duel, dg_idx, false)
	return total


static func modify_continuous(duel, p: int, z: int, cid: int, out: Dictionary) -> void:
	p &= 1
	if CustomDuelOps.is_skill_drain_active(duel) or bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
		return
	# Destiny HERO - Dangerous (3258): "Destiny HERO monsters you control gain 200 ATK for each Destiny HERO monster in
	# your GY until the end of this turn." The boost reaches every Destiny HERO on that side, not only the card that
	# resolved it, so it is keyed on the printed name and read here for every monster, not through a match arm on 3258.
	var dg_eot: Dictionary = CustomDuelOps.state(duel).get("dangerous_eot", {})
	if dg_eot.has(str(p)) and int(dg_eot[str(p)].get("turn", -1)) == CustomDuelOps.turn_number(duel) \
			and CustomDuelOps.name_matches(duel, CustomDuelOps.zone_idx(duel, p, z), "destiny hero"):
		out["atk_delta"] = int(out.get("atk_delta", 0)) + int(dg_eot[str(p)].get("delta", 0))
	var opp = 1 - p
	match cid:
		3183: # Wake Up Your Elemental HERO: "Gains 300 ATK for each material used for its Summon."
			var wu_n: int = int(CustomDuelOps.state(duel).get("fused_count", {}).get(CustomDuelOps.fusion_key(p, z), 0))
			out["atk_delta"] = int(out.get("atk_delta", 0)) + 300 * wu_n
		3215: # Elemental HERO Grandmerge: "Gains ATK/DEF equal to the combined original Levels of the materials
			# used for its Fusion Summon x 300." The material ids are recorded by _note_fusion_materials.
			var gm_lv: int = 0
			for gm_i in CustomDuelOps.state(duel).get("fused_ids", {}).get(CustomDuelOps.fusion_key(p, z), []):
				if int(gm_i) != 0:
					gm_lv += CustomDuelOps.monster_level(duel, int(gm_i))
			out["atk_set"] = gm_lv * 300
			out["def_set"] = gm_lv * 300
		3261: # Elemental HERO Air Neos: "While your Life Points are lower than your opponent's, this card gains ATK
			# equal to the difference."
			var an_mine: int = CustomDuelOps.get_lp(duel, p)
			var an_opp: int = CustomDuelOps.get_lp(duel, opp)
			if an_mine < an_opp:
				out["atk_delta"] = int(out.get("atk_delta", 0)) + (an_opp - an_mine)
		3266: # Elemental HERO Electrum: "gains 300 ATK for each monster your opponent controls that shares an
			# Attribute with this card." Electrum is LIGHT and is also WIND, WATER, FIRE and EARTH while face-up,
			# so only a DARK (2) or DIVINE opponent monster fails to share; attr 0 is a non-monster, never counted.
			var el_n: int = 0
			for ez in 5:
				var ez_i: int = CustomDuelOps.zone_idx(duel, opp, ez)
				if ez_i == 0 or not CustomDuelOps.is_face_up(duel, opp, ez):
					continue
				if CustomDuelOps.monster_attr(duel, ez_i) in [1, 3, 4, 5, 6]:
					el_n += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + el_n * 300
		3152: # Elemental HERO Heat: +200 ATK per Elemental HERO you control
			var heat_n: int = 0
			for hz in 5:
				if CustomDuelOps.zone_idx(duel, p, hz) != 0 and CustomDuelOps.is_face_up(duel, p, hz) and CustomDuelOps.zone_id(duel, p, hz) in CustomDuelOps.ELEMENTAL_HERO_IDS:
					heat_n += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + 200 * heat_n
		3660: # Masked HERO Goka: +100 ATK for each HERO monster in your GY
			var goka_n: int = 0
			for goka_i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
				var goka_idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, goka_i)
				if goka_idx != 0 and CustomDuelOps.is_hero_name(duel, goka_idx):
					goka_n += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + 100 * goka_n
		3687: # Destiny HERO - Dreadnought Master: "This card's ATK becomes the total original ATK of other
			# 'Destiny HERO' monsters in your field and GY." A SET, not a delta: the printed ATK is 0 and the clause
			# REPLACES the value, so a boost from elsewhere is not added on top of the total. "Other" is the
			# exclusion of this card itself, which is why the field arm skips this zone. ORIGINAL ATK comes from
			# orig_stat (the card's own prop word), never from eff_atk, so a boosted Destiny HERO contributes its
			# printed number and the total cannot feed on itself.
			# The field arm counts FACE-UP monsters only. That is the reading this tree can state rather than a
			# guess at the print: every other "monsters you control" sum in this file counts face-up ones (3152
			# Heat, 3260 Absolute Zero, 2907 Tiger), and a face-down monster's identity is not what a continuous
			# hook reads. The cell that stages a face-down Destiny HERO records this as the declared reading.
			# The GY arm counts every Destiny HERO there: a card in the GY has no position.
			out["atk_set"] = destiny_hero_orig_total(duel, p, z, true)
		3916: # Destiny HERO - Dreadmaster: "The ATK/DEF of this card become the combined original ATK of all other
			# 'Destiny HERO' monsters you control." FIELD ONLY: the print says "you control", not "field and GY", and
			# that is the one argument that separates this from 3687's arm just above. DEF takes the same number, so
			# the caller writes both keys and the sum itself is shared: two copies of this arithmetic would be the
			# member that disagrees the next time someone fixes an original-ATK edge in one of them.
			var dm_total: int = destiny_hero_orig_total(duel, p, z, false)
			out["atk_set"] = dm_total
			out["def_set"] = dm_total
		2840: # Arsenal Bug: if no other Insect -> ATK/DEF 1000
			var has_other = false
			for zz in 5:
				if zz != z and CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.monster_race(duel, CustomDuelOps.zone_idx(duel, p, zz)) == 10:
					has_other = true
					break
			if not has_other:
				out["atk_set"] = 1000
				out["def_set"] = 1000
		2899: # Magical Marionette: +200 per Spell Counter
			out["atk_delta"] = int(out.get("atk_delta", 0)) + CustomDuelOps.get_counter(duel, p, z, "spell") * 200
		2907: # Amazoness Tiger: +400 per Amazoness
			out["atk_delta"] = int(out.get("atk_delta", 0)) + _count_archetype_on_field(duel, p, CustomDuelOps.AMAZONESS_IDS) * 400
		2940: # Amazoness Paladin: +100 per Amazoness
			out["atk_delta"] = int(out.get("atk_delta", 0)) + _count_archetype_on_field(duel, p, CustomDuelOps.AMAZONESS_IDS) * 100
		2994: # Gyaku-Gire Panda: +500 per opp monster
			out["atk_delta"] = int(out.get("atk_delta", 0)) + CustomDuelOps.count_monsters(duel, opp, false) * 500
		3066: # Mudora: +200 per Fairy in GY
			var fc = 0
			for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
				if CustomDuelOps.monster_race(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)) == 17:
					fc += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + fc * 200
		3086: # Chaos Necromancer: 300 * monsters in GY
			var mc = 0
			for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
				if CustomDuelOps.is_monster(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)):
					mc += 1
			out["atk_set"] = mc * 300
		3121: # Gren Maju Da Eiza: banished * 400
			var bn = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_BANISH) * 400
			out["atk_set"] = bn
			out["def_set"] = bn
		3260: # Elemental HERO Absolute Zero: +500 ATK for each WATER monster on the field except itself
			var az_n: int = 0
			var az_self: int = CustomDuelOps.zone_idx(duel, p, z)
			for az_p in 2:
				for az_z in 5:
					var az_i: int = CustomDuelOps.zone_idx(duel, az_p, az_z)
					if az_i == 0 or az_i == az_self:
						continue
					if CustomDuelOps.is_face_up(duel, az_p, az_z) and CustomDuelOps.monster_attr(duel, az_i) == 3:
						az_n += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + az_n * 500
		3262: # Elemental HERO Brave Neos: "Gains 100 ATK for each \"Neo-Spacian\" and \"HERO\" monster in your GY" - BOTH
			# halves count, one +100 per qualifying monster. The Neo-Spacian ids are ExtraCardEffects.NEOSPACIAN_IDS
			# (3240-3246, the same range this file documents in the 2561 note above). An earlier version of this arm said
			# the tree carried no Neo-Spacian id list and counted only HEROes, which under-counted the card: the list
			# existed, the comment was written from a search that did not find it, and the search was in the wrong file -
			# so grep the constant by name across duel/core before concluding a list is missing.
			var bn2_n: int = 0
			for bi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
				var bix: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, bi)
				var bn2_id: int = CustomDuelOps.raw_id(duel, bix)
				if CustomDuelOps.is_monster(duel, bix) and (CustomDuelOps.is_hero_cid(bn2_id) or bn2_id in ExtraCardEffects.NEOSPACIAN_IDS):
					bn2_n += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + bn2_n * 100
		3200: # Elemental HERO Escuridao: +100 ATK for each Elemental HERO monster in your GY
			var es_n: int = 0
			for ei in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
				var eix: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, ei)
				if CustomDuelOps.is_monster(duel, eix) and CustomDuelOps.raw_id(duel, eix) in CustomDuelOps.ELEMENTAL_HERO_IDS:
					es_n += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + es_n * 100
		3204: # Elemental HERO The Shining: +300 ATK for each of your banished Elemental HERO monsters
			var ts_n: int = 0
			for ti in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_BANISH):
				var tix: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_BANISH, ti)
				if CustomDuelOps.raw_id(duel, tix) in CustomDuelOps.ELEMENTAL_HERO_IDS:
					ts_n += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + ts_n * 300
		3216: # Elemental HERO Shining Phoenix Enforcer: +300 ATK for each Elemental HERO card in your GY
			var sp_n: int = 0
			for si in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
				if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, si)) in CustomDuelOps.ELEMENTAL_HERO_IDS:
					sp_n += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + sp_n * 300
		3220: # Elemental HERO Shining Neos Wingman: +300 ATK for each monster in your GY
			var nw_n: int = 0
			for ni in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
				if CustomDuelOps.is_monster(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, ni)):
					nw_n += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + nw_n * 300
		3211: # Elemental HERO Magma Neos: "This card gains 400 ATK for each card on the field" - BOTH players'
			# field cards count, monsters and S/T alike, itself included (measured 2026-12-09: the clause had no arm at all
			# and the card read its printed 3000 with two cards on the field, so the 3400 the print promises never appeared).
			var mg_n: int = CustomDuelOps.total_field_cards(duel, 0) + CustomDuelOps.total_field_cards(duel, 1)
			out["atk_delta"] = int(out.get("atk_delta", 0)) + mg_n * 400
		3226: # Elemental HERO Flare Neos: +400 ATK for each Spell/Trap Card on the field
			var fn_st: int = CustomDuelOps.count_st(duel, 0, true) + CustomDuelOps.count_st(duel, 1, true)
			out["atk_delta"] = int(out.get("atk_delta", 0)) + fn_st * 400
		3906: # Valkyrie Brunhilde: "gains 500 ATK for each monster your opponent controls" (printed Arabic card)
			var bh_n: int = 0
			for bh_z in 5:
				if CustomDuelOps.zone_idx(duel, opp, bh_z) != 0 and CustomDuelOps.is_face_up(duel, opp, bh_z):
					bh_n += 1
			out["atk_delta"] = int(out.get("atk_delta", 0)) + bh_n * 500


static func can_attack(duel, p: int, z: int, cid: int) -> bool:
	p &= 1
	var t = CustomDuelOps.turn_number(duel)
	var zf = CustomDuelOps.zflags(duel, p, z)
	if cid == 3210 and int(zf.get("no_atk_turn", -1)) == t:
		return false # Elemental HERO Glow Neos: its own Monster branch forbids it attacking this turn
	if cid == 2895 and int(zf.get("summoned_turn", -1)) == t:
		return false
	if cid == 2922 and (CustomDuelOps.total_field_cards(duel, p) > 1 or CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) > 0):
		return false
	if (CustomDuelOps.has_faceup_id(duel, 0, 2876) or CustomDuelOps.has_faceup_id(duel, 1, 2876)) and CustomDuelOps.eff_atk(duel, p, z) >= 1900:
		return false
	return true


## Defence Position attack permission. No card in this table has the clause yet; the function exists so the
## dispatcher in custom_card_effects.gd is symmetric and a card added here later needs no wiring.
static func can_attack_defense(_duel, _p: int, _z: int, _cid: int) -> bool:
	return false


static func can_direct_attack(duel, p: int, z: int, cid: int) -> bool:
	var t = CustomDuelOps.turn_number(duel)
	if CustomLegendary.can_direct_attack(duel, p, z, cid):
		return true
	if cid in [2854, 2861, 2881]:
		return true
	if cid == 3927: # Crystal Beast Amethyst Cat: "can attack your opponent directly", unconditionally
		return true
	if int(CustomDuelOps.zflags(duel, p, z).get("direct_atk_turn", -1)) == t:
		return true
	if cid == 3157 and _knospe_active(duel, p, z): # Elemental HERO Knospe: can attack directly while another Elemental HERO is face-up
		return true
	if cid == 3147: # Elemental HERO Mariner: direct attack while you have a face-down Spell/Trap
		for zz in range(5, 11):
			if CustomDuelOps.zone_idx(duel, p, zz) != 0 and not CustomDuelOps.is_face_up(duel, p, zz):
				return true
	if cid == 3124: # Black Tyranno: only when every card the opponent controls is a Defense Position monster
		var opp = 1 - (p & 1)
		var opp_monsters := 0
		for zz in 5:
			if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
				opp_monsters += 1
				if CustomDuelOps.is_atk_pos(duel, opp, zz):
					return false
		for zz in range(5, 11):
			if CustomDuelOps.zone_idx(duel, opp, zz) != 0:
				return false
		return opp_monsters > 0
	return false


## Knospe: another face-up Elemental HERO is controlled and its effects are not negated.
static func _knospe_active(duel, p: int, z: int) -> bool:
	if CustomDuelOps.is_skill_drain_active(duel) or bool(CustomDuelOps.zflags(duel, p, z).get("negated", false)):
		return false
	for oz in 5:
		if oz != z and CustomDuelOps.zone_idx(duel, p, oz) != 0 and CustomDuelOps.is_face_up(duel, p, oz) and CustomDuelOps.zone_id(duel, p, oz) in CustomDuelOps.ELEMENTAL_HERO_IDS:
			return true
	return false


static func has_pierce(duel, p: int, z: int, cid: int) -> bool:
	# Pitch-Dark Dragon (2939) and Koitsu (2959): the equipped monster inflicts piercing damage.
	if CustomDuelOps.union_equipped_to(duel, p, z, 2939) or CustomDuelOps.union_equipped_to(duel, p, z, 2959):
		return true
	# 3951 Dark Cavalry: "If this card attacks a Defense Position monster, inflict piercing battle damage." Always on, so it
	# is a membership entry and not a zone flag; the ATK bonus is separate (custom_effects_monsters_2 _dcav_atk).
	return cid in [2857, 2994, 3027, 3149, 3151, 3184, 3229, 3653, 3654, 3613, 3951] or bool(CustomDuelOps.zflags(duel, p, z).get("pierce", false))


static func max_attacks(duel, p: int, z: int, cid: int) -> int:
	if cid == 3183:
		# Wake Up Your Elemental HERO: "can make a number of attacks on monsters each Battle Phase, up to the number
		# of Fusion Monsters used as material for its Summon." Read from the recorded material ids, floor 1.
		var wu_f: int = 0
		for wu_i in CustomDuelOps.state(duel).get("fused_ids", {}).get(CustomDuelOps.fusion_key(p & 1, z), []):
			if int(wu_i) != 0 and CustomDuelOps.is_extra_deck_monster(duel, int(wu_i)):
				wu_f += 1
		return max(1, wu_f)
	if cid == 3113:
		return 2
	if cid == 3070 or cid == 3150: # Elemental HERO Wildedge attacks every opponent monster
		return 5
	return 1


# --- Private Helpers -----------------------------------------------------------------------------

static func UNION_PAIR_PAIR_MATCH(cid: int) -> bool:
	return UNION_PAIR_IDS.has(cid)


static func _find_union_host(duel, p: int, self_z: int, cid: int) -> int:
	var targets: Array = UNION_PAIR_IDS.get(cid, [])
	for zz in 5:
		if zz == self_z or CustomDuelOps.zone_idx(duel, p, zz) == 0 or not CustomDuelOps.is_face_up(duel, p, zz):
			continue
		if targets.is_empty() or CustomDuelOps.zone_id(duel, p, zz) in targets:
			return zz
	return -1


static func _has_archfiend_on_field(duel, p: int) -> bool:
	return _has_archetype_on_field(duel, p, CustomDuelOps.ARCHFIEND_IDS)


static func _has_archetype_on_field(duel, p: int, id_list: Array) -> bool:
	for z in 5:
		var idx = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, z) and CustomDuelOps.raw_id(duel, idx) in id_list:
			return true
	return false


static func _count_archetype_on_field(duel, p: int, id_list: Array) -> int:
	var n = 0
	for z in 5:
		var idx = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, z) and CustomDuelOps.raw_id(duel, idx) in id_list:
			n += 1
	return n


static func _has_goblin_of_greed(duel) -> bool:
	return CustomDuelOps.has_faceup_id(duel, 0, 2986) or CustomDuelOps.has_faceup_id(duel, 1, 2986)


static func _collect_attr_indices_in_gy(duel, p: int, attr: int) -> Array[int]:
	var out: Array[int] = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.monster_attr(duel, idx) == attr:
			out.append(i)
	return out


static func _collect_monster_zones(duel, p: int, pred: Callable) -> Array[int]:
	var out: Array[int] = []
	for z in 5:
		var idx = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and pred.call(duel, p, z, idx):
			out.append(z)
	return out


static func _find_any_in_piles(duel, p: int, locs: Array, target_ids: Array) -> int:
	for srcloc in locs:
		for tid in target_ids:
			var idx = CustomDuelOps.find_pile_index_by_id(duel, p, int(srcloc), int(tid))
			if idx >= 0:
				return idx
	return -1


## Giant Orc (2969): "If this card attacks, it is changed to Defense Position at the end of the Battle Phase. It cannot
## change its battle position until the end of your next turn." Runs once the duel has left the Battle Phase.
static func apply_bp_end_positions(duel) -> void:
	# Elemental HERO Core (3263): "At the end of the Battle Phase, if this card battled: You can target 1 monster on
	# the field; destroy it." on_battle_end leaves the flag; this is the end of the Battle Phase.
	if not CustomDuelOps.is_skill_drain_active(duel):
		for bp in 2:
			for bz in 5:
				if CustomDuelOps.zone_idx(duel, bp, bz) == 0:
					continue
				if CustomDuelOps.zone_id(duel, bp, bz) != 3263:
					continue
				var bzf = CustomDuelOps.zflags(duel, bp, bz)
				if int(bzf.get("battled_turn", -1)) != CustomDuelOps.turn_number(duel):
					continue
				bzf.erase("battled_turn")
				var bpred := func(d, pl, zz, _idx) -> bool: return zz < 5 and CustomDuelOps.zone_idx(d, pl, zz) != 0
				if not CustomDuelOps.choose_zone(duel, bp, bpred, false, true).is_empty():
					CustomDuelOps.choose_zone_then(duel, bp, bpred, false, true, func(pk: Dictionary) -> void:
						CustomDuelOps.destroy_zone(duel, int(pk["p"]), int(pk["z"])))
	var t = CustomDuelOps.turn_number(duel)
	for pl in 2:
		for z in 5:
			if CustomDuelOps.zone_idx(duel, pl, z) == 0:
				continue
			var zf: Dictionary = CustomDuelOps.zflags(duel, pl, z)
			if int(zf.get("orc_def_pending_turn", -1)) != t:
				continue
			zf.erase("orc_def_pending_turn")
			if CustomDuelOps.zone_id(duel, pl, z) != 2969:
				continue
			CustomDuelOps.change_position(duel, pl, z, 1, -1)
			CustomDuelOps.set_zflag_net(duel, pl, z, "lock_pos_until_turn", t + 2)

static func _flash_can_pay(duel, p: int, rec: Dictionary) -> bool:
	var self_slot := int(rec.gy_slot)
	if self_slot < 0 or CustomDuelOps.is_necrovalley_active(duel) \
			or CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, self_slot)) != 3269:
		return false
	var names := {}
	var spell := false
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx := CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		var cid := CustomDuelOps.raw_id(duel, idx)
		if cid != 3269 and cid in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.is_monster(duel, idx):
			names[cid] = true
		if _is_normal_spell_row(duel, idx):
			spell = true
	return names.size() >= 3 and spell


static func _flash_offer(duel, rec: Dictionary) -> void:
	var p := int(rec.gy_owner)
	var release := func() -> void: CustomDuelOps.release_core_battle_grave(duel, rec)
	var accept := func() -> void:
		release.call()
		if not _flash_can_pay(duel, p, rec):
			return
		if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, int(rec.gy_slot)) <= 0:
			return
		_flash_banish(duel, p, [], 3, func(ok: bool) -> void:
			if not ok:
				return
			var spell := func(d, idx, _s) -> bool: return _is_normal_spell_row(d, idx)
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, spell, true, func(si: int) -> void:
				if si >= 0:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_GRAVE, si)))
	var ask := func() -> bool:
		if not _flash_can_pay(duel, p, rec):
			release.call()
			return true
		return CustomDuelOps.ask_optional(duel, p, CustomDuelOps.effect_prompt(duel, 3269), accept, release,
			{"guard": func() -> bool: return _flash_can_pay(duel, p, rec)})
	if not CustomDuelOps.ask_or_queue(duel, p, ask):
		accept.call()


## 3269 (Elemental HERO Flash): the cost is 3 "Elemental HERO" monsters with different names, so each pick
## excludes the names already chosen. Asks the local player; without one the scored pick is used.
static func _flash_banish(duel, p: int, names: Array, left: int, done: Callable) -> void:
	if left <= 0:
		done.call(true)
		return
	var flt := func(d, idx, _s) -> bool:
		var hr: int = CustomDuelOps.raw_id(d, idx)
		return CustomDuelOps.is_monster(d, idx) and hr != 3269 and (hr in CustomDuelOps.ELEMENTAL_HERO_IDS) and not (hr in names)
	CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_GRAVE, flt, true, func(gi: int) -> void:
		if gi < 0:
			done.call(false)
			return
		var gi_id: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi))
		# The three names are one price with the self-banish, so a refused banish must not count this name as paid:
		# record the name only once the move has landed, and stop the sequence when it has not. Reached in practice
		# through the pile-entry refusal, not through the Necrovalley guard (the self-banish above already refuses
		# the whole effect under Necrovalley before this runs).
		if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi) <= 0:
			done.call(false)
			return
		names.append(gi_id)
		_flash_banish(duel, p, names, left - 1, done))


## True when this card's printed text names a specific Destiny HERO ("Destiny HERO - <name>"), which is the second
## half of 3687's "and/or". The accessor is CardDB.names_a_destiny_hero and it matches the ENGLISH text, so the match
## does not move with the UI language; a card with no row answers false, which reads as "names nothing" rather than
## "unknown". Resolved through the node on the tree root, the same way _is_normal_spell_row reads the card row.
static func _names_a_destiny_hero(duel, idx: int) -> bool:
	if Engine.get_main_loop() == null:
		return false
	var root = Engine.get_main_loop().get("root") as Node
	var db = root.get_node_or_null("CardDB") if root != null else null
	if db == null or not db.has_method("names_a_destiny_hero"):
		return false
	return bool(db.call("names_a_destiny_hero", CustomDuelOps.raw_id(duel, idx)))


## True when this card's printed text names a specific "Elemental HERO" monster, which is the second half of
## 3212 Spirit of Neos's search. Same resolution path and same rule as _names_a_destiny_hero: the accessor is
## CardDB.mentions_an_elemental_hero_name, it matches the ENGLISH text, and a card that only says 'an "Elemental
## HERO" monster' generically names nothing and answers false.
static func _mentions_an_elemental_hero_name(duel, idx: int) -> bool:
	if Engine.get_main_loop() == null:
		return false
	var root = Engine.get_main_loop().get("root") as Node
	var db = root.get_node_or_null("CardDB") if root != null else null
	if db == null or not db.has_method("mentions_an_elemental_hero_name"):
		return false
	return bool(db.call("mentions_an_elemental_hero_name", CustomDuelOps.raw_id(duel, idx)))


## Normal Spell, read from the card row first (CardDB.card_subcategory) and only from the subtype bits when the
## row is missing. is_spell() is required: csub() on a monster returns its own bit pattern.
static func _is_normal_spell_row(duel, idx: int) -> bool:
	if not CustomDuelOps.is_spell(duel, idx):
		return false
	# The card row comes from the same place CustomDuelOps.display_name() reads it: the CardDB node on the tree root.
	var row := {}
	if Engine.get_main_loop() != null:
		var root = Engine.get_main_loop().get("root") as Node
		var db = root.get_node_or_null("CardDB") if root != null else null
		if db != null and db.has_method("by_id") and db.has_method("card_subcategory"):
			row = db.by_id(CustomDuelOps.raw_id(duel, idx))
			if row.is_empty():
				return CustomDuelOps.csub(duel, idx) == 0
			if str(row.get("category", "")) != "spell":
				return false
			return str(db.call("card_subcategory", row)) == "normal"
	return CustomDuelOps.csub(duel, idx) == 0


## Every face-up Spell/Trap zone on either side, as {p, z}. Used by the "destroy 1 Spell/Trap on the field"
## clauses, so can_activate and resolve agree on what a legal target is.
static func _field_st_zones(duel) -> Array:
	var out: Array = []
	for pl in 2:
		for zz in range(5, 11):
			if CustomDuelOps.zone_idx(duel, pl, zz) != 0:
				out.append({"p": pl, "z": zz})
	return out


static func _faceup_cards_of(duel, p: int) -> Array:
	var out: Array = []
	for zz in 11:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and CustomDuelOps.is_face_up(duel, p, zz):
			out.append({"p": p, "z": zz})
	return out


static func _faceup_monsters_of(duel, p: int) -> Array:
	var out: Array = []
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0:
			out.append({"p": p, "z": zz})
	return out


## A face-up monster that carries an effect, on either side. The port has no "is an Effect Monster" reader, so the
## rule used here is the one the card pool itself keeps: a monster whose stored kind is not a Normal monster.
static func _is_effect_monster(duel, idx: int) -> bool:
	# ONE IMPLEMENTATION (2026-12-27): this used to be the only place that read the printed rule, while
	# CustomDuelOps.is_effect_monster read class == 1 and disagreed with it. The shared reader now answers the
	# printed rule, so this delegates rather than keeping a second copy that can drift again.
	return CustomDuelOps.is_effect_monster(duel, idx)


static func _faceup_effect_monsters(duel) -> Array:
	var out: Array = []
	for pl in 2:
		for zz in 5:
			var idx: int = CustomDuelOps.zone_idx(duel, pl, zz)
			if idx != 0 and CustomDuelOps.is_face_up(duel, pl, zz) and _is_effect_monster(duel, idx):
				out.append({"p": pl, "z": zz})
	return out


## "Destroy 1 random card in your opponent's hand" (Marine Neos 3228, Aqua Neos 3222). The pick comes from the
## duel's own RNG when it has one, the same source discard_random uses, so a seeded run repeats.
static func _destroy_random_from_hand(duel, p: int) -> int:
	var n: int = CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND)
	if n <= 0:
		return 0
	var r: int = (CustomDuelOps.custom_rand(duel) % n) if duel.rng != null else (randi() % n)
	return CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, r, p, CustomDuelOps.LOC_GRAVE)


## "Neos", "Neo Space", "Neo-Spacian" or "HERO" in the printed name, for Divine Neos (3265) and its banish cost.
static func _is_neos_name(duel, idx: int) -> bool:
	return CustomDuelOps.name_matches(duel, idx, "neos") or CustomDuelOps.name_matches(duel, idx, "neo space") \
			or CustomDuelOps.is_hero_name(duel, idx)


## Elemental HERO Prisma (3214): the Deck index of a material that a Fusion Monster in the Extra Deck names
## specifically, or -1. The reveal itself moves nothing - it is a look, not a zone change - so only the material
## that the effect sends to the GY is a board change.
static func _prisma_material_index(duel, p: int) -> int:
	for fi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
		for mat in ExtraCardEffects.fusion_materials(fid):
			if int(mat) == 0:
				continue
			var mi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, int(mat))
			if mi >= 0:
				return mi
	return -1


## "HERO" monsters face-up on either side of the field (Honest Neos 3227 targets one).
static func _hero_zone_count(duel) -> int:
	var n := 0
	for pl in 2:
		for zz in 5:
			var idx: int = CustomDuelOps.zone_idx(duel, pl, zz)
			if idx != 0 and CustomDuelOps.is_face_up(duel, pl, zz) and CustomDuelOps.is_hero_name(duel, idx):
				n += 1
	return n


## Index in a pile of a "HERO" monster, skipping the id given in `not_cid` (Honest Neos discards a DIFFERENT HERO).
static func _hero_pile_index(duel, p: int, loc: int, not_cid: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p, loc):
		var idx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
		var cid: int = CustomDuelOps.raw_id(duel, idx)
		if cid != 0 and cid != not_cid and CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.is_hero_cid(cid):
			return i
	return -1


## Elemental HERO Spirit of Neos (3212): Deck index of an "Elemental HERO" NORMAL Monster, or -1.
## Neo Space Connector (3293): "1 'Neo-Spacian' monster or 1 'Elemental HERO Neos'". One list, read by both
## of the card's clauses: clause 1 summons from the hand or Deck and clause 2 from the GY, and a list that had to
## agree in two places is the shape that drifts.
const NEO_SPACE_TARGET_IDS := [3240, 3241, 3242, 3243, 3244, 3245, 3246, 2561]


static func _neo_space_pred(d, idx, _s) -> bool:
	return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.raw_id(d, idx) in NEO_SPACE_TARGET_IDS


## Index in p's GY of the first legal Neo Space Connector clause-2 target, or -1.
static func _neo_space_gy_index(duel, p: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if idx != 0 and _neo_space_pred(duel, idx, i):
			return i
	return -1


static func _spirit_normal_hero_index(duel, p: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, i)
		var cid: int = CustomDuelOps.raw_id(duel, idx)
		if cid != 0 and cid in CustomDuelOps.ELEMENTAL_HERO_IDS and CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.is_normal_monster(duel, idx):
			return i
	return -1


## Neos Wiseman (3296): the Damage Step burn. "Inflict damage to your opponent equal to the ATK of the monster it
## battled, and you gain Life Points equal to that monster's DEF."
static func _wiseman_burn(duel, owner_p: int, battled_idx: int) -> void:
	if battled_idx == 0:
		return
	CustomDuelOps.damage(duel, 1 - (owner_p & 1), CustomDuelOps.base_atk(duel, battled_idx), false)
	CustomDuelOps.heal(duel, owner_p, CustomDuelOps.base_def(duel, battled_idx))


static func _dhs_ready(duel, p: int) -> bool:
	# "If you control a "Destiny HERO" monster or a face-up Field Spell" - the Field Spell has to be YOURS and face-up,
	# so has_faceup_field_spell (either side) is not the clause.
	for z in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, z) and CustomDuelOps.name_matches(duel, idx, "destiny hero"):
			return true
	if CustomDuelOps.zone_idx(duel, p, CustomDuelOps.LOC_FIELD_SPELL) != 0 and CustomDuelOps.is_face_up(duel, p, CustomDuelOps.LOC_FIELD_SPELL):
		return true
	return false


static func _dhs_hand_index(duel, p: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		if CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i)) == 3209:
			return i
	return -1


static func _is_furnace_search(duel, idx: int) -> bool:
	# "1 "Mask Change" or "Polymerization"": both prints of Polymerization (1003, 1034) plus Mask Change by name, so the
	# day the fusion lane lands Mask Change 3697 this search picks it up with no change here.
	if CustomDuelOps.raw_id(duel, idx) in [1003, 1034]:
		return true
	return CustomDuelOps.name_matches(duel, idx, "mask change")


static func _adoration_pick_hero(duel, p: int, opp_z: int) -> void:
	var ad_mine_pick := func(d, pl, zz, _idx) -> bool: return pl == p and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.zone_id(d, pl, zz) != 3662 and CustomDuelOps.name_matches(d, CustomDuelOps.zone_idx(d, pl, zz), "hero")
	CustomDuelOps.choose_zone_then(duel, p, ad_mine_pick, true, false, func(mi_pick: Dictionary) -> void:
		var mi_atk: int = CustomDuelOps.eff_atk(duel, p, int(mi_pick["z"]))
		if mi_atk <= 0:
			return
		CustomDuelOps.add_stat_mod(duel, 1 - p, opp_z, -mi_atk, -mi_atk, true))



static func _furnace_deck_index(duel, p: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK):
		if _is_furnace_search(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, i)):
			return i
	return -1


static func _is_continuous_spell_row(duel, idx: int) -> bool:
	if not CustomDuelOps.is_spell(duel, idx):
		return false
	if Engine.get_main_loop() != null:
		var root = Engine.get_main_loop().get("root") as Node
		var db = root.get_node_or_null("CardDB") if root != null else null
		if db != null and db.has_method("by_id") and db.has_method("card_subcategory"):
			var row = db.by_id(CustomDuelOps.raw_id(duel, idx))
			if row.is_empty():
				return false
			if str(row.get("category", "")) != "spell":
				return false
			return str(db.call("card_subcategory", row)) == "continuous"
	return false


static func _vyon_poly_deck_index(duel, p: int) -> int:
	for pid in [1003, 1034]:
		var pi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, pid)
		if pi >= 0:
			return pi
	return -1


static func _vyon_gy_hero_index(duel, p: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
		if idx != 0 and CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.is_hero_name(duel, idx):
			return i
	return -1


static func _neos_pile_index(duel, p: int, loc: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p, loc):
		var idx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
		if idx != 0 and _is_neos_name(duel, idx) and CustomDuelOps.is_monster(duel, idx):
			return i
	return -1
