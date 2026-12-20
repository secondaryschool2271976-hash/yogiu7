extends Node
## Cell: does the HAND ROW scroll by dragging on a card? The drag door's removal (mobile_pointer.gd:520)
## would be wrong if it did. A sideways drag on a hand card, on the real duel and the real pointer.

var _scene: Node
var _host: Node
var _fails := 0


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _canvas(p: Vector2) -> Vector2:
	return _host.duel_transform() * p


func _win(p: Vector2) -> Vector2:
	return get_tree().root.get_final_transform() * _canvas(p)


func _send(kind: String, at: Vector2) -> void:
	var ev: InputEvent
	if kind == "press" or kind == "release":
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.pressed = kind == "press"
		t.position = at
		ev = t
	else:
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = at
		ev = d
	Input.parse_input_event(ev)
	await _frames(3)


func _hand_card() -> Dictionary:
	for i in 12:
		var at: Vector2 = _scene._duel.card_screen_position(0, 11, i)
		var hit: Dictionary = _scene._hit_card(at)
		if not hit.is_empty() and int(hit.get("loc", -1)) == 11 and int(hit.get("id", 0)) != 0:
			return {"id": int(hit["id"]), "at": at}
	return {}


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await _frames(6)
	LauncherSettings.aspect = "balanced"
	get_tree().root.content_scale_aspect = LauncherSettings.gameplay_aspect()
	get_window().size = Vector2i(2400, 1080)
	Assets.set_language("a")
	Assets.lang = "a"
	await _frames(4)
	Game.current_game = "yugi"
	SaveData.ensure_game("yugi")
	Game.open_normal_duel("yugi")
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
	var mp = Game._mobile_pointer
	var card := {}
	for i in 600:
		await get_tree().process_frame
		var c := _hand_card()
		if c.is_empty():
			continue
		if mp._card_identity(_canvas(c["at"])) == "duel:0:11:0:%d" % int(c["id"]) and not mp._target_selection(_scene):
			card = c
			break
	if card.is_empty():
		print("REFUSED the pointer never named a hand card")
		get_tree().quit(2)
		return
	print("HAND has_own_hand_zone=%s hand=%d card=%d" % [str(mp.has_method("_own_hand_zone")), DuelCardTable.memory_hand(_scene._duel, 0).size(), int(card["id"])])
	var xs0: Array = []
	for i in 12:
		xs0.append(_scene._duel.card_screen_position(0, 11, i))
	var w := _win(card["at"])
	await _send("press", w)
	var kind := str(mp.get("_scroll_kind"))
	var node := str(mp.get("_scroll_node"))
	var scroller: Node = mp._scroll_control(_scene, mp._scene_point(w))
	var containers := 0
	for n in _scene.find_children("*", "ScrollContainer", true, false):
		if n.is_visible_in_tree() and n.get_global_rect().has_point(mp._scene_point(w)):
			containers += 1
	for k in 6:
		await _send("drag", w + Vector2(24.0 * (k + 1), 0))
	var scrolling_mid := bool(mp.get("_scrolling"))
	var pressed_mid := int(mp.get("_pressed_button"))
	var drag_mid := bool(mp.get("_duel_drag"))
	await _send("release", w + Vector2(144, 0))
	await _frames(30)
	var xs1: Array = []
	for i in 12:
		xs1.append(_scene._duel.card_screen_position(0, 11, i))
	print("SCROLL kind_at_press='%s' node=%s scroller=%s containers_under_hand=%d scrolling_mid=%s pressed_mid=%d duel_drag_mid=%s" % [kind, node, str(scroller), containers, str(scrolling_mid), pressed_mid, str(drag_mid)])
	print("SCROLL hand_positions_before=%s" % str(xs0))
	print("SCROLL hand_positions_after =%s" % str(xs1))
	print("SCROLL moved=%s hand_after=%d" % [str(xs0 != xs1), DuelCardTable.memory_hand(_scene._duel, 0).size()])
	print("== SCROLL RESULT kind='%s' moved=%s" % [kind, str(xs0 != xs1)])
	get_tree().quit(0)
