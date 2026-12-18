extends "res://tests/duel_harness/duel_harness.gd"
## QUESTION: the player reports that Maiden of the Millennium Moon (2601) does not leave the S/T zone
## for the monster zone when the opponent activates a card, while it sits face up as a Continuous Spell.
##
## THE CLAIM THIS FILE MEASURES: the card's Continuous-Spell clause is wired to ONE event,
## CustomCardEffects.on_chain_link_added, and that event is only posted when a link is added to the
## ACTIVE chain list (f53bac0 -> f53b960 list 1). The first activation of any chain is appended to the
## PENDING list (f53baa0 -> f53b960 list 0) and later moved across by f53d550 with a raw copy that posts
## nothing. So an opponent's ordinary activation - the case the player reports - never wakes the card.
##
## ARMS (each one can fail):
##   1 CONTROL     no Maiden anywhere: an opponent activation moves nothing.
##   2 SUBJECT     Maiden face up in p0's S/T zone, the OPPONENT activates a card from hand: the Maiden
##                 must be in one of p0's monster zones afterwards, and out of the S/T zone.
##   3 CONTROL     the OWNER activates a card from hand: the Maiden must stay in the S/T zone.
##   4 ONLINE      two Core engines on a loop transport, the opponent's machine activates: the Maiden must
##                 reach the monster zone on both engines.
##
## RUN: godot --headless --path game res://tests/duel_harness/maiden_probe.tscn -- --data=<folder>
## Exit 0 = every arm held, 1 = an arm failed, 2 = a fixture could not be built (nothing measured).

const MAIDEN := 2601
const FIEND := 2578            # Fiend Reflection of the Millennium: the same clause, the same hole
const OPP_SPELL := 1003      # Polymerization: a plain Normal Spell the corpus already activates by hand
const BOOT := 300
const DRIVE := 600

var failed := 0
var unverified := 0


func _check(label: String, ok: bool, detail: String) -> void:
	if ok:
		print("  OK   %s (%s)" % [label, detail])
	else:
		failed += 1
		print("  FAIL %s (%s)" % [label, detail])


func _main_deck(extra: Array) -> Dictionary:
	var main := _filler()
	for c in extra:
		main.append(int(c))
	return {"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()}


func _duel(data: String) -> Duel:
	return Duel.create(data, "yugi")


## Where a card id is, as a short string. Used instead of a boolean so a failure says where the card
## actually went (the S/T zone, the hand, the graveyard) rather than only that it was not where we wanted.
func _where(duel, p: int, cid: int) -> String:
	for z in 5:
		if CustomDuelOps.zone_id(duel, p, z) == cid:
			return "monster z%d face_up=%s" % [z, str(CustomDuelOps.is_face_up(duel, p, z))]
	for z in range(5, 11):
		if CustomDuelOps.zone_id(duel, p, z) == cid:
			return "st z%d face_up=%s" % [z, str(CustomDuelOps.is_face_up(duel, p, z))]
	if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, cid) >= 0:
		return "hand"
	if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_GRAVE, cid) >= 0:
		return "grave"
	if CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_DECK, cid) >= 0:
		return "deck"
	return "nowhere"


func _in_monster_zone(duel, p: int, cid: int) -> bool:
	for z in 5:
		if CustomDuelOps.zone_id(duel, p, z) == cid:
			return true
	return false


## The engine's own hand activation (card action 3 -> f570040 -> f53baa0/f53bac0), the same door the UI
## uses. Returns the action's return value, or -2 when the card is not in that hand.
func _activate_from_hand(duel, p: int, cid: int) -> int:
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, p, CustomDuelOps.LOC_HAND, cid)
	if hi < 0:
		return -2
	var xi: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, hi)
	duel.m.set_u8(0xa133f2, (duel.m.u8(0xa133f2) & ~0xe) | (2 << 1))
	duel.m.set_u32(0xa13408, (duel.m.u32(0xa13408) & ~0x3c) | (3 << 2))
	duel.m.set_u8(0xa1340f, (11 << 1) | (p & 1))
	duel.m.set_u8(0xa13410, hi)
	duel.m.set_u16(0xa13404, xi)
	duel.m.set_u8(0xa1340d, 0)
	# The action is left ARMED for the engine's own frame to dispatch, exactly as the harness's st_native
	# hand_activate step does: calling f53a400 once by hand runs step 0 of the multi-step activation and then
	# nothing drives step 1, which is how the first version of this probe "activated" a card into a Set.
	return int(duel.m.u32(0xa13408) >> 2) & 0xf


## Drives the armed card action to completion the way the engine's own frame does: the action is a
## multi-step routine, so it is called until it stops moving, with frames between the calls.
func _drive_action(duel, tag: String) -> void:
	for k in 8:
		var r: int = duel.f53a400()
		print("   %s step%d ret=%d stepbyte=%d %s" % [tag, k, r, duel.m.u8(0xa1340d), _counters(duel)])
		_idle(duel, 80)
		if (duel.m.u32(0xa13408) >> 2 & 0xf) != 3:
			return


## Gives the turn to `p`, the way the harness's next_turn step does (bump the turn counter, flip the turn
## player, run the engine's own turn-start command).
func _turn_to(duel, p: int) -> void:
	if (duel.m.u8(0xa133f2) & 1) == (p & 1):
		return
	var np: int = p & 1
	duel.m.set_u16(0xa133f0, duel.m.u16(0xa133f0) + 1)
	duel.m.set_u8(0xa133f2, (duel.m.u8(0xa133f2) & ~0xf) | np | (2 << 1))
	duel.issue((np << 15) | 0x01, 0, 0, 0)
	_idle(duel, 500)
	print("  turn -> %d (turn_player=%d)" % [CustomDuelOps.turn_number(duel), duel.m.u8(0xa133f2) & 1])


func _counters(duel) -> String:
	return "pending=%d active=%d" % [duel.m.u16(0xa15fc2), duel.m.u16(0xa15fc0)]


func _arm_control_nocard(data: String) -> void:
	print("-- ARM 1 CONTROL: no Maiden on the board; the opponent activates and nothing may move")
	var d := _duel(data)
	d.start_normal([_main_deck([]), _main_deck([OPP_SPELL])], 0, 1234)
	d.apply_scenario({"hands": [[], [OPP_SPELL]], "field": [[], []], "grave": [[], []], "lp": []})
	_idle(d, BOOT)
	_turn_to(d, 1)
	var before := _state(d)
	var ret := _activate_from_hand(d, 1, OPP_SPELL)
	print("  armed action=%d counters before=%s" % [ret, _counters(d)])
	_drive_action(d, "A1")
	_idle(d, DRIVE)
	print("  after: %s | %s" % [_counters(d), _state(d)])
	var moved := 0
	for p in 2:
		for z in 11:
			if CustomDuelOps.zone_id(d, p, z) == MAIDEN:
				moved += 1
	_check("control: no Maiden is on the board at all", moved == 0, "maiden copies found=%d | before=%s" % [moved, before.substr(0, 120)])


func _arm_subject_offline(data: String) -> void:
	print("-- ARM 2 SUBJECT: Maiden face up in p0's S/T zone, the OPPONENT activates a card from hand")
	var d := _duel(data)
	d.start_normal([_main_deck([MAIDEN]), _main_deck([OPP_SPELL])], 0, 1234)
	d.apply_scenario({"hands": [[], [OPP_SPELL]], "field": [[{"card": MAIDEN, "zone": 5, "c": 0}], []], "grave": [[], []], "lp": []})
	_idle(d, BOOT)
	_turn_to(d, 1)
	print("  before: maiden at %s | %s" % [_where(d, 0, MAIDEN), _counters(d)])
	if not (_where(d, 0, MAIDEN) == "st z5 face_up=true"):
		unverified += 1
		print("  UNVERIFIED arm 2: the fixture did not put the Maiden face up in p0's S/T zone 5 (it is at %s)" % _where(d, 0, MAIDEN))
		return
	var ret := _activate_from_hand(d, 1, OPP_SPELL)
	print("  armed action=%d counters=%s" % [ret, _counters(d)])
	_drive_action(d, "A2")
	_idle(d, DRIVE)
	print("  after: maiden at %s | %s | %s" % [_where(d, 0, MAIDEN), _counters(d), _state(d)])
	_check("the opponent's activation is a chain link at all", ret >= 0, "ret=%d" % ret)
	_check("the Maiden leaves the S/T zone for a monster zone", _in_monster_zone(d, 0, MAIDEN), "maiden at %s" % _where(d, 0, MAIDEN))


func _arm_control_owner(data: String) -> void:
	print("-- ARM 3 CONTROL: the OWNER activates a card from hand; the Maiden must stay a Continuous Spell")
	var d := _duel(data)
	d.start_normal([_main_deck([MAIDEN, OPP_SPELL]), _main_deck([])], 0, 1234)
	d.apply_scenario({"hands": [[OPP_SPELL], []], "field": [[{"card": MAIDEN, "zone": 5, "c": 0}], []], "grave": [[], []], "lp": []})
	_idle(d, BOOT)
	_turn_to(d, 0)
	print("  before: maiden at %s" % _where(d, 0, MAIDEN))
	var ret := _activate_from_hand(d, 0, OPP_SPELL)
	print("  armed action=%d counters=%s" % [ret, _counters(d)])
	_drive_action(d, "A3")
	_idle(d, DRIVE)
	print("  after: maiden at %s | %s | %s" % [_where(d, 0, MAIDEN), _counters(d), _state(d)])
	_check("the owner's own activation does not summon the Maiden", not _in_monster_zone(d, 0, MAIDEN), "maiden at %s" % _where(d, 0, MAIDEN))


## The same clause on a second card: 2578 Fiend Reflection of the Millennium. It is here because the
## defect was never 2601's handler - it was the event - so a fix that only names 2601 is a fix that
## happens to work for one card.
func _arm_fiend_offline(data: String) -> void:
	print("-- ARM 5 SUBJECT: 2578 Fiend Reflection of the Millennium in the S/T zone, the OPPONENT activates")
	var d := _duel(data)
	d.start_normal([_main_deck([FIEND]), _main_deck([OPP_SPELL])], 0, 1234)
	d.apply_scenario({"hands": [[], [OPP_SPELL]], "field": [[{"card": FIEND, "zone": 5, "c": 0}], []], "grave": [[], []], "lp": []})
	_idle(d, BOOT)
	_turn_to(d, 1)
	print("  before: 2578 at %s | %s" % [_where(d, 0, FIEND), _counters(d)])
	if _where(d, 0, FIEND) != "st z5 face_up=true":
		unverified += 1
		print("  UNVERIFIED arm 5: the fixture did not put 2578 face up in p0's S/T zone 5 (it is at %s)" % _where(d, 0, FIEND))
		return
	_activate_from_hand(d, 1, OPP_SPELL)
	_drive_action(d, "A5")
	_idle(d, DRIVE)
	print("  after: 2578 at %s | %s" % [_where(d, 0, FIEND), _counters(d)])
	_check("2578 leaves the S/T zone for a monster zone on the opponent's activation", _in_monster_zone(d, 0, FIEND), "2578 at %s" % _where(d, 0, FIEND))


## The second question (17 Dec, from his "every time I place this card it glitches and we cannot
## continue"): does PLACING 2601 into the S/T zone leave the duel in a state it never leaves? The test
## is not "did it crash" - it is "can the player still take an action afterwards", so the arm places the
## card through the hand effect the UI uses and then Normal Summons a monster from the same hand.
func _arm_placement_continues(data: String) -> void:
	print("-- ARM 6 PLACEMENT: 2601 placed from the hand as a Continuous Spell, then a Normal Summon")
	var d := _duel(data)
	d.start_normal([_main_deck([MAIDEN, 2686]), _main_deck([])], 0, 1234)
	d.apply_scenario({"hands": [[MAIDEN, 2686], []], "field": [[], []], "grave": [[], []], "lp": []})
	_idle(d, BOOT)
	_turn_to(d, 0)
	var slot: int = CustomDuelOps.find_pile_index_by_id(d, 0, CustomDuelOps.LOC_HAND, MAIDEN)
	if slot < 0:
		unverified += 1
		print("  UNVERIFIED arm 6: 2601 is not in p0's hand after the deal")
		return
	var can: bool = CustomCardEffects.can_activate(d, 0, MAIDEN, CustomDuelOps.LOC_HAND, slot, {})
	CustomCardEffects.resolve_chain_link(d, 0, MAIDEN, CustomDuelOps.LOC_HAND, slot, {"hand_slot": slot})
	_idle(d, 200)
	print("  can_activate=%s placed at %s | dialog=%s list=%s" % [str(can), _where(d, 0, MAIDEN), str(d.dialog_open), str(d.list_open)])
	_check("the placement itself lands face up in the S/T zone", _where(d, 0, MAIDEN) == "st z5 face_up=true", "maiden at %s" % _where(d, 0, MAIDEN))
	_check("no dialog or list is left open by the placement", d.dialog_open.is_empty() and d.list_open.is_empty(), "dialog=%s list=%s" % [str(d.dialog_open), str(d.list_open)])
	var hi: int = CustomDuelOps.find_pile_index_by_id(d, 0, CustomDuelOps.LOC_HAND, 2686)
	if hi < 0:
		unverified += 1
		print("  UNVERIFIED arm 6: the summon target is not in p0's hand")
		return
	var xi: int = CustomDuelOps.pile_idx(d, 0, CustomDuelOps.LOC_HAND, hi)
	d.m.set_u32(0xa13408, (d.m.u32(0xa13408) & ~0x3c) | (0 << 2))
	d.m.set_u8(0xa1340f, (11 << 1) | 0)
	d.m.set_u8(0xa13410, hi)
	d.m.set_u16(0xa13404, xi)
	d.m.set_u8(0xa1340d, 0)
	_drive_action(d, "A6")
	_idle(d, DRIVE)
	print("  after the summon attempt: 2686 at %s | maiden at %s" % [_where(d, 0, 2686), _where(d, 0, MAIDEN)])
	_check("the player can still summon after placing the card", _in_monster_zone(d, 0, 2686), "2686 at %s" % _where(d, 0, 2686))


## The placement question, ONLINE, which is where he plays: the hand activation is mirrored to the peer
## with 0xf0c1 and BOTH machines run the effect. This arm asks what each machine ends up holding, and
## whether the acting machine can still take an action afterwards.
func _arm_online_placement(data: String) -> void:
	print("-- ARM 7 ONLINE PLACEMENT: A places 2601 from the hand; both machines run the effect")
	var da := _duel(data)
	var db := _duel(data)
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.is_host = true
	ta.tag = "A"
	tb.tag = "B"
	ta.peer = tb
	tb.peer = ta
	var decksa: Array[Dictionary] = [_main_deck([MAIDEN, 2686]), _main_deck([])]
	var decksb: Array[Dictionary] = [_main_deck([]), _main_deck([MAIDEN, 2686])]
	da.start_network(decksa, 0, 1234, ta)
	db.start_network(decksb, 1, 1234, tb)
	da.apply_scenario({"hands": [[MAIDEN, 2686], []], "field": [[], []], "grave": [[], []], "lp": []})
	db.apply_scenario({"hands": [[], [MAIDEN, 2686]], "field": [[], []], "grave": [[], []], "lp": []})
	for i in BOOT:
		ta.frame_no = i
		tb.frame_no = i
		da.frame()
		db.frame()
	print("  before: A hand=%s | B p1 hand=%s" % [str(_hand_ids(da, 0)), str(_hand_ids(db, 1))])
	var hi: int = CustomDuelOps.find_pile_index_by_id(da, 0, CustomDuelOps.LOC_HAND, MAIDEN)
	var xi: int = CustomDuelOps.pile_idx(da, 0, CustomDuelOps.LOC_HAND, hi)
	da.m.set_u8(0xa133f2, (da.m.u8(0xa133f2) & ~0xe) | (2 << 1))
	da.m.set_u32(0xa13408, (da.m.u32(0xa13408) & ~0x3c) | (3 << 2))
	da.m.set_u8(0xa1340f, (11 << 1) | 0)
	da.m.set_u8(0xa13410, hi)
	da.m.set_u16(0xa13404, xi)
	da.m.set_u8(0xa1340d, 0)
	_drive_action(da, "A7")
	for i in DRIVE:
		ta.frame_no = 5000 + i
		tb.frame_no = 5000 + i
		da.frame()
		db.frame()
	print("  after: A st=%s hand=%s | B p1 st=%s hand=%s" % [str(_st_ids(da, 0)), str(_hand_ids(da, 0)), str(_st_ids(db, 1)), str(_hand_ids(db, 1))])
	print("  A dialog=%s list=%s | B dialog=%s list=%s" % [str(da.dialog_open), str(da.list_open), str(db.dialog_open), str(db.list_open)])
	var a_st := _st_ids(da, 0)
	var b_st := _st_ids(db, 1)
	_check("online: the Maiden is the only card A put in its S/T zones", a_st == [MAIDEN], "A st=%s" % str(a_st))
	_check("online: the peer's view of A's S/T zones matches", b_st == [MAIDEN], "B p1 st=%s" % str(b_st))
	_check("online: A's hand lost exactly the Maiden", not (MAIDEN in _hand_ids(da, 0)) and (2686 in _hand_ids(da, 0)), "A hand=%s" % str(_hand_ids(da, 0)))


func _st_ids(duel, p: int) -> Array:
	var out := []
	for z in range(5, 11):
		var cid: int = CustomDuelOps.zone_id(duel, p, z)
		if cid != 0:
			out.append(cid)
	return out


func _hand_ids(duel, p: int) -> Array:
	var out := []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		var idx: int = CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i)
		if idx != 0:
			out.append(CustomDuelOps.raw_id(duel, idx))
	return out


## THE REPEAT ROW'S QUESTION (todo-01M9FBNTGEW03100D5476RJZHQ): can a LIVE active chain list sit for a frame
## where f53d550 takes its count == 0 early return - prep bit 0, exec bit 0, pending counter 0, active
## counter > 0? That is the shape that re-resolves forever, and it is the only thing that decides whether
## "clear the active counter on that path" is safe. Sampled per frame across a real chain, not read.
func _arm_orphan_watch(data: String) -> void:
	print("-- ARM 8 ORPHAN WATCH: prep / exec / pending / active, sampled every frame across a real chain")
	var d := _duel(data)
	d.start_normal([_main_deck([MAIDEN]), _main_deck([OPP_SPELL])], 0, 1234)
	d.apply_scenario({"hands": [[], [OPP_SPELL]], "field": [[{"card": MAIDEN, "zone": 5, "c": 0}], []], "grave": [[], []], "lp": []})
	_idle(d, BOOT)
	_turn_to(d, 1)
	var frames := 0
	var orphan := 0
	var peak_active := 0
	var saw_prep := 0
	_activate_from_hand(d, 1, OPP_SPELL)
	for f in DRIVE:
		var prep: int = d.m.u16(0xa15fce) & 1
		var exec: int = d.m.u8(0xa15fd0) & 1
		var pending: int = d.m.u16(0xa15fc2)
		var active: int = d.m.u16(0xa15fc0)
		frames += 1
		if active > peak_active:
			peak_active = active
		if prep != 0:
			saw_prep += 1
		if active > 0 and prep == 0 and exec == 0 and pending == 0:
			orphan += 1
			if orphan <= 3:
				print("  ORPHAN FRAME f%d prep=%d exec=%d pending=%d active=%d" % [f, prep, exec, pending, active])
		if f < 10:
			d.f53a400()
		d.frame()
	print("  sampled frames=%d peak_active=%d frames_with_prep_set=%d orphan_frames=%d" % [frames, peak_active, saw_prep, orphan])
	_check("the sampler saw a live chain at all (peak active > 0)", peak_active > 0, "peak_active=%d" % peak_active)
	# PHASE 2: the row's own shape - a link written STRAIGHT into the active list with nothing pending behind
	# it (f53bac0 -> f53b960 list 1, the route a chained activation and the 0xf072 echo both take). If an
	# orphan frame appears here, the repeat is reproduced and "clear the active counter on that path" would
	# delete exactly the entry that is re-resolving, not a live chain.
	var orphan2 := 0
	var frames2 := 0
	var idx: int = CustomDuelOps.pile_idx(d, 1, CustomDuelOps.LOC_HAND, 0)
	d.f53bac0((1 << 31) | ((5 & 0x3f) << 16) | (idx & 0xffff), 0)
	for f in 240:
		var prep2: int = d.m.u16(0xa15fce) & 1
		var exec2: int = d.m.u8(0xa15fd0) & 1
		var pending2: int = d.m.u16(0xa15fc2)
		var active2: int = d.m.u16(0xa15fc0)
		frames2 += 1
		if active2 > 0 and prep2 == 0 and exec2 == 0 and pending2 == 0:
			orphan2 += 1
			if orphan2 <= 3:
				print("  ORPHAN2 FRAME f%d prep=%d exec=%d pending=%d active=%d" % [f, prep2, exec2, pending2, active2])
		d.frame()
	print("  phase2 (link written straight into the active list): frames=%d orphan_frames=%d" % [frames2, orphan2])
	_check("phase 2 reproduced the orphan shape (the repeat row's precondition)", orphan2 > 0, "orphan_frames=%d of %d" % [orphan2, frames2])

	# PHASE 3: a chain of TWO links that both come in through the pending list - the shape where a live active
	# list of 2 has to survive frames while the prep bit is being cleared. This is the case that decides
	# whether a clear on the count == 0 path could delete a chain that is still resolving.
	var d3 := _duel(data)
	d3.start_normal([_main_deck([MAIDEN]), _main_deck([OPP_SPELL])], 0, 1234)
	d3.apply_scenario({"hands": [[OPP_SPELL], [OPP_SPELL]], "field": [[{"card": MAIDEN, "zone": 5, "c": 0}], []], "grave": [[], []], "lp": []})
	_idle(d3, BOOT)
	var i1: int = CustomDuelOps.pile_idx(d3, 1, CustomDuelOps.LOC_HAND, 0)
	var i2: int = CustomDuelOps.pile_idx(d3, 0, CustomDuelOps.LOC_HAND, 0)
	d3.f53baa0((1 << 31) | ((5 & 0x3f) << 16) | (i1 & 0xffff), 0)
	d3.f53baa0(((5 & 0x3f) << 16) | (i2 & 0xffff), 0)
	var orphan3 := 0
	var frames3 := 0
	var peak3 := 0
	var prep3 := 0
	for f in 240:
		var pr: int = d3.m.u16(0xa15fce) & 1
		var ex: int = d3.m.u8(0xa15fd0) & 1
		var pe: int = d3.m.u16(0xa15fc2)
		var ac: int = d3.m.u16(0xa15fc0)
		frames3 += 1
		if ac > peak3:
			peak3 = ac
		if pr != 0:
			prep3 += 1
		if ac > 0 and pr == 0 and ex == 0 and pe == 0:
			orphan3 += 1
			if orphan3 <= 3:
				print("  ORPHAN3 FRAME f%d prep=%d exec=%d pending=%d active=%d" % [f, pr, ex, pe, ac])
		d3.frame()
	print("  phase3 (two links through the pending list): frames=%d peak_active=%d prep_frames=%d orphan_frames=%d" % [frames3, peak3, prep3, orphan3])
	_check("phase 3 built a chain of 2 links", peak3 >= 2, "peak_active=%d" % peak3)
	_check("phase 3: a resolving 2-link chain never sits on the count==0 path", orphan3 == 0, "orphan_frames=%d of %d" % [orphan3, frames3])


	_check("no frame leaves a live active list on the count==0 early return", orphan == 0, "orphan_frames=%d of %d" % [orphan, frames])


## ARM 9 THE REPEAT ARM (the chain-link row): a link written STRAIGHT into the active list with nothing pending
## behind it is the shape that never drains - the stuck entry re-resolves, which is the panel the player filmed.
## Two claims: (a) the active list clears once and STAYS clear, so the panel appears once or not at all; (b) the
## chain still resolves, so the clear did not delete a resolution that had work to do.
func _arm_repeat_once(data: String) -> void:
	print("-- ARM 9 THE REPEAT: a link written straight into the active list must clear once, and the chain must still resolve")
	var d := _duel(data)
	d.start_normal([_main_deck([MAIDEN]), _main_deck([OPP_SPELL])], 0, 1234)
	d.apply_scenario({"hands": [[], [OPP_SPELL]], "field": [[{"card": MAIDEN, "zone": 5, "c": 0}], []], "grave": [[], []], "lp": []})
	_idle(d, BOOT)
	_turn_to(d, 1)
	var idx: int = CustomDuelOps.pile_idx(d, 1, CustomDuelOps.LOC_HAND, 0)
	var before_hand := _hand_ids(d, 1)
	var before_where := _where(d, 1, OPP_SPELL)
	d.f53bac0((1 << 31) | ((5 & 0x3f) << 16) | (idx & 0xffff), 0)
	var frames_with_active := 0
	var last_active := -1
	var peak := 0
	for f in 240:
		var active: int = d.m.u16(0xa15fc0)
		if active > peak:
			peak = active
		if active > 0:
			frames_with_active += 1
			last_active = f
		d.frame()
	print("  repeat arm: peak_active=%d frames_with_active=%d last_active_frame=%d" % [peak, frames_with_active, last_active])
	print("  repeat arm: hand before=%s after=%s | spell before=%s after=%s" % [str(before_hand), str(_hand_ids(d, 1)), before_where, _where(d, 1, OPP_SPELL)])
	_check("the stuck link was written at all (peak active > 0)", peak > 0, "peak_active=%d" % peak)
	_check("(a) the active list clears once and stays clear - the panel appears once or not at all", last_active >= 0 and last_active < 30, "frames_with_active=%d of 240, last_active_frame=%d" % [frames_with_active, last_active])
	# (b) IS ITS OWN CELL, below: a REAL activation, the door the player uses. It must resolve both before and
	# after the clear, so it is the control that says the clear did not eat a resolution that had work to do.
	print("  repeat arm 9a done: the stuck shape was written by f53bac0, not by a player door, so the hand is not expected to change here")
	var d2 := _duel(data)
	d2.start_normal([_main_deck([MAIDEN]), _main_deck([OPP_SPELL])], 0, 1234)
	d2.apply_scenario({"hands": [[], [OPP_SPELL]], "field": [[{"card": MAIDEN, "zone": 5, "c": 0}], []], "grave": [[], []], "lp": []})
	_idle(d2, BOOT)
	_turn_to(d2, 1)
	var h_before := _hand_ids(d2, 1)
	var r2: int = _activate_from_hand(d2, 1, OPP_SPELL)
	_drive_action(d2, "repeat9b")
	print("  repeat arm 9b: real activation ret=%d hand before=%s after=%s spell at %s | %s" % [r2, str(h_before), str(_hand_ids(d2, 1)), _where(d2, 1, OPP_SPELL), _counters(d2)])
	_check("(b) a REAL activation still resolves - the Spell leaves the hand", _hand_ids(d2, 1) != h_before, "before=%s after=%s" % [str(h_before), str(_hand_ids(d2, 1))])


func _arm_online(data: String) -> void:
	print("-- ARM 4 ONLINE: two engines on a loop transport; the opponent's machine activates")
	var da := _duel(data)
	var db := _duel(data)
	var ta := LoopT.new()
	var tb := LoopT.new()
	ta.is_host = true
	ta.tag = "A"
	tb.tag = "B"
	ta.peer = tb
	tb.peer = ta
	var decksa: Array[Dictionary] = [_main_deck([MAIDEN]), _main_deck([OPP_SPELL])]
	var decksb: Array[Dictionary] = [_main_deck([OPP_SPELL]), _main_deck([MAIDEN])]
	da.start_network(decksa, 0, 1234, ta)
	db.start_network(decksb, 1, 1234, tb)
	da.apply_scenario({"hands": [[], [OPP_SPELL]], "field": [[{"card": MAIDEN, "zone": 5, "c": 0}], []], "grave": [[], []], "lp": []})
	db.apply_scenario({"hands": [[OPP_SPELL], []], "field": [[], [{"card": MAIDEN, "zone": 5, "c": 0}]], "grave": [[], []], "lp": []})
	for i in BOOT:
		ta.frame_no = i
		tb.frame_no = i
		da.frame()
		db.frame()
	print("  before: A p0 maiden at %s | B p1 maiden at %s | turnA=%d turnB=%d" % [_where(da, 0, MAIDEN), _where(db, 1, MAIDEN), da.m.u8(0xa133f2) & 1, db.m.u8(0xa133f2) & 1])
	if not (_where(da, 0, MAIDEN) == "st z5 face_up=true") or not (_where(db, 1, MAIDEN) == "st z5 face_up=true"):
		unverified += 1
		print("  UNVERIFIED arm 4: the fixture did not put the Maiden face up in both views")
		return
	var ret := _activate_from_hand(db, 0, OPP_SPELL)
	print("  B armed action=%d counters B=%s A=%s" % [ret, _counters(db), _counters(da)])
	for k in 8:
		var rr: int = db.f53a400()
		print("   A4 step%d ret=%d stepbyte=%d B=%s A=%s" % [k, rr, db.m.u8(0xa1340d), _counters(db), _counters(da)])
		_idle(db, 80)
	for i in DRIVE:
		ta.frame_no = 5000 + i
		tb.frame_no = 5000 + i
		da.frame()
		db.frame()
	print("  final counters B=%s A=%s" % [_counters(db), _counters(da)])
	print("  after: A p0 maiden at %s | B p1 maiden at %s" % [_where(da, 0, MAIDEN), _where(db, 1, MAIDEN)])
	_check("online: the Maiden reaches the monster zone on the owner's engine", _in_monster_zone(da, 0, MAIDEN), "A p0 maiden at %s" % _where(da, 0, MAIDEN))
	_check("online: the peer's engine agrees", _in_monster_zone(db, 1, MAIDEN), "B p1 maiden at %s" % _where(db, 1, MAIDEN))


func _ready() -> void:
	var data := ""
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--data="):
			data = str(a).substr(7)
	if data == "":
		print("== MAIDEN PROBE UNVERIFIED: no --data=<folder>")
		get_tree().quit(2)
		return
	print("== Maiden of the Millennium Moon (2601): does an opponent's activation wake the Continuous Spell?")
	_arm_control_nocard(data)
	_arm_subject_offline(data)
	_arm_control_owner(data)
	_arm_fiend_offline(data)
	_arm_placement_continues(data)
	_arm_online_placement(data)
	_arm_orphan_watch(data)
	_arm_repeat_once(data)
	_arm_online(data)
	if unverified > 0:
		print("== MAIDEN PROBE UNVERIFIED (%d arm(s) could not be built); nothing above is a measurement" % unverified)
		get_tree().quit(2)
		return
	print("== MAIDEN PROBE %s (failed=%d)" % ["GREEN" if failed == 0 else "RED", failed])
	get_tree().quit(0 if failed == 0 else 1)
