extends Node
## Cell: LA VENTANA DE LISTA SOLO RETIENE EL TOQUE DENTRO DE SU MARCO.
##
## SITE UNDER TEST: scenes/duel/normal_duel.gd handle_mobile_touch (:1471-1490), the door the phone's
## pointer uses for the two Node2D windows. Before this it fed every touch to the list window and
## returned true whatever the point, so with a list open asking for a hand card the tap on the hand
## died in the door: the window ignored it (its _input only acts inside its own frame) and the pointer
## never saw it. The duel could not be finished.
##
## WHAT IT MEASURES, on the real function:
##   outside_not_swallowed   a touch on a hand card (bottom row, outside the window) returns false, so
##                           the pointer dispatches it and the engine can answer from the hand.
##   outside_window_untouched the window was never fed that event (no _input call).
##   inside_swallowed        a touch inside the frame still returns true and still reaches the window.
##   (the dialog arm is not measured here: captures_board_hover reads the box's own textures and
##   items, so it needs the content pack. It is one line in the recipe, not a hole in the claim.)
##   source_gate_present     the two gate expressions are in the function (guard against a silent revert).
##
## WHAT IT DOES NOT MEASURE: it does not play a duel (the content pack is not on this box), so it does
## not prove the engine accepts the hand click as the answer to the pick. That is the pack-side recipe.
## The dialog arm needs a real Duel to reach the branch (_duel is typed Duel and Duel.create needs the
## pack), so only its predicate is measured here.
##
## RUN:  xvfb-run -a <godot> --path game --rendering-driver opengl3 --resolution 800x600 \
##           res://tests/zz_list_window_gate_cell.tscn

var _fails := 0
var _checks := 0


class StubListWindow extends "res://scenes/duel/duel_list_window.gd":
	## The real class for geometry (_top_left/size), with _input recorded instead of acted on.
	var events: Array = []
	func _input(event: InputEvent) -> void:
		events.append(event)


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", name, detail])


func _touch(x: int, y: int) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.pressed = true
	e.position = Vector2(x, y)
	return e


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	# NOT ADDED TO THE TREE ON PURPOSE: normal_duel._ready builds the whole board and needs a game
	# screen (it crashes bare). handle_mobile_touch needs no tree, so the door is measured directly.
	var nd: Node2D = load("res://scenes/duel/normal_duel.gd").new("yugi", -1)

	var lw := StubListWindow.new()
	lw.center = Vector2i(400, 300)
	nd.set("_list_window", lw)

	# A hand card sits along the bottom of an 800x600 board; the window is centred at (400,300).
	var hand_point := Vector2i(400, 520)
	var inside_point := Vector2i(400, 300)
	var tl := lw._top_left()
	var br := tl + lw.size
	_check("geometry", not Rect2i(tl, lw.size).has_point(hand_point) and Rect2i(tl, lw.size).has_point(inside_point),
		"frame=%d,%d..%d,%d hand=%d,%d" % [tl.x, tl.y, br.x, br.y, hand_point.x, hand_point.y])

	var got_outside: bool = nd.call("handle_mobile_touch", _touch(hand_point.x, hand_point.y), Vector2(hand_point))
	_check("outside_not_swallowed", got_outside == false, "returned=%s" % str(got_outside))
	_check("outside_window_untouched", lw.events.is_empty(), "events=%d" % lw.events.size())

	var got_inside: bool = nd.call("handle_mobile_touch", _touch(inside_point.x, inside_point.y), Vector2(inside_point))
	_check("inside_swallowed", got_inside == true, "returned=%s" % str(got_inside))
	_check("inside_window_fed", lw.events.size() == 1, "events=%d" % lw.events.size())

	var src := (load("res://scenes/duel/normal_duel.gd") as Script).source_code
	var list_gate := src.contains("Rect2i(_list_window._top_left(), _list_window.size).has_point")
	var dialog_gate := src.contains("if not _dialog_box.captures_board_hover(scene_pos):")
	_check("source_gate_present", list_gate and dialog_gate, "list=%s dialog=%s" % [str(list_gate), str(dialog_gate)])

	nd.free()
	print("EXIT fails=%d checks=%d" % [_fails, _checks])
	get_tree().quit(1 if _fails > 0 else 0)
