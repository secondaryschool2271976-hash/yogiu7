extends Node
## Cell: THE HAND-TAP GUARD'S SCOPE, as a predicate table. No duel, no display, no data pack.
##
## mobile_pointer._own_hand_card() decides which taps are stopped before the engine click, so its
## scope IS the fix: it was the hand alone, and his 18 Dec report showed a monster on his own field
## flipping on a tap. This asks the real predicate, on the real pointer instance Game builds, for
## every kind of hit _card_identity can produce ("duel:<p>:<loc>:<i>:<id>").
##
##   godot --headless --path game res://tests/hand_tap_guard_scope_cell.tscn -- --mobile-controls=true
## Exit 1 on any mismatch, 2 when the pointer was not built.

var _fails := 0
var _checks := 0


func _check(ok: bool, what: String) -> void:
	_checks += 1
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_fails += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	await get_tree().process_frame
	var ptr: Node = Game._mobile_pointer
	if not is_instance_valid(ptr):
		print("REFUSED no mobile_pointer: run with -- --mobile-controls=true")
		get_tree().quit(2)
		return
	# key -> must the guard cover it
	var cases := {
		"duel:0:11:2:1250": true,    # his hand
		"duel:0:0:2:1234": true,     # his monster zone
		"duel:0:5:1:1046": true,     # his Spell/Trap zone
		"duel:0:10:0:2592": true,    # his field spell zone
		"duel:0:0:2:0": false,       # an EMPTY zone is not a card
		"duel:0:5:1:0": false,       # same, Spell/Trap side
		"duel:1:0:2:1234": false,    # the rival's monster
		"duel:1:11:2:1250": false,   # the rival's hand
		"duel:0:13:0:0": false,      # the deck pile keeps its own path
		"duel:0:14:0:1234": false,   # the graveyard
		"duel:0:11": false,          # malformed
		"pile": false,
		"": false,
	}
	for key: String in cases:
		ptr.set("_touch_card", key)
		var got: bool = ptr._own_hand_card()
		_check(got == bool(cases[key]), "%s -> guard %s" % [key if key != "" else "(empty)", "covers" if got else "leaves alone"])
	ptr.set("_touch_card", "")
	print("guard scope: %d checks, %d failed" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
