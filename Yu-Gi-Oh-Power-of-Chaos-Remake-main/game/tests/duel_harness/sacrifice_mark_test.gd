extends "res://tests/duel_harness/duel_harness.gd"
## Why does the tribute mark land in the wrong place?
## `_render_sacrifice` (duel_presentation.gd:1523) draws `eff_set_y` at `s["center"]`, which `_new_sacrifice`
## (:1434) computes ONCE from `zone(p, z)` at creation (:744, key "p:zone"). This prints, per frame, the entry
## key, the stored centre, the zone's CURRENT position, the card actually in that zone, the release flag and the
## counter - so "the centre is stale" and "the entry outlives its clear" can be told apart.
## Run: xvfb-run -a godot --path game res://tests/duel_harness/sacrifice_mark_test.tscn -- --data=/tmp/data_full/data

func _mark_state(pres, t: DuelCardTable, label: String) -> void:
	var rows: Array = []
	for key in pres._sacrifice.keys():
		var s: Dictionary = pres._sacrifice[key]
		var c: Vector2 = s.get("center", Vector2.ZERO)
		var parts: PackedStringArray = str(key).split(":")
		var p: int = int(parts[0]) if parts.size() > 0 else 0
		var z: int = int(parts[1]) if parts.size() > 1 else 0
		var live: Vector2 = DuelGeometry.zone(p, z) if z < 11 else Vector2(-1, -1)
		var in_zone: int = int(t.field[p][z].get("card", -1)) if z < 11 and not t.field[p][z].is_empty() else -1
		rows.append("%s stored=(%d,%d) live=(%d,%d) %s card=%d rel=%s ctr=%d" % [str(key), int(c.x), int(c.y),
			int(live.x), int(live.y), "STALE" if live != Vector2(-1, -1) and live != c else "ok",
			in_zone, str(s.get("release", false)), int(s.get("counter", -1))])
	print("  MARK %s entries=[%s]" % [label, " ; ".join(rows)])

func _run() -> void:
	await get_tree().process_frame
	var data := _arg("data")
	var duel: Duel = Duel.create(data, "yugi")
	duel.start_normal([{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}], 0, 1234)
	duel.run_until_idle(4000)
	var viewer = preload("res://scenes/duel/replay_viewer.gd").new("yugi", "replay")
	viewer._duel = duel
	add_child(viewer)
	if viewer._visual == null:
		viewer._setup_presentation()
	var pres = viewer._visual
	var t: DuelCardTable = pres.table
	var index: int = int(duel.m.u16(DuelMem.pl(0) + DuelMem.P_HAND)) & 0xfff
	duel.m.set_u16(DuelMem.zone(0, 2), index)
	t.field[0][2] = {"card": duel.cards.id_of(index), "face": true, "defense": false, "owner": 0}
	t.revision += 1
	viewer._redraw()
	_mark_state(pres, t, "before any mark")
	# The engine's own event for a sacrifice mark (duel_port_b.gd:79).
	pres.enqueue({"kind": "zone_marker", "type": 0, "p": 0, "zone": 2}, duel)
	for i in 4:
		pres.advance(1.0 / 30.0)
		_mark_state(pres, t, "mark f%d" % (i + 1))
	# The board changes under the mark.
	t.field[0][2] = {"card": 2521, "face": true, "defense": false, "owner": 0}
	t.revision += 1
	for i in 3:
		pres.advance(1.0 / 30.0)
		_mark_state(pres, t, "zone changed f%d" % (i + 1))
	# Does a clear for that key remove it?
	pres.enqueue({"kind": "zone_marker_clear", "p": 0}, duel)
	for i in 2:
		pres.advance(1.0 / 30.0)
		_mark_state(pres, t, "after clear f%d" % (i + 1))
	# A mark whose zone is a HAND slot (loc 11), the shape the fusion-material event uses.
	pres.enqueue({"kind": "zone_marker", "type": 0, "p": 0, "zone": 11}, duel)
	for i in 2:
		pres.advance(1.0 / 30.0)
		_mark_state(pres, t, "hand-slot mark f%d" % (i + 1))
	print("== SACRIFICE MARK done")
	get_tree().quit(0)
