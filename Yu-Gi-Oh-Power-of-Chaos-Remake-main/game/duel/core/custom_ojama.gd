class_name CustomOjama
extends RefCounted
## Ojama cards added from the Arabic card scans: Ojama Yellow (3177) and Ojama Black (3178) are vanilla monsters,
## Ojama King (3179) and Ojama Knight (3180) lock opponent Monster Zones, Ojama Match (3181) is a Quick-Play Spell.
## Printed Arabic text is the source of truth (see assets/cards/extra_cards.json descriptions.ara).
## Used by both engines: Core (Duel / DuelMem) and Joey, through CustomDuelOps.

const GREEN := 2999
const TRIO := 3015
const DELTA := 3095
const YELLOW := 3177
const BLACK := 3178
const KING := 3179
const KNIGHT := 3180
const MATCH := 3181
const BLUE := 3252
const RED := 3253
const COUNTRY_ID := 3254
const MAGIC := 3255
const COUNTRY := 3254
const OJAMAGIC := 3255
const MONSTER_IDS := [2999, 3177, 3178, 3179, 3180, 3252, 3253]
const CARD_IDS := [2999, 3015, 3095, 3177, 3178, 3179, 3180, 3181, 3252, 3253, 3254, 3255]
const ARMED_DRAGON_IDS := [2508, 2509, 2510, 2511, 2512]
const LOCK_KEY := "ojama_lock"


static func handles(cid: int) -> bool:
	return cid == KING or cid == KNIGHT or cid == MATCH


# ---------------------------------------------------------------------------------------------------------------
# Ojama King / Ojama Knight: "Target up to 3 (2) of your opponent's Monster Zones. The targeted zones cannot be used."
# The chosen zones are a bit mask kept as a (network-synced) zone flag on the monster itself. The lock is read live,
# so it ends by itself when the monster leaves the field, is turned face-down or has its effects negated.
# ---------------------------------------------------------------------------------------------------------------

## True when a face-up Ojama King / Ojama Knight of the opponent of `p` has locked Monster Zone `z` of `p`.
static func zone_locked(duel, p: int, z: int) -> bool:
	if z < 0 or z > 4:
		return false
	var sp: int = 1 - (p & 1)
	for sz in 5:
		if not CustomDuelOps.is_face_up(duel, sp, sz):
			continue
		var cid: int = CustomDuelOps.zone_id(duel, sp, sz)
		if cid != KING and cid != KNIGHT:
			continue
		var zf: Dictionary = CustomDuelOps.zflags(duel, sp, sz)
		if ((int(zf.get(LOCK_KEY, 0)) >> z) & 1) == 0:
			continue
		if bool(zf.get("negated", false)) or CustomDuelOps.is_skill_drain_active(duel):
			continue
		return true
	return false


static func _zone_label(duel, opp: int, zz: int) -> String:
	var idx: int = CustomDuelOps.zone_idx(duel, opp, zz)
	var n: int = zz + 1
	if idx == 0:
		return CustomDuelOps.lang_text("منطقة %d (فارغة)" % n, "Zona %d (vacia)" % n, "Zone %d (empty)" % n)
	var nm: String = CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, idx))
	if nm == "":
		nm = CustomDuelOps.card_name(duel, CustomDuelOps.raw_id(duel, idx))
	if not CustomDuelOps.is_face_up(duel, opp, zz):
		nm = CustomDuelOps.lang_text("وحش مقلوب", "Monstruo boca abajo", "Face-down monster")
	return CustomDuelOps.lang_text("منطقة %d (%s)" % [n, nm], "Zona %d (%s)" % [n, nm], "Zone %d (%s)" % [n, nm])


## Called when King / Knight is summoned to (p, z). The player picks up to N opponent Monster Zones one by one
## (a list prompt with a "Done" row). Without a local chooser (CPU, net, replay, headless) the first free zones are taken.
static func on_summon(duel, p: int, z: int, cid: int, kind: String) -> void:
	if kind != "special" and kind != "normal" and kind != "tribute":
		return
	if cid != KING and cid != KNIGHT:
		return
	CustomDuelOps.set_zflag_net(duel, p, z, LOCK_KEY, 0)
	var src_idx: int = CustomDuelOps.zone_idx(duel, p, z)
	_pick_zone(duel, p, z, src_idx, 3 if cid == KING else 2, 0)


static func _pick_zone(duel, p: int, z: int, src_idx: int, left: int, mask: int) -> void:
	# the monster must still be there (it may have been removed while a prompt was open)
	if CustomDuelOps.zone_idx(duel, p, z) != src_idx or src_idx == 0:
		return
	var opp: int = 1 - (p & 1)
	if left <= 0:
		CustomDuelOps.set_zflag_net(duel, p, z, LOCK_KEY, mask)
		return
	var labels: Array = []
	var tokens: Array = []
	for zz in 5:
		if ((mask >> zz) & 1) == 0:
			labels.append(_zone_label(duel, opp, zz))
			tokens.append(zz)
	if tokens.is_empty():
		CustomDuelOps.set_zflag_net(duel, p, z, LOCK_KEY, mask)
		return
	labels.append(CustomDuelOps.lang_text("تم / لا مزيد", "Listo / ninguna mas", "Done / no more zones"))
	tokens.append(-1)
	var title: String = CustomDuelOps.lang_text("اختر منطقة وحش للخصم (متبقي %d)" % left, "Elige una zona de monstruo del rival (quedan %d)" % left, "Choose an opponent Monster Zone (%d left)" % left)
	var cb := func(tok) -> void:
		var zz: int = int(tok)
		if zz < 0:
			CustomDuelOps.set_zflag_net(duel, p, z, LOCK_KEY, mask)
			return
		_pick_zone(duel, p, z, src_idx, left - 1, mask | (1 << zz))
	if CustomDuelOps.ask_pick(duel, p, title, labels, tokens, cb):
		return
	# automatic: empty zones first, then the others, lowest index first, until `left` zones are chosen
	var auto_mask: int = mask
	var n: int = left
	for pass_i in 2:
		for zz in 5:
			if n > 0 and ((auto_mask >> zz) & 1) == 0 and ((CustomDuelOps.zone_idx(duel, opp, zz) == 0) == (pass_i == 0)):
				auto_mask |= 1 << zz
				n -= 1
	CustomDuelOps.set_zflag_net(duel, p, z, LOCK_KEY, auto_mask)


# ---------------------------------------------------------------------------------------------------------------
# Ojama Blue (3252): "When this card is destroyed by battle and sent to the GY: You can add 2 "Ojama" cards from
# your Deck to your hand."  Ojama Red (3253): "When this card is Normal Summoned: You can Special Summon up to 4
# "Ojama" monsters from your hand in Attack Position."
# ---------------------------------------------------------------------------------------------------------------

## Ojama cards still in the Deck, as {i, idx} (pile indices are re-read on every step: they move).
static func _ojama_in_pile(duel, p: int, loc: int) -> Array:
	var out: Array = []
	for i in CustomDuelOps.pile_count(duel, p, loc):
		var idx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
		if idx != 0 and is_ojama_card(duel, idx):
			out.append({"i": i, "idx": idx})
	return out


## Ojama MONSTERS in a pile. The GY half of Ojama Country's clause asks for an Ojama MONSTER, not an Ojama
## card: CARD_IDS carries five ids that are not monsters (3015, 3095, 3181, 3254, 3255), so filtering the GY on
## is_ojama_card made the effect legal with only Ojamagic in the Graveyard. MEASURED 2026-12-11 on tip d254feb9,
## harness md5 11c10b127b213d6833d0c2405bc68bd3, cell lane_fz_3254_clause1_ojama_card CLAIM: can_activate read
## true with a Spell as the only Ojama card in the GY, and the resolver offered that Spell as a summon target.
## The HAND half keeps is_ojama_card, because the printed text says "send 1 'Ojama' CARD from your hand".
static func _ojama_monsters_in_pile(duel, p: int, loc: int) -> Array:
	var out: Array = []
	for i in CustomDuelOps.pile_count(duel, p, loc):
		var idx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
		if idx != 0 and CustomDuelOps.raw_id(duel, idx) in MONSTER_IDS:
			out.append({"i": i, "idx": idx})
	return out


## Hook from CustomCardEffects.on_destroyed. Only a battle destruction, only the card's controller.
static func on_destroyed(duel, p: int, cid: int, by_battle: bool) -> void:
	if cid != BLUE or not by_battle:
		return
	# Ojama Blue (3252): "If this card is destroyed by battle and sent to the Graveyard: You can add 2 'Ojama' cards
	# with different names from your Deck to your hand." The card is in the Graveyard when the trigger resolves, so it
	# is not a face-up monster and Skill Drain has nothing to negate here.
	if CustomDuelOps.net_remote_owner(duel, p):
		return
	if _ojama_in_pile(duel, p, CustomDuelOps.LOC_DECK).is_empty():
		return
	CustomDuelOps.optional_effect(duel, p, BLUE, func() -> void:
		_add_from_deck(duel, p, 2, 0))


static func _add_from_deck(duel, p: int, left: int, added: int) -> void:
	if left <= 0 or _ojama_in_pile(duel, p, CustomDuelOps.LOC_DECK).is_empty():
		if added > 0:
			CustomDuelOps.shuffle_deck(duel, p)
		return
	var cands: Array = _ojama_in_pile(duel, p, CustomDuelOps.LOC_DECK)
	var labels: Array = []
	for c in cands:
		labels.append(_label_of(duel, int(c["cid"]) if c.has("cid") else CustomDuelOps.raw_id(duel, int(c["idx"])), CustomDuelOps.lang_text("المجموعة", "Deck", "Deck")))
	_pick(duel, p, CustomDuelOps.lang_text("أوجاما الأزرق: أضف بطاقة أوجاما من المجموعة (%d/2)" % (added + 1), "Ojama Blue: add an Ojama card from the Deck (%d/2)" % (added + 1), "Ojama Blue: add an Ojama card from the Deck (%d/2)" % (added + 1)), cands, labels, func(c) -> void:
		if CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, int(c["i"])) > 0:
			_add_from_deck(duel, p, left - 1, added + 1))


## Hook from CustomEffectsMonsters2.on_summon_or_flip. Normal Summon only (a Special Summon or a flip does nothing).
## Ojamagic (3255): "If this card is sent from the hand or field to the GY: add 1 each of
## Ojama Green, Ojama Yellow and Ojama Black from your Deck to your hand." Sent from the Deck or
## banished does nothing. The three cards are named, so there is nothing for the player to choose.
static func ojamagic_sent_to_gy(duel, p: int, from_loc: int) -> void:
	if from_loc != CustomDuelOps.LOC_HAND and from_loc != CustomDuelOps.LOC_FIELD_ST and from_loc != CustomDuelOps.LOC_FIELD_SPELL and from_loc != CustomDuelOps.LOC_FIELD_MONSTER:
		return
	# Ojamagic is a SPELL. Skill Drain negates the effects of face-up monsters and has no business here; the drain term
	# that used to sit in this gate is why the three Ojamas were never added while Skill Drain was face up.
	# MEASURED 2026-12-10, drain_spell_effects_probe arm 5. The gate in on_destroyed above is NOT a monster's effect:
	# Ojama Blue is in the Graveyard when its trigger applies, so Skill Drain cannot reach it (class C2) and that gate
	# goes in the same commit. drain_spell_effects_probe arms 8 and 15 now assert the add with and without the drain.
	if CustomDuelOps.net_remote_owner(duel, p):
		return
	var added := 0
	for want in [GREEN, YELLOW, BLACK]:
		var di: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, int(want))
		if di < 0:
			continue
		if CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, di) > 0:
			added += 1
	if added > 0:
		CustomDuelOps.shuffle_deck(duel, p)


static func on_summon_blue_red(duel, p: int, cid: int, kind: String) -> void:
	if cid != RED or kind != "normal":
		return
	if CustomDuelOps.net_remote_owner(duel, p) or CustomDuelOps.is_skill_drain_active(duel):
		return
	if _ojama_in_pile(duel, p, CustomDuelOps.LOC_HAND).is_empty():
		return
	CustomDuelOps.optional_effect(duel, p, RED, func() -> void:
		# The Normal Summon is still inside the engine's hand action here: the Special Summons are queued behind it.
		CustomDuelOps.after_queue(duel, func() -> void: _ss_from_hand(duel, p, 4, 0)))


static func _ss_from_hand(duel, p: int, left: int, done: int) -> void:
	if left <= 0:
		return
	if _ojama_in_pile(duel, p, CustomDuelOps.LOC_HAND).is_empty() or CustomDuelOps.free_monster_zone(duel, p) < 0:
		return
	var cands: Array = _ojama_in_pile(duel, p, CustomDuelOps.LOC_HAND)
	var labels: Array = []
	for c in cands:
		labels.append(_label_of(duel, CustomDuelOps.raw_id(duel, int(c["idx"])), CustomDuelOps.lang_text("اليد", "mano", "hand")))
	_pick(duel, p, CustomDuelOps.lang_text("أوجاما الأحمر: استدعاء خاص لوحش أوجاما من اليد (%d)" % (done + 1), "Ojama Red: Special Summon an Ojama from the hand (%d)" % (done + 1), "Ojama Red: Special Summon an Ojama from the hand (%d)" % (done + 1)), cands, labels, func(c) -> void:
		var hi: int = int(c["i"])
		if hi < 0 or hi >= CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
			return
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)
		if idx == 0:
			return
		var scid: int = CustomDuelOps.raw_id(duel, idx)
		var go := func() -> void:
			var sz: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi, p, true, false)
			if sz >= 0:
				_ss_from_hand(duel, p, left - 1, done + 1)
		if CustomDuelOps.is_joey(duel):
			CustomDuelOps.after_queue(duel, func() -> void: go.call())
		else:
			go.call())


# ---------------------------------------------------------------------------------------------------------------
# Ojama Country (3254), Field Spell: "Once per turn, you can send 1 "Ojama" card from your hand to the Graveyard to
# Special Summon 1 "Ojama" monster from your Graveyard. While you control a face-up "Ojama" monster, switch the
# original ATK and DEF of all monsters on the field."
# ---------------------------------------------------------------------------------------------------------------

static func _country_face_up(duel, p: int) -> bool:
	for zz in range(5, 11):
		if CustomDuelOps.zone_id(duel, p, zz) == COUNTRY and CustomDuelOps.is_face_up(duel, p, zz):
			return true
	return false


## True while Ojama Country is face-up and its controller controls a face-up "Ojama" monster.
static func country_swap_active(duel) -> bool:
	for p in 2:
		if not _country_face_up(duel, p):
			continue
		for zz in 5:
			var idx: int = CustomDuelOps.zone_idx(duel, p, zz)
			if idx != 0 and is_ojama_card(duel, idx) and CustomDuelOps.is_face_up(duel, p, zz):
				return true
	return false


static func country_can_activate(duel, p: int, z: int) -> bool:
	if not CustomDuelOps.can_opt(duel, p, COUNTRY, z):
		return false
	if _ojama_in_pile(duel, p, CustomDuelOps.LOC_HAND).is_empty():
		return false
	return not _ojama_monsters_in_pile(duel, p, CustomDuelOps.LOC_GRAVE).is_empty()


static func country_resolve(duel, p: int, z: int) -> bool:
	CustomDuelOps.mark_opt(duel, p, COUNTRY, z)
	var costs: Array = _ojama_in_pile(duel, p, CustomDuelOps.LOC_HAND)
	if costs.is_empty():
		return true
	var labels: Array = []
	for c in costs:
		labels.append(_label_of(duel, CustomDuelOps.raw_id(duel, int(c["idx"])), CustomDuelOps.lang_text("اليد", "mano", "hand")))
	_pick(duel, p, CustomDuelOps.lang_text("بلدة الأوجاما: أرسل بطاقة أوجاما من اليد إلى المقبرة", "Ojama Country: send an Ojama card from the hand to the GY", "Ojama Country: send an Ojama card from the hand to the GY"), costs, labels, func(c) -> void:
		var hi: int = int(c["i"])
		if hi < 0 or hi >= CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
			return
		if CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, hi, p, CustomDuelOps.LOC_GRAVE) == 0:
			return
		var gys: Array = _ojama_monsters_in_pile(duel, p, CustomDuelOps.LOC_GRAVE)
		if gys.is_empty():
			return
		var glabels: Array = []
		for g in gys:
			glabels.append(_label_of(duel, CustomDuelOps.raw_id(duel, int(g["idx"])), CustomDuelOps.lang_text("المقبرة", "Cementerio", "GY")))
		_pick(duel, p, CustomDuelOps.lang_text("بلدة الأوجاما: استدعاء خاص لوحش أوجاما من المقبرة", "Ojama Country: Special Summon an Ojama from the GY", "Ojama Country: Special Summon an Ojama from the GY"), gys, glabels, func(g) -> void:
			var gi: int = int(g["i"])
			if gi < 0 or gi >= CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_GRAVE):
				return
			var gidx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)
			if gidx == 0:
				return
			var gcid: int = CustomDuelOps.raw_id(duel, gidx)
			CustomDuelOps.after_queue(duel, func() -> void:
				var sz: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, true, false))))
	return true


# ---------------------------------------------------------------------------------------------------------------
# Ojama Match (3181)
# ---------------------------------------------------------------------------------------------------------------

static func is_ojama_card(duel, idx: int) -> bool:
	return idx > 0 and CustomDuelOps.raw_id(duel, idx) in CARD_IDS


## Cost candidates: Ojama cards in the hand and face-up Ojama cards on the field (not the Match being activated).
static func _cost_cands(duel, p: int, loc: int, z: int, ctx: Dictionary) -> Array:
	var out: Array = []
	var skip_hand: int = int(ctx.get("hand_slot", ctx.get("pile_i", -1))) if loc == CustomDuelOps.LOC_HAND else -1
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i)
		if i != skip_hand and is_ojama_card(duel, idx):
			out.append({"where": "hand", "i": i, "idx": idx, "cid": CustomDuelOps.raw_id(duel, idx)})
	for zz in 11:
		var fidx: int = CustomDuelOps.zone_idx(duel, p, zz)
		if fidx == 0 or not CustomDuelOps.is_face_up(duel, p, zz) or not is_ojama_card(duel, fidx):
			continue
		if loc != CustomDuelOps.LOC_HAND and zz == z:
			continue
		out.append({"where": "field", "z": zz, "idx": fidx, "cid": CustomDuelOps.raw_id(duel, fidx)})
	return out


## Cards of the Deck and the GY (GY only while Necrovalley is not active) accepted by `filter(duel, idx)`.
static func _deck_gy_cands(duel, p: int, filter: Callable, exclude: Array = []) -> Array:
	var out: Array = []
	var locs: Array = [CustomDuelOps.LOC_DECK]
	if not CustomDuelOps.is_necrovalley_active(duel):
		locs.append(CustomDuelOps.LOC_GRAVE)
	for loc in locs:
		for i in CustomDuelOps.pile_count(duel, p, loc):
			var idx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
			if idx != 0 and not (idx in exclude) and bool(filter.call(duel, idx)):
				out.append({"loc": loc, "i": i, "idx": idx, "cid": CustomDuelOps.raw_id(duel, idx)})
	return out


static func _is_add_ojama(duel, idx: int) -> bool:
	return CustomDuelOps.raw_id(duel, idx) in MONSTER_IDS and not CustomDuelOps.is_extra_deck_monster(duel, idx)


static func _is_armed_dragon(duel, idx: int) -> bool:
	return CustomDuelOps.raw_id(duel, idx) in ARMED_DRAGON_IDS


static func can_activate(duel, p: int, loc: int, z: int, ctx: Dictionary) -> bool:
	if loc == CustomDuelOps.LOC_GRAVE:
		return _banished_cands(duel, p, []).size() >= 3 and CustomDuelOps.phase(duel) in [CustomDuelOps.PHASE_M1, CustomDuelOps.PHASE_M2] and CustomDuelOps.turn_player(duel) == (p & 1)
	var costs: Array = _cost_cands(duel, p, loc, z, ctx)
	if costs.is_empty():
		return false
	var ads: Array = _deck_gy_cands(duel, p, Callable(CustomOjama, "_is_armed_dragon"))
	if ads.is_empty():
		return false
	for c in costs:
		# the sent card leaves the hand / field, so it can never be the added one; the name must differ from it
		var sent_cid: int = int(c["cid"])
		var ojs: Array = _deck_gy_cands(duel, p, func(d, idx) -> bool: return _is_add_ojama(d, idx) and CustomDuelOps.raw_id(d, idx) != sent_cid)
		if not ojs.is_empty():
			return true
	return false


static func _label_of(duel, cid: int, where: String) -> String:
	var nm: String = CustomDuelOps.display_name(duel, cid)
	if nm == "":
		nm = CustomDuelOps.card_name(duel, cid)
	return "%s (%s)" % [nm, where]


## Offers the candidates in a list prompt (first one without a local chooser) and calls `cb(candidate)`.
## Every Ojama pick asks the player, INCLUDING a one-option one. His rule, 2026-12-20 00:02 (Telegram
## 188245231): «مش عايز ينفذ اي حاجة تلقائي لنفسه، حتى لو ما فيش الا اختيار واحد بس يسالني برده» - nothing
## resolves by itself, and a single legal option is still the player's to choose. This used to call
## ask_pick only when cands.size() >= 2 and otherwise take cands[0] silently, which is exactly the
## auto-pick he named. ask_pick(ask_single=true) draws the one-row list for a human seat and still
## answers it automatically for a CPU seat, which is the engine's own policy for a seat nobody is
## sitting at; closing the window without a pick re-asks instead of defaulting to row 0.
static func _pick(duel, p: int, title: String, cands: Array, labels: Array, cb: Callable) -> void:
	if cands.is_empty():
		return
	if CustomDuelOps.ask_pick(duel, p, title, labels, cands, cb, 0, false, [], true):
		return
	cb.call(cands[0])


static func resolve(duel, p: int, loc: int, z: int, ctx: Dictionary) -> bool:
	if loc == CustomDuelOps.LOC_GRAVE:
		return _resolve_gy(duel, p, int(ctx.get("pile_i", 0)))
	var costs: Array = _cost_cands(duel, p, loc, z, ctx)
	if costs.is_empty():
		return true
	var labels: Array = []
	for c in costs:
		labels.append(_label_of(duel, int(c["cid"]), CustomDuelOps.lang_text("اليد", "mano", "hand") if str(c["where"]) == "hand" else CustomDuelOps.lang_text("الملعب", "campo", "field")))
	var title: String = CustomDuelOps.lang_text("مباراة أوجاما: اختر بطاقة أوجاما لإرسالها إلى المقبرة", "Ojama Match: elige la carta Ojama que enviar al Cementerio", "Ojama Match: choose the Ojama card to send to the GY")
	_pick(duel, p, title, costs, labels, func(cost) -> void:
		_after_cost_pick(duel, p, cost))
	return true


static func _after_cost_pick(duel, p: int, cost: Dictionary) -> void:
	var sent_cid: int = int(cost["cid"])
	var ojs: Array = _deck_gy_cands(duel, p, func(d, idx) -> bool: return _is_add_ojama(d, idx) and CustomDuelOps.raw_id(d, idx) != sent_cid)
	var ads: Array = _deck_gy_cands(duel, p, Callable(CustomOjama, "_is_armed_dragon"))
	if ojs.is_empty() or ads.is_empty():
		return
	# pay the cost
	if str(cost["where"]) == "hand":
		var hi: int = int(cost["i"])
		if hi >= CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) or CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi) != int(cost["idx"]):
			hi = _find_idx(duel, p, CustomDuelOps.LOC_HAND, int(cost["idx"]))
		if hi < 0 or CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_HAND, hi, p, CustomDuelOps.LOC_GRAVE) == 0:
			return
	else:
		if CustomDuelOps.zone_idx(duel, p, int(cost["z"])) != int(cost["idx"]) or not CustomDuelOps.send_zone_to_gy(duel, p, int(cost["z"])):
			return
	var pile_tag := func(c: Dictionary) -> String:
		return CustomDuelOps.lang_text("المجموعة", "Deck", "Deck") if int(c["loc"]) == CustomDuelOps.LOC_DECK else CustomDuelOps.lang_text("المقبرة", "Cementerio", "GY")
	var oj_labels: Array = []
	for c in ojs:
		oj_labels.append(_label_of(duel, int(c["cid"]), pile_tag.call(c)))
	var ad_labels: Array = []
	for c in ads:
		ad_labels.append(_label_of(duel, int(c["cid"]), pile_tag.call(c)))
	var t1: String = CustomDuelOps.lang_text("مباراة أوجاما: اختر وحش أوجاما بإسم مختلف", "Ojama Match: elige un monstruo Ojama de nombre distinto", "Ojama Match: choose an Ojama monster with a different name")
	var t2: String = CustomDuelOps.lang_text("مباراة أوجاما: اختر وحش التنين المسلح", "Ojama Match: elige un monstruo Armed Dragon", "Ojama Match: choose an Armed Dragon monster")
	_pick(duel, p, t1, ojs, oj_labels, func(oj) -> void:
		_pick(duel, p, t2, ads, ad_labels, func(ad) -> void:
			_add_both(duel, p, oj, ad)))


static func _find_idx(duel, p: int, loc: int, idx: int) -> int:
	for i in CustomDuelOps.pile_count(duel, p, loc):
		if CustomDuelOps.pile_idx(duel, p, loc, i) == idx:
			return i
	return -1


static func _add_both(duel, p: int, oj: Dictionary, ad: Dictionary) -> void:
	var added: Array = []
	for c in [oj, ad]:
		var i: int = _find_idx(duel, p, int(c["loc"]), int(c["idx"]))
		if i >= 0 and CustomDuelOps.add_from_pile_to_hand(duel, p, int(c["loc"]), i) > 0:
			added.append(int(c["idx"]))
	if added.is_empty():
		return
	_offer_normal_summon(duel, p, added)


## "then, immediately after this effect resolves, you can Normal Summon 1 of those monsters": it uses the turn's
## Normal Summon (the engine flag), needs 1 Tribute for Level 5-6, and cannot be done for monsters that cannot be Normal Summoned.
static func _ns_cands(duel, p: int, added: Array) -> Array:
	var out: Array = []
	if CustomDuelOps.normal_summon_used(duel, p) or CustomCardEffects.normal_locked(duel, p):
		return out
	if CustomDuelOps.free_monster_zone(duel, p) < 0 and CustomDuelOps.count_monsters(duel, p, false) == 0:
		return out
	for idx in added:
		var hi: int = _find_idx(duel, p, CustomDuelOps.LOC_HAND, int(idx))
		if hi < 0:
			continue
		var cid: int = CustomDuelOps.raw_id(duel, int(idx))
		if not CustomCardEffects.can_normal_summon(duel, p, cid, false) or CustomDuelOps.is_extra_deck_monster(duel, int(idx)):
			continue
		var lv: int = CustomDuelOps.monster_level(duel, int(idx))
		var need: int = 0 if lv <= 4 else (1 if lv <= 6 else 2)
		if need == 0 and CustomDuelOps.free_monster_zone(duel, p) >= 0:
			out.append({"idx": int(idx), "cid": cid, "need": 0})
		elif need == 1 and _tribute_zones(duel, p).size() >= 1:
			out.append({"idx": int(idx), "cid": cid, "need": 1})
	return out


static func _tribute_zones(duel, p: int) -> Array:
	var out: Array = []
	for zz in 5:
		if CustomDuelOps.zone_idx(duel, p, zz) != 0 and not bool(CustomDuelOps.zflags(duel, p, zz).get("cannot_tribute", false)):
			out.append(zz)
	return out


static func _offer_normal_summon(duel, p: int, added: Array) -> void:
	var cands: Array = _ns_cands(duel, p, added)
	if cands.is_empty():
		return
	var q: String = CustomDuelOps.lang_text("مباراة أوجاما: استدعاء عادي لأحد الوحوش المضافة؟", "Ojama Match: Invocar de Modo Normal uno de esos monstruos?", "Ojama Match: Normal Summon one of those monsters?")
	var run := func() -> void:
		var labels: Array = []
		for c in cands:
			labels.append(_label_of(duel, int(c["cid"]), CustomDuelOps.lang_text("اليد", "mano", "hand")))
		_pick(duel, p, CustomDuelOps.lang_text("اختر الوحش للاستدعاء العادي", "Elige el monstruo a Invocar", "Choose the monster to Normal Summon"), cands, labels, func(c) -> void:
			_normal_summon(duel, p, c))
	CustomDuelOps.ask_optional(duel, p, q, run, Callable())


static func _normal_summon(duel, p: int, c: Dictionary) -> void:
	var hi: int = _find_idx(duel, p, CustomDuelOps.LOC_HAND, int(c["idx"]))
	if hi < 0:
		return
	var go := func() -> void:
		var hj: int = _find_idx(duel, p, CustomDuelOps.LOC_HAND, int(c["idx"]))
		if hj < 0:
			return
		CustomDuelOps.after_queue(duel, func() -> void:
			# A Normal Summon is not a Special Summon. This used to go through special_summon_from_pile, which is the
			# same line 2649 Soul Crossing was wrong on; it was harmless here only because every monster this card can
			# add happens to be Special Summonable, so the wrong gate never bit. Latent, not live - and now the same
			# primitive as 2649, which consumes the Normal Summon slot itself.
			var hi2: int = _find_idx(duel, p, CustomDuelOps.LOC_HAND, int(c["idx"]))
			if hi2 < 0:
				return
			CustomDuelOps.tribute_summon_from_pile(duel, p, CustomDuelOps.LOC_HAND, hi2, p))
	if int(c["need"]) == 0:
		go.call()
		return
	CustomDuelOps.choose_zone_then(duel, p, func(d, pl, zz, _idx) -> bool: return pl == p and zz < 5 and not bool(CustomDuelOps.zflags(d, pl, zz).get("cannot_tribute", false)), false, false, func(pick) -> void:
		if CustomDuelOps.tribute_zone(duel, p, int(pick["z"])):
			go.call(), CustomDuelOps.lang_text("اختر وحشا للتضحية", "Elige el monstruo a ofrendar", "Choose the monster to Tribute"))


## Graveyard effect: banish this card, target 3 banished Ojama monsters, shuffle them into the Deck, draw 1.
static func _banished_cands(duel, p: int, exclude: Array) -> Array:
	var out: Array = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_BANISH):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_BANISH, i)
		if idx != 0 and not (idx in exclude) and CustomDuelOps.raw_id(duel, idx) in MONSTER_IDS:
			out.append({"loc": CustomDuelOps.LOC_BANISH, "i": i, "idx": idx, "cid": CustomDuelOps.raw_id(duel, idx)})
	return out


static func _resolve_gy(duel, p: int, pile_i: int) -> bool:
	if _banished_cands(duel, p, []).size() < 3:
		return true
	if CustomDuelOps.banish_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, pile_i) <= 0:
		return true
	_pick_banished(duel, p, [])
	return true


static func _pick_banished(duel, p: int, taken: Array) -> void:
	if taken.size() >= 3:
		_finish_gy(duel, p, taken)
		return
	var cands: Array = _banished_cands(duel, p, taken)
	if cands.is_empty():
		return
	var labels: Array = []
	for c in cands:
		labels.append(_label_of(duel, int(c["cid"]), CustomDuelOps.lang_text("مستبعدة", "desterrada", "banished")))
	var title: String = CustomDuelOps.lang_text("اختر وحش أوجاما مستبعدا (%d/3)" % (taken.size() + 1), "Elige un monstruo Ojama desterrado (%d/3)" % (taken.size() + 1), "Choose a banished Ojama monster (%d/3)" % (taken.size() + 1))
	_pick(duel, p, title, cands, labels, func(c) -> void:
		var nxt: Array = taken.duplicate()
		nxt.append(int(c["idx"]))
		_pick_banished(duel, p, nxt))


static func _finish_gy(duel, p: int, taken: Array) -> void:
	for idx in taken:
		var i: int = _find_idx(duel, p, CustomDuelOps.LOC_BANISH, int(idx))
		if i < 0:
			continue
		var dest: int = CustomDuelOps.LOC_FUSION if CustomDuelOps.is_extra_deck_monster(duel, int(idx)) else CustomDuelOps.LOC_DECK
		CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_BANISH, i, p, dest)
	CustomDuelOps.shuffle_deck(duel, p)
	CustomDuelOps.draw_replicated(duel, p, 1)
