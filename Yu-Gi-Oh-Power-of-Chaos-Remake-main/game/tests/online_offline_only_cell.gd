extends Node
## Cell: an offline-only card cannot enter an online deck, and the same rule runs on the rival's deck.
##
## The rule is OnlineDeckGate.check()'s `offline_only` argument. The ids come from the card rows
## (CardDB.offline_only_ids()), so this cell passes them explicitly and does not depend on which cards
## carry the mark today: what is measured is the RULE, both arms, with the plain deck as its control.

const Gate := preload("res://core/online_deck_gate.gd")

var _checks := 0
var _fail := 0


func _check(what: String, state: bool) -> void:
	_checks += 1
	_fail += int(not state)
	print("%s %s" % ["PASS" if state else "FAIL", what])


func _deck(ids: Array) -> Dictionary:
	return {"main": ids.duplicate(), "fusion": [], "side": []}


## La forma en la que el dike del rival LLEGA DE VERDAD: lan_connect._deck_from_packet devuelve
## PackedInt32Array en las tres zonas, no Arrays. Esta celda medía el dike del rival con la forma
## GUARDADA y por eso pasaba mientras el producto rechazaba todo dike de rival como "empty"
## (medido 2026-12-16: {"ok":false,"reason":"empty","main":0} para un dike de 40 cartas recien
## llegado por el cable). Las dos formas se miden ahora, con su control en las dos.
func _wire_deck(ids: Array) -> Dictionary:
	return {"main": PackedInt32Array(ids), "fusion": PackedInt32Array(), "side": PackedInt32Array()}


func _ready() -> void:
	var plain: Array = []
	for i in 40:
		plain.append(1000 + i)
	var marked := 3981
	var with_marked: Array = plain.duplicate()
	with_marked[7] = marked

	# CONTROL: the same deck without the mark passes, so the refusal below is the mark and not the deck.
	var control: Dictionary = Gate.check(_deck(plain), null, [marked])
	_check("control: a deck with no marked card passes (%s)" % str(control.get("reason", "")), bool(control.get("ok", false)))

	var own: Dictionary = Gate.check(_deck(with_marked), null, [marked])
	_check("own deck: refused with reason offline_only", str(own.get("reason", "")) == "offline_only")
	_check("own deck: the refusal names the marked id (%s)" % str(own.get("ids", [])), (own.get("ids", []) as Array).has(marked))

	# THE RIVAL'S DECK GOES THROUGH THE SAME FUNCTION, IN A DIFFERENT TYPE. The saved deck is an
	# Array; the deck off the wire is PackedInt32Array. Both arms run, and the control runs in the
	# wire's type too, so a gate that reads one type and not the other cannot pass this cell again.
	var rival: Dictionary = Gate.check(_wire_deck(with_marked), null, [marked])
	_check("rival deck, the wire's type: the same rule refuses it", str(rival.get("reason", "")) == "offline_only")
	var rival_saved: Dictionary = Gate.check(_deck(with_marked), null, [marked])
	_check("rival deck, the saved type: the same rule refuses it", str(rival_saved.get("reason", "")) == "offline_only")
	var rival_plain: Dictionary = Gate.check(_wire_deck(plain), null, [marked])
	_check("rival deck, the wire's type, no mark: passes, so the refusal is the mark and not the type (%s)" % str(rival_plain.get("reason", "")), bool(rival_plain.get("ok", false)))

	# And with no marks configured at all - today's state until the three rows land - nothing is refused.
	var inert: Dictionary = Gate.check(_deck(with_marked), null, [])
	_check("no marks configured: the rule is inert, not a blanket refusal", bool(inert.get("ok", false)))

	var in_fusion: Array = plain.duplicate()
	var fusion: Dictionary = {"main": in_fusion, "fusion": [marked], "side": []}
	var f: Dictionary = Gate.check(fusion, null, [marked])
	_check("a marked card in the fusion zone is refused too", str(f.get("reason", "")) == "offline_only")

	print("ONLINE OFFLINE-ONLY: %d checks, %d failed" % [_checks, _fail])
	get_tree().quit(0 if _fail == 0 else 1)
