extends "res://tests/duel_harness/drain_spell_effects_probe.gd"
## QUESTION: does Black Luster Ritual (669) actually PAID for, and does the Ritual Summon resolve through the
## path a player takes?
##
## WHY THIS FILE EXISTS. The duel harness cannot answer it. With answers declared (auto_answer=-1) the only
## window 669 opens is msg=207 type=9 - "Please offer the necessary monsters to match the required number of
## stars." - which has NO buttons: its answer value is not an option index, and the pump's numeric answer moves
## no card. With the port's own answer (auto_answer=0) the summon resolves and the two Level-4 Tributes stay in
## hand: a green on a cost nobody paid. The player's exit from a type-9 window is a CLICK on a board card, and
## the two call sites that make it are scenes/duel/duel_dialog_window.gd:437-449 and
## scenes/duel/normal_duel.gd:1655-1672: set_frame_input(press, 0, hover, -1) then duel.f56b290(), then
## set_frame_input(0, 0, hover, -1). This probe makes exactly those calls, so the cost is paid the way the
## window pays it and not by writing the stars by hand.
##
## TWO ARMS, one board:
##   ARM A "player": activate 669 from the hand through f570450 + f53a400 (the same writes st_native's
##     hand_activate makes), print the window it opens and what that window offers, then click the Tributes.
##   ARM B "port auto-answer": the same activation with auto_answer left at 0, which is what the harness cell
##     did before. It is the control for the false green: it must show the summon WITHOUT the cost.
##
## WHAT THIS DOES NOT MEASURE: the animation, the online arm, and any second window after the selection closes.
## RUN: xvfb-run -a <godot> --path game res://tests/duel_harness/zz_bls_cost_probe.tscn -- --data=<pack>

const RITUAL := 669
const BLS := 363
const TRIB := 82

func _board(duel) -> String:
	return "hand=%s field=%s gy=%s" % [str(_hand_ids(duel, 0)), str(_field(duel)), str(_gy_ids(duel, 0))]

func _field(duel) -> Array:
	var out: Array = []
	for z in 5:
		var id: int = CustomDuelOps.zone_id(duel, 0, z)
		if id != 0:
			out.append("%d@%d" % [id, z])
	return out

## Put a card in the opening hand the way ritual_revival_probe does: find it, then move it to LOC_HAND.
func _put_in_hand(duel, cid: int) -> bool:
	var li: Array = _locate(duel, 0, cid)
	if int(li[0]) < 0:
		return false
	if int(li[0]) == CustomDuelOps.LOC_HAND:
		return true
	return CustomDuelOps.move_pile_card(duel, 0, int(li[0]), int(li[1]), 0, CustomDuelOps.LOC_HAND) > 0

## n copies of a card, moved from wherever they are into the hand (a plain _locate finds the FIRST copy,
## so asking twice for 82 moved it once and left the second one in the deck).
func _put_in_hand_n(duel, cid: int, n: int) -> bool:
	var in_hand := 0
	for i in CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_HAND):
		var idx: int = CustomDuelOps.pile_idx(duel, 0, CustomDuelOps.LOC_HAND, i)
		if CustomDuelOps.raw_id(duel, idx) == cid:
			in_hand += 1
	while in_hand < n:
		# read the DECK directly: _locate returns the first copy wherever it is, and that is the hand one
		var found := -1
		for i in CustomDuelOps.pile_count(duel, 0, CustomDuelOps.LOC_DECK):
			var idx: int = CustomDuelOps.pile_idx(duel, 0, CustomDuelOps.LOC_DECK, i)
			if CustomDuelOps.raw_id(duel, idx) == cid:
				found = i
				break
		if found < 0:
			return false
		if CustomDuelOps.move_pile_card(duel, 0, CustomDuelOps.LOC_DECK, found, 0, CustomDuelOps.LOC_HAND) <= 0:
			return false
		in_hand += 1
	return true

func _arm_board(data: String):
	var d = _duel(data, [RITUAL, BLS, TRIB, TRIB])
	if not _put_in_hand_n(d, RITUAL, 1) or not _put_in_hand_n(d, BLS, 1) or not _put_in_hand_n(d, TRIB, 2):
		_unverified("could not put the four cards in the hand")
	d.run_until_idle(SETTLE)
	return d

func _window(duel, tag: String) -> Dictionary:
	if duel.dialog_open.is_empty():
		print("  %s: NO WINDOW OPEN" % tag)
		return {}
	var d: Dictionary = duel.dialog_open
	print("  %s type=%d msg=%d buttons=%d stars_left=%d default=%s level=%s" % [
		tag, int(d.get("type", -1)), int(d.get("msg", -1)), int(d.get("buttons", 0)),
		duel.m.u8(0xa15fe1), str(d.get("default", "-")), str(d.get("level", "-"))])
	print("  %s offered: subs=%s | the cards a click can offer: hand=%s field=%s" % [
		tag, str(d.get("subs", [])), str(_hand_ids(duel, 0)), str(_field(duel))])
	return d

## The player's exit from a type-9 window: hover the card, press, let f56b290 consume the pick.
func _click_tribute(duel, loc: int, index: int, label: String) -> int:
	var hover := {"p": 0, "loc": loc, "i": index, "card": duel.f5419b0(0, loc, index)}
	var stars_before: int = duel.m.u8(0xa15fe1)
	var complete := 0
	var presses := 0
	for _k in 40:
		duel.set_frame_input(0x200, 0, hover, -1)
		complete = duel.f56b290()
		presses += 1
		duel.set_frame_input(0, 0, hover, -1)
		if complete != 0:
			break
	print("  CLICK %s (loc=%d i=%d card=%d): %d press(es) of f56b290, complete=%d, stars %d -> %d | %s" % [
		label, loc, index, int(hover["card"]), presses, complete, stars_before, duel.m.u8(0xa15fe1), _board(duel)])
	if complete != 0 and not duel.dialog_open.is_empty():
		# THE WINDOW'S OWN EXIT (scenes/duel/duel_dialog_window.gd:446-448): when f56b290 returns non-zero the
		# real window calls _request_answer(0), which closes the dialog with 0. Without this the selection is
		# consumed and the window sits open on 0 stars for ever.
		print("  WINDOW CLOSE 0 (the real window's _request_answer(0)) after complete=%d" % complete)
		duel.answer_dialog(0)
		print("  AFTER CLOSE %s" % _board(duel))
	return complete

func _activate(duel, auto: int, stop_on_window: bool) -> int:
	duel.auto_answer = auto
	var hi: int = CustomDuelOps.find_pile_index_by_id(duel, 0, CustomDuelOps.LOC_HAND, RITUAL)
	if hi < 0:
		_unverified("669 is not in the hand")
		return -1
	var xi: int = CustomDuelOps.pile_idx(duel, 0, CustomDuelOps.LOC_HAND, hi)
	# THE PHASE BYTE FIRST: st_native's hand_activate writes it before f570450, and the mask reads the phase.
	duel.m.set_u8(0xa133f2, (duel.m.u8(0xa133f2) & ~0xe) | (2 << 1))
	var mask: int = duel.f570450(0, hi, xi)
	print("  HAND MENU 669 mask=0x%x activate_bit=%s auto_answer=%d" % [mask, str((mask & 8) != 0), auto])
	if (mask & 8) == 0:
		_unverified("the engine does not offer Activate for 669 on this board")
		return -1
	duel.m.set_u32(0xa13408, (duel.m.u32(0xa13408) & ~0x3c) | (3 << 2))
	duel.m.set_u8(0xa1340f, (11 << 1) | 0)
	duel.m.set_u8(0xa13410, hi)
	duel.m.set_u16(0xa13404, xi)
	duel.m.set_u8(0xa1340d, 0)
	var ret: int = duel.f53a400()
	# THE HANDLER IS RE-ENTRANT, ONE STEP PER FRAME - the same drive st_native's hand_activate makes
	# (duel_harness.gd:13944-13950). One call returns 0 and nothing has happened yet.
	var step_before: int = duel.m.u8(0xa1340d)
	var guard := 0
	while step_before < 2 and guard < 24:
		duel.run_until_idle(300)
		duel.frame()
		step_before = duel.m.u8(0xa1340d)
		ret = duel.f53a400()
		guard += 1
		if stop_on_window and not duel.dialog_open.is_empty():
			break
	print("  CACT action=3 ret=%d reenters=%d step=%d window_open=%s | %s" % [
		ret, guard, step_before, str(not duel.dialog_open.is_empty()), _board(duel)])
	return ret

func _arm_player(data: String) -> void:
	print("== ARM A player clicks (auto_answer=-1)")
	var d = _arm_board(data)
	print("  BEFORE %s" % _board(d))
	_activate(d, -1, true)
	d.run_until_idle(SETTLE)
	var w1 := _window(d, "WINDOW 1")
	if w1.is_empty() or int(w1.get("type", -1)) != 9:
		_unverified("arm A: the activation did not open a type-9 window")
		return
	# Two Level-4 Tributes from the hand, one click each - the same two clicks a player makes.
	var slots: Array = []
	for i in CustomDuelOps.pile_count(d, 0, CustomDuelOps.LOC_HAND):
		var idx: int = CustomDuelOps.pile_idx(d, 0, CustomDuelOps.LOC_HAND, i)
		if CustomDuelOps.raw_id(d, idx) == TRIB:
			slots.append(i)
	print("  hand slots holding %d: %s" % [TRIB, str(slots)])
	var complete := 0
	var clicks := 0
	while not d.dialog_open.is_empty() and clicks < 4:
		var dlg: Dictionary = d.dialog_open
		if int(dlg.get("type", -1)) != 9:
			break
		# re-find a Tribute slot every click: the hand shifts as each one leaves
		var slot := -1
		for i in CustomDuelOps.pile_count(d, 0, CustomDuelOps.LOC_HAND):
			var idx2: int = CustomDuelOps.pile_idx(d, 0, CustomDuelOps.LOC_HAND, i)
			if CustomDuelOps.raw_id(d, idx2) == TRIB:
				slot = i
				break
		if slot < 0:
			break
		complete = _click_tribute(d, 11, slot, "click %d" % (clicks + 1))
		clicks += 1
		d.run_until_idle(SETTLE)
	print("  after %d click(s): window_open=%s complete=%d stars=%d | %s" % [
		clicks, str(not d.dialog_open.is_empty()), complete, d.m.u8(0xa15fe1), _board(d)])
	# WINDOW 2 AND ANYTHING AFTER IT. Dialog 2 is NOT a cost choice: on this board it is type=6 msg=247
	# "Select display position of card." (pack common/db/dlg_eng.json[247]) with 2 buttons. Each window is printed
	# with what it offers BEFORE it is answered.
	var answered := 0
	while not d.dialog_open.is_empty() and answered < 3:
		var dlg2 := _window(d, "WINDOW %d" % (answered + 2))
		if dlg2.is_empty():
			break
		var dtype := int(dlg2.get("type", -1))
		var dmsg := int(dlg2.get("msg", -1))
		var ans := 0
		if dtype == 9:
			# a re-opened cost window: complete it the same way, with a click and the window's own close
			var slot2 := -1
			for i in CustomDuelOps.pile_count(d, 0, CustomDuelOps.LOC_HAND):
				var idx3: int = CustomDuelOps.pile_idx(d, 0, CustomDuelOps.LOC_HAND, i)
				if CustomDuelOps.raw_id(d, idx3) == TRIB:
					slot2 = i
					break
			if slot2 < 0:
				break
			_click_tribute(d, 11, slot2, "click in window %d" % (answered + 2))
		else:
			print("  ANSWER window %d with %d (of %d button(s))" % [answered + 2, ans, int(dlg2.get("buttons", 0))])
			d.answer_dialog(ans)
		answered += 1
		d.run_until_idle(SETTLE)
	d.run_until_idle(SETTLE)
	for _f in 240:
		d.frame()
	print("  AFTER %s" % _board(d))
	var gy := _gy_ids(d, 0)
	var field := _field(d)
	var tributed: int = 0
	for id in gy:
		if int(id) == TRIB:
			tributed += 1
	var summoned: bool = false
	for e in field:
		if str(e).begins_with("%d@" % BLS):
			summoned = true
	print("  CLAIM player: tributes_in_gy=%d of 2, bls_on_field=%s, ritual_in_gy=%s, stars=%d" % [
		tributed, str(summoned), str(gy.has(RITUAL)), d.m.u8(0xa15fe1)])
	if tributed != 2 or not summoned or not gy.has(RITUAL):
		failed += 1

func _arm_auto(data: String) -> void:
	print("== ARM B port auto-answer (auto_answer=0) - the shape the harness cell read as green")
	var d = _arm_board(data)
	print("  BEFORE %s" % _board(d))
	_activate(d, 0, false)
	d.run_until_idle(SETTLE)
	for _f in 240:
		d.frame()
	print("  AFTER %s" % _board(d))
	var gy := _gy_ids(d, 0)
	var field := _field(d)
	var tributed: int = 0
	for id in gy:
		if int(id) == TRIB:
			tributed += 1
	var summoned: bool = false
	for e in field:
		if str(e).begins_with("%d@" % BLS):
			summoned = true
	print("  CLAIM port: tributes_in_gy=%d of 2, bls_on_field=%s, ritual_in_gy=%s, stars=%d" % [
		tributed, str(summoned), str(gy.has(RITUAL)), d.m.u8(0xa15fe1)])
	# This arm is the CONTROL: on the port's own answer the cost must show as unpaid if the summon resolved
	# without it. It is not asserted as a pass - it is printed, and its numbers are the contrast.
	print("  CONTROL port paid=%s summoned=%s (a summon with paid=false is the free ritual)" % [
		str(tributed == 2), str(summoned)])

func _arm_offer(data: String) -> void:
	# CONTROL: the same activation on a board that CANNOT pay 8 Levels (one Level-4 Tribute). If the engine
	# offers Activate here, the cost is not load-bearing at the offer and arm A's payment proves nothing.
	print("== ARM C control: 669 + 363 + ONE Level-4 Tribute (cannot pay 8)")
	var d = _duel(data, [RITUAL, BLS, TRIB])
	if not _put_in_hand_n(d, RITUAL, 1) or not _put_in_hand_n(d, BLS, 1) or not _put_in_hand_n(d, TRIB, 1):
		_unverified("arm C: could not build the board")
		return
	d.run_until_idle(SETTLE)
	print("  BEFORE %s" % _board(d))
	var hi: int = CustomDuelOps.find_pile_index_by_id(d, 0, CustomDuelOps.LOC_HAND, RITUAL)
	var xi: int = CustomDuelOps.pile_idx(d, 0, CustomDuelOps.LOC_HAND, hi)
	d.m.set_u8(0xa133f2, (d.m.u8(0xa133f2) & ~0xe) | (2 << 1))
	var mask: int = d.f570450(0, hi, xi)
	print("  HAND MENU 669 mask=0x%x activate_bit=%s -> %s" % [mask, str((mask & 8) != 0), ("OFFERED" if (mask & 8) != 0 else "NOT OFFERED")])
	if (mask & 8) != 0:
		print("  !! CONTROL FAILED: the engine offers Activate for a Ritual whose cost this board cannot pay")
		failed += 1

func _ready() -> void:
	var data := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--data="):
			data = arg.substr(7)
	if data.is_empty():
		_unverified("need --data=<pack>")
	else:
		_arm_player(data)
		_arm_auto(data)
		_arm_offer(data)
	print("RESULT failures=%d unverified=%s" % [failed, aborted])
	get_tree().quit(2 if aborted else (0 if failed == 0 else 1))
