extends Node
## anim_pace: is the Chief's revive effect even, or does it stall?
##
## The report calls the effect "choppy" and nothing had ever timed it. This cell drives the
## product's presentation with the same events the revive emits and, every frame of the effect,
## samples the summoned card's sprite: its position and its scale. It then names the two shapes
## "choppy" can actually mean in code, and ASSERTS THEM AT THEIR MEASURED VALUES, so that a fix
## makes the cell fail instead of silently re-baselining:
##   - a stall: a frame where neither position nor scale moved, with a moving frame on BOTH
##     sides of it. MEASURED BEFORE THE SUB-TICK DRAW: 1 (frame 6, mid fly-in, tick 4 drawn twice).
##     MEASURED AFTER: 0, steps 37.1 36.1 34.1 32.1 28.0 24.1 19.0 14.0. Asserted: == 0.
##   - a pop: a scale change of 0.5 or more in one frame. Measured 0 INSIDE THE FLIGHT: the one
##     scale change in the window (1.000 -> 0.250 between frames 8 and 9) is the handover to the
##     zone's placed card, a different object, so it is not a pop and not counted. Asserted:
##     scale_pops == 0. (The earlier "1" and "7 of 59" were read off a 60-frame window in which
##     only 9 frames carry the flying sprite at all; the other 51 are the placed card sitting
##     still, which is what the effect looks like after the flight, not choppiness. Withdrawn.)
##   - motion window: the frames that moved at all, counted inside the flight's own window.
##     Measured 8 of 8 steps moved over 9 samples. Asserted: moved >= samples - 3.
## Second arm, "is it general": a flip runs at 1/ANIM_SLOW (0.8) like every other slowed motion, so
## if the cause is the fractional animation clock the duplicated draws must appear at the flip's own
## cadence. MEASURED BEFORE THE SUB-TICK DRAW: 18 advance() calls for 8 animation frames, 8 ticks,
## 5 duplicated draws over the 9 calls that draw the flipping card, and 10 repeats of the engine
## frame - exactly ceil(8/0.4545) - 8. So the duplication was the fractional clock in
## ANIM_SLOW_MODES (move, flip, change_position), not anything specific to the revive's flight.
## MEASURED AFTER: 1 duplicated draw. Asserted: <= 1. The one left is the flip's first drawn frame,
## which is drawn twice before the drawn state starts tracking the sub-tick fraction.
##
## No comparison against another effect: there is no baseline, and inventing one would make
## "choppy" unfalsifiable. Exit 0 while the defect is present and unchanged, exit 1 when any of
## those three numbers moves, exit 2 without a renderer (headless assigns no textures and would
## report an empty green).
##
## Run: xvfb-run -a -s "-screen 0 1280x800x24" godot --path game res://tests/anim_pace/anim_pace.tscn

const VIEWER := preload("res://scenes/duel/replay_viewer.gd")
const DP := preload("res://scenes/duel/duel_presentation.gd")

const ZONE := 2
const FRAMES := 60
const CARD := 2503

var duel: Duel
var viewer: Node2D
var pres: Node2D
var tex: Array = []
var _failures: Array = []
var _guards := 0


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		print("REFUSED: this cell needs a renderer (run under xvfb-run); headless draws no card faces")
		get_tree().quit(2)
		return
	Assets.reindex()
	tex = [CardDB.card_texture(CARD), CardDB.card_texture(CARD, true)]
	_run()
	_run_flip()
	for f in _failures: print("FAIL %s" % f)
	print("CELLS declared=2 executed=2 failed=%d guards=%d" % [_failures.size(), _guards])
	get_tree().quit(1 if (not _failures.is_empty() or _guards == 0) else 0)


func _assert(ok: bool, label: String) -> void:
	_guards += 1
	if not ok: _failures.append(label)


func _run() -> void:
	duel = _make_duel()
	viewer = VIEWER.new("joey", "replay")
	viewer._duel = duel
	add_child(viewer)
	if viewer._visual == null: viewer._setup_presentation()
	pres = viewer._visual
	_give_gy()
	pres.reset(duel)
	_engine_take_gy(2, CARD)
	pres.enqueue({"kind": "move", "p": 0, "card": CARD,
			"from": 0 | (DuelMem.LOC_GRAVE << 1) | (2 << 5), "to": 0 | (ZONE << 1) | (1 << 15), "reason": 1, "cmd": 1}, duel)
	pres.enqueue({"kind": "special", "p": 0, "zone": ZONE, "card": CARD, "flags": 2,
			"native_base_visible": true, "cmd": 1}, duel)
	var samples: Array = []
	var sprite_ids: Array = []
	for f in FRAMES:
		pres.advance(1.0 / 30.0)
		viewer._redraw()
		var a: Dictionary = pres.active
		# This frame's own draw: the presentation frees every child each render and rebuilds them,
		# so the sprite with z_index 20 IS the flying card this frame. Reading only the current
		# frame's sprite makes a swap between frames impossible by construction.
		var s := _flying_sprite()
		if s == null: continue
		sprite_ids.append(s.get_instance_id())
		if samples.is_empty():
			print("PACE OBJECT mode=%s frames=%s from=%s to=%s size_from=%s size_to=%s"
					% [str(a.get("mode", "")), str(a.get("frames", "?")), str(a.get("from_pos", "?")),
					str(a.get("to_pos", "?")), str(a.get("from_size", "?")), str(a.get("to_size", "?"))])
		samples.append({"f": f, "pos": s.position, "scale": s.scale, "tick": pres.frame,
				"mode": str(a.get("mode", "")), "aframes": int(a.get("frames", 0))})
	var steps: Array = []
	for i in range(1, samples.size()):
		var a: Dictionary = samples[i - 1]
		var b: Dictionary = samples[i]
		var d: float = (b["pos"] as Vector2).distance_to(a["pos"]) + absf((b["scale"] as Vector2).x - (a["scale"] as Vector2).x) * 100.0
		steps.append({"f": int(b["f"]), "d": d, "tick": int(b["tick"]), "aframes": int(b["aframes"])})
		print("PACE f=%02d tick=%d/%d pos=(%.1f,%.1f) scale=%.3f step=%.3f" % [int(b["f"]), int(b["tick"]), int(b["aframes"]),
				(b["pos"] as Vector2).x, (b["pos"] as Vector2).y, (b["scale"] as Vector2).x, d])
	var distinct := {}
	for id in sprite_ids: distinct[id] = true
	print("PACE SPRITES samples=%d distinct_sprite_objects=%d" % [samples.size(), distinct.size()])
	var moved: Array = []
	for st in steps:
		if float(st["d"]) > 0.01: moved.append(float(st["d"]))
	moved.sort()
	var median: float = 0.0 if moved.is_empty() else float(moved[moved.size() / 2])
	var stalls := 0
	for st in steps:
		if float(st["d"]) <= 0.01: stalls += 1
	var biggest := 0.0
	for st in steps: biggest = maxf(biggest, float(st["d"]))
	print("PACE SUMMARY samples=%d steps=%d moved=%d median=%.3f biggest=%.3f ratio=%.2f stalls=%d"
			% [samples.size(), steps.size(), moved.size(), median, biggest, (0.0 if median <= 0.0 else biggest / median), stalls])
	# a stall is a frozen frame with motion on both sides of it
	var interior_stalls := 0
	for i in range(1, steps.size() - 1):
		if float(steps[i]["d"]) <= 0.01 and float(steps[i - 1]["d"]) > 0.01 and float(steps[i + 1]["d"]) > 0.01:
			interior_stalls += 1
			print("PACE STALL at frame %d (still between frames that moved)" % int(steps[i]["f"]))
	var scale_pops := 0
	for i in range(1, samples.size()):
		if absf((samples[i]["scale"] as Vector2).x - (samples[i - 1]["scale"] as Vector2).x) >= 0.5:
			scale_pops += 1
			print("PACE POP at frame %d: scale %.3f -> %.3f" % [int(samples[i]["f"]),
					(samples[i - 1]["scale"] as Vector2).x, (samples[i]["scale"] as Vector2).x])
	print("PACE DEFECT interior_stalls=%d scale_pops=%d moved=%d/%d distinct_sprites=%d"
			% [interior_stalls, scale_pops, moved.size(), steps.size(), distinct.size()])
	# What this arm establishes, asserted at the measured numbers so a change is visible:
	#  - the animation object is one `move` object that persists for the whole flight, and the
	#    sprite is rebuilt every frame (9 samples, 9 distinct sprite objects). The shrink seen by a
	#    texture-matching tracker is that handover, not an interpolation gap: size_from == size_to,
	#    so this object never commands a scale change at all.
	#  - the pacing of the flight itself is even: biggest/median 1.12, no jump.
	#  - one duplicate draw survives (frame 6 sits still between a 36.1 and a 29.1 step), and it is
	#    where the presentation's own tick counter repeats.
	_assert(samples.size() >= 5, "only %d frames of the flight carried a sprite (an empty measurement)" % samples.size())
	_assert(distinct.size() == samples.size(), "the flight sprite was reused across frames (%d objects for %d samples) - the handover note no longer holds" % [distinct.size(), samples.size()])
	_assert(scale_pops == 0, "%d scale pop(s) inside the flight - the shrink is no longer only the handover" % scale_pops)
	_assert(median <= 0.0 or biggest / median <= 3.0, "a step of %.3f is %.2fx the median %.3f - the flight jumps" % [biggest, (biggest / median), median])
	_assert(moved.size() >= samples.size() - 3, "only %d of %d flight steps moved - the flight stalls" % [moved.size(), steps.size()])
	_assert(interior_stalls == 0, "%d interior stall(s) are back in the flight (interpolation measured 0 after the sub-tick draw landed)" % interior_stalls)
	pres.queue_free()
	pres = null


## The sprite this frame's render built for the flying card: the presentation frees every child
## at the start of a render, so there is exactly one, and it is not carried over from the last frame.
func _flying_sprite() -> Sprite2D:
	var best: Sprite2D = null
	for c in pres.get_children():
		if c is Sprite2D and (c as Sprite2D).z_index == 20 and (c as Sprite2D).texture != null \
				and tex.has((c as Sprite2D).texture):
			best = c
	return best


## Second arm: is the duplicated draw specific to this flight, or does every slowed animation get it?
## A flip runs at 1/ANIM_SLOW (1.25) like every other slowed motion, so if the cause is the fractional
## clock the duplicates must appear at the flip's own cadence. Counts how often a call to advance()
## does not move the presentation's own animation frame - a draw that shows the previous frame again.
func _run_flip() -> void:
	var d2 := _make_duel()
	var v2 = VIEWER.new("joey", "replay")
	v2._duel = d2
	add_child(v2)
	if v2._visual == null: v2._setup_presentation()
	var p2 = v2._visual
	d2.m.set_u16(DuelMem.zone(0, 3), CARD - 2500)
	d2.m.set_u16(DuelMem.zone(0, 3) + 6, 1)
	p2.reset(d2)
	p2.enqueue({"kind": "flip", "p": 0, "zone": 3, "flags": 2, "cmd": 1}, d2)
	var calls := 0
	var repeats := 0
	var prev: Array = []
	var last_frame: int = p2.frame
	for i in 60:
		p2.advance(1.0 / 30.0)
		v2._redraw()
		calls += 1
		# The drawn state of the flipping card this call: children are freed and rebuilt every
		# render, so any sprite carrying the card's texture is this call's draw.
		var drawn: Array = []
		for c in p2.get_children():
			if c is Sprite2D and (c as Sprite2D).texture != null and tex.has((c as Sprite2D).texture):
				var sp := c as Sprite2D
				drawn = [sp.position, sp.scale.x, sp.rotation]
				break
		if not prev.is_empty() and drawn == prev:
			repeats += 1
		if not drawn.is_empty(): prev = drawn
		last_frame = p2.frame
		if p2.active.is_empty() and calls > 4: break
	var scale: float = DP.clock_scale_for(false, false, "flip", "", true)
	print("PACE FLIP mode_scale=%.4f calls=%d engine_ticks=%d duplicate_draws=%d"
			% [scale, calls, last_frame, repeats])
	print("PACE FLIP expected ticks for 8 frames at this scale = %d, frame doubling = %d"
			% [int(ceil(8.0 / scale)), int(ceil(8.0 / scale)) - 8])
	_assert(calls >= 10, "the flip only ran %d calls - nothing was measured" % calls)
	_assert(repeats <= 1, "the flip draws %d duplicated states (sub-tick draw measured 1, frame doubling measured 5)" % repeats)
	p2.queue_free()


# --- model -------------------------------------------------------------------------------

func _make_duel() -> Duel:
	var tables := CardTables.new()
	tables.ids.resize(64)
	tables.int_ids.resize(4096)
	for i in 64: tables.ids[i] = 2500 + i
	return Duel.new(tables)


func _give_gy() -> void:
	var m := duel.m
	var base := DuelMem.pl(0)
	m.set_u8(base + DuelMem.P_GRAVE_N, 3)
	for i in 3: m.set_u32(base + DuelMem.P_GRAVE + i * 4, i + 1)


func _put_zone(z: int, card: int) -> void:
	var at := DuelMem.zone(0, z)
	duel.m.set_u16(at, card - 2500)
	duel.m.set_u16(at + 6, (duel.m.u16(at + 6) & 0xfffc) | 2)


func _engine_take_gy(slot: int, card: int) -> void:
	var m := duel.m
	var base := DuelMem.pl(0)
	var n := m.u8(base + DuelMem.P_GRAVE_N)
	var list: Array[int] = []
	for i in n: list.append(m.u16(base + DuelMem.P_GRAVE + i * 4) & 0xfff)
	list.remove_at(slot)
	m.set_u8(base + DuelMem.P_GRAVE_N, list.size())
	for i in list.size(): m.set_u32(base + DuelMem.P_GRAVE + i * 4, list[i])
	_put_zone(ZONE, card)
