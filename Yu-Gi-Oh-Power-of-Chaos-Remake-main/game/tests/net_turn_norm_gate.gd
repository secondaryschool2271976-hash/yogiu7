extends Node
## Gate: the op-23 turn normalisation, called directly with fixed inputs.
##
## _net_flag_turn_norm(duel, key, value, sender_turn) is the arithmetic half of the op-23 flag-echo fix: the sender's
## turn travels with the packet and the receiver stores local_turn + (received - sender_turn), so its own comparison
## at custom_card_effects.gd:1264 stays true. This gate calls it with known inputs and asserts the outputs.
##
## WHAT THIS DOES NOT PROVE: the echo half. A packet arriving for a card this machine already holds, and whether the
## echo is suppressed, needs two clients on a machine that reaches a summon. Nothing here touches that, and no green
## from this file may be cited as evidence for it.
##
## A scene, not a --script: custom_duel_ops.gd references the Assets autoload, which is not registered in script mode,
## so loading it there fails to compile with "Identifier not found: Assets" and the function is unreachable.
##
## The duel argument is read only through turn_number(), which calls duel.m.u16(0xa133f0) on the Core path, so a stub
## with that one method gives a known local_turn and no engine instance is needed.
##
## Run: godot --headless --path <game> res://tests/net_turn_norm_gate.tscn
## Exit code 0 = every case behaved as documented, 1 = at least one did not.

const LOCAL_TURN := 2

var _failures := 0
var _cases := 0


class StubMem:
	extends RefCounted
	var turn_value: int = 1
	func u16(_addr: int) -> int:
		return turn_value


class StubDuel:
	extends RefCounted
	var m: StubMem = StubMem.new()


func _ready() -> void:
	var duel: StubDuel = StubDuel.new()
	duel.m.turn_value = LOCAL_TURN
	print("gate: stub local_turn=%d" % LOCAL_TURN)

	_expect("plain int", CustomDuelOps._net_flag_turn_norm(duel, "summoned_turn", 5, 1), 6)
	_expect_array("turn+zone array", CustomDuelOps._net_flag_turn_norm(duel, "attacked_turn", [5, 3], 1), [6, 3])
	_expect("already local", CustomDuelOps._net_flag_turn_norm(duel, "summoned_turn", LOCAL_TURN, LOCAL_TURN), LOCAL_TURN)

	var earlier: Variant = CustomDuelOps._net_flag_turn_norm(duel, "summoned_turn", 1, 3)
	_cases += 1
	if not (earlier is int or earlier is float):
		_failures += 1
		printerr("NET TURN NORM: earlier-than-local returned a non-number: %s" % str(earlier))
	elif int(earlier) < 1:
		_failures += 1
		printerr("NET TURN NORM: earlier-than-local: got %d, which is below 1 - the normalisation walked the turn backwards" % int(earlier))
	else:
		print("gate: earlier-than-local -> %d (>= 1)" % int(earlier))

	_expect("non _turn key", CustomDuelOps._net_flag_turn_norm(duel, "attacked", 5, 1), 5)
	_expect("sender turn 0", CustomDuelOps._net_flag_turn_norm(duel, "summoned_turn", 5, 0), 5)
	_expect("bool passes through", CustomDuelOps._net_flag_turn_norm(duel, "summoned_turn", true, 1), true)

	print("gate: %d cases, %d failures" % [_cases, _failures])
	if _failures == 0:
		print("NET TURN NORM GATE PASS (arithmetic half only - the echo half is NOT covered)")
	else:
		print("NET TURN NORM GATE FAIL failures=%d" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _expect(what: String, got: Variant, want: Variant) -> void:
	_cases += 1
	if got == want:
		print("gate: %s -> %s" % [what, str(got)])
		return
	_failures += 1
	printerr("NET TURN NORM: %s: expected %s, got %s" % [what, str(want), str(got)])


func _expect_array(what: String, got: Variant, want: Array) -> void:
	_cases += 1
	if got is Array and (got as Array) == want:
		print("gate: %s -> %s" % [what, str(got)])
		return
	_failures += 1
	printerr("NET TURN NORM: %s: expected %s, got %s" % [what, str(want), str(got)])
