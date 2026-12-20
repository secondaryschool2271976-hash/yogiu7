extends Node
## LIVE PROBE (2026-12-19): the REAL Joey duel scene, a REAL mouse click on the Extra Deck pile.
## The cell drove set_frame_input itself; this drives the scene the way a player does - mouse motion, press,
## release - and reads the engine's board afterwards. If the pile is never hovered as loc 12, or the press never
## reaches the adapter's tap, this prints it instead of assuming it.

var scene
var _adapter
var _engine
var _fails := 0

func _arg(n: String, d := "") -> String:
	var prefix := "--%s=" % n
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return d

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _to_window(pos: Vector2) -> Vector2:
	return get_viewport().get_final_transform() * pos

func _mouse(pos: Vector2, pressed = null) -> void:
	var vp := get_viewport()
	var at := _to_window(pos)
	if pressed == null:
		vp.warp_mouse(pos)
		var m := InputEventMouseMotion.new()
		m.position = at
		m.global_position = at
		Input.parse_input_event(m)
	else:
		var b := InputEventMouseButton.new()
		b.position = at
		b.global_position = at
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = pressed
		b.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		Input.parse_input_event(b)

func _pile(p: int, loc: int) -> Array:
	var out := []
	for i in CustomDuelOps.pile_count(_engine, p, loc):
		out.append(CustomDuelOps.raw_id(_engine, CustomDuelOps.pile_idx(_engine, p, loc, i)))
	return out

func _field(p: int) -> Array:
	var out := []
	for z in 5:
		var cid: int = CustomDuelOps.zone_id(_engine, p, z)
		if cid != 0:
			out.append("%d:%d" % [z, cid])
	return out

func _ready() -> void:
	_run.call_deferred()

func _run() -> void:
	var data := _arg("data")
	if data == "":
		print("!! NO DATA")
		get_tree().quit(2)
		return
	Paths.data_dir = data
	SaveData.load_or_create()
	var main := PackedInt32Array()
	for i in 40:
		main.append(2521)
	var side := PackedInt32Array()
	Game.card_test_scenario = {"description": "live probe", "first": 0, "hands": [[], []], "field": [[], []],
		"grave": [[], []], "lp": [], "fusion": [[], []],
		"decks": [{"main": main, "side": side, "fusion": PackedInt32Array([2554])},
			{"main": main, "side": side, "fusion": PackedInt32Array()}], "hot_seat": false}
	DuelResume.clear()
	Game.duel_mode = 0
	Game.match_duel = 1
	Game.match_results = [0, 0, 0]
	Game.match_outcome = 0
	Game.joey_demo = false
	Game.rival_deck = Game.choose_rival_deck("joey")
	Game.current_game = "joey"
	Game.goto(load("res://scenes/duel/joey_native_normal.gd").new())
	await _frames(10)
	scene = Game._screen
	if scene == null or scene._duel == null:
		print("!! scene did not open")
		get_tree().quit(2)
		return
	_adapter = scene._duel
	_engine = _adapter.engine
	for w in 12:
		await _frames(100)
		print("LIVE wait %d: extra p0=%s p1=%s hand p1=%d phase=%d turnbit=%d wait=%s finished=%s hits=%d" % [
			w, str(_pile(0, 12)), str(_pile(1, 12)), CustomDuelOps.pile_count(_engine, 1, 11),
			(_engine.m.u8(JoeyMem.TURN) >> 1) & 7, _engine.m.u8(JoeyMem.TURN) & 1,
			str(scene._waiting_for_player()), str(scene._finished), scene._hit_cards.size()])
		if scene._hit_cards.size() > 0 and not _pile(1, 12).is_empty():
			break
	var z: int = CustomDuelOps.special_summon_by_id(_engine, 1, 2588, -1, -1, true, false, 0)
	await _frames(60)
	print("LIVE board field(p1)=%s extra(p1)=%s dot=%s wait=%s phase=%d turnbit=%d" % [str(_field(1)),
		str(_pile(1, 12)), str(_adapter.extra_deck_summonable(0)), str(scene._waiting_for_player()),
		(_engine.m.u8(JoeyMem.TURN) >> 1) & 7, _engine.m.u8(JoeyMem.TURN) & 1])
	# The pile's own hit rect: registered by _redraw whether or not the art pack is present.
	var rect := Rect2()
	var found := false
	for h: Dictionary in scene._hit_cards:
		if int(h.get("loc", -1)) == 12 and int(h.get("p", -1)) == 0:
			rect = h["rect"]
			found = true
			break
	print("LIVE pile hit rect found=%s rect=%s hit_cards=%d" % [str(found), str(rect), scene._hit_cards.size()])
	if not found:
		print("!! the Extra Deck pile is not in the hit list, so no click could land on it")
		get_tree().quit(3)
		return
	var pos := rect.position + rect.size * 0.5
	_mouse(pos)
	await _frames(8)
	var hv: Dictionary = scene._hover_input()
	print("LIVE hover at pile: %s (hover_card=%s)" % [str(hv), str(scene._hover_card)])
	_mouse(pos, true)
	await _frames(4)
	_mouse(pos, false)
	await _frames(90)
	print("LIVE after the click: field(p1)=%s extra(p1)=%s grave(p1)=%s list=%s dlg=%s" % [str(_field(1)),
		str(_pile(1, 12)), str(_pile(1, 14)), str(not _adapter.list_open.is_empty()),
		str(not _adapter.dialog_open.is_empty())])
	var ok: bool = _field(1).has("0:2554") or _field(1).has("1:2554") or _field(1).has("2:2554")
	print("VERDICT live click on the Joey Extra Deck pile summons 2554: %s" % str(ok))
	get_tree().quit(0)
