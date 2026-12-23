extends Node
## zz_live_duel_phantom_cell: a live duel in the REAL scene, watching for a card the duel does not have.
##
## STATUS: RUNS AND DRIVES p0's PLAYS. It boots normal_duel the way hand_tap_paths_cell does, then taps a hand
## card with a real InputEventScreenTouch and presses the row rect the SCENE computed (normal_duel._menu is
## scene-built, so the row cannot be named from engine state), answers the declare picker and the dialog box,
## and ends the phase through the scene's own _press_bits latch when a turn offers no play - without that last
## part a turn with no playable card sat there for the rest of the run and every number after it was a zero
## with no power. Report the activation count beside every zero: a zero with zero activations is not a
## negative, and that mistake cost three runs on this cell.
##
## THE PHASE PRESS IS NOT THE HARNESS'S PRESS. f576e40 (Core state 5, the human main phase) ends the phase on
## (0xa114a8 & 0x2) when the mobile controls are on and on (0xa114a8 & 0x102) when they are off. This cell
## must run with --mobile-controls=true, because that is what makes a ScreenTouch tap open the card menu, so a
## pump copied from duel_harness's turn_run - which presses 0x200 and works, because the harness runs WITHOUT
## mobile controls - is a click the engine never reads. Measured 2026-12-23: 0x200 froze at executed=29 across
## twenty pumps; 0x2 walked M1 to BP to M2. Every press bit in this cell has been checked against the code
## that reads it; none is copied from the harness.
##
## DETERMINISM: the duel seed is handed to Debug.next_duel_seed (the product's own trace hook) and the scene's
## _process is called with a fixed 1/30 s delta, which is one native tick at NativeClock.HZ. Two runs of the
## same seed then shuffle identically and agree on activations, menus, rows, answers, passes, turns and every
## reader; executed and hand_presses still drift by one op, because the presentation layer keeps animating on
## real delta and the scene skips an engine step on a frame where something is presenting. Compare reader
## counts across runs; do not compare executed or hand_presses until that is pinned too.
##
## WINDOW: --size=800x600 by default. At the 2400x1080 it used to force, software GL ran 2-3 fps and 900
## frames did not finish; at 800x600 the same box does 1100 frames in about 80 s.
##
## MEASURED 2026-12-22 (main e570b88a + this drive): yugi 1100 frames, executed 37, activations 20,
## FOREIGN 0 RIVAL 0 PHANTOM 1 (one frame, p0 zone 0, id 58) PANEL 8, every panel card in both decks;
## kaiba 1100 frames, activations 10, FOREIGN 0 RIVAL 0 PHANTOM 0 PANEL 6. Two duels, two to three turns
## each: enough to say the zones held no foreign card in those runs, not enough to close the row.
##
## COUNTER NAMES: fx_samples counts FRAMES on which an effect was present, not events - one effect held for
## sixty frames used to read as sixty activations. flash_events is the real one: an item whose identity was not
## present on the previous frame, broken out by type and seat. Report flash_events as coverage, never fx_samples.
##
## READERS, every frame:
##   FOREIGN  a zone whose engine memory holds a card that is in NEITHER deck. This is the one that would
##            explain "it stays until I restart the app": the board's self-heal compares the table against
##            memory, so it agrees and never corrects it.
##   RIVAL    p's zone holds a card that only the other player's deck has.
##   PHANTOM  the board draws a card in a zone whose memory is empty.
##   PANEL    every card the detail panel holds, whenever it holds anything, with whether each deck has it
##            ("the panel never cleared" and "the panel shows a foreign card" are two different defects).
##   FLASH    every card_effect presented, with whether its card is at the named location.
##
## RUN (needs a display: the scene boots a real window and reads touch events)
##   xvfb-run -a <godot> --path game res://tests/zz_live_duel_phantom_cell.tscn -- --data=/tmp/repo --frames=1800

var data_dir := "/tmp/repo"
var game := "yugi"
var max_frames := 1800

var _scene: Node
var _host: Node
var _foreign := {}
var _rival := {}
var _phantom_first := {}
var _phantom_frames := {}
var _phantom_cur := {}
var _panel_held := {}
var _flashes := 0
var _flash_events := 0
var _flash_seen := {}
var _flash_by_type := {}
var _flash_by_seat := {}
var _zone_prev := {}
var _field_left := 0
var _field_reentry := 0
var _flash_bad_place := 0
var _frames_run := 0
var _last_panel := -1
var _deck_ids := [{}, {}]
var _presses := 0
var _menus := 0
var _menu_seen := false
var _no_pump_until := 0
var _last_press := -999
var _hovered := -1
var _dlg_seen := ""
var _rows := 0
var _answers := 0
var _hand_i := 0
var _drive_clock := 0
var _passes := 0
var _panel_now := -1
var _panel_from := 0
var _panel_exec0 := 0
var _dwells: Array = []
var _wait_ticks := 0
var _max_turn := 0
var _orphan_frames := 0
var _orphan_first := {}
var _orphan_cur := 0
var _field_orphan := {}
var _field_last := {}
var _field_exec0 := {}
var _field_cur := {}


func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k): return a.trim_prefix("--%s=" % k)
	return d


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	data_dir = _arg("data", data_dir)
	game = _arg("game", game)
	max_frames = int(_arg("frames", str(max_frames)))
	await _frames(6)
	LauncherSettings.aspect = "balanced"
	get_tree().root.content_scale_aspect = LauncherSettings.gameplay_aspect()
	var win := _arg("size", "800x600")
	var wh: PackedStringArray = win.split("x")
	get_window().size = Vector2i(int(wh[0]), int(wh[1]))
	print("WINDOW %s" % str(get_window().size))
	Assets.set_language("a")
	Assets.lang = "a"
	await _frames(4)
	Game.current_game = game
	SaveData.ensure_game(game)
	# DETERMINISM. The duel's seed comes from Debug.next_duel_seed(), which only answers during a --ui-replay
	# trace and otherwise returns -1, and normal_duel then falls back to the system clock - so two runs of this
	# cell shuffled differently, pressed different cards and produced counts that could not be compared. Handing
	# the debug hook one seed is the product's own path (it is how a trace pins a duel), not a reach into engine
	# memory after the fact: the shuffle and every coin flip downstream of it come from duel.rng.
	var seed_value: int = int(_arg("seed", "12345"))
	Debug._duel_seeds.clear()
	Debug._duel_seeds.append(seed_value)
	print("SEED %d" % seed_value)
	Game.open_normal_duel(game)
	for i in 400:
		await get_tree().process_frame
		var scr := Game._screen
		if scr != null and scr.get("_duel") != null and not scr.get("_finished"):
			_scene = scr
			break
	if _scene == null:
		print("REFUSED no duel")
		get_tree().quit(2)
		return
	_host = Game._screen_host
	await _frames(60)
	if is_instance_valid(PatchBoot) and PatchBoot.patch_notice_visible():
		PatchBoot._dialog.visible = false
	var duel: Duel = _scene._duel
	# A FIXED CLOCK. The scene steps the engine from _engine_clock, fed by NativeClock.ticks(real delta), so two
	# runs of the same seed still executed a different number of ops (57 against 53 with identical decks). The
	# scene's own _process is turned off and called here with a fixed 1/30 s delta, which is exactly one native
	# tick at NativeClock.HZ, so one cell frame is one engine step. NativeClock itself is untouched.
	_scene.set_process(false)
	_read_decks(duel)
	print("BOOT hand0=%d hand1=%d" % [int(duel.m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N)), int(duel.m.u8(DuelMem.pl(1) + DuelMem.P_HAND_N))])
	# A fingerprint of what the seed actually produced, so two runs can be compared by their starting state and
	# not only by their end counts: the top eight of each deck and the hand, in engine order.
	for p in 2:
		var base: int = DuelMem.pl(p)
		var dt := ""
		for i in mini(8, int(duel.m.u8(base + DuelMem.P_DECK_N))):
			dt += "%d " % int(duel.cards.id_of(duel.m.u16(base + DuelMem.P_DECK + i * 4) & 0xfff))
		var hd := ""
		for i in mini(8, int(duel.m.u8(base + DuelMem.P_HAND_N))):
			hd += "%d " % int(duel.cards.id_of(duel.m.u16(base + DuelMem.P_HAND + i * 4) & 0xfff))
		print("FINGER p%d deck=[%s] hand=[%s]" % [p, dt.strip_edges(), hd.strip_edges()])
	for f in max_frames:
		await get_tree().process_frame
		_frames_run = f + 1
		_scene._process(1.0 / 30.0)
		# MEASURED AND REVERTED: driving the pointer and the dialog window on the same fixed tick as the scene
		# made it WORSE, not better - menus 1 to 0, answers 3 to 1, passes 3 to 1 - because the pointer's own
		# _process is not the thing that varies. The scene's clock is the lever; leave these on the tree's.
		_watch(duel, f + 1)
		_max_turn = maxi(_max_turn, int(duel.m.u16(0xa133f0)))
		_drive_clock += 1
		if _drive_clock % 8 == 0:
			_drive(duel)
		if _frames_run % 200 == 0:
			var pk_h = _scene.get("_declare_picker")
			print("HEART f=%d exec=%d press=%d menu=%d row=%d act=%d panel=%d hand0=%d turn=%d dlg=%d list=%d picker=%s waiting=%s ph=%d" % [
				_frames_run, duel.executed, _presses, _menus, _rows, _flashes, _panel_held.size(),
				int(duel.m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N)), int(duel.m.u16(0xa133f0)),
				duel.dialog_open.size(), duel.list_open.size(), str(pk_h != null and is_instance_valid(pk_h)),
				str(_scene._waiting_for_player()), int(duel.m.u8(0xa16180))])
			var ci: int = int(duel.m.u8(0xa13438))
			print("CPU f=%d idx=%d target=0x%x exec=%d anim=%s objbusy=%s st=%d ph=%d turn=%d" % [
				_frames_run, ci, int(duel.m.u32(0x5aa6e8 + ci * 4)), int(duel.executed),
				str(duel.animation_request_pending()), str(duel.card_objects_busy_query.is_valid()),
				int(duel.m.u8(0xa16180)), (int(duel.m.u16(0xa133f2)) >> 1) & 7, int(duel.m.u16(0xa133f0))])
	_report(duel)
	get_tree().quit(0)


## The tap-through, the way hand_tap_paths_cell does it: a real InputEventScreenTouch at the hand card's
## screen position, then at the row rect the SCENE computed (normal_duel._menu is scene-built, so the row
## cannot be named from engine state). Prompts are answered here too, or the first one blocks every frame
## after it and the run reports zeros with no power.
func _touch(at: Vector2) -> void:
	var vp := get_viewport()
	var p := vp.get_final_transform() * at
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = true
	t.position = p
	vp.push_input(t)
	var u := InputEventScreenTouch.new()
	u.index = 0
	u.pressed = false
	u.position = p
	vp.push_input(u)


func _hand_cards() -> Array:
	var out: Array = []
	if _scene == null or not is_instance_valid(_scene):
		return out
	for c in _scene._hit_cards:
		if int(c.get("p", -1)) == 0 and int(c.get("loc", -1)) == 11 and int(c.get("id", -1)) > 0:
			out.append(c)
	out.sort_custom(func(a, b): return (a["rect"] as Rect2).position.x < (b["rect"] as Rect2).position.x)
	return out


func _drive(duel: Duel) -> void:
	if _scene == null or not is_instance_valid(_scene):
		return
	var mp = Game._mobile_pointer
	var pk = _scene.get("_declare_picker")
	if pk != null and is_instance_valid(pk):
		var cb = pk.get("_on_done")
		if cb is Callable and (cb as Callable).is_valid():
			(cb as Callable).call(0)
			_answers += 1
			print("DRIVE declare answered row 0 at f=%d" % _frames_run)
		return
	if not duel.dialog_open.is_empty():
		var db = _scene.get("_dialog_box")
		if db != null and is_instance_valid(db):
			var items: Array = db.get("_items")
			if not items.is_empty():
				# WHAT THE DIALOG IS ASKING, printed before it is answered: the engine's own record of the
				# prompt (type and literal), the window's open animation, and every item with its answer code.
				if _dlg_seen != str(duel.dialog_open.get("literal", "")):
					_dlg_seen = str(duel.dialog_open.get("literal", ""))
					var desc := ""
					for it in items:
						desc += "[kind=%s answer=%d] " % [str(it.get("kind", "")), int(it.get("answer", -1))]
					print("DIALOG f=%d type=%d t=%d items=%d a16178=%d lit=%s :: %s" % [
						_frames_run, int(duel.dialog_open.get("type", -1)), int(db.get("_t")), items.size(),
						int(duel.m.u16(0xa16178)), _dlg_seen, desc])
				# Answered through the window's own answer routine, which is what a click on the item calls
				# once its press feedback decays - not a synthesized touch at a guessed position.
				if int(db.get("_t")) == 0:
					db.call("_request_answer", int(items[0].get("answer", 0)))
					_answers += 1
			else:
				if _dlg_seen != "NOITEMS":
					_dlg_seen = "NOITEMS"
					print("DIALOG NOITEMS f=%d type=%d t=%d lit=%s" % [_frames_run,
						int(duel.dialog_open.get("type", -1)), int(db.get("_t")), str(duel.dialog_open.get("literal", ""))])
		else:
			if _dlg_seen != "NOBOX":
				_dlg_seen = "NOBOX"
				print("DIALOG NOBOX f=%d type=%d keys=%s lit=%s" % [_frames_run,
					int(duel.dialog_open.get("type", -1)), str(duel.dialog_open.keys()), str(duel.dialog_open.get("literal", ""))])
		return
	if mp != null and mp._menu.visible and not mp._actions.is_empty():
		var ri := -1
		for ai in mp._actions.size():
			if int(mp._actions[ai]) == 4:
				ri = ai
				break
		if ri < 0:
			for ai in mp._actions.size():
				if int(mp._actions[ai]) == 1:
					ri = ai
					break
		if ri < 0:
			ri = 0
		if ri < mp._choices.size() and mp._choices[ri].visible:
			_touch(mp._choices[ri].get_global_rect().get_center())
			_rows += 1
			print("DRIVE row %d act=%d at f=%d" % [ri, int(mp._actions[ri]), _frames_run])
		return
	# The pump used to be gated on _waiting_for_player(), and the duel spends most of its frames NOT in that
	# state (measured: turn=2 ph=8 waiting=false, turn=3 ph=3 waiting=false), so the cell sat and watched while
	# the scene spun and the turn never moved. It now pumps whenever the board is idle with nothing open.
	var waiting: bool = _scene._waiting_for_player()
	var idle: bool = duel.dialog_open.is_empty() and duel.list_open.is_empty() and not _scene._visual.busy()
	_wait_ticks += 1
	if not waiting and not idle:
		_wait_ticks = 0
	# _press_bits alone does NOT end a phase in the real scene: normal_duel only turns that latch into a phase
	# press while the pointer has been seen on the phase plate (_ph_seen). Measured 2026-12-22: with the latch
	# alone the duel sat on the player's turn at exec=25, turn=1, ph=5, nothing open, for 900 frames and 42
	# passes. The engine pump below is the one that works (the ui_driver's own): pause the scene, feed the phase
	# press, step the engine, resume.
	if _wait_ticks % 3 == 0 and _frames_run >= _no_pump_until and (waiting or idle):
		if _passes == 0:
			var base: int = int(duel.m.u32(0xa0faf8))
			var tbl := ""
			for hi in 12:
				tbl += "%d=0x%x " % [hi, int(duel.m.u32(base + hi * 4))]
			print("STATE TABLE ", tbl)
		# The harness's own turn_run recipe, not the alternating press this cell used: a plate click is held
		# for one frame and re-pressed every 4 frames, because f461350 reads the click only on the frame where
		# 0xa114a8 carries 0x200 and the phase handler may not be reading input yet on a substate's first frame.
		_scene.set_process(false)
		for i in 40:
			duel.set_frame_input(0x2 if (i % 4) == 0 else 0, 0, {}, 5)
			if not duel.frame():
				break
		_scene.set_process(true)
		_passes += 1
		print("PUMP n=%d f=%d st=%d net=%s ph=%d turn=%d tflag=%d exec=%d wait=%s busy=%s" % [
			_passes, _frames_run, int(duel.m.u8(0xa16180)), str((int(duel.m.u16(0xa16180)) & 0x100) != 0),
			(int(duel.m.u16(0xa133f2)) >> 1) & 7, int(duel.m.u16(0xa133f0)), int(duel.m.u16(0xa133f2)) & 1,
			int(duel.executed), str(_scene._waiting_for_player()), str(_scene._visual.busy())])
		print("PUMPX sub=%d curs=%d in=0x%x endbit=%d tflag2=0x%x dlg=%s lst=%s" % [
			int(duel.m.u8(0xa133fc)), int(duel.f571530()), int(duel.m.u32(0xa114a8)),
			int(duel.m.u32(0xa114a8)) & 0x2, int(duel.m.u16(0xa133f2)),
			str(duel.dialog_open.size()), str(duel.list_open.size())])
	if not waiting:
		return
	var cards := _hand_cards()
	if cards.is_empty():
		return
	var k: int = _hand_i % cards.size()
	var cpos: Vector2 = (cards[k]["rect"] as Rect2).get_center()
	# The engine only offers an action once the pointer NAMES the card: measured on this cell, every press with
	# cursor_action=0 and mask=0 opened nothing (it went to _prepare_card, cleared the mask and gave up after
	# 280 ms), and every press that did open a menu was made with cursor_action=1. So hover on one call, read
	# the engine, and press on the next call only if the engine now offers something.
	if _hovered != k:
		var mv := InputEventMouseMotion.new()
		mv.position = get_viewport().get_final_transform() * cpos
		get_viewport().push_input(mv)
		_hovered = k
		return
	_hovered = -1
	var offers: bool = int(duel.cursor_action) > 0 or int(duel.m.u16(0xa1340a)) != 0
	_hand_i += 1
	if not offers:
		print("HOVER f=%d card=%d id=%d offers=nothing cursor=0 mask=0" % [_frames_run, k, int(cards[k]["id"])])
		return
	if _frames_run - _last_press < 12:
		return
	_last_press = _frames_run
	_touch(cpos)
	_presses += 1
	# The pump must not step the engine while the pointer is preparing a card: _prepare_card clears the action
	# mask (0xa1340a) and then waits up to 280 ms for the engine to refill it, and a 40-frame pump inside that
	# window steps the duel past the state the mask belonged to.
	_no_pump_until = _frames_run + 8
	print("PRESS f=%d card=%d id=%d turn=%d ph=%d wait=%s busy=%s dlg=%d list=%d mask=%d cursor=%d" % [
		_frames_run, k, int(cards[k]["id"]), int(duel.m.u16(0xa133f0)), int(duel.m.u8(0xa16180)),
		str(_scene._waiting_for_player()), str(_scene._visual.busy()), duel.dialog_open.size(), duel.list_open.size(),
		int(duel.m.u16(0xa1340a)), int(duel.cursor_action)])


## The two deck lists, straight out of engine memory at boot: every row of each pile, hand included.
func _read_decks(duel: Duel) -> void:
	for p in 2:
		var base: int = DuelMem.pl(p)
		for pair: Array in [[DuelMem.P_DECK_N, DuelMem.P_DECK], [DuelMem.P_HAND_N, DuelMem.P_HAND],
				[DuelMem.P_GRAVE_N, DuelMem.P_GRAVE], [DuelMem.P_FUSION_N, DuelMem.P_FUSION],
				[DuelMem.P_BANISH_N, DuelMem.P_BANISH]]:
			var n: int = int(duel.m.u8(base + int(pair[0])))
			for i in n:
				var id: int = duel.cards.id_of(duel.m.u16(base + int(pair[1]) + i * 4) & 0xfff)
				if id > 0: _deck_ids[p][id] = true


func _name(id: int) -> String:
	var row: Dictionary = CardDB.by_id(id)
	if row.is_empty(): return "?"
	return str((row.get("names", {}) as Dictionary).get("eng", "?"))


func _watch(duel: Duel, f: int) -> void:
	# A menu that opens and closes between two _drive calls was invisible to the drive: _drive runs every 8
	# frames and _menus was never written anywhere. Sampled here, every frame, from the pointer's own popup.
	var mpp = Game._mobile_pointer
	var menu_up: bool = mpp != null and mpp.get("_menu") != null and mpp._menu.visible
	if menu_up and not _menu_seen:
		_menus += 1
		print("DRIVE menu open f=%d n=%d acts=%d" % [f, _menus, (mpp._actions as Array).size()])
	_menu_seen = menu_up
	for p in 2:
		for z in 11:
			var obj := DuelCardTable.memory_zone(duel, p, z)
			var mem: int = int(obj.get("card", -1)) if not obj.is_empty() else -1
			var key := "%d:%d" % [p, z]
			if mem > 0 and not _deck_ids[0].has(mem) and not _deck_ids[1].has(mem):
				var fk := "%d:%d:%d" % [p, z, mem]
				if not _foreign.has(fk):
					_foreign[fk] = {"first": f, "frames": 0, "name": _name(mem)}
				_foreign[fk]["frames"] = int(_foreign[fk]["frames"]) + 1
			if mem > 0 and not _deck_ids[p].has(mem) and _deck_ids[1 - p].has(mem):
				var rk := "%d:%d:%d" % [p, z, mem]
				_rival[rk] = int(_rival.get(rk, 0)) + 1
			var drawn := -1
			var loc_family: int = 0 if z < 5 else 5
			for card: Dictionary in _scene._hit_cards:
				if int(card["p"]) == p and int(card["loc"]) == loc_family and int(card["i"]) == z:
					drawn = int(card["id"])
			if mem < 0 and drawn >= 0:
				_phantom_frames[key] = int(_phantom_frames.get(key, 0)) + 1
				_phantom_cur[key] = int(_phantom_cur.get(key, 0)) + 1
				if not _phantom_first.has(key): _phantom_first[key] = {"first": f, "id": drawn}
			else:
				_phantom_cur[key] = 0
	# FIELD ORPHAN: a card DRAWN on the field whose id is in no zone of either player. This is the reader that
	# matches his words - a normal monster on the field that is not in the duel at all, still there after the duel
	# moved on. Tested against ZONES, not decks: an effect can put a card in play that no deck holds, and a card
	# in flight is legitimately in no zone for a frame or two, so only a RUN of frames is evidence.
	var in_zone := {}
	for zp in 2:
		for zz in 11:
			var oz := DuelCardTable.memory_zone(duel, zp, zz)
			var ozc: int = int(oz.get("card", 0)) if not oz.is_empty() else 0
			if ozc > 0: in_zone[ozc] = true
	# DID ANYTHING EVER LEAVE THE FIELD? A card that was in a zone on the previous frame and is in no zone now
	# went to a pile; a card that comes back after being absent was re-summoned. His shape needs a card to leave
	# and be drawn again, so a population that never removes a card cannot say anything about it.
	for gone in _zone_prev.keys():
		if not in_zone.has(int(gone)):
			_field_left += 1
	for back in in_zone.keys():
		if not _zone_prev.has(int(back)) and _field_left > 0:
			_field_reentry += 1
	_zone_prev = in_zone.duplicate()
	for card: Dictionary in _scene._hit_cards:
		var cloc: int = int(card.get("loc", -1))
		if cloc != 0 and cloc != 5:
			continue
		var cid: int = int(card.get("id", 0))
		if cid <= 0 or in_zone.has(cid):
			continue
		var fkey := "%d:%d:%d:%d" % [int(card.get("p", 0)), cloc, int(card.get("i", 0)), cid]
		var cur: int = int(_field_cur.get(fkey, 0)) + 1 if int(_field_last.get(fkey, -99)) == f - 1 else 1
		_field_cur[fkey] = cur
		_field_last[fkey] = f
		if cur == 1:
			_field_exec0[fkey] = int(duel.executed)
		var best: Dictionary = _field_orphan.get(fkey, {})
		if cur > int(best.get("run", 0)):
			_field_orphan[fkey] = {"first": f - cur + 1, "run": cur, "id": cid,
					"exec0": int(_field_exec0.get(fkey, 0)), "exec": int(duel.executed),
					"p": int(card.get("p", 0)), "loc": cloc, "i": int(card.get("i", 0))}
	var panel := int(_scene._preview_card_id)
	if panel != _panel_now:
		if _panel_now > 0:
			_dwells.append({"id": _panel_now, "from": _panel_from, "to": f, "frames": f - _panel_from,
					"exec": int(duel.executed) - _panel_exec0, "moved": int(duel.executed) != _panel_exec0})
		_panel_now = panel
		_panel_from = f
		_panel_exec0 = int(duel.executed)
	# THE NUMBER THAT MATCHES HIS REPORT: the panel holding a card while nothing is under the pointer. A panel
	# showing the card the pointer is on is the panel working; a panel showing a card with no pointer on any card
	# is the "stuck until I restart" shape. hover_card is normal_duel's own record of what the pointer names.
	var hover: Dictionary = _scene._hover_card if _scene.get("_hover_card") != null else {}
	if panel > 0 and hover.is_empty():
		_orphan_frames += 1
		_orphan_cur += 1
		if not _orphan_first.has(panel):
			_orphan_first[panel] = {"first": f, "frames": 0, "exec": int(duel.executed)}
		_orphan_first[panel]["frames"] = int(_orphan_first[panel]["frames"]) + 1
	else:
		_orphan_cur = 0
	if panel != _last_panel:
		_last_panel = panel
		if panel > 0:
			_panel_held[panel] = {"first": f, "in0": _deck_ids[0].has(panel), "in1": _deck_ids[1].has(panel), "name": _name(panel)}
	var items: Array = []
	if _scene._visual != null:
		if not _scene._visual.active.is_empty(): items.append(_scene._visual.active)
		for e in _scene._visual.pending: items.append(e)
	var seen_now := {}
	for e: Dictionary in items:
		if str(e.get("mode", "")) != "card_effect": continue
		# fx_samples counts FRAMES with an effect present, not events: one long effect held for sixty frames
		# used to read as sixty activations. The event count below is a transition count - an item whose
		# identity was not present on the previous frame - broken out by type and by seat, so a seed that ran
		# one long effect is not counted as rich coverage.
		_flashes += 1
		var h := hash(e)
		seen_now[h] = true
		if not _flash_seen.has(h):
			_flash_events += 1
			var ft := str(e.get("mode", "?"))
			_flash_by_type[ft] = int(_flash_by_type.get(ft, 0)) + 1
			var fs := str(e.get("p", e.get("seat", "?")))
			_flash_by_seat[fs] = int(_flash_by_seat.get(fs, 0)) + 1
		if not bool(e.get("at_location", true)): _flash_bad_place += 1
	_flash_seen = seen_now


func _report(duel: Duel) -> void:
	print("== frames=%d executed=%d fx_samples=%d flash_events=%d FOREIGN=%d RIVAL=%d PHANTOM=%d PANEL=%d" % [
		_frames_run, duel.executed, _flashes, _flash_events, _foreign.size(), _rival.size(), _phantom_first.size(), _panel_held.size()])
	print("== FLASH_EVENTS distinct=%d by_type=%s by_seat=%s not_at_location=%d" % [
		_flash_events, str(_flash_by_type), str(_flash_by_seat), _flash_bad_place])
	print("== drive hand_presses=%d menus=%d rows=%d answers=%d passes=%d" % [_presses, _menus, _rows, _answers, _passes])
	if _panel_now > 0:
		_dwells.append({"id": _panel_now, "from": _panel_from, "to": _frames_run, "frames": _frames_run - _panel_from,
				"exec": int(duel.executed) - _panel_exec0, "moved": int(duel.executed) != _panel_exec0})
	var sorted_dwells: Array = _dwells.duplicate()
	sorted_dwells.sort_custom(func(a, b): return int(a["frames"]) > int(b["frames"]))
	var max_d: int = int(sorted_dwells[0]["frames"]) if not sorted_dwells.is_empty() else 0
	var max_id: int = int(sorted_dwells[0]["id"]) if not sorted_dwells.is_empty() else -1
	var max_moved: bool = bool(sorted_dwells[0]["moved"]) if not sorted_dwells.is_empty() else false
	var end_id: int = _panel_now
	var end_frames: int = (_frames_run - _panel_from) if _panel_now > 0 else 0
	var end_exec: int = (int(duel.executed) - _panel_exec0) if _panel_now > 0 else 0
	var fo_keys: Array = _field_orphan.keys()
	fo_keys.sort_custom(func(a, b): return int(_field_orphan[a]["run"]) > int(_field_orphan[b]["run"]))
	var fo_max: int = int(_field_orphan[fo_keys[0]]["run"]) if not fo_keys.is_empty() else 0
	var c_mon_off := 0
	var c_mon_deck := 0
	var c_trap := 0
	for k in fo_keys:
		var fo: Dictionary = _field_orphan[k]
		var open_end: bool = (int(fo["first"]) + int(fo["run"]) - 1) >= _frames_run - 1
		var in0: bool = _deck_ids[0].has(int(fo["id"]))
		var in1: bool = _deck_ids[1].has(int(fo["id"]))
		var cls := "resolving_trap"
		if int(fo["loc"]) == 0:
			cls = "MONSTER_OFFDECK_OPEN" if (not in0 and not in1 and open_end) else ("MONSTER_OFFDECK" if (not in0 and not in1) else "MONSTER_IN_DECK")
		if cls == "MONSTER_OFFDECK_OPEN": c_mon_off += 1
		elif cls == "MONSTER_IN_DECK": c_mon_deck += 1
		elif cls == "resolving_trap": c_trap += 1
		print("   field_orphan %s id=%d name=%s loc=%d deck0=%s deck1=%s run_frames=%d open_at_end=%s first=%d exec0=%d exec=%d class=%s" % [
			str(k), int(fo["id"]), _name(int(fo["id"])), int(fo["loc"]), str(in0), str(in1),
			int(fo["run"]), str(open_end), int(fo["first"]), int(fo["exec0"]), int(fo["exec"]), cls])
	print("== FIELD_EVENTS left_field=%d reentry=%d zones_now=%d" % [_field_left, _field_reentry, _zone_prev.size()])
	print("== FIELD_ORPHAN drawn_in_no_zone=%d longest_run=%d turns=%d monster_offdeck_open=%d monster_in_deck=%d resolving_trap=%d" % [
		fo_keys.size(), fo_max, _max_turn, c_mon_off, c_mon_deck, c_trap])
	print("== ORPHAN panel_held_with_no_hover_frames=%d of %d cards=%d" % [_orphan_frames, _frames_run, _orphan_first.size()])
	for k in _orphan_first.keys():
		print("   orphan id=%d name=%s first_frame=%d frames=%d exec_at_first=%d" % [int(k), _name(int(k)), int(_orphan_first[k]["first"]), int(_orphan_first[k]["frames"]), int(_orphan_first[k]["exec"])])
	print("== END open_at_end=%s id=%d name=%s held_frames=%d exec_after_last_change=%d turns=%d duel_finished=%s" % [
		str(_panel_now > 0), end_id, _name(end_id) if end_id > 0 else "?", end_frames, end_exec, _max_turn,
		str(bool(_scene.get("_finished")))])
	print("== dwell n=%d max_frames=%d id=%d name=%s moved_under_it=%s" % [
		_dwells.size(), max_d, max_id, _name(max_id) if max_id > 0 else "?", str(max_moved)])
	for i in mini(8, sorted_dwells.size()):
		var dw: Dictionary = sorted_dwells[i]
		print("   dwell id=%d name=%s from=%d to=%d frames=%d exec_during=%d moved=%s" % [
			int(dw["id"]), _name(int(dw["id"])), int(dw["from"]), int(dw["to"]), int(dw["frames"]), int(dw["exec"]), str(dw["moved"])])
	print("-- FOREIGN")
	if _foreign.is_empty(): print("   none")
	for k in _foreign.keys():
		print("   %s first_frame=%d frames=%d name=%s" % [str(k), int(_foreign[k]["first"]), int(_foreign[k]["frames"]), str(_foreign[k]["name"])])
	print("-- RIVAL")
	if _rival.is_empty(): print("   none")
	for k in _rival.keys(): print("   %s frames=%d" % [str(k), int(_rival[k])])
	print("-- PHANTOM")
	if _phantom_first.is_empty(): print("   none")
	for k in _phantom_first.keys():
		print("   %s first_frame=%d id=%d frames=%d" % [str(k), int(_phantom_first[k]["first"]), int(_phantom_first[k]["id"]), int(_phantom_frames[k])])
	print("-- PANEL held")
	if _panel_held.is_empty(): print("   none")
	for k in _panel_held.keys():
		print("   id=%d first_frame=%d name=%s in_deck0=%s in_deck1=%s" % [int(k), int(_panel_held[k]["first"]), str(_panel_held[k]["name"]), str(_panel_held[k]["in0"]), str(_panel_held[k]["in1"])])
	print("-- FLASH effect_present_samples=%d not_at_location=%d" % [_flashes, _flash_bad_place])
	print("== DONE")
