extends Node
## zz_zero_list_cell: A LIST WINDOW WITH NOTHING DRAWABLE IN IT. Does it stay up, and does anything close it?
##
## THE DEFECT IT MEASURES. duel_list_window.gd computes slot_exists[i] = (row + i) < n and duel.f4073f0(row+i) != 0,
## so a slot is drawn only when its entry yields a card index. A window whose COUNT is above zero but whose ENTRIES
## all read zero therefore draws its full strip - layout, frame, title - with nothing inside, and nothing closes it.
## A window that cannot close turns a wrong card into a stuck duel: "this card does not work" becomes "I lost".
##
## HOW IT OPENS ONE WITHOUT A CARD: duel.f407580(0, 12, 0, 0) is the pile form ask_pile_card uses for the fusion
## list (tests/duel_harness/zz_zero_entry_list.json opens it the same way), and with an EMPTY Extra Deck it fills
## zero entries. Nothing here depends on a card's effect, so the cell cannot pass because a card happens to work.
##
## WHAT IT PRINTS: whether the window node exists, how many slots are drawable, whether duel.list_open is still
## set, and after how many frames it closed. The verdict line is:
##   ZERO_LIST_CELL closed_after=N still_up=true|false window=true|false drawable=0
## Before the fix: closed_after=-1 still_up=true. After: closed_after=~30 still_up=false.
##
## THE OTHER ARM IS NOT HERE: a normal list must still open, draw its rows and pick the row that was tapped. That
## is tests/cells/ctl_hand_native_list.sh, run on the same tree, and it must be unchanged by this fix.

var _scene: Node
var _game := "yugi"
var _size := "640x480"
var _hold := 300
var _frames_run := 0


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
	_game = _arg("game", _game)
	_size = _arg("size", _size)
	_hold = int(_arg("hold", str(_hold)))
	await _frames(6)
	LauncherSettings.aspect = "balanced"
	get_tree().root.content_scale_aspect = LauncherSettings.gameplay_aspect()
	var wh: PackedStringArray = _size.split("x")
	get_window().size = Vector2i(int(wh[0]), int(wh[1]))
	print("WINDOW %s" % str(get_window().size))
	Assets.set_language("a")
	Assets.lang = "a"
	await _frames(4)
	Game.current_game = _game
	SaveData.ensure_game(_game)
	Game.open_normal_duel(_game)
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
	await _frames(60)
	if is_instance_valid(PatchBoot) and PatchBoot.patch_notice_visible():
		PatchBoot._dialog.visible = false
	var duel: Duel = _scene._duel
	# EMPTY THE EXTRA DECK FIRST. The yugi deck ships one fusion card, so the pile form would fill one entry and
	# the window would be a NORMAL list - the defect needs nothing drawable. Writing the pile count to zero is what
	# the harness's own fixture does with "fusion": [[], []] before it opens the same call.
	# ---- ARM A, THE CONTROL: the SAME call with the Extra Deck intact must open a normal list, keep its one
	# drawable row, NOT close itself, and pick when a row is chosen. If this arm moves, the fix is not bounded.
	var base0: int = DuelMem.pl(0)
	print("CONTROL before: fusion_n=%d" % int(duel.m.u8(base0 + DuelMem.P_FUSION_N)))
	duel.auto_answer = -1
	duel.f407580(0, 12, 0, 0)
	await _frames(2)
	var cw = _scene.get("_list_window")
	var c_drawable := -1
	for f in 120:
		await get_tree().process_frame
		var w = _scene.get("_list_window")
		if w != null and is_instance_valid(w):
			var n2: int = 0
			for b in (w.get("slot_exists") as Array):
				if bool(b): n2 += 1
			c_drawable = n2
	print("CONTROL open=%s drawable=%d window=%s" % [str(not duel.list_open.is_empty()), c_drawable, str(cw != null and is_instance_valid(cw))])
	# The bound this arm protects: a list WITH a drawable row must not close itself. The pick is recorded, not
	# asserted: this window opens in mode 0, the view-only browser, and _pick has branches only for mode 1 and
	# 2-3, so a tap on a mode-0 row is a no-op by design - measured here as "still open after the pick", which is
	# the same thing the 22 Dec row noted. The pick arm is ctl_hand_native_list.sh (Monster Reborn, mode 1).
	var control_ok: bool = (not duel.list_open.is_empty()) and c_drawable == 1
	if control_ok and cw != null and is_instance_valid(cw):
		cw.call("_pick", 0)
		await _frames(60)
	print("CONTROL after pick attempt: open=%s exec=%d mode0_no_pick_branch=true" % [str(not duel.list_open.is_empty()), int(duel.executed)])
	if not control_ok:
		print("CONTROL FAILED: the fix is not bounded to the empty case")
		get_tree().quit(3)
		return
	# ---- ARM C, THE EDGE: the LAST drawable row is picked while the window is open, so the strip could go to
	# zero drawable rows inside a close the pick path owns. Driven by calling _pick directly (a tap cannot be
	# aimed on this box); mode 1 is the pick-and-close list, so this is the same branch a real pick takes.
	if cw != null and is_instance_valid(cw):
		cw.set("mode", 1)
		cw.call("_pick", 0)
		var c_at_pick: bool = bool(cw.get("closing"))
		var c_draw := -1
		var c_fired := false
		var c_frames := 0
		for f in 90:
			await get_tree().process_frame
			c_frames = f + 1
			if cw != null and is_instance_valid(cw):
				var n3: int = 0
				for b in (cw.get("slot_exists") as Array):
					if b == true: n3 += 1
				c_draw = n3
				if cw.get("_empty_closed") == true: c_fired = true
			if duel.list_open.is_empty():
				break
		print("EDGE_PICK closing_at_pick=%s drawable_after=%d empty_close_fired=%s frames_to_close=%d list_open=%s" % [
			str(c_at_pick), c_draw, str(c_fired), c_frames, str(duel.list_open.keys())])
	if not duel.list_open.is_empty():
		duel.list_close(0)
		duel.list_gone()
	await _frames(5)
	# ---- ARM B, THE DEFECT: nothing drawable.
	var base: int = DuelMem.pl(0)
	print("ZERO_LIST_CELL before: fusion_n=%d exec=%d" % [int(duel.m.u8(base + DuelMem.P_FUSION_N)), int(duel.executed)])
	duel.m.set_u8(base + DuelMem.P_FUSION_N, 0)
	duel.m.set_u8(DuelMem.pl(1) + DuelMem.P_FUSION_N, 0)
	duel.auto_answer = -1
	duel.f407580(0, 12, 0, 0)
	await _frames(2)
	print("OPENED list_open=%s count=%d" % [str(duel.list_open.keys()), int(duel.f4073e0())])
	var closed_after := -1
	var window_seen := false
	var drawable_max := -1
	for f in _hold:
		await get_tree().process_frame
		_frames_run = f + 1
		var w = _scene.get("_list_window")
		if w != null and is_instance_valid(w):
			window_seen = true
			var n: int = 0
			var se: Array = w.get("slot_exists")
			for b in se:
				if bool(b): n += 1
			drawable_max = maxi(drawable_max, n)
		if duel.list_open.is_empty() and closed_after < 0:
			closed_after = _frames_run
		if _frames_run % 10 == 0:
			var w3 = _scene.get("_list_window")
			print("TRACE f=%d win_id=%d t=%s closing_node=%s frames_done=%s closing_list=%s keys=%s" % [
				_frames_run, int(w3.get_instance_id()) if (w3 != null and is_instance_valid(w3)) else -1,
				str(w3.get("t")) if (w3 != null and is_instance_valid(w3)) else "-",
				str(w3.get("closing")) if (w3 != null and is_instance_valid(w3)) else "-",
				str(w3.get("_frames_done")) if (w3 != null and is_instance_valid(w3)) else "-",
				str(bool(duel.list_open.get("closing", false))), str(duel.list_open.keys())])
		if _frames_run % 50 == 0:
			var w2 = _scene.get("_list_window")
			print("HOLD f=%d open=%s closing=%s window=%s drawable=%d exec=%d" % [
				_frames_run, str(not duel.list_open.is_empty()), str(bool(duel.list_open.get("closing", false))),
				str(w2 != null and is_instance_valid(w2)), drawable_max, int(duel.executed)])
	var still_up: bool = not duel.list_open.is_empty()
	print("ZERO_LIST_CELL closed_after=%d still_up=%s window=%s drawable=%d exec=%d" % [
		closed_after, str(still_up), str(window_seen), drawable_max, int(duel.executed)])
	get_tree().quit(0 if closed_after >= 0 and not still_up else 1)
