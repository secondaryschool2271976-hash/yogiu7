class_name CustomLegendary
extends RefCounted
## Legendary Knights / Dragons batch, printed text is the source (extra_cards.json descriptions.eng and .ara):
##   3500 Legendary Knight Timaeus (80019195)   3501 Legendary Knight Critias (85800949)   3502 Legendary Knight Hermos (84565800)
##   3503 Timaeus the Legendary Dragon (85837903)   3504 Critias the Trap Dragon (fan card)   3505 Hermos the Support Dragon (fan card)
##   3506 Legend of Heart (89397517)
## Used by both engines (Core and Joey) through CustomDuelOps, called from CustomEffectsMonsters2 / CustomEffectsSpells.
## Every choice is a player pick (ask_pick / choose_zone_then / choose_pile_then); without a local chooser the first
## candidate is taken, like the other custom cards.

const KT := 3500
const KC := 3501
const KH := 3502
const TD := 3503
const CTD := 3504
const HSD := 3505
const LOH := 3506
const KNIGHTS := [3500, 3501, 3502]
## "Legendary Dragon" Spells in the pool: The Eye of Timaeus, The Fang of Critias, The Claw of Hermos.
const LD_SPELLS := [2655, 2656, 2654]
const FANG := 2656
const HERMOS_COPY_KEY := "hermos_copy_cid"
const HERMOS_COPY_UNTIL := "hermos_copy_until"
## Spell/Trap cards whose text mentions "Red-Eyes Black Dragon" (Red-Eyes Spirit 3131, Inferno Fire Blast 3135 names "Red-Eyes B. Dragon").
const RED_EYES_MENTION_ST := [3131, 3135]
## 3507-3513 batch. Type ids verified against pack rows, not comments: 18 = Breaker the Magical Warrior
## (71413901), Chaos Sorcerer (09596126); 15 = D.D. Warrior Lady (07572887), Don Zaloog (76922029);
## 1 = Armed Dragon LV10 (59464593), Amulet Dragon (75380687).
const TIME_HAMMER := 3507
const ROCKET_CANNON := 3508
const DRAGON_SWORD := 3509
const GODDESS_BOW := 3510
const DESTRUCTION_DRAGON := 3511
const KNIGHT_OF_DESTINY := 3512
const TYRANT_WING := 3513
const HERMOS_FUSIONS := {3507: 18, 3508: 15, 3509: 1, 3510: 15}
const RING_OF_DESTRUCTION := 939
## 3512's printed materials: the three Knights, one per slot, sent to the GY (no Polymerization).
const CONTACT_KNIGHTS := [[3500], [3501], [3502]]


static func handles(cid: int) -> bool:
	return cid >= KT and cid <= TYRANT_WING


static func _txt(ar: String, en: String) -> String:
	return CustomDuelOps.lang_text(ar, en, en)


static func _name(duel, cid: int) -> String:
	var nm: String = CustomDuelOps.display_name(duel, cid)
	if nm == "":
		nm = CustomDuelOps.card_name(duel, cid)
	return nm


static func _find_idx(duel, p: int, loc: int, idx: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p, loc):
		if CustomDuelOps.pile_idx(duel, p, loc, i) == idx:
			return i
	return -1


static func _suppressed(duel, p: int, z: int) -> bool:
	if CustomDuelOps.is_skill_drain_active(duel):
		return true
	return z >= 0 and z < 5 and bool(CustomDuelOps.zflags(duel, p, z).get("negated", false))


static func _main_phase(duel, p: int) -> bool:
	var ph: int = CustomDuelOps.phase(duel)
	return CustomDuelOps.turn_player(duel) == (p & 1) and (ph == CustomDuelOps.PHASE_M1 or ph == CustomDuelOps.PHASE_M2)


## Offers `cands` in a list prompt; `cb(candidate)` gets the pick (the first one when nobody can be asked).
## ONE LEGAL OPTION IS STILL HIS QUESTION. His rule, 2026-12-20 00:02 (Telegram 188245231), general and not per-card:
## «حتى لو ما فيش الا اختيار واحد بس يسالني برده» - nothing resolves by itself. This used to gate on cands.size() >= 2
## and take cands[0] silently, which is exactly the auto-pick he named; the count no longer decides. ask_pick draws the
## one-row list for a human seat and answers it itself only for a seat with nobody behind it (CPU, net, replay,
## headless), which is the engine's own policy there. Closing the window without a pick re-asks instead of defaulting.
static func _pick(duel, p: int, title: String, cands: Array, labels: Array, cb: Callable) -> void:
	if cands.is_empty():
		return
	if CustomDuelOps.ask_pick(duel, p, title, labels, cands, cb):
		return
	cb.call(cands[0])


# ---------------------------------------------------------------------------------------------------------------
# Summon rules
# ---------------------------------------------------------------------------------------------------------------

## Knights: "Cannot be Normal Summoned/Set".
static func can_normal_summon(_duel, _p: int, cid: int, _is_set: bool) -> bool:
	# Knights: "Cannot be Normal Summoned/Set" (3503-3505 keep their old rule). The Hermos and Fang fusions
	# (3507-3511), Timaeus the Knight of Destiny (3512) and the Tyrant Wing Trap (3513) are never Normal Summoned.
	return not (cid in KNIGHTS) and cid <= LOH


## Knights: "Must be Special Summoned with Legend of Heart": no other Special Summon route is legal.
static func can_special_summon(duel, p: int, cid: int, loc: int, _slot: int) -> bool:
	if cid == KNIGHT_OF_DESTINY:
		# Printed: send the three Knights you control to the GY, no Polymerization. The contact-fusion path picks
		# each material slot by slot and _cf_finish sends these to the GY instead of the Deck.
		return loc == CustomDuelOps.LOC_FUSION and CustomEffectsMonsters2._cf_feasible(duel, p & 1, CONTACT_KNIGHTS, 0, [])
	return false


# ---------------------------------------------------------------------------------------------------------------
# can_activate / resolve for the monsters (hand, GY and field ignition effects)
# ---------------------------------------------------------------------------------------------------------------

static func _is_normal_trap_pred(d, idx: int, _i: int) -> bool:
	return CustomDuelOps.is_trap(d, idx) and CustomDuelOps.csub(d, idx) == 0


static func can_activate(duel, p: int, cid: int, loc: int, z: int, _ctx: Dictionary) -> bool:
	p &= 1
	if cid == CTD:
		if not _main_phase(duel, p):
			return false
		if loc == CustomDuelOps.LOC_HAND:
			return CustomDuelOps.can_hopt(duel, p, CTD, 0) and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, FANG) >= 0
		if loc == CustomDuelOps.LOC_GRAVE:
			return CustomDuelOps.can_hopt(duel, p, CTD, 1) and not CustomDuelOps.is_necrovalley_active(duel) \
					and CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, Callable(CustomLegendary, "_is_normal_trap_pred")) >= 0
		return false
	if cid == DESTRUCTION_DRAGON:
		return loc == CustomDuelOps.LOC_FIELD_MONSTER and _main_phase(duel, p) and CustomDuelOps.is_face_up(duel, p, z) \
				and not _suppressed(duel, p, z) and CustomDuelOps.can_opt(duel, p, DESTRUCTION_DRAGON, z) and not _opp_cards(duel, p).is_empty()
	if cid == HSD:
		if not _main_phase(duel, p):
			return false
		if loc == CustomDuelOps.LOC_HAND:
			return CustomDuelOps.can_hopt(duel, p, HSD, 0) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and not _sendable(duel, p).is_empty()
		if loc == CustomDuelOps.LOC_FIELD_MONSTER:
			return CustomDuelOps.is_face_up(duel, p, z) and not _suppressed(duel, p, z) and CustomDuelOps.can_hopt(duel, p, HSD, 1) \
					and fusion_candidates(duel, p).size() > 0
		return false
	return false


static func resolve(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> void:
	p &= 1
	if cid == CTD:
		if loc == CustomDuelOps.LOC_HAND:
			CustomDuelOps.mark_hopt(duel, p, CTD, 0)
			var hi: int = int(ctx.get("hand_slot", ctx.get("pile_i", -1)))
			if hi < 0 or hi >= CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) or CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)) != CTD:
				hi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, CTD)
			if hi < 0 or CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, hi, p, CustomDuelOps.LOC_GRAVE) == 0:
				return
			var fi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, FANG)
			if fi >= 0:
				CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, fi)
				CustomDuelOps.shuffle_deck(duel, p)
		elif loc == CustomDuelOps.LOC_GRAVE:
			CustomDuelOps.mark_hopt(duel, p, CTD, 1)
			var gi: int = int(ctx.get("pile_i", -1))
			if gi < 0 or gi >= CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE) or CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)) != CTD:
				gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, CTD)
			if gi < 0 or CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi) == 0:
				return
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, Callable(CustomLegendary, "_is_normal_trap_pred"), true, func(di: int) -> void:
				if di >= 0:
					CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, di)
					CustomDuelOps.shuffle_deck(duel, p))
	elif cid == HSD:
		if loc == CustomDuelOps.LOC_HAND:
			CustomDuelOps.mark_hopt(duel, p, HSD, 0)
			_hsd_send_and_summon(duel, p, int(ctx.get("hand_slot", ctx.get("pile_i", -1))))
		elif loc == CustomDuelOps.LOC_FIELD_MONSTER:
			CustomDuelOps.mark_hopt(duel, p, HSD, 1)
			_hsd_fusion(duel, p)
	elif cid == DESTRUCTION_DRAGON:
		if _opp_cards(duel, p).is_empty():
			return
		var dd_run := func(pick: Dictionary) -> void:
			CustomDuelOps.mark_opt(duel, p, DESTRUCTION_DRAGON, z)
			var tz: int = int(pick["z"])
			var tp: int = int(pick["p"])
			var didx: int = CustomDuelOps.zone_idx(duel, tp, tz)
			var was_monster: bool = tz < 5 and didx != 0 and CustomDuelOps.is_monster(duel, didx)
			var orig: int = CustomDuelOps.base_atk(duel, didx) if was_monster else 0
			if CustomDuelOps.destroy_zone(duel, tp, tz) and was_monster and orig > 0:
				CustomDuelOps.damage(duel, 1 - p, orig, false)
		CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx) -> bool: return pl == 1 - p and CustomDuelOps.zone_idx(d, pl, zz) != 0, false, true, dd_run,
				_txt("التنين المدمر: اختر بطاقة الخصم لتدميرها", "Destruction Dragon: choose the opponent's card to destroy"), true)


# ---------------------------------------------------------------------------------------------------------------
# Hermos the Support Dragon
# ---------------------------------------------------------------------------------------------------------------

## Red-Eyes monsters in the Deck / on the field and Spell/Trap cards that mention "Red-Eyes Black Dragon" in the Deck / face-up field.
static func _sendable(duel, p: int) -> Array:
	var out: Array = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, i)
		if _is_send_target(duel, idx):
			out.append({"where": "deck", "i": i, "idx": idx, "cid": CustomDuelOps.raw_id(duel, idx)})
	for zz in 11:
		var fidx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if fidx != 0 and CustomDuelOps.is_face_up(duel, p, zz) and _is_send_target(duel, fidx):
			out.append({"where": "field", "z": zz, "idx": fidx, "cid": CustomDuelOps.raw_id(duel, fidx)})
	return out


static func _is_send_target(duel, idx: int) -> bool:
	var cid: int = CustomDuelOps.raw_id(duel, idx)
	if CustomDuelOps.is_monster(duel, idx):
		return cid in CustomDuelOps.RED_EYES_IDS
	return cid in RED_EYES_MENTION_ST


static func _hsd_send_and_summon(duel, p: int, hand_slot: int) -> void:
	var cands: Array = _sendable(duel, p)
	if cands.is_empty():
		return
	var labels: Array = []
	for c in cands:
		labels.append("%s (%s)" % [_name(duel, int(c["cid"])), _txt("المجموعة", "Deck") if str(c["where"]) == "deck" else _txt("الملعب", "field")])
	var title: String = _txt("هيرموس تنين الدعم: اختر البطاقة لإرسالها إلى المقبرة", "Hermos the Support Dragon: choose the card to send to the GY")
	_pick(duel, p, title, cands, labels, func(c) -> void:
		if str(c["where"]) == "deck":
			var di: int = _find_idx(duel, p, CustomDuelOps.LOC_DECK, int(c["idx"]))
			if di < 0 or CustomDuelOps.send_from_deck_to_gy(duel, p, di) == 0:
				return
		else:
			if CustomDuelOps.zone_idx(duel, p, int(c["z"])) != int(c["idx"]) or not CustomDuelOps.send_zone_to_gy(duel, p, int(c["z"])):
				return
		CustomDuelOps.after_queue(duel, func() -> void:
			var hi: int = hand_slot
			if hi < 0 or hi >= CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) or CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)) != HSD:
				hi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, HSD)
			if hi < 0:
				return
			var sz: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p)))


## Recipe sources from the hand and Deck only ("using monsters from your Deck or hand, including 1 Red-Eyes monster").
static func _fusion_sources(duel, p: int, fid: int) -> Array:
	var recipe: Array = ExtraCardEffects.EXTRA_FUSION_RECIPES.get(fid, [])
	if recipe.is_empty():
		return []
	var lists_red_eyes: bool = false
	for spec: int in recipe:
		if spec in CustomDuelOps.RED_EYES_IDS:
			lists_red_eyes = true
	if not lists_red_eyes:
		return []
	var out: Array = []
	var used: Array = []
	var first_idx: int = 0
	for spec: int in recipe:
		var found: Array = []
		for loc: int in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
			if not found.is_empty():
				break
			for i in CustomDuelOps.pile_count(duel, p, loc):
				var cx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
				var key: String = "%d:%d" % [loc, i]
				if not (key in used) and CustomEffectsSpells._miracle_match(duel, cx, spec, false, first_idx):
					found = [1 if loc == CustomDuelOps.LOC_HAND else 2, i, cx, key]
					break
		if found.is_empty():
			return []
		used.append(found[3])
		if first_idx == 0:
			first_idx = int(found[2])
		out.append(found)
	return out


static func fusion_candidates(duel, p: int) -> Array:
	var out: Array = []
	if CustomDuelOps.free_monster_zone(duel, p) < 0:
		return out
	for fi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
		if not _fusion_sources(duel, p, fid).is_empty():
			out.append(fi)
	return out


static func _hsd_fusion(duel, p: int) -> void:
	CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_FUSION, func(d, idx, _i): return not _fusion_sources(d, p, CustomDuelOps.raw_id(d, idx)).is_empty(), true, func(fi: int) -> void:
		var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
		var srcs: Array = _fusion_sources(duel, p, fid)
		if srcs.is_empty():
			return
		var mat_idxs: Array = []
		var hands: Array = []
		var decks: Array = []
		for src: Array in srcs:
			mat_idxs.append(int(src[2]))
			if int(src[0]) == 1:
				hands.append(int(src[1]))
			else:
				decks.append(int(src[1]))
		hands.sort()
		hands.reverse()
		decks.sort()
		decks.reverse()
		for hi: int in hands:
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, hi, p, CustomDuelOps.LOC_GRAVE)
		for di: int in decks:
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, di, p, CustomDuelOps.LOC_GRAVE)
		if not decks.is_empty():
			CustomDuelOps.shuffle_deck(duel, p)
		var sfi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid)
		if sfi >= 0:
			CustomDuelOps.record_fusion_check(duel, p, fid, mat_idxs)
			CustomDuelOps.state(duel)["mf_keep"] = true
			CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, sfi, p)
			CustomDuelOps.state(duel)["mf_keep"] = false)


## "While this card is on the Field, Dragon & Warrior monsters gain 500 ATK" (both sides, itself included), plus the
## Red-Eyes Black Dragon Sword (3509) bonus for the monster it is equipped to.
static func atk_bonus(duel, p: int, z: int) -> int:
	if z < 0 or z > 4:
		return 0
	var idx: int = CustomDuelOps.zone_idx(duel, p, z)
	if idx == 0 or not CustomDuelOps.is_face_up(duel, p, z):
		return 0
	var bonus: int = 0
	var race: int = CustomDuelOps.monster_race(duel, idx)
	if race == 1 or race == 15:
		for pl in 2:
			var found: bool = false
			for zz in 5:
				if CustomDuelOps.zone_id(duel, pl, zz) == HSD and CustomDuelOps.is_face_up(duel, pl, zz) and not _suppressed(duel, pl, zz):
					found = true
					break
			if found:
				bonus += 500
				break
	# Red-Eyes Black Dragon Sword: the equipped monster gains 1000 ATK and 500 more for each Dragon on the field and in the GYs.
	# Red-Eyes Black Dragon Sword is an Equip Spell: a monster unaffected by Spell effects does not get it.
	if CustomDuelOps.equipped_with(duel, p, z, DRAGON_SWORD) and not CustomDuelOps.equip_spell_blocked_id(duel, p, z, DRAGON_SWORD):
		bonus += 1000 + 500 * _dragon_count(duel)
	# 3951 Dark Cavalry: "Gains 100 ATK for each Spell/Trap on the field and in the GYs". A SET Spell/Trap is still a
	# Spell/Trap on the field, so the field half counts every occupied S/T slot without asking face-up. The GY half counts
	# non-monsters. Zone 10 is the Field Spell slot and a Field Spell is a Spell on the field, so it is counted too.
	if CustomDuelOps.zone_id(duel, p, z) == 3951:
		bonus += 100 * _st_count(duel)
	return bonus


## 3951 Dark Cavalry's per-Spell/Trap count: every occupied S/T slot on either field plus every Spell/Trap in both GYs.
## Same field-plus-both-GYs shape as _dragon_count above, over the S/T zones instead of the Dragons.
static func _st_count(duel) -> int:
	var n: int = 0
	for pl in 2:
		for zz in range(5, 11):
			if CustomDuelOps.zone_idx(duel, pl, zz) != 0:
				n += 1
		for i in CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_GRAVE):
			var gidx: int = CustomDuelOps.pile_idx(duel, pl, CustomDuelOps.LOC_GRAVE, i)
			if gidx != 0 and not CustomDuelOps.is_monster(duel, gidx):
				n += 1
	return n


## Dragon monsters (Type 1) face-up on either field plus every Dragon in both GYs, for the Red-Eyes Black Dragon Sword.
static func _dragon_count(duel) -> int:
	var n: int = 0
	for pl in 2:
		for zz in 5:
			var fidx: int = CustomDuelOps.zone_idx(duel, pl, zz)
			if fidx != 0 and CustomDuelOps.is_face_up(duel, pl, zz) and CustomDuelOps.monster_race(duel, fidx) == 1:
				n += 1
		for i in CustomDuelOps.pile_count(duel, pl, CustomDuelOps.LOC_GRAVE):
			var gidx: int = CustomDuelOps.pile_idx(duel, pl, CustomDuelOps.LOC_GRAVE, i)
			if CustomDuelOps.is_monster(duel, gidx) and CustomDuelOps.monster_race(duel, gidx) == 1:
				n += 1
	return n


# ---------------------------------------------------------------------------------------------------------------
# Timaeus the Legendary Dragon: direct attack, ATK halved during damage calculation only
# ---------------------------------------------------------------------------------------------------------------

static func can_direct_attack(duel, p: int, z: int, cid: int) -> bool:
	return cid == TD and not _suppressed(duel, p, z)


## Called from on_damage_calc: the halving applies when the attack was declared directly while the opponent has monsters.
static func on_damage_calc(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> void:
	atk_p &= 1
	def_p &= 1
	_knight_of_destiny_atk(duel, atk_p, atk_z, def_p, def_z)
	if atk_z < 0 or atk_z > 4 or def_z >= 0:
		return
	if CustomDuelOps.zone_id(duel, atk_p, atk_z) != TD or _suppressed(duel, atk_p, atk_z):
		return
	if CustomDuelOps.count_monsters(duel, 1 - atk_p, false) <= 0:
		return
	CustomDuelOps.add_battle_atk(duel, atk_p, atk_z, -int(CustomDuelOps.eff_atk(duel, atk_p, atk_z) / 2))


# ---------------------------------------------------------------------------------------------------------------
# Legendary Knights
# ---------------------------------------------------------------------------------------------------------------

## "When this card is Special Summoned: You can target 1 face-up Spell/Trap on the field; banish that target."
static func on_summon(duel, p: int, z: int, cid: int, kind: String) -> void:
	if cid in HERMOS_FUSIONS and kind == "special":
		_hermos_equip_on_summon(duel, p & 1, z, cid)
		return
	if not (cid in KNIGHTS) or kind != "special" or _suppressed(duel, p & 1, z):
		return
	var flt := func(d, pl, zz, _idx) -> bool: return zz >= 5 and CustomDuelOps.is_face_up(d, pl, zz)
	if CustomDuelOps.choose_zone(duel, p, flt, true, false).is_empty():
		return
	var run := func() -> void:
		CustomDuelOps.choose_zone_then(duel, p, flt, true, false, func(pick: Dictionary) -> void:
			CustomDuelOps.banish_zone(duel, int(pick["p"]), int(pick["z"])),
			_txt("اختر السحر/الفخ المكشوف لاستبعاده", "Choose the face-up Spell/Trap to banish"))
	CustomDuelOps.optional_text(duel, p, _txt("%s: استبعاد سحر/فخ مكشوف؟" % _name(duel, cid), "%s: banish a face-up Spell/Trap?" % _name(duel, cid)), run)


## "When this card is targeted for an attack": called from on_attack_declare for the defender.
static func on_targeted_for_attack(duel, def_p: int, def_z: int, cid: int) -> void:
	def_p &= 1
	if not (cid in KNIGHTS) or def_z < 0 or def_z > 4 or _suppressed(duel, def_p, def_z):
		return
	var t: int = CustomDuelOps.turn_number(duel)
	if cid == KT or cid == KC:
		var want_spell: bool = cid == KT
		var flt := func(d, idx, _i) -> bool:
			return CustomDuelOps.is_spell(d, idx) if want_spell else CustomDuelOps.is_trap(d, idx)
		if CustomDuelOps.choose_pile_card(duel, def_p, CustomDuelOps.LOC_GRAVE, flt, true) < 0:
			return
		var run := func() -> void:
			CustomDuelOps.choose_pile_then(duel, def_p, CustomDuelOps.LOC_GRAVE, flt, true, func(gi: int) -> void:
				if gi < 0:
					return
				var tz: int = CustomDuelOps.set_st_from_pile(duel, def_p, CustomDuelOps.LOC_GRAVE, gi, def_p, false)
				if tz >= 5 and cid == KC:
					CustomDuelOps.set_zflag_net(duel, def_p, tz, "can_activate_set_turn", t))
		var q: String = _txt("%s: ضع سحرًا من مقبرتك؟" % _name(duel, cid), "%s: Set a Spell from your GY?" % _name(duel, cid)) if want_spell \
				else _txt("%s: ضع فخًا من مقبرتك؟" % _name(duel, cid), "%s: Set a Trap from your GY?" % _name(duel, cid))
		CustomDuelOps.optional_text(duel, def_p, q, run)
	elif cid == KH:
		if not CustomDuelOps.can_hopt(duel, def_p, KH, 0):
			return
		var eflt := func(d, idx, _i) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.is_effect_monster(d, idx)
		if CustomDuelOps.choose_pile_card(duel, def_p, CustomDuelOps.LOC_GRAVE, eflt, true) < 0:
			return
		var zrun := func() -> void:
			CustomDuelOps.choose_pile_then(duel, def_p, CustomDuelOps.LOC_GRAVE, eflt, true, func(gi: int) -> void:
				if gi < 0 or CustomDuelOps.zone_id(duel, def_p, def_z) != KH:
					return
				CustomDuelOps.mark_hopt(duel, def_p, KH, 0)
				var tcid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, def_p, CustomDuelOps.LOC_GRAVE, gi))
				CustomDuelOps.set_zflag_net(duel, def_p, def_z, HERMOS_COPY_KEY, tcid)
				# until the End Phase of your next turn
				var until_t: int = t + 1 if CustomDuelOps.turn_player(duel) != def_p else t + 2
				CustomDuelOps.set_zflag_net(duel, def_p, def_z, HERMOS_COPY_UNTIL, until_t))
		CustomDuelOps.optional_text(duel, def_p, _txt("%s: تغيير الاسم إلى وحش تأثير من المقبرة؟" % _name(duel, cid), "%s: take the name of an Effect Monster in your GY?" % _name(duel, cid)), zrun)


## A copier's field-activated effects are the copied monster's (activate and resolve are dispatched under the copied
## id). Triggered effects of the copied card are NOT copied, and that is still a stated limit. Continuous clauses are
## read through the binding since 2026-12-10: can_activate, resolve_chain_link, and nine continuous sites -
## can_attack, must_attack_zone, can_attack_target, battle_damage_blocked, can_direct_attack, has_pierce, max_attacks,
## and the two stat arms (extra_card_effects compute_stat_bonuses_core and apply_own_effect_joey). on_continuous_enforce
## is an 8-line delegator to four modules and is NOT among them yet, so a clause those modules enforce on their own walk
## of the zones still reads the zone's raw id. The five triggered hooks (on_attack_declare, on_damage_calc,
## on_battle_end, the standby tick, on_set_card_destroyed) do not ask it either - that is Tier 2, deferred because 67
## identity guards inside those arms re-read their own id from the zone. Legendary Knight Hermos (3502) wrote the
## mechanism for itself; Neo-Spacian Dark Panther (3243) is the second copier and the table lives in
## CustomDuelOps.COPY_BINDINGS, so neither card owns it.
static func copied_effect_cid(duel, p: int, cid: int, loc: int, z: int) -> int:
	if loc != CustomDuelOps.LOC_FIELD_MONSTER or z < 0 or z > 4:
		return cid
	p &= 1
	if _suppressed(duel, p, z):
		return cid
	if cid != CustomDuelOps.zone_id(duel, p, z):
		return cid
	var b: Dictionary = CustomDuelOps.copy_binding(duel, p, z)
	return int(b["cid"]) if not b.is_empty() else cid


## The card id whose name a Knight Hermos currently has (its own, or the copied monster's while the effect lasts).
static func hermos_name_cid(duel, p: int, z: int) -> int:
	if CustomDuelOps.zone_id(duel, p, z) != KH:
		return 0
	var zf: Dictionary = CustomDuelOps.zflags(duel, p, z)
	if int(zf.get(HERMOS_COPY_KEY, 0)) > 0 and CustomDuelOps.turn_number(duel) <= int(zf.get(HERMOS_COPY_UNTIL, -1)):
		return int(zf.get(HERMOS_COPY_KEY, 0))
	return KH


# ---------------------------------------------------------------------------------------------------------------
# Legend of Heart (3506)
# ---------------------------------------------------------------------------------------------------------------

static func _ld_spell_cands(duel, p: int, skip_hand: int) -> Array:
	var out: Array = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i)
		if i != skip_hand and CustomDuelOps.raw_id(duel, idx) in LD_SPELLS:
			out.append({"loc": CustomDuelOps.LOC_HAND, "i": i, "idx": idx, "cid": CustomDuelOps.raw_id(duel, idx)})
	if not CustomDuelOps.is_necrovalley_active(duel):
		for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
			var gidx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, i)
			if CustomDuelOps.raw_id(duel, gidx) in LD_SPELLS:
				out.append({"loc": CustomDuelOps.LOC_GRAVE, "i": i, "idx": gidx, "cid": CustomDuelOps.raw_id(duel, gidx)})
	return out


static func _knight_cands(duel, p: int, exclude_cids: Array = []) -> Array:
	var out: Array = []
	var locs: Array = [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]
	if not CustomDuelOps.is_necrovalley_active(duel):
		locs.append(CustomDuelOps.LOC_GRAVE)
	for loc in locs:
		for i in CustomDuelOps.pile_count(duel, p, loc):
			var idx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
			var cid: int = CustomDuelOps.raw_id(duel, idx)
			if cid in KNIGHTS and not (cid in exclude_cids):
				out.append({"loc": loc, "i": i, "idx": idx, "cid": cid})
	return out


static func _warrior_zones(duel, p: int) -> Array:
	var out: Array = []
	for zz in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.monster_race(duel, idx) == 15 \
				and not bool(CustomDuelOps.zflags(duel, p, zz).get("cannot_tribute", false)):
			out.append(zz)
	return out


static func loh_can_activate(duel, p: int, loc: int, _z: int, ctx: Dictionary) -> bool:
	p &= 1
	if not CustomDuelOps.can_hopt(duel, p, LOH):
		return false
	if not CustomDuelOps.can_pay_lp(duel, p, 2000):
		return false
	if _warrior_zones(duel, p).is_empty():
		return false
	var skip_hand: int = int(ctx.get("hand_slot", ctx.get("pile_i", -1))) if loc == CustomDuelOps.LOC_HAND else -1
	if _ld_spell_cands(duel, p, skip_hand).is_empty() or _knight_cands(duel, p).is_empty():
		return false
	return true


static func loh_resolve(duel, p: int, loc: int, _z: int, ctx: Dictionary) -> bool:
	p &= 1
	var skip_hand: int = int(ctx.get("hand_slot", ctx.get("pile_i", -1))) if loc == CustomDuelOps.LOC_HAND else -1
	CustomDuelOps.mark_hopt(duel, p, LOH)
	if _warrior_zones(duel, p).is_empty():
		return true
	var after_tribute := func() -> void:
		if not CustomDuelOps.pay_lp(duel, p, 2000):
			return
		_choose_spells(duel, p, skip_hand, [], [])
	var wflt := func(d, pl, zz, _idx) -> bool: return pl == p and zz in _warrior_zones(d, p)
	CustomDuelOps.choose_zone_then(duel, p, wflt, false, false, func(pick: Dictionary) -> void:
		if CustomDuelOps.tribute_zone(duel, p, int(pick["z"])):
			after_tribute.call(),
		_txt("أسطورة القلب: اختر وحش المحارب للتضحية", "Legend of Heart: choose the Warrior monster to Tribute"))
	return true


## Banish up to 3 "Legendary Dragon" Spells with different names, one pick at a time ("Done" row after the first).
static func _choose_spells(duel, p: int, skip_hand: int, picked: Array, picked_cids: Array) -> void:
	var cands: Array = []
	for c in _ld_spell_cands(duel, p, skip_hand):
		if not (int(c["cid"]) in picked_cids) and not (int(c["idx"]) in picked):
			cands.append(c)
	if cands.is_empty() or picked.size() >= 3:
		_finish_banish(duel, p, picked)
		return
	var labels: Array = []
	var tokens: Array = []
	for c in cands:
		labels.append("%s (%s)" % [_name(duel, int(c["cid"])), _txt("اليد", "hand") if int(c["loc"]) == CustomDuelOps.LOC_HAND else _txt("المقبرة", "GY")])
		tokens.append(c)
	if not picked.is_empty():
		labels.append(_txt("تم / لا مزيد", "Done / no more"))
		tokens.append({"done": true})
	var title: String = _txt("أسطورة القلب: اختر سحر \"التنين الأسطوري\" للاستبعاد (%d/3)" % picked.size(), "Legend of Heart: choose a \"Legendary Dragon\" Spell to banish (%d/3)" % picked.size())
	var cb := func(tok) -> void:
		if tok is Dictionary and bool((tok as Dictionary).get("done", false)):
			_finish_banish(duel, p, picked)
			return
		var np: Array = picked.duplicate()
		var nc: Array = picked_cids.duplicate()
		np.append(int((tok as Dictionary)["idx"]))
		nc.append(int((tok as Dictionary)["cid"]))
		_choose_spells(duel, p, skip_hand, np, nc)
	# ONE LEGAL OPTION IS STILL HIS QUESTION (2026-12-20 00:02, the same rule as _pick above): with a single
	# "Legendary Dragon" Spell left to banish this used to banish it with no window at all.
	if CustomDuelOps.ask_pick(duel, p, title, labels, tokens, cb):
		return
	cb.call(tokens[0])


static func _finish_banish(duel, p: int, picked_idx: Array) -> void:
	var n: int = 0
	for idx in picked_idx:
		for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_GRAVE]:
			var i: int = _find_idx(duel, p, loc, int(idx))
			if i >= 0:
				if loc == CustomDuelOps.LOC_HAND:
					CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, i, p, CustomDuelOps.LOC_BANISH)
				else:
					CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, i)
				n += 1
				break
	if n <= 0:
		return
	CustomDuelOps.after_queue(duel, func() -> void: _choose_knights(duel, p, n, []))


## Timaeus the Knight of Destiny (3512): "When this card is destroyed by battle: You can Special Summon 3 Legendary Knight
## monsters from your hand, Deck, and/or Graveyard". The player says yes or no, then picks each Knight (same picker as
## Legend of Heart). Names are distinct because each Knight is a different card.
static func on_knight_of_destiny_destroyed(duel, p: int, by_battle: bool) -> void:
	p &= 1
	# The card is destroyed by battle and in the Graveyard when this resolves, so it is not a face-up monster and Skill
	# Drain has nothing to negate. The gate was on the trigger, not on a continuous effect.
	if not by_battle:
		return
	if _knight_cands(duel, p, []).is_empty() or CustomDuelOps.free_monster_zone(duel, p) < 0:
		return
	var run := func() -> void:
		CustomDuelOps.after_queue(duel, func() -> void: _choose_knights(duel, p, 3, []))
	CustomDuelOps.optional_text(duel, p, _txt("%s: استدعاء 3 فرسان أسطوريين؟" % _name(duel, KNIGHT_OF_DESTINY), "%s: Special Summon 3 Legendary Knights?" % _name(duel, KNIGHT_OF_DESTINY)), run)


static func _choose_knights(duel, p: int, left: int, used_cids: Array) -> void:
	if left <= 0 or CustomDuelOps.free_monster_zone(duel, p) < 0:
		return
	var cands: Array = _knight_cands(duel, p, used_cids)
	if cands.is_empty():
		return
	var labels: Array = []
	for c in cands:
		var where: String = _txt("اليد", "hand")
		if int(c["loc"]) == CustomDuelOps.LOC_DECK:
			where = _txt("المجموعة", "Deck")
		elif int(c["loc"]) == CustomDuelOps.LOC_GRAVE:
			where = _txt("المقبرة", "GY")
		labels.append("%s (%s)" % [_name(duel, int(c["cid"])), where])
	var title: String = _txt("أسطورة القلب: اختر \"الفارس الأسطوري\" للاستدعاء (متبقي %d)" % left, "Legend of Heart: choose a \"Legendary Knight\" to Special Summon (%d left)" % left)
	_pick(duel, p, title, cands, labels, func(c) -> void:
		var i: int = _find_idx(duel, p, int(c["loc"]), int(c["idx"]))
		if i < 0:
			return
		var sz: int = CustomDuelOps.special_summon_from_pile(duel, p, int(c["loc"]), i, p)
		var nu: Array = used_cids.duplicate()
		nu.append(int(c["cid"]))
		if sz >= 0:
			CustomCardEffects.on_summon_or_flip(duel, p, sz, int(c["cid"]), "special")
		CustomDuelOps.after_queue(duel, func() -> void: _choose_knights(duel, p, left - 1, nu)))


# ---------------------------------------------------------------------------------------------------------------
# The Claw of Hermos / The Fang of Critias fusions (3507-3511, 2676)
# ---------------------------------------------------------------------------------------------------------------

## Hermos fusion -> printed material Type (monster Type ids read off pack rows: 18 Spellcaster, 15 Warrior, 1 Dragon).


## The Trap (internal id) The Fang of Critias sends for each Fusion Monster.
static func fang_trap_for(fid: int) -> int:
	match fid:
		2551: return CustomDuelOps.NATIVE_CRUSH_CARD
		3511: return RING_OF_DESTRUCTION
		2676: return TYRANT_WING
	return CustomDuelOps.NATIVE_MIRROR_FORCE


## Hand monsters (pile index) and field monsters (zone) of the given Type.
static func _claw_materials(duel, p: int, race: int) -> Dictionary:
	var hands: Array = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i)
		if CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.monster_race(duel, idx) == race:
			hands.append(i)
	var zones: Array = []
	for zz in 5:
		var fidx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if fidx != 0 and CustomDuelOps.is_face_up(duel, p, zz) and CustomDuelOps.monster_race(duel, fidx) == race:
			zones.append(zz)
	return {"hand": hands, "field": zones}


static func _claw_fusion_ok(duel, p: int, fid: int) -> bool:
	if not HERMOS_FUSIONS.has(fid):
		return false
	var m: Dictionary = _claw_materials(duel, p, int(HERMOS_FUSIONS[fid]))
	return not (m["hand"] as Array).is_empty() or not (m["field"] as Array).is_empty()


static func claw_can_activate(duel, p: int) -> bool:
	for fi in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_FUSION):
		if _claw_fusion_ok(duel, p, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))):
			return true
	return false


## The player picks the fusion, then the material (hand or field) of its printed Type; nothing is taken automatically.
static func claw_resolve(duel, p: int) -> void:
	p &= 1
	var fflt := func(d, idx, _i) -> bool: return _claw_fusion_ok(d, p, CustomDuelOps.raw_id(d, idx))
	CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_FUSION, fflt, true, func(fi: int) -> void:
		if fi < 0:
			return
		var fid: int = CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_FUSION, fi))
		var race: int = int(HERMOS_FUSIONS.get(fid, -1))
		if race < 0:
			return
		var go := func() -> void:
			CustomDuelOps.after_queue(duel, func() -> void:
				var f2: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_FUSION, fid)
				if f2 >= 0:
					var sz: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_FUSION, f2, p))
		var hflt := func(d, idx, _i) -> bool: return CustomDuelOps.is_monster(d, idx) and CustomDuelOps.monster_race(d, idx) == race
		var zflt := func(d, pl, zz, idx) -> bool:
			return pl == p and zz < 5 and idx != 0 and CustomDuelOps.is_face_up(d, pl, zz) and CustomDuelOps.monster_race(d, idx) == race
		var from_hand := func() -> void:
			CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_HAND, hflt, true, func(hi: int) -> void:
				if hi >= 0 and CustomDuelOps.discard_hand_slot(duel, p, hi, 1) > 0:
					go.call())
		var from_field := func() -> void:
			CustomDuelOps.choose_zone_then(duel, p, zflt, false, false, func(pick: Dictionary) -> void:
				if CustomDuelOps.send_zone_to_gy(duel, p, int(pick["z"])):
					go.call())
		var m: Dictionary = _claw_materials(duel, p, race)
		var has_h: bool = not (m["hand"] as Array).is_empty()
		var has_f: bool = not (m["field"] as Array).is_empty()
		if has_h and has_f:
			CustomDuelOps.optional_one_of(duel, p, [
				_txt("إرسال وحش من اليد إلى المقبرة؟", "Send a monster from your hand to the GY?"),
				_txt("إرسال وحش من الملعب إلى المقبرة؟", "Send a monster from your field to the GY?")], [from_hand, from_field], 0)
		elif has_h:
			from_hand.call()
		elif has_f:
			from_field.call())


## Timaeus the Knight of Destiny (3512): "Once per battle, if this card battles, during damage calculation ... you can make
## this card's ATK and DEF become equal to the ATK of the monster on the field with the highest ATK". Applied to whichever
## side of the battle it is on; the highest ATK is read with the same eff_atk the engine compares.
static func _knight_of_destiny_atk(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> void:
	var highest: int = 0
	for pl in 2:
		for zz in 5:
			if CustomDuelOps.zone_idx(duel, pl, zz) != 0 and CustomDuelOps.is_face_up(duel, pl, zz):
				highest = maxi(highest, CustomDuelOps.eff_atk(duel, pl, zz))
	if highest <= 0:
		return
	for spec in [[atk_p, atk_z], [def_p, def_z]]:
		var kp: int = int(spec[0])
		var kz: int = int(spec[1])
		if kz < 0 or kz > 4:
			continue
		if CustomDuelOps.zone_id(duel, kp, kz) != KNIGHT_OF_DESTINY or _suppressed(duel, kp, kz):
			continue
		# Once per battle: the gate is keyed by the card's own zone and cleared by end_battle_atk.
		var used: Array = CustomDuelOps.state(duel).get_or_add("kod_battle_used", [])
		var ukey: String = "%d:%d:%d" % [kp, kz, CustomDuelOps.zone_idx(duel, kp, kz)]
		if ukey in used:
			continue
		used.append(ukey)
		# ATK and DEF both become equal to the highest ATK (the value is the same whichever tied monster is chosen).
		var cur: int = CustomDuelOps.eff_atk(duel, kp, kz)
		if highest != cur:
			CustomDuelOps.add_battle_atk(duel, kp, kz, highest - cur)
		var cur_def: int = CustomDuelOps.eff_def(duel, kp, kz)
		if highest != cur_def:
			CustomDuelOps.add_battle_def(duel, kp, kz, highest - cur_def)


## The opponent's cards on the field (monster zones and Spell/Trap zones), for Destruction Dragon's target check.
static func _opp_cards(duel, p: int) -> Array:
	var out: Array = []
	for zz in 11:
		if CustomDuelOps.zone_idx(duel, 1 - (p & 1), zz) != 0:
			out.append({"p": 1 - (p & 1), "z": zz})
	return out


## "If this card is Special Summoned: Target 1 other face-up monster on the field; equip this card to it."
## The pick is the player's; an empty board offers nothing.
static func _hermos_equip_on_summon(duel, p: int, z: int, cid: int) -> void:
	if z < 0 or z > 4 or _suppressed(duel, p & 1, z):
		return
	# The guard asks "is the zone's card, AS DISPATCHED, this effect?" - not "is the zone's card literally 3502". The
	# equality it replaces (zone_id(...) != cid) answered false for every copier zone: a Dark Panther carrying a Hermos
	# binding is 3243 in the zone and 3502 as an effect, so the handler returned without a print, without a fail, and
	# without doing anything. A guard that silently does nothing is the failure mode this row exists for.
	if copied_effect_cid(duel, p & 1, CustomDuelOps.zone_id(duel, p & 1, z), CustomDuelOps.LOC_FIELD_MONSTER, z) != cid:
		return
	var flt := func(d, pl, zz, idx) -> bool:
		return pl == p and zz < 5 and zz != z and idx != 0 and CustomDuelOps.is_face_up(d, pl, zz)
	if CustomDuelOps.collect_matching_zones(duel, flt).is_empty():
		return
	CustomDuelOps.choose_zone_then(duel, p, flt, false, false, func(pick: Dictionary) -> void:
		var tz: int = int(pick["z"])
		if CustomEffectsMonsters2._equip_monster_to(duel, p, CustomDuelOps.LOC_FIELD_MONSTER, z, tz):
			CustomDuelOps.apply_equip_flags(duel, cid, p, tz),
		_txt("اختر الوحش المكشوف لتجهيز هذه البطاقة إليه", "Choose the face-up monster to equip this card to"))
