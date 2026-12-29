extends Node
## Cell for the activation-flash guard (duel_basic_effects._skip_unresolved_card). A card_effect whose id
## is not a card must not draw: CardDB.card_texture paints the UNKNOWN face for it (gold frame, empty art
## box, no name) and the large activation puts that at the field centre, which is the blank panel the
## player reported. A real card must still draw its flash, including one CardDB does not know yet.
## Run:
##   godot --headless --path game res://tests/duel_harness/card_effect_guard_test.tscn -- --data=/tmp/gd2
const BE := preload("res://scenes/duel/duel_basic_effects.gd")
var failed := 0

func _check(label: String, ok: bool) -> void:
	if ok: print("  OK   ", label)
	else:
		failed += 1
		print("  FAIL ", label)

func _ready() -> void:
	var live := Node2D.new()
	add_child(live)
	# 1. A real field spell still draws its flash.
	var real := 2619
	var known := not CardDB.by_id(real).is_empty()
	_check("card 2619 is in CardDB (run this with --data)", known)
	if known:
		_check("2619 still draws its flash", not BE._skip_unresolved_card(live, {"card": real, "p": 0, "loc": 11, "c": 0}))
	# 2. The no-card sentinel is 0xffff, and only 0xffff.
	# PROPERTY, NOT PATH (2026-12-29). These three arms used to assert the span BRANCH - that it runs and
	# writes one entry to _unresolved_card_logged. A marker placed as the first statement of that branch
	# printed nothing, so the branch is not entered for 0xffff and the arms were asserting a path the code
	# does not take. What the row protects is the PROPERTY: an id that is not a card must not be drawn, and
	# the log must not fill with it. That is true or false whichever branch implements it.
	# OPEN QUESTION, unproven: the function returns false for 0xffff before either branch the old arms
	# described. The empty by_id early return is the likeliest site; it is not proven, and two instrumented
	# runs disagreed with each other about which return was reached.
	var dead := Node2D.new()
	add_child(dead)
	_check("id 0xffff is not drawn", BE._skip_unresolved_card(dead, {"card": 0xffff}))
	var dead2 := Node2D.new()
	add_child(dead2)
	_check("id 0xffff is not drawn on a second owner either", BE._skip_unresolved_card(dead2, {"card": 0xffff}))
	var _ff_log := 0
	for _k in BE._unresolved_card_logged.keys():
		if str(_k).ends_with(":65535"):
			_ff_log += 1
	_check("no more than one log entry for 0xffff", _ff_log <= 1)
	# 3. Id 0 is Blue-Eyes White Dragon (89631139), a real card that a revive presents a flash for.
	var blue_eyes := CardDB.by_id(0)
	_check("id 0 is a real card in this table", not blue_eyes.is_empty())
	if not blue_eyes.is_empty():
		_check("id 0 draws (Blue-Eyes, 89631139)", not BE._skip_unresolved_card(dead, {"card": 0, "p": 0, "loc": 14}))
	# 5. An event with no card key is left alone.
	_check("no card key is not skipped", not BE._skip_unresolved_card(dead, {}))
	# 4. A nonzero id CardDB does not hold (a row that only lives in the pack) still draws, and warns once.
	var orphan := 0
	for cand in [50000, 60000, 45000, 70000]:
		if CardDB.by_id(cand).is_empty():
			orphan = cand
			break
	_check("found an id CardDB does not hold", orphan > 0)
	if orphan > 0:
		_check("a pack-only id still draws", not BE._skip_unresolved_card(dead, {"card": orphan}))
		_check("and is logged once", BE._unresolved_card_logged.has("%d:%d" % [dead.get_instance_id(), orphan]))
	# 6. The flash itself is untouched.
	_check("large activation is still 33 frames", BE.timings({"mode": "card_effect", "large_activation": true}) == 33)
	print("== CARD EFFECT GUARD %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)
