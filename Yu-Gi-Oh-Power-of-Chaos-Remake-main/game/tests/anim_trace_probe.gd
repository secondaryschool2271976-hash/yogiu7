extends Node
## Animation trace probe: the REAL duel scene, one line per frame, so "two card animations running
## together" is a logged frame instead of an impression. Dev tool only (tests/ is excluded from both
## export presets).
##   xvfb-run -a godot --path game res://tests/anim_trace_probe.tscn -- --data=/tmp/data \
##       --game=yugi --frames=900 --out=/tmp/anim
## Prints a per-frame trace plus a summary of every frame where more than one card animation is live.

var _out := "/tmp/anim"
var _game := "yugi"
var _frames := 900
var _trace: Array[String] = []
var _n := 0
var _shots := 0
var scene: Node


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_run.call_deferred()


func _find_duel() -> Node:
	for c in get_tree().root.get_children():
		var s: Variant = c.get_script()
		if s != null and String(s.resource_path).ends_with("normal_duel.gd"):
			return c
	return null


func _run() -> void:
	_out = _arg("out", _out)
	_game = _arg("game", _game)
	_frames = int(_arg("frames", str(_frames)))
	DirAccess.make_dir_recursive_absolute(_out)
	Assets.lang = "e"
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	DisplayServer.window_set_size(Vector2i(800, 600))
	get_tree().root.size = Vector2i(800, 600)
	Game.open_card_effect_test({"game": _game, "first": 0, "hand_p": [int(_arg("hand", "2521"))]})
	var t0: int = Time.get_ticks_msec()
	while _find_duel() == null and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	scene = _find_duel()
	if scene == null or scene.get("_duel") == null:
		printerr("!! ANIM_TRACE no duel scene")
		get_tree().quit(1)
		return
	while _n < _frames:
		await get_tree().process_frame
		await _tick()
	_write()
	get_tree().quit(0)


## Card objects that are visibly animating right now, as "p/loc/i".
func _moving_objects(visual: Node) -> Array[String]:
	var out: Array[String] = []
	var table: Variant = visual.get("table")
	if table == null:
		return out
	for p in 2:
		for pair: Array in [["field", table.get("field")], ["hand", table.get("hand")]]:
			var rows: Array = pair[1]
			var loc_name: String = pair[0]
			var row: Array = rows[p]
			for i in row.size():
				var card: Dictionary = row[i]
				if card.get("moving", false) or card.has("counter_animation"):
					out.append("%s%d/%d/%d" % [loc_name.substr(0, 2), p, i, int(card.get("card", -1))])
	return out


func _pile_busy(visual: Node) -> int:
	var table: Variant = visual.get("table")
	if table == null:
		return 0
	var n := 0
	var piles: Array = table.get("piles")
	for p in 2:
		var row: Dictionary = piles[p]
		for loc in row.keys():
			var pile: Dictionary = row[loc]
			if pile.has("counter") and int(pile["counter"]) > 0:
				n += 1
	return n


func _tick() -> void:
	_n += 1
	var visual: Node = scene.get("_visual")
	var duel: Variant = scene.get("_duel")
	if visual == null or duel == null:
		return
	var active: Dictionary = visual.get("active")
	var pending: Array = visual.get("pending")
	var overlays: Array = visual.get("overlays")
	var moving := _moving_objects(visual)
	var pend_modes := []
	for e in pending:
		pend_modes.append(String(e.get("mode", e.get("kind", "?"))))
	var line := "f=%d active=%s/%d/%d pending=%d%s overlays=%d moving=%d%s piles=%d battle=%d busy=%s motion=%s run=%s" % [
		_n, String(active.get("mode", active.get("kind", "-"))), int(active.get("frame", -1)), int(active.get("frames", -1)),
		pending.size(), ("" if pend_modes.is_empty() else str(pend_modes)), overlays.size(),
		moving.size(), ("" if moving.is_empty() else str(moving)), _pile_busy(visual),
		int((visual.get("_battle") as Dictionary).get("state", 0)),
		str(visual.call("busy")), str(scene.call("_card_motion_busy")), str(duel.call("is_running"))]
	_trace.append(line)
	# Two or more card animations live at once: keep the frame and a picture of it.
	if moving.size() >= 2 and _shots < 6:
		_shots += 1
		await RenderingServer.frame_post_draw
		var p: String = "%s/two_at_f%d.png" % [_out, _n]
		get_viewport().get_texture().get_image().save_png(p)
		print("ANIM_TRACE shot %s :: %s" % [p, line])


func _write() -> void:
	var path: String = "%s/trace.log" % _out
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		for line in _trace:
			f.store_line(line)
		f.close()
	# Summary: every frame with 2+ moving objects, and every frame where an event is active while
	# objects move (an event drawing one card while another card's own animation runs).
	var two := 0
	var mixed := 0
	var first_two := ""
	var first_mixed := ""
	for line in _trace:
		var mov := line.find("moving=")
		var count := 0
		if mov >= 0:
			var tail: String = line.substr(mov + 7)
			count = int(tail.substr(0, tail.find(" ")))
		var is_active: bool = not line.contains("active=-/")
		if count >= 2:
			two += 1
			if first_two == "":
				first_two = line
		if count >= 1 and is_active:
			mixed += 1
			if first_mixed == "":
				first_mixed = line
	print("ANIM_TRACE frames=%d written=%s" % [_n, path])
	print("ANIM_TRACE frames_with_2plus_moving=%d first=%s" % [two, first_two])
	print("ANIM_TRACE frames_active_event_plus_moving=%d first=%s" % [mixed, first_mixed])
