extends Node
## Card animation pacing (draw / move / flip). Parent decision 9:52 PM: slow these three by ANIM_SLOW (1.75x),
## summon / set / chain / effect / response pacing untouched. Prints ticks per event kind, before and after.
const DP := preload("res://scenes/duel/duel_presentation.gd")
var failed := 0

func _ticks(frames: int, scale: float) -> int:
	# display ticks needed for `frames` engine frames at clock scale `scale`
	var clock := 0.0
	var n := 0
	var done := 0
	while done < frames:
		clock += scale
		n += 1
		while clock >= 1.0 and done < frames:
			clock -= 1.0
			done += 1
	return n

func _check(label: String, ok: bool) -> void:
	if ok: print("  OK   ", label)
	else:
		failed += 1
		print("  FAIL ", label)

func _ready() -> void:
	print("ANIM PACE: ANIM_SLOW=%.2f" % DP.ANIM_SLOW)
	# kind, engine frames (draw = 1 wait + 8 move; move 24; flip 8; summon 33; set 22; chain 24)
	var rows := [["draw/move flight", "move", 8], ["zone move (grave etc.)", "move", 24], ["flip", "flip", 8],
		["change_position", "change_position", 8], ["summon", "summon", 33], ["set", "set", 22], ["card_effect", "card_effect", 33]]
	for r in rows:
		var mode: String = r[1]
		for online in [false, true]:
			var before := _ticks(int(r[2]), 4.0 if (online and mode in DP.NET_EFFECT_MODES) else 1.0)
			var s: float = DP.clock_scale_for(online, false, mode, "")
			var after := _ticks(int(r[2]), s)
			print("  %-24s %s frames=%2d before=%2d ticks after=%2d ticks (scale %.3f)" % [r[0], "online " if online else "offline", r[2], before, after, s])
	for online in [false, true]:
		for m in ["move", "flip", "change_position"]:
			# Online "move" is (1/ANIM_SLOW)/ONLINE_MOVE_DELTA: the scene multiplies the online frame delta by
			# ONLINE_MOVE_DELTA, so the two cancel and the wall-clock speed is 1/ANIM_SLOW, same as offline.
			var want_scale: float = (1.0 / DP.ANIM_SLOW) / DP.ONLINE_MOVE_DELTA if (online and m == "move") else 1.0 / DP.ANIM_SLOW
			_check("%s %s slowed to 1/ANIM_SLOW" % ["online" if online else "offline", m], is_equal_approx(DP.clock_scale_for(online, false, m, ""), want_scale))
		for m in ["summon", "set", "special", "battle", "damage"]:
			_check("%s %s untouched" % ["online" if online else "offline", m], is_equal_approx(DP.clock_scale_for(online, false, m, ""), 1.0))
	for m in DP.NET_EFFECT_MODES:
		_check("online %s still fast (response half untouched)" % m, is_equal_approx(DP.clock_scale_for(true, false, m, ""), DP.NET_FLASH_SPEED / DP.ONLINE_MOVE_DELTA if m in DP.NET_FLASH_MODES else DP.NET_EFFECT_RATE))
		_check("offline %s untouched" % m, is_equal_approx(DP.clock_scale_for(false, false, m, ""), 1.0))
	_check("online pending card_effect, nothing active stays fast", is_equal_approx(DP.clock_scale_for(true, false, "", "card_effect"), DP.NET_FLASH_SPEED / DP.ONLINE_MOVE_DELTA))
	# 8-frame flight must take about 1.75x the ticks (14, rounding gives 15)
	var t8 := _ticks(8, DP.clock_scale_for(false, false, "move", ""))
	var want8 := int(ceil(8.0 * DP.ANIM_SLOW))
	_check("8-frame flight takes ceil(8 x ANIM_SLOW)=%d ticks (+1 for tick rounding), got %d" % [want8, t8], t8 >= want8 and t8 <= want8 + 1)
	# The real requirement, in wall-clock terms: online move scale x the scene's online delta == the offline move scale.
	# Fails if one constant changes without the other.
	_check("online move x ONLINE_MOVE_DELTA == offline move (wall-clock speed equal)", is_equal_approx(DP.clock_scale_for(true, true, "move", "") * DP.ONLINE_MOVE_DELTA, DP.clock_scale_for(false, false, "move", "")))
	# control: the unpatched scale (1.0) must NOT satisfy the slowdown check
	_check("CONTROL: scale 1.0 is not the slowed scale", not is_equal_approx(1.0, 1.0 / DP.ANIM_SLOW))
	# DRAW AND FLIP BOTH TAKE ANIM_SLOW (2026-12-10). A deck-to-hand draw is mode "move" and takes
	# ANIM_SLOW like a placement, and a flip takes it too since FLIP_SLOW was removed: 8 frames ->
	# 10 ticks at 30 Hz for either, the 1.3.5 value. 0xd = LOC_DECK, 0xb = LOC_HAND.
	var draw_item := {"mode": "move", "src": [0, 0xd, 0], "dst": [0, 0xb, -1]}
	var place_item := {"mode": "move", "src": [0, 0xb, 2], "dst": [0, 3, 0]}
	_check("a draw is not flip-like", not DP._flip_like(draw_item))
	_check("a placement is not flip-like", not DP._flip_like(place_item))
	_check("flip is flip-like", DP._flip_like({"mode": "flip"}))
	_check("summon is not flip-like", not DP._flip_like({"mode": "summon"}))
	_check("draw scale is 1/ANIM_SLOW (%.2f)" % DP.ANIM_SLOW, is_equal_approx(DP.clock_scale_for(false, false, "move", "", DP._flip_like(draw_item)), 1.0 / DP.ANIM_SLOW))
	_check("flip scale is 1/ANIM_SLOW (%.2f)" % DP.ANIM_SLOW, is_equal_approx(DP.clock_scale_for(false, false, "flip", "", true), 1.0 / DP.ANIM_SLOW))
	var want_draw := int(ceil(8.0 * DP.ANIM_SLOW))
	var t_draw := _ticks(8, DP.clock_scale_for(false, false, "move", "", DP._flip_like(draw_item)))
	var want_flip := int(ceil(8.0 * DP.ANIM_SLOW))
	var t_flip := _ticks(8, DP.clock_scale_for(false, false, "flip", "", true))
	_check("draw flight takes ceil(8 x ANIM_SLOW)=%d ticks, got %d" % [want_draw, t_draw], t_draw >= want_draw and t_draw <= want_draw + 1)
	_check("flip flight takes ceil(8 x ANIM_SLOW)=%d ticks, got %d" % [want_flip, t_flip], t_flip >= want_flip and t_flip <= want_flip + 1)
	print("  draw flight: %d ticks = %.3f s at 30 Hz (back to the 1.4.1 value)" % [t_draw, t_draw / 30.0])
	print("  flip flight: %d ticks = %.3f s at 30 Hz (back to ANIM_SLOW %.2f)" % [t_flip, t_flip / 30.0, DP.ANIM_SLOW])
	# El dibujo ONLINE, medido en vez de razonado: la rama online de "move" toma la escala del
	# mismo valor y la escena multiplica delta por ONLINE_MOVE_DELTA, asi que el reloj de pared
	# tiene que coincidir con el offline. Sin esta fila, el cambio de ritmo online no lo mide nada.
	var s_on_draw: float = DP.clock_scale_for(true, false, "move", "", DP._flip_like(draw_item))
	var t_on_draw := _ticks(8, s_on_draw)
	var s_on_flip: float = DP.clock_scale_for(true, false, "flip", "", true)
	var t_on_flip := _ticks(8, s_on_flip)
	_check("online draw scale x ONLINE_MOVE_DELTA == offline draw scale", is_equal_approx(s_on_draw * DP.ONLINE_MOVE_DELTA, 1.0 / DP.ANIM_SLOW))
	print("  online draw flight: %d ticks = %.3f s at 30 Hz, %.3f s of wall clock after x ONLINE_MOVE_DELTA" % [t_on_draw, t_on_draw / 30.0, t_on_draw / 30.0 / DP.ONLINE_MOVE_DELTA])
	print("  online flip flight: %d ticks = %.3f s at 30 Hz" % [t_on_flip, t_on_flip / 30.0])
	print("ANIM PACE ", "PASS" if failed == 0 else "FAIL")
	get_tree().quit(0 if failed == 0 else 1)
