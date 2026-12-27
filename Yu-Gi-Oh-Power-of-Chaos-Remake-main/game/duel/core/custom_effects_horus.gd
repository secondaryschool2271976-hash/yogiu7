class_name CustomEffectsHorus
extends RefCounted
## "Horus" batch (internal ids 3400..3408, printed Arabic is the spec). This file holds King's Sarcophagus (3400) and the four
## Horus monsters Imsety (3401), Hapi (3402), Duamutef (3403) and Qebehsenuef (3404). Official text: ProjectIgnis CardScripts
## (c16528181, c84941194, c47330808, c11335209, c74725513). Every pick is a real player pick; nothing is chosen by the game
## except when there is no local player to ask (CPU, replay, headless), which is the engine's standing rule.
## Once-per-turn slots (CustomDuelOps.can_hopt/mark_hopt): 1 = Special Summon from the GY, 2 = first listed effect, 3 = trigger.

const KS := 3400
const IMSETY := 3401
const HAPI := 3402
const DUAMUTEF := 3403
const QEB := 3404
const MONSTERS: Array[int] = [3401, 3402, 3403, 3404]
const IDS: Array[int] = [3400, 3401, 3402, 3403, 3404, 3405, 3406, 3407, 3408,
	3933] # Horus' Servant: the continuous targeting protection for the BLACK FLAME DRAGON line, added 2026-12-12. It is
	# not one of the four beasts above and not King's Sarcophagus: its text names "Horus the Black Flame Dragon", which
	# is 2591/2592/2593 (2590 is "Horus the Black Flame Boss" and is NOT covered). It has no activation, so its effect
	# lives in the continuous-enforce pass (monsters_1.gd) through servant_untargetable below; the IDS entry is what makes
	# the card routed at all, so it is not another row that sits in the pool with nothing behind it.
const SERVANT := 3933
## The three cards whose printed name is exactly "Horus the Black Flame Dragon" (LV4, LV6, LV8).
const BLACK_FLAME_DRAGONS: Array[int] = [2591, 2592, 2593]
const KS_USES_PER_TURN := 4


static func handles(cid: int) -> bool:
	return cid in IDS


## Horus' Servant (3933): "Your opponent cannot target face-up 'Horus the Black Flame Dragon' monsters with Spells,
## Traps, or card effects." True when `cid` at pl/z is one of the three Black Flame Dragons and its controller has a
## face-up Servant. The flag the caller sets is read only for the other side (CustomDuelOps.zone_untargetable_for), so
## the direction is the card's own, and Skill Drain turns the grant off because the grant is a monster's effect.
static func servant_untargetable(duel, pl: int, z: int, cid: int) -> bool:
	if not (cid in BLACK_FLAME_DRAGONS):
		return false
	if not CustomDuelOps.is_face_up(duel, pl, z) or CustomDuelOps.is_skill_drain_active(duel):
		return false
	for sz in 5:
		if sz == z:
			continue
		if CustomDuelOps.is_face_up(duel, pl, sz) and CustomDuelOps.zone_id(duel, pl, sz) == SERVANT:
			return true
	return false


static func is_monster_id(cid: int) -> bool:
	return cid in MONSTERS


## A face-up or in-pile "Horus" monster by name (the Black Flame cards and the four above all carry "Horus" in the name).
static func is_horus_idx(duel, idx: int) -> bool:
	return idx != 0 and CustomDuelOps.is_monster(duel, idx) and CustomDuelOps.name_matches(duel, idx, "horus")


static func has_ks(duel, p: int) -> bool:
	return CustomEffectsMonsters1._has_faceup_name(duel, p, "king's sarcophagus")


static func horus_zone(duel, p: int, z: int) -> bool:
	return z >= 0 and z < 5 and is_horus_idx(duel, CustomDuelOps.zone_idx(duel, p, z)) and CustomDuelOps.is_face_up(duel, p, z)


static func _ks_uses(duel, p: int) -> int:
	var pf: Dictionary = CustomDuelOps.pflags(duel, p)
	return int(pf.get("ks_n", 0)) if int(pf.get("ks_turn", -1)) == CustomDuelOps.turn_number(duel) else 0


static func _horus_in_deck(duel, p: int) -> bool:
	return CustomDuelOps.choose_pile_card(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return is_horus_idx(d, idx)) >= 0


static func _in_damage_step(duel) -> bool:
	return bool(CustomDuelOps.state(duel).get("in_damage_step", false))


## 1 face-up Horus monster zone besides `skip_z`, for the triggers below.
static func _own_horus_zones(duel, p: int) -> Array:
	var out: Array = []
	for z in 5:
		var cid: int = CustomDuelOps.zone_id(duel, p, z)
		if cid in MONSTERS and CustomDuelOps.is_face_up(duel, p, z):
			out.append(z)
	return out


# --- activation checks ----------------------------------------------------------------------------------------------------

static func can_activate(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> bool:
	p &= 1
	if cid == KS:
		var faceup: bool = (loc == CustomDuelOps.LOC_FIELD_ST or loc == CustomDuelOps.LOC_FIELD_SPELL) and z >= 5 and CustomDuelOps.is_face_up(duel, p, z)
		if not faceup:
			return true # activating the Continuous Spell itself has no condition and no effect
		return _ks_uses(duel, p) < KS_USES_PER_TURN and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) >= 1 and _horus_in_deck(duel, p)
	if cid == EXXOD_RAGE:
		if loc == CustomDuelOps.LOC_FIELD_ST and z >= 5 and z <= 9:
			return _exodia_level10(duel, p) and CustomDuelOps.can_hopt(duel, p, EXXOD_RAGE, 1) and not _in_damage_step(duel)
		if loc == CustomDuelOps.LOC_GRAVE:
			return _exxod_gy_ready(duel, p) and CustomDuelOps.can_hopt(duel, p, EXXOD_RAGE, 2) and not _in_damage_step(duel)
		return false
	if cid == DISCIPLE:
		return false # its only effect triggers on its own Summon; nothing to activate
	if cid == SUN_GOD:
		if loc == CustomDuelOps.LOC_HAND:
			return CustomDuelOps.can_opt(duel, p, SUN_GOD, 0) and _sun_god_target_in_deck(duel, p)
		if loc == CustomDuelOps.LOC_FIELD_ST and z >= 5 and z <= 9 and CustomDuelOps.is_face_up(duel, p, z):
			return CustomDuelOps.can_opt(duel, p, SUN_GOD, 1) \
					and CustomDuelOps.phase(duel) in [CustomDuelOps.PHASE_M1, CustomDuelOps.PHASE_M2]
		return false
	if cid == HEART_BE:
		if loc == CustomDuelOps.LOC_HAND:
			return CustomDuelOps.can_hopt(duel, p, HEART_BE, 1) \
					and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, ANKH) >= 0
		return false
	if not is_monster_id(cid):
		return false
	var ev: String = str(ctx.get("event", "free"))
	if loc == CustomDuelOps.LOC_GRAVE:
		# Special Summon itself from the GY: needs King's Sarcophagus face-up, a free zone, once per turn.
		return has_ks(duel, p) and CustomDuelOps.can_hopt(duel, p, cid, 1) and CustomDuelOps.free_monster_zone(duel, p) >= 0 and ev != "damage_step"
	if cid == IMSETY and loc == CustomDuelOps.LOC_HAND:
		# Send 2 cards from the hand, including this one; add King's Sarcophagus from the Deck.
		return CustomDuelOps.can_hopt(duel, p, cid, 2) and CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) >= 2 \
			and CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, KS) >= 0
	return false


# --- resolution -----------------------------------------------------------------------------------------------------------

static func resolve(duel, p: int, cid: int, loc: int, z: int, ctx: Dictionary) -> bool:
	p &= 1
	if cid == KS:
		var faceup: bool = (loc == CustomDuelOps.LOC_FIELD_ST or loc == CustomDuelOps.LOC_FIELD_SPELL) and z >= 5 and CustomDuelOps.is_face_up(duel, p, z)
		if faceup:
			_ks_send(duel, p)
		return true
	if cid == EXXOD_RAGE:
		if loc == CustomDuelOps.LOC_FIELD_ST:
			_exxod_field(duel, p)
			return true
		if loc == CustomDuelOps.LOC_GRAVE:
			_exxod_gy(duel, p, int(ctx.get("pile_i", -1)))
			return true
		return false
	if cid == SUN_GOD:
		if loc == CustomDuelOps.LOC_HAND:
			CustomDuelOps.mark_opt(duel, p, SUN_GOD, 0)
			_sun_god_search(duel, p)
			return true
		if loc == CustomDuelOps.LOC_FIELD_ST and z >= 5:
			# The activation of this Continuous Spell is offered at loc == HAND (can_activate) but RESOLVES at loc ==
			# FIELD_ST: duel_port_f.gd:1633 derives the resolver's loc from the chain entry's zone, and the engine has
			# already moved the card into its S/T zone by then. So the "when this card is activated" search has to run
			# from this entry too. Opt slot 0 is the activation's own slot: if it is still unused this resolution IS
			# the activation, and effect (3) waits for its own ignition activation (slot 1). Measured 2026-12-09: with
			# only the HAND branch the search never ran on either the engine's chain or the harness's activate route.
			# Only the engine's own chain resolution carries "chain_entry" (duel_port_f.gd:1633). That is what makes
			# this resolution an ACTIVATION rather than the (3) ignition on a card that reached the field some other
			# way, so the slot test alone is not enough: a fixture that drops the card face-up on the field also has
			# slot 0 unused, and it must get effect (3), not the search.
			# ASSUMPTION THIS BRANCH RESTS ON, written down because it is a coupling and not a fact of the engine:
			# only an ACTIVATION arrives with a chain entry. The engine's chain resolution builds ctx from the chain
			# entry (duel_port_f.gd:1633), so an activated card has one; a card that a fixture or an effect placed
			# face up on the field does not, and must fall through to the (3) ignition below. H3407-C is the cell
			# that fails if this stops holding: it puts the card face up at z5 with no chain entry and asserts
			# p0.hand.has:2501 false, so a search that leaks into the ignition path turns it red. If the engine ever
			# starts handing a chain entry to a non-activation, this branch becomes an extra search and nothing else
			# in the tree would report it.
			if ctx.has("chain_entry") and CustomDuelOps.can_opt(duel, p, SUN_GOD, 0):
				CustomDuelOps.mark_opt(duel, p, SUN_GOD, 0)
				_sun_god_search(duel, p)
				return true
			CustomDuelOps.mark_opt(duel, p, SUN_GOD, 1)
			_sun_god_effect(duel, p)
			return true
		return false
	if cid == HEART_BE:
		if loc == CustomDuelOps.LOC_HAND:
			_heart_discard(duel, p, int(ctx.get("pile_i", -1)))
			return true
		return false
	if not is_monster_id(cid):
		return false
	if loc == CustomDuelOps.LOC_GRAVE:
		_ss_from_gy(duel, p, cid, int(ctx.get("pile_i", -1)))
		return true
	if cid == IMSETY and loc == CustomDuelOps.LOC_HAND:
		_imsety_search(duel, p)
		return true
	if bool(ctx.get("horus_trigger", false)):
		_run_trigger(duel, p, cid, int(ctx.get("trigger_z", z)))
		return true
	return false


static func _ss_from_gy(duel, p: int, cid: int, pile_i: int) -> void:
	var gi: int = pile_i
	if gi < 0 or CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)) != cid:
		gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, cid)
	if gi < 0 or not has_ks(duel, p) or CustomDuelOps.free_monster_zone(duel, p) < 0:
		return
	CustomDuelOps.mark_hopt(duel, p, cid, 1)
	var nz: int = CustomDuelOps.special_summon_from_pile(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, true, false)


## King's Sarcophagus effect 2: send 1 card from the hand to the GY (the player picks it), then send 1 "Horus" monster from the
## Deck to the GY (the player picks it). Up to four times per turn; each use counts when it is started.
static func _ks_send(duel, p: int) -> void:
	if _ks_uses(duel, p) >= KS_USES_PER_TURN:
		return
	var after_cost := func() -> void:
		CustomDuelOps.choose_pile_then(duel, p, CustomDuelOps.LOC_DECK, func(d, idx, _s): return is_horus_idx(d, idx), true, func(di: int) -> void:
			CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_DECK, di, p, CustomDuelOps.LOC_GRAVE)
			CustomDuelOps.shuffle_deck(duel, p))
	CustomDuelOps.set_pflag_net(duel, p, "ks_turn", CustomDuelOps.turn_number(duel))
	CustomDuelOps.set_pflag_net(duel, p, "ks_n", _ks_uses(duel, p) + 1)
	CustomDuelOps.discard_cost(duel, p, after_cost)


## Imsety effect (a): send 2 cards from the hand, including Imsety, to the GY; add King's Sarcophagus from the Deck; then the
## player may draw 1. The player chooses the other card; Imsety is the fixed first card.
static func _imsety_search(duel, p: int) -> void:
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, IMSETY)
	if hi < 0 or CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) < 2:
		return
	CustomDuelOps.mark_hopt(duel, p, IMSETY, 2)
	var finish := func() -> void:
		var ki: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, KS)
		if ki >= 0:
			CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, ki)
			CustomDuelOps.shuffle_deck(duel, p)
		CustomDuelOps.optional_text(duel, p, CustomDuelOps.lang_text("هل تريد سحب بطاقة 1؟", "¿Robar 1 carta?", "Draw 1 card?"), func() -> void:
			CustomDuelOps.draw(duel, p, 1))
	var other_pick := func(slot) -> void:
		# The picked slot may have shifted after Imsety left the hand: send the other card first, then Imsety.
		var hs: int = int(slot)
		var cur_i: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, IMSETY)
		if hs == cur_i:
			return
		if hs > cur_i:
			CustomDuelOps.discard_hand_slot(duel, p, hs, 1)
			CustomDuelOps.discard_hand_slot(duel, p, cur_i, 1)
		else:
			CustomDuelOps.discard_hand_slot(duel, p, cur_i, 1)
			CustomDuelOps.discard_hand_slot(duel, p, hs, 1)
		finish.call()
	var title: String = CustomDuelOps.lang_text("اختر البطاقة الثانية لإرسالها", "Elige la otra carta que mandar", "Choose the other card to send")
	if not CustomDuelOps.ask_hand_pick(duel, p, title, func(_d, _idx, s): return s != hi, other_pick, false):
		var fallback_i: int = 1 if hi == 0 else 0
		other_pick.call(fallback_i)


# --- leaves-the-field triggers --------------------------------------------------------------------------------------------

## A card that p controlled has left the field (destroyed, sent, banished or returned) by a card effect. Called from the
## destroy / send / banish / bounce paths. `opp_effect` is true when the effect belongs to the opponent.
static func on_left_field(duel, p: int, left_cid: int, opp_effect: bool, left_z: int = -1) -> void:
	p &= 1
	# THE OWNER GATE IS GONE ON PURPOSE (2026-12-27, measured). This arm ASKS p, and the net request relay exists
	# exactly for that: on the machine that resolved the effect, p is the remote player, so gating on
	# net_remote_owner(duel, p) returned before the ask and the owner was never asked. On p's own machine
	# opp_effect is false (effect_source_p reads -1 there), so the arm did not run there either - the clause was dead
	# online on both machines. Ungated, the resolver sends the request and the owner answers on their own screen,
	# which is what ask_optional's remote branch already does. MEASURED on zz_horus_online_ask.json: with the gate
	# p0.netreq stays 0 (RED), without it one request leaves (GREEN).
	if not opp_effect or _in_damage_step(duel) or CustomDuelOps.is_skill_drain_active(duel):
		return
	for hz in _own_horus_zones(duel, p):
		var cid: int = CustomDuelOps.zone_id(duel, p, hz)
		# Skip the zone the leaving card came from. That zone still READS the card here (the engine clears the index a
		# frame later), so identity by card id is not enough: two copies of the same Horus monster are legal and
		# skipping every zone that reads left_cid would also silence the survivor. left_z is the zone the caller took
		# the card out of. The old test - cid == left_cid and zone_idx(duel, p, hz) == 0 - could never be true for a
		# zone that still holds a card, so the monster fired its own trigger on its own departure.
		if hz == left_z:
			continue
		if not CustomDuelOps.can_hopt(duel, p, cid, 3):
			continue
		if not _trigger_possible(duel, p, cid):
			continue
		var run_z: int = hz
		var run_cid: int = cid
		CustomDuelOps.ask_optional(duel, p, _trigger_prompt(cid), func() -> void:
			if CustomDuelOps.can_hopt(duel, p, run_cid, 3) and CustomDuelOps.zone_id(duel, p, run_z) == run_cid:
				CustomDuelOps.mark_hopt(duel, p, run_cid, 3)
				CustomCardEffects.resolve_chain_link(duel, p, run_cid, CustomDuelOps.LOC_FIELD_MONSTER, run_z, {"horus_trigger": true, "trigger_z": run_z}))


static func _trigger_prompt(cid: int) -> String:
	match cid:
		IMSETY:
			return CustomDuelOps.lang_text("إمستي: هل تريد إرسال بطاقة 1 من الملعب إلى المقبرة؟", "Imsety: ¿mandar 1 carta del Campo al Cementerio?", "Imsety, Glory of Horus: send 1 card on the field to the GY?")
		HAPI:
			return CustomDuelOps.lang_text("حابي: هل تريد استهداف بطاقتين مستبعدتين و/أو في المقابر؟", "Hapi: ¿elegir 2 cartas desterradas y/o en los Cementerios?", "Hapi, Guidance of Horus: target 2 banished and/or GY cards?")
		DUAMUTEF:
			return CustomDuelOps.lang_text("دواموتف: هل تريد سحب بطاقات؟", "Duamutef: ¿robar cartas?", "Duamutef, Blessing of Horus: draw cards?")
		QEB:
			return CustomDuelOps.lang_text("قبح سنوف: هل تريد تفعيل هذا التأثير؟", "Qebehsenuef: ¿activar este efecto?", "Qebehsenuef, Protection of Horus: activate this effect?")
	return ""


static func _gy_or_banish_targets(duel) -> Array:
	var out: Array = []
	for pl in 2:
		for loc in [CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH]:
			for i in CustomDuelOps.pile_count(duel, pl, loc):
				if CustomDuelOps.pile_idx(duel, pl, loc, i) != 0:
					out.append([pl, loc, i])
	return out


static func _trigger_possible(duel, p: int, cid: int) -> bool:
	match cid:
		IMSETY:
			return true
		HAPI:
			return _gy_or_banish_targets(duel).size() >= 2
		DUAMUTEF:
			return _distinct_main_zone_names(duel, p) >= 1
		QEB:
			return true
	return false


static func _distinct_main_zone_names(duel, p: int) -> int:
	var seen: Dictionary = {}
	for z in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0:
			seen[CustomDuelOps.raw_id(duel, idx)] = true
	return seen.size()


static func _run_trigger(duel, p: int, cid: int, hz: int) -> void:
	match cid:
		IMSETY:
			CustomDuelOps.choose_zone_then(duel, p, func(_d, _pl, _z, _idx): return true, true, true, func(pick: Dictionary) -> void:
				CustomDuelOps.send_zone_to_gy(duel, int(pick["p"]), int(pick["z"])))
		DUAMUTEF:
			var n: int = _distinct_main_zone_names(duel, p)
			if n > 0:
				CustomDuelOps.draw(duel, p, n)
		QEB:
			CustomDuelOps.set_pflag_net(duel, p, "horus_shield_turn", CustomDuelOps.turn_number(duel))
		HAPI:
			_hapi_pick(duel, p)


## Hapi: the player picks 2 distinct cards from the GYs and banishments, then chooses hand or Deck for both.
static func _hapi_pick(duel, p: int) -> void:
	var cands: Array = _gy_or_banish_targets(duel)
	if cands.size() < 2:
		return
	var labels: Array = []
	var tokens: Array = []
	for k in cands.size():
		var c: Array = cands[k]
		var nm: String = CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, int(c[0]), int(c[1]), int(c[2]))))
		labels.append("%s (%s)" % [nm, CustomDuelOps.lang_text("مقبرة" if int(c[1]) == CustomDuelOps.LOC_GRAVE else "مستبعدة", "Cementerio" if int(c[1]) == CustomDuelOps.LOC_GRAVE else "Desterrada", "GY" if int(c[1]) == CustomDuelOps.LOC_GRAVE else "Banished")])
		tokens.append(k)
	var title: String = CustomDuelOps.lang_text("اختر بطاقتين", "Elige 2 cartas", "Choose 2 cards")
	var apply := func(a: int, b: int) -> void:
		# Remember the picks as (player, location, card id) so the indexes survive the first move.
		var picks: Array = []
		for k in [a, b]:
			var c: Array = cands[k]
			picks.append([int(c[0]), int(c[1]), CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, int(c[0]), int(c[1]), int(c[2])))])
		var to_hand := func() -> void:
			_move_picks(duel, p, picks, true)
		var to_deck := func() -> void:
			_move_picks(duel, p, picks, false)
		CustomDuelOps.optional_one_of(duel, p,
			[CustomDuelOps.lang_text("أضفهما إلى اليد", "Añadir ambas a la mano", "Add both to the hand"),
			CustomDuelOps.lang_text("اخلطهما في المجموعة", "Barajar ambas en el Deck", "Shuffle both into the Deck")],
			[to_hand, to_deck], 0)
	var first_pick := func(a) -> void:
		var rest_labels: Array = []
		var rest_tokens: Array = []
		for k in tokens.size():
			if int(tokens[k]) != int(a):
				rest_labels.append(labels[k])
				rest_tokens.append(tokens[k])
		var second := func(b) -> void:
			apply.call(int(a), int(b))
		if not CustomDuelOps.ask_pick(duel, p, title, rest_labels, rest_tokens, second, 0, false):
			second.call(rest_tokens[0])
	if not CustomDuelOps.ask_pick(duel, p, title, labels, tokens, first_pick, 0, false):
		apply.call(0, 1)


static func _move_picks(duel, p: int, picks: Array, to_hand: bool) -> void:
	for pk in picks:
		var pl: int = int(pk[0])
		var loc: int = int(pk[1])
		var gi: int = CustomDuelOps.find_pile_index_by_id(duel, pl, loc, int(pk[2]))
		if gi < 0:
			continue
		if to_hand:
			CustomDuelOps.move_pile_card(duel, pl, loc, gi, pl, CustomDuelOps.LOC_HAND)
		else:
			CustomDuelOps.move_pile_card(duel, pl, loc, gi, pl, CustomDuelOps.LOC_DECK)
	if not to_hand:
		CustomDuelOps.shuffle_deck(duel, 0)
		CustomDuelOps.shuffle_deck(duel, 1)


# --- continuous parts -----------------------------------------------------------------------------------------------------

## Duamutef: gains 1200 ATK/DEF for each "Horus" monster you control (it counts itself: it is a Horus monster).
static func modify_continuous(duel, p: int, z: int, cid: int, out: Dictionary) -> void:
	if cid != DUAMUTEF or CustomDuelOps.is_skill_drain_active(duel):
		return
	var n := 0
	for hz in 5:
		if horus_zone(duel, p, hz):
			n += 1
	out["atk_delta"] = int(out.get("atk_delta", 0)) + 1200 * n
	out["def_delta"] = int(out.get("def_delta", 0)) + 1200 * n


## Qebehsenuef shield: this turn the opponent cannot target the controller's Horus monsters for attacks or with card effects.
static func shielded(duel, def_p: int, def_z: int) -> bool:
	return int(CustomDuelOps.pflags(duel, def_p & 1).get("horus_shield_turn", -1)) == CustomDuelOps.turn_number(duel) and horus_zone(duel, def_p & 1, def_z)


## King's Sarcophagus protection used by destroy_zone: a face-up Horus monster cannot be destroyed by a card effect that does not
## target it while its controller has King's Sarcophagus face-up.
static func ks_protects(duel, p: int, z: int) -> bool:
	# King's Sarcophagus is a SPELL. Skill Drain negates the effects of face-up monsters, so it has no business
	# switching this protection off: the gate that used to sit here is why a face-up Horus died under Skill Drain on
	# the custom path while its Sarcophagus was on the field. MEASURED 2026-12-10, drain_spell_effects_probe arm 1.
	var src: String = str(CustomDuelOps.state(duel).get("effect_source", ""))
	if int(CustomDuelOps.state(duel).get("effect_source_p", -1)) < 0 and src == "":
		return false # not an effect (rules destruction)
	return horus_zone(duel, p, z) and has_ks(duel, p) and not bool(CustomDuelOps.state(duel).get("effect_targeted", false))


## King's Sarcophagus effect 3, at the start of the Damage Step: if your Horus monster battles an opponent's monster, you may send
## that monster to the GY. Once per turn. Called from the attack declaration with both zones.
static func on_battle_start(duel, atk_p: int, atk_z: int, def_p: int, def_z: int) -> void:
	atk_p &= 1
	def_p &= 1
	if atk_z < 0 or atk_z >= 5 or def_z < 0 or def_z >= 5 or atk_p == def_p:
		return
	for side in [[atk_p, atk_z, def_p, def_z], [def_p, def_z, atk_p, atk_z]]:
		var mp: int = side[0]
		var mz: int = side[1]
		var op: int = side[2]
		var oz: int = side[3]
		if not horus_zone(duel, mp, mz) or not has_ks(duel, mp) or not CustomDuelOps.can_opt(duel, mp, KS, 0):
			continue
		if CustomDuelOps.zone_idx(duel, op, oz) == 0 or CustomDuelOps.net_remote_owner(duel, mp):
			continue
		CustomDuelOps.ask_optional(duel, mp, CustomDuelOps.lang_text("الناووس الفرعوني: هل تريد إرسال وحش الخصم إلى المقبرة؟", "Sarcófago del Rey: ¿mandar el monstruo del adversario al Cementerio?", "King's Sarcophagus: send the opponent's monster to the GY?"), func() -> void:
			if CustomDuelOps.can_opt(duel, mp, KS, 0) and CustomDuelOps.zone_idx(duel, op, oz) != 0:
				CustomDuelOps.mark_opt(duel, mp, KS, 0)
				CustomDuelOps.send_zone_to_gy(duel, op, oz))


# =====================================================================================================================
# Exxod Fires of Rage (3405), Ra's Disciple (3406), The True Sun God (3407), Heart of the Blue-Eyes (3408)
# =====================================================================================================================

const EXXOD_RAGE := 3405
const DISCIPLE := 3406
const SUN_GOD := 3407
const HEART_BE := 3408
const RA := 2501
const RA_PHOENIX := 2504
const ANKH := 2608
## Cards in this pool whose printed text mentions "The Winged Dragon of Ra" (taken from assets/cards/extra_cards.json;
## the native cards below 2500 carry no description in that file, so this list covers the custom pool plus Ra itself).
## 3406 Ra's Disciple was missing from this list and is a printed mention ("Special Summon up to 2 'The Winged Dragon
## of Ra' from your hand and/or Deck"): measured 2026-12-11, a board with only 3406 in the Deck made the ACTIVATION
## itself illegal (can_activate=false) and the card added nothing, so the search refused a legal target. The list is
## the printed-text scan of extra_cards.json: 2503, 2504, 2505, 2507, 2517, 2588, 2610, 2652, 2664, 3406, and 3407
## itself, which the effect excludes by name.
const RA_MENTION_IDS: Array[int] = [2501, 2503, 2504, 2505, 2507, 2517, 2588, 2610, 2652, 2664, 3406]


# --- Exxod Fires of Rage (3405) -------------------------------------------------------------------------------------------

static func _exodia_level10(duel, p: int) -> bool:
	for z in 5:
		var idx: int = CustomDuelOps.zone_idx(duel, p, z)
		if idx != 0 and CustomDuelOps.is_face_up(duel, p, z) and CustomDuelOps.name_matches(duel, idx, "exodia") \
				and CustomDuelOps.monster_level(duel, idx) >= 10:
			return true
	return false


static func _exxod_gy_ready(duel, p: int) -> bool:
	return int(CustomDuelOps.pflags(duel, p).get("exxod_gy_turn", -1)) != CustomDuelOps.turn_number(duel)


static func _exxod_destroy_all(duel, p: int) -> void:
	var opp: int = 1 - p
	for z in 10:
		if CustomDuelOps.zone_idx(duel, opp, z) != 0:
			CustomDuelOps.destroy_zone(duel, opp, z)


static func _exxod_field(duel, p: int) -> void:
	CustomDuelOps.mark_hopt(duel, p, EXXOD_RAGE, 1)
	# A Normal Trap that resolves goes to the GY in this same turn: its GY effect waits for the next turn.
	CustomDuelOps.set_pflag_net(duel, p, "exxod_gy_turn", CustomDuelOps.turn_number(duel))
	_exxod_destroy_all(duel, p)


static func _exxod_gy(duel, p: int, pile_i: int) -> void:
	var gi: int = pile_i
	if gi < 0 or CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_GRAVE, gi)) != EXXOD_RAGE:
		gi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, EXXOD_RAGE)
	if gi < 0:
		return
	CustomDuelOps.mark_hopt(duel, p, EXXOD_RAGE, 2)
	CustomDuelOps.move_pile_card(duel, p, CustomDuelOps.LOC_GRAVE, gi, p, CustomDuelOps.LOC_BANISH)
	var add_one := func() -> void:
		_exxod_add_forbidden(duel, p)
	var shuffle_five := func() -> void:
		_exxod_shuffle_forbidden(duel, p)
	CustomDuelOps.optional_one_of(duel, p,
		[CustomDuelOps.lang_text("أضف وحش 1 \"المحظور\" من مجموعتك أو مقبرتك إلى يدك", "Añadir 1 monstruo \"Prohibido\" de tu Deck o Cementerio a la mano", "Add 1 \"Forbidden One\" monster from your Deck or GY to your hand"),
		CustomDuelOps.lang_text("اخلط حتى 5 وحوش \"المحظور\" من مقبرتك و/أو المستبعدة في المجموعة", "Barajar hasta 5 monstruos \"Prohibido\" de tu Cementerio y/o desterrados en el Deck", "Shuffle up to 5 \"Forbidden One\" monsters from your GY and/or banished into the Deck")],
		[add_one, shuffle_five], 0)


static func _exxod_add_forbidden(duel, p: int) -> void:
	var labels: Array = []
	var tokens: Array = []
	for loc in [CustomDuelOps.LOC_DECK, CustomDuelOps.LOC_GRAVE]:
		for i in CustomDuelOps.pile_count(duel, p, loc):
			var idx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
			if idx == 0 or not CustomDuelOps.name_matches(duel, idx, "forbidden one"):
				continue
			labels.append("%s (%s)" % [CustomDuelOps.display_name(duel, CustomDuelOps.raw_id(duel, idx)),
				CustomDuelOps.lang_text("مجموعة" if loc == CustomDuelOps.LOC_DECK else "مقبرة", "Deck" if loc == CustomDuelOps.LOC_DECK else "Cementerio", "Deck" if loc == CustomDuelOps.LOC_DECK else "GY")])
			tokens.append([loc, i])
	if tokens.is_empty():
		return
	var take := func(tok) -> void:
		var t: Array = tok
		CustomDuelOps.add_from_pile_to_hand(duel, p, int(t[0]), int(t[1]))
	if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("أضف وحش \"المحظور\" إلى يدك", "Añade 1 monstruo \"Prohibido\" a tu mano", "Add 1 \"Forbidden One\" monster to your hand"), labels, tokens, take, 0, false):
		take.call(tokens[0])


static func _exxod_shuffle_forbidden(duel, p: int) -> void:
	var cands: Array = []
	for loc in [CustomDuelOps.LOC_GRAVE, CustomDuelOps.LOC_BANISH]:
		for i in CustomDuelOps.pile_count(duel, p, loc):
			var idx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
			if idx != 0 and CustomDuelOps.name_matches(duel, idx, "forbidden one"):
				cands.append([loc, CustomDuelOps.raw_id(duel, idx)])
	if cands.is_empty():
		return
	_exxod_shuffle_step(duel, p, cands, [])


static func _exxod_shuffle_step(duel, p: int, cands: Array, picked: Array) -> void:
	if picked.size() >= 5 or picked.size() >= cands.size():
		_exxod_shuffle_finish(duel, p, cands, picked)
		return
	var labels: Array = []
	var tokens: Array = []
	for k in cands.size():
		if k in picked:
			continue
		var c: Array = cands[k]
		labels.append("%s (%s)" % [CustomDuelOps.display_name(duel, int(c[1])),
			CustomDuelOps.lang_text("مقبرة" if int(c[0]) == CustomDuelOps.LOC_GRAVE else "مستبعدة", "Cementerio" if int(c[0]) == CustomDuelOps.LOC_GRAVE else "Desterrada", "GY" if int(c[0]) == CustomDuelOps.LOC_GRAVE else "Banished")])
		tokens.append(k)
	if picked.size() > 0:
		labels.append(CustomDuelOps.lang_text("توقف", "Parar", "Stop"))
		tokens.append(-1)
	var step := func(tok) -> void:
		var k: int = int(tok)
		if k < 0:
			_exxod_shuffle_finish(duel, p, cands, picked)
			return
		picked.append(k)
		_exxod_shuffle_step(duel, p, cands, picked)
	if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("اختر وحوش \"المحظور\" التي تخلطها في المجموعة", "Elige los monstruos \"Prohibido\" que barajar en el Deck", "Choose the \"Forbidden One\" monsters to shuffle into the Deck"), labels, tokens, step, 0, false):
		step.call(tokens[0])


static func _exxod_shuffle_finish(duel, p: int, cands: Array, picked: Array) -> void:
	for k in picked:
		var c: Array = cands[int(k)]
		var gi: int = CustomDuelOps.find_pile_index_by_id(duel, p, int(c[0]), int(c[1]))
		if gi >= 0:
			CustomDuelOps.move_pile_card(duel, p, int(c[0]), gi, p, CustomDuelOps.LOC_DECK)
	CustomDuelOps.shuffle_deck(duel, p)


# --- Ra's Disciple (3406) -------------------------------------------------------------------------------------------------

## "You cannot Special Summon monsters, except by the effect of 'Ra's Disciple'": while p controls a copy.
static func ss_locked(duel, p: int) -> bool:
	return CustomDuelOps.find_zone_of_id(duel, p & 1, DISCIPLE, true) >= 0


static func _disciple_summon(duel, p: int) -> void:
	if _disciple_candidates(duel, p).is_empty() or CustomDuelOps.free_monster_zone(duel, p) < 0:
		return
	CustomDuelOps.ask_optional(duel, p, CustomDuelOps.lang_text("تابع رع: هل تريد استدعاء ما يصل إلى 2 \"تابع رع\" من يدك و/أو مجموعتك؟", "Discípulo de Ra: ¿Invocar hasta 2 \"Discípulo de Ra\" de tu mano y/o Deck?", "Ra's Disciple: Special Summon up to 2 \"Ra's Disciple\" from your hand and/or Deck?"), func() -> void:
		_disciple_step(duel, p, 0))


static func _disciple_candidates(duel, p: int) -> Array:
	var out: Array = []
	for loc in [CustomDuelOps.LOC_HAND, CustomDuelOps.LOC_DECK]:
		for i in CustomDuelOps.pile_count(duel, p, loc):
			var idx: int = CustomDuelOps.pile_idx(duel, p, loc, i)
			if idx != 0 and CustomDuelOps.raw_id(duel, idx) == DISCIPLE:
				out.append([loc, i])
	return out


## 3406's index at (loc, i) if it is still there, else the first 3406 anywhere in that pile, else -1. `i < 0` means
## "anywhere in this pile". The stale-index route is what this exists for; the long note in _disciple_step says why.
static func _disciple_index_in(duel, p: int, loc: int, i: int) -> int:
	var n: int = CustomDuelOps.pile_count(duel, p, loc)
	if i >= 0 and i < n:
		var at: int = CustomDuelOps.pile_idx(duel, p, loc, i)
		if at != 0 and CustomDuelOps.raw_id(duel, at) == DISCIPLE:
			return i
	for j in n:
		var idx: int = CustomDuelOps.pile_idx(duel, p, loc, j)
		if idx != 0 and CustomDuelOps.raw_id(duel, idx) == DISCIPLE:
			return j
	return -1


static func _disciple_step(duel, p: int, done: int) -> void:
	if done >= 2 or CustomDuelOps.free_monster_zone(duel, p) < 0:
		return
	var cands: Array = _disciple_candidates(duel, p)
	if cands.is_empty():
		return
	var labels: Array = []
	var tokens: Array = []
	for c in cands:
		labels.append("%s (%s)" % [CustomDuelOps.display_name(duel, DISCIPLE),
			CustomDuelOps.lang_text("يد" if int(c[0]) == CustomDuelOps.LOC_HAND else "مجموعة", "Mano" if int(c[0]) == CustomDuelOps.LOC_HAND else "Deck", "Hand" if int(c[0]) == CustomDuelOps.LOC_HAND else "Deck")])
		tokens.append(c)
	if done > 0:
		labels.append(CustomDuelOps.lang_text("توقف", "Parar", "Stop"))
		tokens.append(-1)
	var pick := func(tok) -> void:
		if not (tok is Array):
			return
		var t: Array = tok
		# THE TOKEN NAMES A PILE POSITION CAPTURED BEFORE THE DIALOG, AND THE PILE MOVES UNDER IT: a summon out of the
		# deck shuffles it (custom_duel_ops.gd:4890) and every removal shifts the indexes, so by the time the player
		# answers, (loc, i) can be a different card. Measured 2026-12-17 on a shipped build: a Spell sitting in a
		# monster zone at 0/0. So the token is a HINT and not the answer - re-find 3406 at that position, then
		# anywhere in the same pile, then in the other pile, and summon NOTHING rather than whatever now sits there.
		var loc: int = int(t[0])
		var idx: int = _disciple_index_in(duel, p, loc, int(t[1]))
		if idx < 0:
			loc = CustomDuelOps.LOC_DECK if loc == CustomDuelOps.LOC_HAND else CustomDuelOps.LOC_HAND
			idx = _disciple_index_in(duel, p, loc, -1)
		if idx < 0:
			return
		var nz: int = CustomDuelOps.special_summon_from_pile(duel, p, loc, idx, p, true, false)
		if nz >= 0:
			_disciple_step(duel, p, done + 1)
	if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("اختر \"تابع رع\" لاستدعائه", "Elige el \"Discípulo de Ra\" que Invocar", "Choose the \"Ra's Disciple\" to Special Summon"), labels, tokens, pick, 0, false):
		pick.call(tokens[0])


# --- The True Sun God (3407) ----------------------------------------------------------------------------------------------

static func _sun_god_target_in_deck(duel, p: int) -> bool:
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, i)
		if idx != 0 and CustomDuelOps.raw_id(duel, idx) in RA_MENTION_IDS and CustomDuelOps.raw_id(duel, idx) != SUN_GOD:
			return true
	return false


static func _sun_god_search(duel, p: int) -> void:
	var labels: Array = []
	var tokens: Array = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_DECK):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_DECK, i)
		if idx == 0:
			continue
		var cid: int = CustomDuelOps.raw_id(duel, idx)
		if cid in RA_MENTION_IDS and cid != SUN_GOD:
			labels.append(CustomDuelOps.display_name(duel, cid))
			tokens.append(i)
	if tokens.is_empty():
		return
	var take := func(i) -> void:
		CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, int(i))
	if not CustomDuelOps.ask_pick(duel, p, CustomDuelOps.lang_text("أضف \"تنين رع المجنح\" أو بطاقة تذكره إلى يدك", "Añade \"El Dragón Alado de Ra\" o una carta que lo mencione a tu mano", "Add \"The Winged Dragon of Ra\" or a card that mentions it to your hand"), labels, tokens, take, 0, false):
		take.call(tokens[0])


static func _send_ra_from_zone(duel, p: int) -> void:
	var n: int = 0
	for z in 5:
		if CustomDuelOps.zone_idx(duel, p, z) != 0 and CustomDuelOps.zone_id(duel, p, z) == RA:
			n += 1
	if n <= 0:
		return
	# ONE LEGAL OPTION IS STILL HIS QUESTION (2026-12-20 00:02, general and not per-card): one "The Winged Dragon of Ra" on the field used to be sent to the GY with no window.
	CustomDuelOps.choose_zone_then(duel, p, func(d, pl, z, _i): return pl == p and z < 5 and CustomDuelOps.zone_id(d, pl, z) == RA, false, false, func(pick: Dictionary) -> void:
		CustomDuelOps.send_zone_to_gy(duel, int(pick["p"]), int(pick["z"])))


static func _sun_god_effect(duel, p: int) -> void:
	var cost_self := func() -> void:
		var sz: int = CustomDuelOps.find_zone_of_id(duel, p, SUN_GOD, true)
		if sz >= 5:
			CustomDuelOps.send_zone_to_gy(duel, p, sz)
		_send_ra_from_zone(duel, p)
	var cost_phoenix := func() -> void:
		var pi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, RA_PHOENIX)
		if pi >= 0:
			CustomDuelOps.send_from_deck_to_gy(duel, p, pi)
		_send_ra_from_zone(duel, p)
	var texts: Array = [CustomDuelOps.lang_text("أرسل هذه البطاقة من الملعب إلى المقبرة", "Mandar esta carta del Campo al Cementerio", "Send this card from the field to the GY")]
	var bodies: Array = [cost_self]
	if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, RA_PHOENIX) >= 0:
		texts.append(CustomDuelOps.lang_text("أرسل \"تنين رع المجنح - العنقاء الأبدية\" من مجموعتك إلى المقبرة", "Mandar \"El Dragón Alado de Ra - Fénix Inmortal\" del Deck al Cementerio", "Send 1 \"The Winged Dragon of Ra - Immortal Phoenix\" from your Deck to the GY"))
		bodies.append(cost_phoenix)
	CustomDuelOps.optional_one_of(duel, p, texts, bodies, 0)


## (2) "Monsters, except 'The Winged Dragon of Ra', cannot attack the turn they are Special Summoned."
static func blocks_attack(duel, p: int, z: int) -> bool:
	# NO SKILL DRAIN GATE HERE, on purpose. The True Sun God (3407) is a SPELL (type_id 22): Skill Drain negates the
	# effects of face-up monsters and cannot switch this restriction off. A gate used to sit here and it was wrong in a
	# way a flag search could not see - the effect is a return value the attack path consumes, not a zflag - so it
	# survived until the drain lane read the file. It also read is_skill_drain_active as a bare question about the
	# duel, with no side and no effect type, so the OPPONENT flipping Skill Drain switched off this player's Spell.
	# MEASURED 2026-12-10, drain_spell_effects_probe arm 10; arms 12, 13 and 14 are the ones that fail a re-added or
	# widened gate, so this deletion cannot pass on its own.
	if not (CustomDuelOps.has_faceup_id(duel, 0, SUN_GOD) or CustomDuelOps.has_faceup_id(duel, 1, SUN_GOD)):
		return false
	var idx: int = CustomDuelOps.zone_idx(duel, p & 1, z)
	if idx == 0 or CustomDuelOps.raw_id(duel, idx) == RA:
		return false
	var hist: Array = CustomDuelOps.zflags(duel, p & 1, z).get("ss_turn_hist", [])
	return CustomDuelOps.turn_number(duel) in hist


# --- Heart of the Blue-Eyes (3408) ----------------------------------------------------------------------------------------

static func _heart_discard(duel, p: int, hand_i: int) -> void:
	var hi: int = hand_i
	if hi < 0 or hi >= CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND) \
			or CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)) != HEART_BE:
		hi = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, HEART_BE)
	if hi < 0:
		return
	CustomDuelOps.mark_hopt(duel, p, HEART_BE, 1)
	CustomDuelOps.discard_hand_slot(duel, p, hi)
	var ai: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, ANKH)
	if ai >= 0:
		CustomDuelOps.add_from_pile_to_hand(duel, p, CustomDuelOps.LOC_DECK, ai)


## (3) The opponent Summoned a Level 8+ and/or 3000+ ATK monster while this card is in your GY: send it to the GY, then
## Special Summon this card. Once per Duel, and only in a Duel where "Millennium Ankh" was activated successfully.
static func on_opponent_summon(duel, sum_p: int, z: int, cid: int, kind: String) -> void:
	if kind == "flipped" or kind == "flip_summon":
		return
	sum_p &= 1
	var owner: int = 1 - sum_p
	var idx: int = CustomDuelOps.zone_idx(duel, sum_p, z)
	if idx == 0:
		return
	if CustomDuelOps.monster_level(duel, idx) < 8 and CustomDuelOps.base_atk(duel, idx) < 3000:
		return
	if CustomDuelOps.find_pile_index_by_id(duel, owner, CustomDuelOps.LOC_GRAVE, HEART_BE) < 0:
		return
	if not bool(CustomDuelOps.pflags(duel, owner).get("ankh_activated_duel", false)):
		return
	if not CustomDuelOps.can_opd(duel, owner, HEART_BE) or CustomDuelOps.net_remote_owner(duel, owner):
		return
	CustomDuelOps.ask_optional(duel, owner, CustomDuelOps.lang_text("تنين الألفية أزرق العينين: هل تريد إرسال وحش الخصم إلى المقبرة واستدعاء هذه البطاقة؟", "Corazón del Ojos Azules: ¿mandar el monstruo del adversario al Cementerio e Invocar esta carta?", "Heart of the Blue-Eyes: send that monster to the GY and Special Summon this card?"), func() -> void:
		if not CustomDuelOps.can_opd(duel, owner, HEART_BE):
			return
		if CustomDuelOps.zone_idx(duel, sum_p, z) == 0:
			return
		CustomDuelOps.mark_opd(duel, owner, HEART_BE)
		CustomDuelOps.send_zone_to_gy(duel, sum_p, z)
		var gi: int = CustomDuelOps.find_pile_index_by_id(duel, owner, CustomDuelOps.LOC_GRAVE, HEART_BE)
		if gi >= 0 and CustomDuelOps.free_monster_zone(duel, owner) >= 0:
			var nz: int = CustomDuelOps.special_summon_from_pile(duel, owner, CustomDuelOps.LOC_GRAVE, gi, owner, true, false))


static func on_summon_or_flip(duel, p: int, z: int, cid: int, kind: String) -> void:
	p &= 1
	if cid == DISCIPLE:
		# "Cannot be Tributed, except for the Tribute Summon of Slifer/Obelisk/Ra": the engine's Tribute Summon is native
		# and ignores this flag, so the three gods still work; the flag stops every custom tribute cost.
		CustomDuelOps.set_zflag_net(duel, p, z, "cannot_tribute", true)
		if kind != "flipped":
			_disciple_summon(duel, p)
	elif cid == HEART_BE:
		# (1) Control of this card cannot switch.
		CustomDuelOps.set_zflag_net(duel, p, z, "cannot_switch_control", true)


# --- Native removers, classified from their printed text (generated: tools/gen_horus_targets.py) -----------
## Generated from the pool: native (id < 2500) cards whose printed text can remove a monster from the field,
## split by whether that text carries a "target" clause. Built from translations/spanish-card-catalog.json
## (id <-> English name) and the public card database texts; regenerate with tools/gen_horus_targets.py.
const NATIVE_TARGET_REMOVERS: Array[int] = [348, 468, 500, 585, 601, 684, 726, 727, 728, 730, 742, 766, 939, 969, 1002, 1009, 1023, 1024, 1079, 1094, 1095, 1157, 1160, 1211, 1213, 1301, 1316, 1334, 1451, 1511, 1527, 1531, 1545, 1546]
const NATIVE_NONTARGET_REMOVERS: Array[int] = [15, 39, 83, 84, 94, 119, 161, 198, 223, 312, 313, 335, 336, 347, 416, 474, 499, 540, 561, 655, 671, 686, 689, 731, 735, 964, 1001, 1004, 1005, 1022, 1028, 1029, 1030, 1031, 1037, 1049, 1054, 1056, 1061, 1062, 1063, 1067, 1077, 1080, 1099, 1106, 1107, 1112, 1118, 1124, 1131, 1134, 1135, 1158, 1163, 1182, 1307, 1311, 1314, 1321, 1328, 1337, 1338, 1351, 1413, 1414, 1417, 1420, 1421, 1423, 1424, 1425, 1430, 1433, 1435, 1439, 1444, 1510, 1512, 1513, 1524, 1525, 1526, 1528, 1532, 1535, 1536, 1539, 1548]


## King's Sarcophagus protection at native destroy time. `src_cid` is the card that is removing (0 = unknown).
static func ks_protects_native(duel, p: int, z: int, src_cid: int) -> bool:
	if src_cid <= 0:
		return false # the port could not name the removing card: the trigger still fires, the protection stays off
	if not (src_cid in NATIVE_NONTARGET_REMOVERS):
		return false
	return horus_zone(duel, p & 1, z) and has_ks(duel, p & 1)
