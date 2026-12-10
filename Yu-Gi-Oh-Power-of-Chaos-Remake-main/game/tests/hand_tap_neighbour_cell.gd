extends Node
## UNMEASURED HANDOVER - this cell has never been run. It was written in a box with no content pack,
## where a duel cannot boot (Paths.has_game("yugi") is false and scene._duel stays null), so it is a
## specification with code around it, not evidence. Run it where the yugi pack is present:
##
##   godot --path game res://tests/hand_tap_neighbour_cell.tscn -- --data=/path/to/data --size=720x1280
##
## It decides whether a press that drifts on a hand card is a tap, a scroll or a drag, and it watches
## EVERY hand card and EVERY field zone, because the reported defect is that the NEIGHBOUR moves.
##
##   arm 0 px:  press and release on hand card B, no movement
##              -> nothing may move: same hand ids in the same order, same field zones
##   arm 2 px:  press on B, move 2 px, release
##              -> same as 0 px: it is the tap on B
##   arm 20 px: press on B, move 20 px up, release
##              -> must NOT drag: hand and field identical to before, and no neighbour may move.
##                 This is the arm that fails today if a tap aims at the lift point.
##   arm 40 px: press on B, move 40 px up, release
##              -> must drag: B leaves the hand and no other hand card leaves it
## Exit 0 only when every arm holds.

var _scene: Node
var _pointer: Node


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	_run.call_deferred()


## Every hand card, left to right: {id, rect}. Reads the scene's own hit table, so the rects are the
## ones a finger actually hits.
func _hand() -> Array:
	var out := []
	for card: Dictionary in _scene._hit_cards:
		if int(card.get("p", -1)) == 0 and int(card.get("loc", -1)) == 11:
			out.append({"id": int(card.get("id", 0)), "rect": card["rect"]})
	out.sort_custom(func(a, b): return a["rect"].position.x < b["rect"].position.x)
	return out


## Every occupied field zone on both sides, as "p:z:id".
func _field() -> Array:
	var out := []
	for p in 2:
		for z in 11:
			var id := CustomDuelOps.zone_id(_scene._duel, p, z)
			if id != 0:
				out.append("%d:%d:%d" % [p, z, id])
	return out


func _touch(kind: String, at: Vector2) -> void:
	if kind == "press":
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.pressed = true
		t.position = at
		get_viewport().push_input(t)
	elif kind == "release":
		var t := InputEventScreenTouch.new()
		t.index = 0
		t.pressed = false
		t.position = at
		get_viewport().push_input(t)
	else:
		var d := InputEventScreenDrag.new()
		d.index = 0
		d.position = at
		d.relative = at - _last
		get_viewport().push_input(d)
	_last = at
	await get_tree().process_frame


var _last := Vector2.ZERO


## One arm: press on card index `idx`, walk `dy` pixels in ten steps, release, and report both
## snapshots so the failure names the card that moved.
func _arm(name: String, idx: int, dy: float) -> bool:
	await _frames(20)
	var before_hand := _hand()
	var before_field := _field()
	var start: Vector2 = before_hand[idx]["rect"].get_center()
	_last = start
	await _touch("press", start)
	for i in 10:
		await _touch("drag", start + Vector2(0, dy * float(i + 1) / 10.0))
	await _touch("release", start + Vector2(0, dy))
	await _frames(30)
	var after_hand := _hand()
	var after_field := _field()
	var before_ids := before_hand.map(func(c): return c["id"])
	var after_ids := after_hand.map(func(c): return c["id"])
	print("ARM %s dy=%.0f pressed=%d hand_before=%s hand_after=%s field_before=%s field_after=%s" % [
			name, dy, before_ids[idx], str(before_ids), str(after_ids), str(before_field), str(after_field)])
	if dy < 30.0:
		# Nothing may move. The NEIGHBOUR is the point of this arm: the player's complaint is that the
		# card next to the pressed one is the one that acts, so name it when it does.
		var moved := ""
		for i in mini(before_ids.size(), after_ids.size()):
			if before_ids[i] != after_ids[i]:
				moved = "neighbour %d at hand slot %d was replaced by %d" % [before_ids[i], i, after_ids[i]]
				break
		if moved == "" and before_ids.size() != after_ids.size():
			moved = "hand size %d -> %d (a card left or arrived)" % [before_ids.size(), after_ids.size()]
		if moved == "":
			for i in mini(before_hand.size(), after_hand.size()):
				var a: Rect2 = before_hand[i]["rect"]
				var b: Rect2 = after_hand[i]["rect"]
				if not a.is_equal_approx(b):
					moved = "neighbour %d moved from %s to %s" % [before_ids[i], str(a.position), str(b.position)]
					break
		if moved == "" and before_field != after_field:
			moved = "a field zone changed: %s -> %s" % [str(before_field), str(after_field)]
		var ok: bool = moved == ""
		print("ARM %s verdict=%s %s" % [name,
				"PASS (nothing moved, neighbour included)" if ok else "FAIL (a gesture that is a tap moved something: " + moved + ")", ""])
		return ok
	# A drag: the pressed card leaves the hand and no other hand card does.
	var pressed: int = before_ids[idx]
	var left := []
	for id in before_ids:
		if not after_ids.has(id):
			left.append(id)
	var ok2: bool = left == [pressed]
	var why := "PASS (the pressed card left and no neighbour did)"
	if not ok2:
		var neighbours := []
		for id in left:
			if id != pressed:
				neighbours.append(id)
		why = "FAIL (pressed %d, but the hand lost %s)" % [pressed, str(left)]
		if not neighbours.is_empty():
			why = "FAIL (neighbour %s left the hand instead of the pressed card %d)" % [str(neighbours), pressed]
	print("ARM %s verdict=%s" % [name, why])
	return ok2


func _run() -> void:
	await get_tree().process_frame
	Paths.data_dir = _arg("data")
	LauncherSettings.fast_play = true
	Game.open_card_effect_test({"game": "yugi", "hand_p": [1520, 1520, 1520], "grave_o": [81]})
	for i in 900:
		await get_tree().process_frame
		if Game._screen != null and Game._screen.get("_duel") != null and not _hand().is_empty():
			break
	_scene = Game._screen
	if _scene == null or _scene.get("_duel") == null:
		printerr("!! HAND_TAP no duel: Paths.has_game(\"yugi\")=%s data_dir=%s" % [str(Paths.has_game("yugi")), str(Paths.data_dir)])
		get_tree().quit(2)
		return
	for child in get_tree().root.get_children():
		if child.has_method("_scroll_drag"):
			_pointer = child
			break
	if _pointer == null:
		printerr("!! HAND_TAP no mobile pointer: run with --mobile-controls=true")
		get_tree().quit(3)
		return
	var hand := _hand()
	print("HAND_TAP hand=%s" % str(hand.map(func(c): return c["id"])))
	if hand.size() < 3:
		printerr("!! HAND_TAP needs three hand cards, found %d" % hand.size())
		get_tree().quit(4)
		return
	var results := []
	results.append(await _arm("tap_0px", 1, 0.0))
	results.append(await _arm("tap_2px", 1, 2.0))
	results.append(await _arm("band_20px", 1, -20.0))
	results.append(await _arm("drag_40px", 1, -40.0))
	var failed := 0
	for r in results:
		if not r:
			failed += 1
	print("HAND_TAP verdict=%s failed=%d" % ["PASS" if failed == 0 else "FAIL", failed])
	get_tree().quit(0 if failed == 0 else 1)
