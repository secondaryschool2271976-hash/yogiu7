extends Node
## terrain_probe: direct-call proof for the terrain write path, in two halves.
##
## HALF 1, the table: f542ce0 (duel_port_c.gd:384) is the engine's card-id to terrain table.
##   It must answer 14 for 1547 Fusion Gate (0x60b) and 0 for 2846 Necrovalley (0xb1e).
## HALF 2, the writer: f402fa0 (duel_port_a.gd:199) is the 0x11 handler and the only writer of
##   the terrain nibble at 0xa133ec. Driven with the command argument cmd_a() set, it must put
##   that value in the low nibble.
##
## LIMIT, stated here because it is the whole honesty of this probe: this proves the TABLE and
## the WRITER. It does not prove that the engine's own dispatch issues 0x11 for a native field
## card, which is runtime data no probe of this shape can reach. A green here means the pieces
## the dedent in f556820 hands the command are sound, not that a player's activation arrives.
##
## RUN:
##   godot --path game res://tests/field_terrain_direct/field_terrain_direct.tscn -- --data=<pack> --game=yugi
var data_dir := "/tmp/dataext/data"
var game := "yugi"
var duel: Duel


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--data="):
			data_dir = a.substr(7)
		elif a.begins_with("--game="):
			game = a.substr(7)
	Paths.data_dir = data_dir
	Assets.reindex()
	duel = Duel.create(data_dir, game)
	var decks: Array[Dictionary] = []
	for p2 in 2:
		var main := PackedInt32Array()
		for id in [40, 81, 2694, 474]:
			main.append(id)
		while main.size() < 40:
			main.append(2500)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array([2694])})
	duel.start_normal(decks, 0, 1234)
	for w in 30:
		duel.frame()

	print("TERRAINPROBE game=%s table_1547=%d table_2846=%d table_329=%d table_334=%d" % [
		game, duel.f542ce0(1547), duel.f542ce0(2846), duel.f542ce0(0x149), duel.f542ce0(0x14e)])
	var nibble := duel.m.u16(0xa133ec) & 15
	print("TERRAINPROBE before nibble=%d" % nibble)
	# HALF 2: drive the 0x11 handler with its argument, the way a command would.
	duel.m.set_u16(DuelMem.CMD + 2, 14)
	duel.events.clear()
	duel.call("f402fa0")
	var after := duel.m.u16(0xa133ec) & 15
	var kinds := []
	for e in duel.events:
		kinds.append(str(e.get("kind", "?")))
	print("TERRAINPROBE after_arg14 nibble=%d events=%s" % [after, str(kinds)])
	# The control that makes the write mean something: a zero argument must put zero there,
	# which is exactly the clear the dedent guards against for custom field cards.
	duel.m.set_u16(DuelMem.CMD + 2, 6)
	duel.call("f402fa0")
	print("TERRAINPROBE after_arg6 nibble=%d" % (duel.m.u16(0xa133ec) & 15))
	duel.m.set_u16(DuelMem.CMD + 2, 0)
	duel.call("f402fa0")
	print("TERRAINPROBE after_arg0 nibble=%d (the clear the dedent avoids for ids above 0x60b)" % (duel.m.u16(0xa133ec) & 15))
	get_tree().quit(0)
