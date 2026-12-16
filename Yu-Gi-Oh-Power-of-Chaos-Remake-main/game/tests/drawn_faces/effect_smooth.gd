extends Node
## effect_smooth: does an effect's drawing advance on every RENDERED frame, or only on native ticks?
##
##   xvfb-run -a godot --rendering-driver opengl3 --path game res://tests/drawn_faces/effect_smooth.tscn \
##       -- --data=DIR --mode=summon|set|activation|attack|battle_result --tag=before
##
## NativeClock.HZ is 30 and the effects are rebuilt from the integer frame, so on a 60 Hz display half of the rendered
## frames draw the previous picture. This counts that: for every rendered frame it takes a snapshot of what the effect
## drew (position, scale, rotation, alpha, region and frame of every sprite and polygon) and asks whether it differs from
## the previous frame. Frames whose snapshot repeats are frames that advanced nothing.
##
## It also saves the pair of consecutive frames around the first repeat, so the difference can be seen and not only
## counted: <tag>_f<k>.png and <tag>_f<k+1>.png are two frames inside ONE tick.
const VIEWER := preload("res://scenes/duel/replay_viewer.gd")
const BasicEffects = preload("res://scenes/duel/duel_basic_effects.gd")
const HZ := 30.0
var duel: Duel
var vp: SubViewport
var viewer: Node2D
var pres: Node2D
var prev := ""
var saved_a := ""
var saved_shot := false
var tag := "before"


func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k): return a.trim_prefix("--%s=" % k)
	return d


func _filler() -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in 40: out.append(1255)
	return out


## Everything that decides what the effect LOOKS like this frame, for every node it drew.
func _geo() -> String:
	var parts: Array = []
	for c in pres.get_children():
		if c is Sprite2D:
			var s: Sprite2D = c
			parts.append("S|%s|%s|%s|%.3f|%d|%s|%d" % [str(s.texture), str(s.position.round()), str(s.scale),
				s.modulate.a, s.frame, str(s.region_rect), s.z_index])
		elif c is Polygon2D:
			var p: Polygon2D = c
			parts.append("P|%s|%s|%s" % [str(p.texture), str(p.position.round()), str(p.polygon)])
	return "\n".join(parts)


func _tick(delta: float) -> void:
	var presenting: bool = pres.busy()
	if not presenting:
		duel.exec_commands()
	viewer._collect_visual_events()
	pres.advance(delta)
	viewer._redraw()


func _shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	if img == null:
		print("SHOT %s NULL" % path)
		return
	img.save_png(path)
	print("SHOT %s" % path)


func _ready() -> void:
	_run()


func _run() -> void:
	var data := _arg("data")
	var mode := _arg("mode", "summon")
	tag = _arg("tag", "before")
	duel = Duel.create(data, "yugi")
	duel.start_normal([{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}], 0, 1234)
	vp = SubViewport.new()
	vp.size = Vector2i(1050, 600)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	add_child(vp)
	viewer = VIEWER.new("yugi", "replay")
	viewer._duel = duel
	vp.add_child(viewer)
	if viewer._visual == null: viewer._setup_presentation()
	pres = viewer._visual
	pres.reset(duel)
	for i in 20: _tick(1.0 / 60.0)
	var events := {
		"summon": {"mode": "summon", "kind": "summon", "p": 0, "zone": 0, "card": 1255},
		"set": {"mode": "set", "kind": "set", "p": 0, "zone": 0, "card": 1255},
		"activation": {"mode": "card_effect", "kind": "card_effect", "p": 0, "card": 1255},
		"attack": {"mode": "attack", "kind": "attack", "p": 0, "zone": 0},
		"battle_result": {"mode": "battle_result", "kind": "battle_result", "p": 0},
	}
	var ev: Dictionary = (events[mode] as Dictionary).duplicate(true)
	var norm: Dictionary = BasicEffects.normalize(ev, duel)
	if norm.is_empty():
		print("NOT NORMALIZED mode=%s" % mode)
		get_tree().quit(2)
		return
	print("EVENT mode=%s normalized_mode=%s frames=%d tag=%s" % [mode, str(norm.get("mode", "?")), int(norm.get("frames", -1)), tag])
	pres.pending.append(norm)
	pres.set("_gate_held", true)
	var frames := 0
	var repeats := 0
	var advanced := 0
	var first_repeat := -1
	var prev_img: Image = null
	while not pres.active.is_empty() or not pres.pending.is_empty():
		var before_tick: int = int(pres.visual_tick)
		_tick(1.0 / 60.0)
		frames += 1
		var tick_step: int = int(pres.visual_tick) - before_tick
		var g := _geo()
		var repeated: bool = (g == prev) and prev != ""
		if repeated:
			repeats += 1
			if first_repeat < 0:
				first_repeat = frames
				if prev_img != null:
					saved_a = "/downloads/smooth_%s_%s_f%d.png" % [mode, tag, frames - 1]
					prev_img.save_png(saved_a)
					await _shot("/downloads/smooth_%s_%s_f%d.png" % [mode, tag, frames])
					saved_shot = true
		else:
			advanced += 1
			prev = g
		if not saved_shot:
			# Without waiting for the draw, the grab returns a stale or empty target and the "before" half of a pair is
			# a blank frame that looks like evidence.
			await RenderingServer.frame_post_draw
			prev_img = vp.get_texture().get_image()
		if tick_step == 0:
			pass
		if frames > 300:
			print("RUNAWAY")
			break
	var pct := 0.0 if frames == 0 else 100.0 * float(repeats) / float(frames)
	print("RESULT mode=%s tag=%s rendered_frames=%d advanced=%d repeated=%d repeated_pct=%.1f first_repeat_frame=%d saved=%s" % [
		mode, tag, frames, advanced, repeats, pct, first_repeat, str(saved_shot)])
	print("VERDICT mode=%s tag=%s %s (a smooth effect repeats almost nothing: threshold 10%%)" % [
		mode, tag, "RED" if pct > 10.0 else "GREEN"])
	get_tree().quit(0)
