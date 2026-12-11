extends "res://tests/duel_harness/duel_harness.gd"
## The grave/effect flash handler (duel_port_a.f405f90) bails out when the command names a card id the
## table cannot resolve. index_of returns 0xffff for such an id, and without the bail the handler
## presents a card_effect carrying 0xffff, which draws CardDB's UNKNOWN face at the field centre - the
## blank panel in the player report. Run:
##   godot --headless --path game res://tests/duel_harness/field_effect_bail_test.tscn -- --data=/tmp/gd2
var failed := 0

func _check(label: String, ok: bool) -> void:
	if ok: print("  OK   ", label)
	else:
		failed += 1
		print("  FAIL ", label)

func _run() -> void:
	await get_tree().process_frame
	var data := _arg("data")
	var bad := 60000
	var duel: Duel = Duel.create(data, "yugi")
	var mainc := _filler()
	duel.start_normal([{"main": mainc, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}], 0, 1234)
	duel.run_until_idle(4000)
	_check("the table refuses %d" % bad, duel.cards.index_of(bad) == 0xffff)
	duel.events.clear()
	duel.m.set_u16(DuelMem.CMD, 0)
	duel.m.set_u16(DuelMem.CMD + 2, bad)
	duel.m.set_u16(DuelMem.CMD + 4, 0xe)
	duel.m.set_u16(DuelMem.CMD + 6, 0)
	duel.set_step(0)
	var rc: int = duel.f405f90()
	var kinds: Array = []
	for e in duel.events:
		kinds.append(str(e.get("kind", "")))
	_check("no card_effect is presented", not ("card_effect" in kinds))
	_check("nothing else is presented either", kinds.is_empty())
	_check("the handler finishes instead of stepping", rc == 0 and not duel.is_running())
	# Driven: step 0 presents nothing either way, so the single call above cannot separate the fix from
	# the unfixed handler. Drive all four steps and look for the id the flash would carry.
	duel.events.clear()
	for st in 4:
		duel.m.set_u16(DuelMem.CMD, 0)
		duel.m.set_u16(DuelMem.CMD + 2, bad)
		duel.m.set_u16(DuelMem.CMD + 4, 0xe)
		duel.m.set_u16(DuelMem.CMD + 6, 0)
		duel.set_step(st)
		duel.f405f90()
	var flashed: Array = []
	for e in duel.events:
		if str(e.get("kind", "")) == "card_effect":
			flashed.append(int(e.get("card", -1)))
	_check("no card_effect carries 0xffff (unfixed handler presents one at step 2)", not (0xffff in flashed))
	print("== FIELD EFFECT BAIL %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)
