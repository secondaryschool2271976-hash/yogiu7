extends "res://tests/duel_harness/duel_harness.gd"
## A pile flight that never lands (its event ended without `land`) leaves the flying object in
## `table.inflight` with `moving` set (duel_presentation.gd:1637 -> table.place). `objects_busy()`
## counts that object, and `_resync_idle_field` used to return on `objects_busy()` BEFORE reaching
## the leak scan further down, so the leak closed the only door that could clear it: the graveyard
## kept drawing its old top card and the field resync never ran again.
##
## Two cells and one safety cell:
##   A  injected leak: the flight must be cleared, and the stale pile image must then be repaired.
##   B  control, same pile disagreement with no leak: the 90-tick counter must still climb 1, 2, 3,
##      which is the backstop working as designed rather than being bypassed.
##   C  safety: with an event playing, a flight in `inflight` is live, not a leak, and must survive.
## Run with a display (the presentation builds textures in reset):
##   xvfb-run -a godot --path game res://tests/duel_harness/resync_leak_test.tscn -- --data=/tmp/gd2
var failed := 0

func _check(label: String, ok: bool) -> void:
	if ok: print("  OK   ", label)
	else:
		failed += 1
		print("  FAIL ", label)

func _run() -> void:
	await get_tree().process_frame
	var data := _arg("data")
	var duel: Duel = Duel.create(data, "yugi")
	var main := _filler()
	duel.start_normal([{"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}], 0, 1234)
	duel.run_until_idle(4000)
	var pres = load("res://scenes/duel/duel_presentation.gd").new("yugi")
	add_child(pres)
	pres.reset(duel)
	var t: DuelCardTable = pres.table
	var mem := DuelCardTable.memory_pile(duel, 0, DuelMem.LOC_GRAVE)
	var stale := int(mem["count"]) + 3

	# --- A: the leak blocks nothing any more ------------------------------------------------
	t.inflight[0][DuelMem.LOC_GRAVE] = {"card": 2500, "face": true, "defense": false, "owner": 0, "moving": true}
	t.piles[0][DuelMem.LOC_GRAVE] = {"count": stale, "top": 2500}
	_check("the injected flight makes the table busy (this is what closed the gate)", t.objects_busy())
	for i in 3:
		pres._resync_idle_field()
	_check("A1 the stuck flight is cleared with nothing playing", not t.inflight[0].has(DuelMem.LOC_GRAVE))
	var passes := 0
	while passes < 130 and int(t.piles[0][DuelMem.LOC_GRAVE]["count"]) != int(mem["count"]):
		pres._resync_idle_field()
		passes += 1
	_check("A2 the stale pile image is repaired once the leak is gone (%d passes)" % passes,
			int(t.piles[0][DuelMem.LOC_GRAVE]["count"]) == int(mem["count"]))

	# --- B: control, no leak: the backstop still needs its 90 ticks -------------------------
	t.piles[0][DuelMem.LOC_GRAVE] = {"count": stale, "top": 2500}
	pres._field_mismatch_ticks = 0
	var climbed: Array[int] = []
	for i in 3:
		pres._resync_idle_field()
		climbed.append(pres._field_mismatch_ticks)
	_check("B1 the control climbs 1,2,3 (backstop intact, not bypassed): %s" % str(climbed), climbed == [1, 2, 3])
	_check("B2 the pile is still stale after three passes, as designed", int(t.piles[0][DuelMem.LOC_GRAVE]["count"]) == stale)

	# --- C: safety, a flight that belongs to a playing event is not a leak ------------------
	pres.active = {"mode": "move", "frames": 30, "p": 0}
	t.inflight[1][DuelMem.LOC_GRAVE] = {"card": 2500, "face": true, "defense": false, "owner": 1, "moving": true}
	pres._resync_idle_field()
	_check("C1 a live flight is NOT cleared while an event is playing", t.inflight[1].has(DuelMem.LOC_GRAVE))
	pres.active.clear()
	pres._resync_idle_field()
	_check("C2 the same flight is cleared once the event is gone", not t.inflight[1].has(DuelMem.LOC_GRAVE))

	print("== RESYNC LEAK %d failed" % failed)
	get_tree().quit(1 if failed > 0 else 0)
