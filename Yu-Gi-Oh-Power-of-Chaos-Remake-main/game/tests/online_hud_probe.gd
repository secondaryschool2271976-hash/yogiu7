extends Node
## Online HUD probe: the REAL duel scene, the REAL LP display, the REAL online timer HUD.
## It forces the online HUD on (the same builder the online path calls), sets the turn clock and
## both LP values, prints the rects the game draws with the values the game acts on, and saves a
## screenshot. Dev tool only: tests/ is excluded from both export presets.
##   xvfb-run -a godot --path game res://tests/online_hud_probe.tscn -- --data=/tmp/data \
##       --game=yugi --scenario=route_poly_hand --lp=8000 --secs=9 --out=/tmp/hud
const DuelMem := preload("res://duel/core/duel_mem.gd")

var _out := "/tmp/hud"
var _game := "yugi"
var _lp := 8000
var _secs := 9.0
var _tag := ""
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
	_lp = int(_arg("lp", str(_lp)))
	_secs = float(_arg("secs", str(_secs)))
	_tag = _arg("tag", "%s_lp%d_s%d" % [_game, _lp, int(_secs)])
	DirAccess.make_dir_recursive_absolute(_out)
	Assets.lang = "e"
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	DisplayServer.window_set_size(Vector2i(800, 600))
	get_tree().root.size = Vector2i(800, 600)
	# The card-effect test route reaches normal_duel for every game id (Joey included), which
	# open_normal_duel does not: for Joey it goes to the native Joey scene, which has no online HUD.
	Game.open_card_effect_test({"game": _game, "first": 0})
	# Wait for the duel scene to exist and to finish its start banner.
	var t0: int = Time.get_ticks_msec()
	while _find_duel() == null and Time.get_ticks_msec() - t0 < 20000:
		await get_tree().process_frame
	scene = _find_duel()
	if scene == null:
		printerr("!! HUD_PROBE no duel scene")
		get_tree().quit(1)
		return
	var duel: Variant = scene.get("_duel")
	if duel == null:
		printerr("!! HUD_PROBE no duel (data pack missing?)")
		get_tree().quit(2)
		return
	# Let the opening banner and janken finish so the shot is the board.
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 6000:
		await get_tree().process_frame
	await _force_and_shoot()
	get_tree().quit(0)


func _force_and_shoot() -> void:
	var duel: Variant = scene.get("_duel")
	# The values the game acts on.
	duel.m.set_u16(DuelMem.pl(0), _lp)
	duel.m.set_u16(DuelMem.pl(1), _lp)
	# The online HUD, built by the same function the online path calls.
	scene.set("_online_timer_enabled", true)
	scene.call("_setup_online_timer_hud")
	scene.set("_online_turn_owner", 0)
	scene.set("_online_timer_paused", false)
	scene.set("_online_turn_left", _secs)
	scene.set("_online_opp_left", _secs)
	# The frame loop re-reads the clock from the timer object, so the clock has to be set there too.
	var timer: Variant = scene.get("_online_timer")
	if timer != null:
		timer.turn_owner = 0
		timer.turn_left = _secs
		timer.opponent_turn_left = _secs
		timer.paused = false
	scene.call("_refresh_online_timer_hud")
	# The LP object draws what the frame loop feeds it.
	var life: Node = scene.get("_life")
	if life != null:
		life.call("step", [_lp, _lp])
		life.call("queue_redraw")
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path: String = "%s/%s.png" % [_out, _tag]
	get_viewport().get_texture().get_image().save_png(path)
	_report(duel, life, path)


func _lp_rect(life: Node, p: int, value: int) -> Rect2:
	var digits: Texture2D = life.get("_digits")
	if digits == null:
		return Rect2()
	var glyph: int = digits.get_width() / 10
	var h: int = digits.get_height()
	var right: int = 222
	var top: int = [563, 26][p]
	if String(life.get("_game")) in ["kaiba", "joey"]:
		var pos: Array = life.get("_pos")
		if pos.is_empty():
			return Rect2()
		var coords: PackedInt32Array = pos[0]
		right = coords[0]
		top = coords[2] if p == 0 else coords[1]
	var n: int = str(maxi(value, 0)).length()
	return Rect2(right - n * glyph, top, n * glyph, h)


func _report(duel: Variant, life: Node, path: String) -> void:
	var panel: Control = scene.get("_online_timer_panel")
	var lbl: Label = scene.get("_online_timer_label")
	var ver: Label = scene.get_node_or_null("BuildVersionLabel")
	print("HUD_PROBE tag=%s shot=%s" % [_tag, path])
	print("HUD_PROBE engine_lp p0=%d p1=%d" % [duel.m.u16(DuelMem.pl(0)), duel.m.u16(DuelMem.pl(1))])
	if life != null:
		print("HUD_PROBE drawn_lp=%s" % str(life.get("_lp")))
	var prect: Rect2 = Rect2()
	if panel != null:
		prect = Rect2(panel.global_position, panel.size)
		print("HUD_PROBE timer_text=%s timer_rect=(%d,%d,%d,%d) who=%s" % [
			lbl.text if lbl != null else "?", prect.position.x, prect.position.y, prect.size.x, prect.size.y,
			str(scene.get("_online_timer_who_label"))])
		print("HUD_PROBE timer_clock_secs=%.1f owner=%d" % [float(scene.get("_online_turn_left")), int(scene.get("_online_turn_owner"))])
	if ver != null:
		print("HUD_PROBE version_text=%s version_rect=(%d,%d,%d,%d)" % [ver.text,
			ver.global_position.x, ver.global_position.y, ver.size.x, ver.size.y])
	for p in 2:
		var r: Rect2 = _lp_rect(life, p, _lp) if life != null else Rect2()
		if r.size.x > 0.0:
			print("HUD_PROBE lp_rect p%d=(%d,%d,%d,%d) intersects_timer=%s" % [p,
				r.position.x, r.position.y, r.size.x, r.size.y, str(prect.intersects(r))])
