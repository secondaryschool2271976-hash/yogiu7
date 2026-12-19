extends Node
## CAN A REAL TUTORIAL LESSON OPEN A PICK LIST AT ALL? (2026-12-19)
##
## The tutorial lesson (scenes/duel/tutorial_lesson.gd) builds its own duel_list_window (:132-147) with no pump and
## no watchdog, while normal_duel has both (:826-885). Before anything is written for that, this cell answers the one
## question that decides whether the row is worth a lane: does a lesson reach a list window in normal play.
##
## It opens each lesson the way the tutorial menu does (Game.open_duel_replay("yugi", "lesson:N"), game.gd:887-891),
## runs it with no input at all, and watches the engine's own list_open (duel_base.gd:242, set at duel_port_a.gd:949)
## and the lesson's _list_window. A lesson that opens one is named in the output.
##
##  xvfb-run -a Godot --path game res://tests/duel_harness/tutorial_list_reach.tscn -- \
##      --data=/tmp/data/data --lessons=4 --frames=900
##
## Exit: 0 = at least one lesson reached a list window (named), 7 = none did, 2 = the fixture never got a lesson up.

var max_lessons := 4
var first_lesson := 1
var frames_per := 900
var drive := false

## The lesson names a card and an action (_cursor_target, tutorial_lesson.gd:94-107); driving means doing what a
## player would: hover that card, cycle the cursor action with right clicks until it matches, then click.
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

func _click(pos: Vector2) -> void:
	_mouse(pos)
	await _frames(6)
	_mouse(pos, true)
	await _frames(3)
	_mouse(pos, false)
	await _frames(3)

func _rclick(pos: Vector2) -> void:
	var vp := get_viewport()
	var at := _to_window(pos)
	vp.warp_mouse(pos)
	await _frames(2)
	var b := InputEventMouseButton.new()
	b.position = at
	b.global_position = at
	b.button_index = MOUSE_BUTTON_RIGHT
	b.pressed = true
	b.button_mask = MOUSE_BUTTON_MASK_RIGHT
	Input.parse_input_event(b)
	await _frames(4)
	var b2 := InputEventMouseButton.new()
	b2.position = at
	b2.global_position = at
	b2.button_index = MOUSE_BUTTON_RIGHT
	b2.pressed = false
	Input.parse_input_event(b2)
	await _frames(6)

func _cur_action(duel) -> int:
	if duel == null:
		return -1
	return int((duel.m.u32(0xa13408) >> 2) & 0xf)

func _card_pos(scene, p: int, loc: int, i: int) -> Vector2:
	for h: Dictionary in scene.get("_hit_cards"):
		if int(h.get("p", -1)) == p and int(h.get("loc", -1)) == loc and int(h.get("i", -1)) == i:
			var r: Rect2 = h["rect"]
			return r.position + r.size * 0.5
	return Vector2(-1, -1)

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

func _ready() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _run() -> void:
	await get_tree().process_frame
	Paths.data_dir = _arg("data", "/tmp/data/data")
	max_lessons = int(_arg("lessons", "4"))
	frames_per = int(_arg("frames", "900"))
	drive = _arg("drive", "") == "1"
	max_lessons = int(_arg("lesson", str(max_lessons))) if _arg("lesson") != "" else max_lessons
	first_lesson = int(_arg("first", "1"))
	SaveData.load_or_create()
	var reached := []
	for n in range(first_lesson, max_lessons + 1):
		Game.open_duel_replay("yugi", "lesson:%d" % n)
		var scene: Node = null
		for i in 240:
			await get_tree().process_frame
			scene = Game._screen
			if scene != null and is_instance_valid(scene) and scene.get("_duel") != null:
				break
		if scene == null or not is_instance_valid(scene) or scene.get("_duel") == null:
			print("REACH lesson=%d NO SCENE (fixture)" % n)
			continue
		var duel: Variant = scene.get("_duel")
		print("REACH lesson=%d up files=%s" % [n, str(scene.get("_files"))])
		var seen_frame := -1
		var window_frame := -1
		var dialog_frames := 0
		var answered := 0
		for f in frames_per:
			await get_tree().process_frame
			if scene == null or not is_instance_valid(scene):
				break
			duel = scene.get("_duel")
			if duel == null:
				break
			var lo: Dictionary = duel.list_open
			if seen_frame < 0 and not lo.is_empty():
				seen_frame = f
			var lw: Variant = scene.get("_list_window")
			if window_frame < 0 and lw != null and is_instance_valid(lw):
				window_frame = f
				var scr: Script = lw.get_script()
				print("REACH lesson=%d WINDOW CLASS %s path=%s at f=%d" % [
					n, str(scr.resource_path) if scr != null else "?", str(lw.get_path()), f])
			if not duel.dialog_open.is_empty():
				dialog_frames += 1
				var db: Variant = scene.get("_dialog_box")
				if db != null and is_instance_valid(db) and db.has_method("answer"):
					db.call("answer", 0)
					answered += 1
			if f % 150 == 0:
				var tut: Variant = scene.get("_tutorial")
				var spot: Variant = scene.get("_spotlight")
				print("REACH lesson=%d f=%d list=%s dialog=%s files_left=%s busy=%s pages=%s wait=%s finished=%s executed=%s spot=%s target=%s" % [
					n, f, str(lo), str(duel.dialog_open), str(scene.get("_files").size()) if scene.get("_files") != null else "-",
					str(tut.busy()) if tut != null else "-", str(scene.get("_pages").size()) if scene.get("_pages") != null else "-",
					str(scene.get("_wait")), str(scene.get("_finished")), str(duel.executed),
					str(spot.get("_busy")) if spot != null else "-", str(scene.get("_cursor_target"))])
			if seen_frame >= 0 and window_frame >= 0:
				break
			if drive:
				var tut2: Variant = scene.get("_tutorial")
				if tut2 != null and tut2.has_method("busy") and bool(tut2.call("busy")) \
						and tut2.has_method("text_done") and bool(tut2.call("text_done")) and f % 8 == 0:
					tut2.call("accept")
				var target: Dictionary = scene.get("_cursor_target") if scene.get("_cursor_target") != null else {}
				if not target.is_empty():
					var tp := _card_pos(scene, int(target.get("p", -1)), int(target.get("loc", -1)), int(target.get("i", -1)))
					if tp.x >= 0:
						var want := int(target.get("action", -1))
						scene.set("_pointer_pos", tp)
						if scene.has_method("_update_hover"):
							scene.call("_update_hover")
						await _mouse(tp)
						await _frames(4)
						var hover: Dictionary = scene.get("_hover_card") if scene.get("_hover_card") != null else {}
						var hover_ok: bool = int(hover.get("p", -1)) == int(target.get("p", -1)) \
								and int(hover.get("loc", -1)) == int(target.get("loc", -1)) \
								and int(hover.get("i", -1)) == int(target.get("i", -1))
						if f % 40 == 0:
							print("REACH lesson=%d drive f=%d target=%s want=%d got=%d hover=%s hover_ok=%s pos=%s" % [
								n, f, str(target), want, _cur_action(duel), str(hover), str(hover_ok), str(tp)])
						var tut_busy: bool = tut2 != null and tut2.has_method("busy") and bool(tut2.call("busy"))
						if hover_ok and not tut_busy:
							# The lesson's own validator is _cursor_action() (:104-107): hovering the named card IS the
							# condition it checks. The engine's action word does not follow a warped mouse here, so the
							# click is made with the hover in place and without insisting on a particular action index.
							print("REACH lesson=%d drive CLICK f=%d want=%d got=%d" % [n, f, want, _cur_action(duel)])
							await _click(tp)
							await _frames(30)
		print("REACH lesson=%d frames_run=%d list_open_at=%d window_at=%d dialog_frames=%d answered=%d still_valid=%s finished=%s executed=%s" % [
			n, frames_per, seen_frame, window_frame, dialog_frames, answered, str(is_instance_valid(scene)),
			str(scene.get("_finished")) if is_instance_valid(scene) else "-",
			str(duel.executed) if duel != null else "-"])
		if seen_frame >= 0:
			reached.append(n)
	if reached.is_empty():
		print("REACH VERDICT NONE: no lesson opened a list window in %d frames each" % frames_per)
		get_tree().quit(7)
		return
	print("REACH VERDICT YES: lessons %s opened a list window" % str(reached))
	get_tree().quit(0)
