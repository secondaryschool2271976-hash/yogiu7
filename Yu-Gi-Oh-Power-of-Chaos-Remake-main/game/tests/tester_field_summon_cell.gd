extends Node
## Cell: the Test screen's board is a board a real duel can produce.
##
## THE DEFECT THIS MEASURES. Card effect test wrote every board monster with the tutorial command
## 0xf4 (duel.gd _place_scenario_field -> duel_port_a.gd f403760 -> f5422b0), which writes the card
## into the zone and dispatches nothing. No summon happens, so no summon trigger fires and the
## per-zone bookkeeping the summon path writes (tribute_summoned, ss_idx) is never written. A card
## whose effect is "When this card is Normal Summoned" therefore looks DEAD in the screen while it
## works in a duel - the screen reports a board no duel can produce.
##
## THE ARM. One card, one board, two runs through the screen's own dict (DuelScenario.from_dict,
## the same conversion Game.open_card_effect_test feeds):
##   how="place"   what the screen did before this change
##   how="summon"  what it does now: the card is Normal Summoned through the engine's own
##                 descriptor builder (f57c800, the one the hand menu calls)
## The card is 2702 Marauding Captain: "When this card is Normal Summoned: You can Special Summon
## 1 Level 4 or lower monster from your hand." A second copy sits in the hand, so the trigger has
## a legal target in both runs and the only variable is how the card arrived.
##
## PASS: place -> one 2702 on the field, hand keeps both copies, no summon. summon -> one 2702 on
## the field AND the second copy Special Summoned into zone 1, out of the hand.
##
##   godot --headless --path game res://tests/tester_field_summon_cell.tscn -- --data=<pack>

const CARD := 2702
const FILLER := 2521

func _ready() -> void:
	var data := Paths.cmdline_value("data")
	if data == "":
		data = "/tmp/data"
	var a: Dictionary = _run(data, "place")
	var b: Dictionary = _run(data, "summon")
	print("=== place:  ", a)
	print("=== summon: ", b)
	var ok := true
	if int(a.get("zone0", 0)) != CARD:
		print("!! PLACE arm: card %d is not in zone 0 (%s)" % [CARD, str(a)])
		ok = false
	if int(a.get("zone1", 0)) != 0:
		print("!! PLACE arm: zone 1 is not empty - the placed card fired a summon trigger")
		ok = false
	if int(a.get("hand_copies", -1)) != 2:
		print("!! PLACE arm: the hand should still hold both copies (%s)" % str(a))
		ok = false
	if int(b.get("zone0", 0)) != CARD:
		print("!! SUMMON arm: card %d is not in zone 0 (%s)" % [CARD, str(b)])
		ok = false
	if int(b.get("zone1", 0)) != CARD:
		print("!! SUMMON arm: the Normal-Summon trigger did not fire (zone 1 empty) - the screen still lies")
		ok = false
	if int(b.get("hand_copies", -1)) != 0:
		print("!! SUMMON arm: the hand still holds a copy the trigger should have summoned (%s)" % str(b))
		ok = false
	print("CELL %s" % ("GREEN" if ok else "RED"))
	get_tree().quit(0 if ok else 1)


func _run(data: String, how: String) -> Dictionary:
	var duel = Duel.create(data, "yugi")
	if duel == null:
		print("!! Duel.create failed for --data=%s" % data)
		return {"error": "no duel"}
	# The shape Game.open_card_effect_test builds for normal_duel (game.gd card_test_scenario).
	var opts := {
		"game": "yugi",
		"first": 0,
		"hands": [[CARD, CARD], []],
		"field": [[{"card": CARD, "zone": 0, "c": 0, "how": how}], []],
	}
	var scen: DuelScenario = DuelScenario.from_dict(opts)
	var main := PackedInt32Array()
	for i in 36:
		main.append(FILLER + (i % 2))
	for i in 4:
		main.append(CARD)
	var defaults: Array[Dictionary] = [
		{"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": main.duplicate(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}]
	duel.start_normal(scen.build_decks(defaults), scen.first, 1234)
	if duel.deck_refusal != "":
		print("!! deck refused: ", duel.deck_refusal)
		return {"error": duel.deck_refusal}
	for w in scen.apply(duel):
		print("  warn: ", w)
	duel.run_until_idle(4000)
	var hand_after := _hand(duel, 0)
	var dialogs := 0
	for f in 120:
		duel.run_until_idle(20)
		if not duel.dialog_open.is_empty():
			dialogs += 1
			duel.answer_dialog(1)
			duel.run_until_idle(60)
	hand_after = _hand(duel, 0)
	var copies := 0
	for id in hand_after:
		if int(id) == CARD:
			copies += 1
	return {"how": how, "zone0": CustomDuelOps.zone_id(duel, 0, 0), "zone1": CustomDuelOps.zone_id(duel, 0, 1),
			"hand_after": hand_after, "hand_copies": copies, "dialogs": dialogs}


func _hand(duel, p: int) -> Array:
	var out: Array = []
	for i in CustomDuelOps.pile_count(duel, p, CustomDuelOps.LOC_HAND):
		out.append(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, CustomDuelOps.LOC_HAND, i)))
	return out
