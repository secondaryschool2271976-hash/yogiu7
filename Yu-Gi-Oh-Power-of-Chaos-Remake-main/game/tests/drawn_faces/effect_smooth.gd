extends Node
## effect_smooth: does an effect's drawing advance on every RENDERED frame, or only on native ticks?
##
##   xvfb-run -a godot --rendering-driver opengl3 --path game res://tests/drawn_faces/effect_smooth.tscn \
##       -- --data=DIR --mode=summon|set|activation|attack|battle_result --tag=before [--pair_at=12]
##
## NativeClock.HZ is 30 and the effects are rebuilt from the integer tick, so on a 60 Hz display half of the rendered
## frames can draw the previous picture. This counts that: for every rendered frame it snapshots what the effect drew
## (position, scale, rotation, alpha, region and frame of every sprite and polygon) and asks whether it differs from the
## previous frame. Frames whose snapshot repeats are frames that advanced nothing.
##
## Three rules learned the hard way, all of them enforced here:
## - one image grab per rendered frame, each after THAT frame's own draw: awaiting a draw of an unchanged tree returns
##   unchanged pixels, so an await is not a frame boundary;
## - a run that never drew anything is VOID and exits 2 - it must never read GREEN (a build that would not load once
##   printed 0% repeats, the best-looking number of all);
## - the pair worth looking at comes from the middle of the effect and must DIFFER; the pair at the first repeat must be
##   identical and that identity IS the defect.
const VIEWER := preload("res://scenes/duel/replay_viewer.gd")
const BasicEffects := preload("res://scenes/duel/duel_basic_effects.gd")
const HZ := 30.0
var duel: Duel
var vp: SubViewport
var viewer: Node2D
var pres: Node2D
var tag := "before"
var mode := "summon"
var pair_at := 12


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


## Per-draw split: which asset is the one standing still, keyed by the asset_name meta that
## duel_presentation._asset sets (Assets.texture returns textures with an EMPTY resource_path, so the name has to come
## from the call site).
var _per := {}


func _per_frame() -> void:
	for c in pres.get_children():
		var key := ""
		var sig := ""
		if c is Sprite2D:
			var sp: Sprite2D = c
			key = str(sp.texture)
			sig = "S|%s|%s|%.3f|%d|%s" % [str(sp.position.round()), str(sp.scale), sp.modulate.a, sp.frame, str(sp.region_rect)]
		elif c is Polygon2D:
			var pg: Polygon2D = c
			key = str(pg.texture)
			sig = "P|%s|%s" % [str(pg.position.round()), str(pg.polygon)]
		else:
			continue
		var short := key.get_file()
		if c.has_meta("asset_name"):
			short = str(c.get_meta("asset_name"))
		if not _per.has(short):
			_per[short] = {"last": sig, "rep": 0, "seen": 0}
		var e: Dictionary = _per[short]
		if e["last"] == sig:
			e["rep"] = int(e["rep"]) + 1
		else:
			e["last"] = sig
		e["seen"] = int(e["seen"]) + 1


func _names() -> String:
	var out: Array = []
	for c in pres.get_children():
		out.append(str(c.get_meta("asset_name")) if c.has_meta("asset_name") else c.name)
	return ",".join(out)


func _tick(delta: float) -> void:
	var presenting: bool = pres.busy()
	if not presenting:
		duel.exec_commands()
	viewer._collect_visual_events()
	pres.advance(delta)
	viewer._redraw()


func _ready() -> void:
	_run()


## Run the queued effect to the end. measure=false just drives it (used to prime the attack that a battle_result needs).
func _drive(measure: bool) -> Dictionary:
	var frames := 0
	var repeats := 0
	var advanced := 0
	var first_repeat := -1
	var drawn_any := false
	var trailing := 0
	var prev := ""
	var prev_img: Image = null
	var saved := false
	while not pres.active.is_empty() or not pres.pending.is_empty():
		_tick(1.0 / 60.0)
		frames += 1
		await RenderingServer.frame_post_draw
		var cur_img: Image = vp.get_texture().get_image()
		if measure:
			if frames <= 14:
				print("FRAC frame=%d clock=%.3f tick=%d" % [frames, float(pres.get("_clock")), int(pres.visual_tick)])
			_per_frame()
			var g := _geo()
			if g != "":
				drawn_any = true
				if prev == "":
					print("DRAWN first non-empty snapshot names=[%s]" % _names())
			if g == prev and prev != "":
				repeats += 1
				trailing += 1
				if first_repeat < 0:
					first_repeat = frames
					if prev_img != null:
						prev_img.save_png("/downloads/smooth_%s_%s_f%d.png" % [mode, tag, frames - 1])
						cur_img.save_png("/downloads/smooth_%s_%s_f%d.png" % [mode, tag, frames])
						print("SHOT repeat pair at f%d" % frames)
						saved = true
			else:
				advanced += 1
				prev = g
				trailing = 0
			if frames == pair_at and prev_img != null:
				prev_img.save_png("/downloads/smooth_%s_%s_mid%d.png" % [mode, tag, frames - 1])
				cur_img.save_png("/downloads/smooth_%s_%s_mid%d.png" % [mode, tag, frames])
				print("PAIR mid f%d" % frames)
		prev_img = cur_img
		if frames > 400:
			print("RUNAWAY")
			break
	# A repeat AFTER the effect's last change is the tail: the presentation keeps rendering after the effect is over, and
	# counting those frames as the effect standing still punishes every effect for ending. Only the repeats between the
	# first and the last change are the effect standing still.
	return {"frames": frames, "advanced": advanced, "repeats": repeats, "interior": repeats - trailing,
		"trailing": trailing, "first": first_repeat, "drawn": drawn_any, "saved": saved}


func _run() -> void:
	var data := _arg("data")
	mode = _arg("mode", "summon")
	tag = _arg("tag", "before")
	pair_at = int(_arg("pair_at", "12"))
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
		"attack": {"mode": "attack", "kind": "attack", "p": 0, "args": [0, 0, 0]},
		"battle_result": {"mode": "battle_result", "kind": "battle_result", "p": 0, "args": [1200, 0, 1024]},
	}
	if mode == "battle_result":
		# normalize builds a battle_result from the attack it saw last (BasicEffects._attacks), so the attack has to run
		# first in the same duel. That is why this arm used to normalize to frames=0 and draw nothing.
		var atk: Dictionary = (events["attack"] as Dictionary).duplicate(true)
		var norm_atk: Dictionary = BasicEffects.normalize(atk, duel)
		if norm_atk.is_empty():
			print("NOT NORMALIZED attack (priming)")
			get_tree().quit(2)
			return
		print("PRIME attack mode=%s frames=%d" % [str(norm_atk.get("mode", "?")), int(norm_atk.get("frames", -1))])
		pres.pending.append(norm_atk)
		pres.set("_gate_held", true)
		await _drive(false)
	var norm: Dictionary = {}
	if mode == "lp_total":
		# The damage numbers are not a BasicEffects mode: the presentation's own match block draws them through
		# _draw_lp_amount, so this arm hands the presentation the event directly and gives it a duration.
		norm = {"mode": "lp_total", "kind": "lp_total", "p": 0, "remaining_amount": 1200, "frames": 16, "settled": false}
	else:
		var ev: Dictionary = (events[mode] as Dictionary).duplicate(true)
		norm = BasicEffects.normalize(ev, duel)
	if norm.is_empty() or int(norm.get("frames", 0)) <= 0:
		print("NOT NORMALIZED mode=%s frames=%d" % [mode, int(norm.get("frames", -1))])
		get_tree().quit(2)
		return
	print("EVENT mode=%s normalized_mode=%s frames=%d tag=%s" % [mode, str(norm.get("mode", "?")), int(norm.get("frames", -1)), tag])
	if norm.has("zone") and norm.has("card"):
		# The effect refuses to draw unless the table's zone already holds the card (zone_stale): a real set or summon
		# draws over the card the board already has there. The fixture has to say so or it measures an empty board.
		var tb = pres.get("table")
		if tb != null and tb.get("field") != null:
			var zp: int = int(norm.get("p", 0))
			var zz: int = int(norm["zone"])
			if zz >= 0 and zz < 5:
				tb.field[zp][zz] = {"card": int(norm["card"])}
				print("TABLE placed card=%d at p%d z%d" % [int(norm["card"]), zp, zz])
	pres.pending.append(norm)
	pres.set("_gate_held", true)
	var r: Dictionary = await _drive(true)
	var frames := int(r["frames"])
	var interior := int(r["interior"])
	var pct := 0.0 if frames == 0 else 100.0 * float(interior) / float(frames)
	for k in _per:
		var e: Dictionary = _per[k]
		if int(e["rep"]) > 0:
			print("PERDRAW %s seen=%d repeated=%d" % [k, int(e["seen"]), int(e["rep"])])
	print("RESULT mode=%s tag=%s rendered_frames=%d advanced=%d repeated=%d interior=%d tail=%d repeated_pct=%.1f first_repeat_frame=%d saved=%s" % [
		mode, tag, frames, int(r["advanced"]), int(r["repeats"]), interior, int(r["trailing"]), pct, int(r["first"]), str(r["saved"])])
	if frames < 4 or not bool(r["drawn"]):
		print("VERDICT mode=%s tag=%s VOID (nothing was drawn: frames=%d - a green here would be a green nobody questions)" % [mode, tag, frames])
		get_tree().quit(2)
		return
	print("VERDICT mode=%s tag=%s %s (a smooth effect repeats almost nothing: threshold 10%%)" % [
		mode, tag, "RED" if pct > 10.0 else "GREEN"])
	get_tree().quit(0)
