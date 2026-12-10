extends SceneTree
## Ranked end-of-duel notice: the sign in front of the points delta.
## Row: todo-01M9EHBMBNDJK9HPBEDMKGXN8B ("Losing side prints Points: 0 (+0)").
##
## The site is core/ranked_duel.gd:_score. The sign is `"+" if after >= before else "-"` and the
## text is "%s: %d (%s%d)". With LOSS_POINTS 5 and MIN_POINTS 0, a loss at the zero floor gives
## after == before == 0, so the losing side prints "Points: 0 (+0)" on the screen where it just lost.
##
## DECIDED FIX: drop the parenthetical when the delta is zero, so it reads "Points: 0". The one-line
## sign flip was rejected because it prints "-0", a different odd string on the same screen.
##
## Before the fix the two floor-loss arms FAIL and the three controls pass; after the fix all five pass.
## The controls are the guard: win from zero, loss above the floor, and draw from zero are right on
## both trees and must stay right.
##
##   godot --headless --path game --script res://tests/ranked_notice_sign_probe.gd

var _fail := 0
var _rd: GDScript
var _rp: GDScript
var _rs: GDScript
var _online: Node


func _init() -> void:
	_run.call_deferred()


func _check(name: String, got: String, want: String) -> void:
	var ok: bool = got == want
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> got %s, want %s" % [got, want]])
	if not ok:
		_fail += 1


func _set_points(pool: String, value: int) -> void:
	var block: Dictionary = _rs._ensure(pool)
	block["points"] = value


func _notice(outcome: int, pool: String) -> String:
	_rd._last_token = -1
	_rd._score(outcome, pool)
	var label: Variant = _online.get("_top_notice_label")
	if not is_instance_valid(label):
		return "<no notice label>"
	return (label as Label).text


func _run() -> void:
	_rd = load("res://core/ranked_duel.gd")
	_rp = load("res://core/ranked_points.gd")
	_rs = load("res://core/ranked_store.gd")
	# Never touch the save file, and pin the language so the label is the English one.
	_rd.set("persist", false)
	var assets: Node = root.get_node_or_null("/root/Assets")
	if is_instance_valid(assets):
		assets.set("lang", "e")
	_online = root.get_node_or_null("/root/Online")
	if not is_instance_valid(_online):
		print("FAIL no Online autoload")
		quit(1)
		return
	if not is_instance_valid(_online.get("_global_invite_layer")):
		_online.call("_build_global_invite_toast")
	if not is_instance_valid(_online.get("_global_invite_layer")):
		var layer := CanvasLayer.new()
		_online.add_child(layer)
		_online.set("_global_invite_layer", layer)

	var pool: String = _rp.POOL_COMPETITIVE
	var sandbox: String = _rp.POOL_SANDBOX

	# The defect: a loss at the zero floor moves nothing, so there is no delta to print.
	_set_points(pool, 0)
	_check("loss at the zero floor prints no delta", _notice(_rp.LOSS, pool), "Points: 0")

	# The same defect on the sandbox board, which has its own label.
	_set_points(sandbox, 0)
	_check("sandbox loss at the zero floor prints no delta", _notice(_rp.LOSS, sandbox), "Sandbox points: 0")

	# Controls: right on both trees, and they must stay right.
	_set_points(pool, 0)
	_check("win from zero", _notice(_rp.WIN, pool), "Points: 10 (+10)")
	_set_points(pool, 10)
	_check("loss above the floor", _notice(_rp.LOSS, pool), "Points: 5 (-5)")
	_set_points(pool, 0)
	_check("draw from zero", _notice(_rp.DRAW, pool), "Points: 5 (+5)")

	print("FAILS %d" % _fail)
	quit(0 if _fail == 0 else 1)
