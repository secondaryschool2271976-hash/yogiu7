extends Node
## duel_bugs_probe: reproduction instrument for the duel-mechanics defects the owner named on 2026-12-18.
##
## WHAT IT IS FOR. His list, in his words: a card comes down and disappears; a card disappears the moment it is
## destroyed (restated 12:55: «الكارت لما بيجي يتدمر بيختفي قبل ما يتدمر» - it goes BEFORE the destruction);
## a Spell activates and disappears; cards appear in the middle of the screen; Normal Monsters activate by
## themselves; and the draw feels like it happens twice («انت تحس حركه الكارت بيجي مرتين»).
##
## WHAT IT MEASURES. Two arms, one per run, on the real product board (replay_viewer + duel_presentation) driven
## by the real command machine (duel.exec_commands), never by hand-written event dictionaries:
##   ARM D  destroy a monster on the field and, for every frame, record what the board DRAWS in that zone, what
##          the table projects, what memory holds, and which overlays are alive. A frame where memory still
##          holds the card and the board draws nothing is a frame where the card has vanished while it is still
##          on the field.
##   ARM W  draw one card and, for every frame, count how many visible sprites carry that card's face and where
##          they are. Two visible copies, or a copy that arrives at the hand, leaves and arrives again, is the
##          "it drops twice" the owner describes. The event count is printed too, so the two candidates -
##          the draw emitted twice, or one event animated twice - can be told apart.
##
## LIMIT, stated because it decides what the number means: this box has no phone, and a frame count is not what
## his eye saw. It measures the board's own draw against the model on the same frames, which is the contract the
## vanish class lives in.
##
## Run: xvfb-run -a <godot> --path game res://tests/duel_bugs_probe.tscn -- --data=<data root> --arm=d|w

const VIEWER := preload("res://scenes/duel/replay_viewer.gd")
const RegionBatch := preload("res://scenes/duel/duel_region_batch.gd")
const DT := 1.0 / 60.0

const CARD_ID := 2555
const FILLER := 1255

var duel: Duel
var viewer: Node2D
var pres: Node2D
var cands: Array = []


func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k): return a.trim_prefix("--%s=" % k)
	return d


func _filler() -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in 40: out.append(FILLER)
	return out


func _card_of(tex) -> int:
	if tex == null: return -1
	for cid in cands:
		if CardDB.card_texture(cid) == tex or CardDB.card_texture(cid, true) == tex: return cid
	return -2


func _sprites(z: int) -> Array:
	var c: Vector2 = pres.zone(0, z)
	var out: Array = []
	for ch in viewer._board.get_children():
		if ch is Sprite2D and ch.position.distance_to(c) < 60.0:
			out.append(ch)
	return out


func _drawn(z: int) -> int:
	var found := -1
	for ch in _sprites(z):
		if ch.visible and ch.texture != null:
			var id := _card_of(ch.texture)
			if id >= 0: found = id
	return found


## The destruction is NOT a Sprite2D: _break_card adds a RegionBatch of shattered pieces, so an instrument that
## only reads sprites reports "nothing drawn" while the shatter is on screen. Counted separately so the two
## questions - is the card drawn, is anything drawn at all - are answered apart.
func _fx_near(z: int) -> int:
	var c: Vector2 = pres.zone(0, z)
	var n := 0
	for root in [pres, viewer._board]:
		for ch in root.get_children():
			if ch is RegionBatch and ch.positions.size() > 0:
				for at in ch.positions:
					if at.distance_to(c) < 260.0:
						n += 1
						break
	return n


func _mem(z: int) -> int:
	var o: Dictionary = DuelCardTable.memory_zone(duel, 0, z)
	return -1 if o.is_empty() else int(o.get("card", -1))


func _tab(z: int) -> int:
	var t: Dictionary = pres.table.field[0][z]
	return -1 if t.is_empty() else int(t.get("card", -1))


func _count_visible(n: Node, cid: int, out: Array) -> int:
	var found := 0
	if n is Sprite2D and n.visible and n.texture != null and _card_of(n.texture) == cid:
		found += 1
		out.append(str(n.position.round()))
	for ch in n.get_children():
		found += _count_visible(ch, cid, out)
	return found


func _pump() -> void:
	viewer._collect_visual_events()
	pres.advance(DT)
	viewer._redraw()


func _overlays() -> String:
	var ov := []
	for o in pres.overlays:
		var e: Dictionary = o.get("event", {})
		ov.append("%s@%s" % [str(e.get("mode", "?")), str(o.get("frame", 0))])
	return ",".join(ov)


func _ready() -> void:
	var data := _arg("data")
	if data == "":
		print("!! NO DATA: needs --data=<a data root holding common/duel/yugi_image.bin>; exits 2 rather than passing")
		get_tree().quit(2)
		return
	duel = Duel.create(data, "yugi")
	if duel == null:
		print("!! Duel.create failed on %s" % data)
		get_tree().quit(2)
		return
	duel.start_normal([{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()},
		{"main": _filler(), "side": PackedInt32Array(), "fusion": PackedInt32Array()}], 0, 1234)
	viewer = VIEWER.new("yugi", "replay")
	viewer._duel = duel
	add_child(viewer)
	if viewer._visual == null: viewer._setup_presentation()
	pres = viewer._visual
	pres.reset(duel)
	for cid in [CARD_ID, FILLER, 2556, 2620, 2521, 2522, 1504]:
		cands.append(cid)
	for i in 3: _pump()
	var arm := _arg("arm", "d")
	if arm == "w":
		_arm_draw()
	elif arm == "e":
		_arm_destroy_two()
	else:
		_arm_destroy()
	get_tree().quit(0)


## ARM D: a monster on the field, destroyed by the engine's own route, frame by frame.
func _arm_destroy() -> void:
	var index: int = duel.f401ad0(CARD_ID)
	var zone := DuelMem.zone(0, 0)
	duel.m.set_u16(zone, index & 0xfff)
	duel.m.set_u8(zone + 6, 0x02)
	pres.table.sync_from_memory(duel)
	viewer._redraw()
	print("SETUP zone0 mem=%d tab=%d drawn=%d" % [_mem(0), _tab(0), _drawn(0)])
	var ok: bool = CustomDuelOps.destroy_zone(duel, 0, 0)
	print("DESTROY destroy_zone(0,0) returned %s queue=%d" % [str(ok), duel.m.u16(DuelMem.QUEUE_COUNT)])
	var blank_while_on_field := 0
	var first_blank := -1
	var overlay_frames := 0
	var blank_before_overlay := 0
	var nothing_drawn := 0
	var first_nothing := -1
	for f in 40:
		duel.exec_commands()
		_pump()
		var m := _mem(0)
		var t := _tab(0)
		var d := _drawn(0)
		var ov := _overlays()
		if not ov.is_empty(): overlay_frames += 1
		var fx := _fx_near(0)
		if d < 0 and fx == 0 and f > 0:
			nothing_drawn += 1
			if first_nothing < 0: first_nothing = f
		if m >= 0 and d < 0:
			blank_while_on_field += 1
			if first_blank < 0: first_blank = f
			if ov.is_empty(): blank_before_overlay += 1
		if f < 32:
			print("F%02d mem=%d tab=%d drawn=%d fx=%d hides=%s overlays[%s] pending=%d active=%s" % [
				f, m, t, d, fx, str(pres.hides(pres.zone(0, 0))), ov, pres.pending.size(),
				str(pres.active.get("mode", "-"))])
	print("TALLY destroy blank_while_on_field=%d first_blank=%d blank_with_no_overlay=%d overlay_frames=%d nothing_drawn=%d first_nothing=%d" % [
		blank_while_on_field, first_blank, blank_before_overlay, overlay_frames, nothing_drawn, first_nothing])
	print("VERDICT %s" % ("THE ZONE GOES EMPTY WITH NOTHING DRAWN AT IT (card and shatter both absent)" if nothing_drawn > 0 else
		("card sprite absent while the shatter draws" if blank_while_on_field > 0 else "NOT REPRODUCED: the zone draws every frame memory holds the card")))


## ARM E: two destructions in the same tick, traced on the SECOND card. The engine does not wait for a
## destroy_effect (it is an overlay, not a blocking animation), so the second card's zone can be cleared in
## memory while its shatter is still queued behind the first one. If that window exists, the card is gone from
## the field before its own destruction is drawn - which is what he says he sees.
func _arm_destroy_two() -> void:
	for spec in [[0, CARD_ID], [1, 2556]]:
		var idx: int = duel.f401ad0(int(spec[1]))
		var at := DuelMem.zone(0, int(spec[0]))
		duel.m.set_u16(at, idx & 0xfff)
		duel.m.set_u8(at + 6, 0x02)
	pres.table.sync_from_memory(duel)
	viewer._redraw()
	print("SETUP zone0 mem=%d drawn=%d | zone1 mem=%d drawn=%d" % [_mem(0), _drawn(0), _mem(1), _drawn(1)])
	CustomDuelOps.destroy_zone(duel, 0, 0)
	CustomDuelOps.destroy_zone(duel, 0, 1)
	print("DESTROY x2 queue=%d" % duel.m.u16(DuelMem.QUEUE_COUNT))
	var blank := 0
	var first_blank := -1
	var fx_frames := 0
	for f in 44:
		duel.exec_commands()
		_pump()
		var m := _mem(1)
		var d := _drawn(1)
		var fx := _fx_near(1)
		if fx > 0: fx_frames += 1
		if d < 0 and fx == 0 and f > 0:
			blank += 1
			if first_blank < 0: first_blank = f
		if f < 40:
			print("G%02d zone1 mem=%d tab=%d drawn=%d fx=%d overlays[%s] active=%s" % [
				f, m, _tab(1), d, fx, _overlays(), str(pres.active.get("mode", "-"))])
	print("TALLY two-destroy zone1 blank_nothing_drawn=%d first_blank=%d fx_frames=%d" % [blank, first_blank, fx_frames])
	print("VERDICT %s" % ("THE SECOND CARD IS GONE BEFORE ITS OWN SHATTER DRAWS" if blank > 0 else
		"NOT REPRODUCED: the second card's shatter covers its zone"))


## ARM W: one draw, and how many times the card arrives on screen.
func _arm_w() -> void:
	pass


func _arm_draw() -> void:
	var pl0 := DuelMem.pl(0)
	var fidx: int = duel.f401ad0(FILLER)
	duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 0)
	duel.m.set_u8(pl0 + DuelMem.P_DECK_N, 4)
	for i in 4: duel.m.set_u16(pl0 + DuelMem.P_DECK + i * 4, fidx & 0xfff)
	pres.table.sync_from_memory(duel)
	viewer._redraw()
	for i in 2: _pump()
	print("DECK set deck_n=%d hand_n=%d top=%d" % [duel.m.u8(pl0 + DuelMem.P_DECK_N), duel.m.u8(pl0 + DuelMem.P_HAND_N),
		duel.cards.id_of(duel.m.u16(pl0 + DuelMem.P_DECK) & 0xfff)])
	var hand_before: int = duel.m.u8(DuelMem.pl(0) + 2)
	var drawn_id := FILLER
	var ok: int = CustomDuelOps.draw(duel, 0, 1)
	# The card the draw took, read from the hand slot that appeared.
	var hand_after: int = duel.m.u8(DuelMem.pl(0) + 2)
	var moving := int(duel.m.u16(DuelMem.MOVING_CARD)) & 0xfff
	print("DRAWSTATE moving_index=%d moving_id=%d hand_before=%d hand_after=%d" % [
		moving, duel.cards.id_of(moving), hand_before, hand_after])
	if drawn_id < 0 and moving >= 0:
		drawn_id = duel.cards.id_of(moving)
		cands.append(drawn_id)
	if hand_after > hand_before:
		var at := DuelMem.pl(0) + DuelMem.P_HAND + (hand_after - 1) * 4
		drawn_id = duel.cards.id_of(duel.m.u16(at) & 0xfff)
	print("DRAW returned=%d hand %d -> %d drawn_id=%d queue=%d" % [ok, hand_before, hand_after, drawn_id, duel.m.u16(DuelMem.QUEUE_COUNT)])
	viewer._collect_visual_events()
	var modes := []
	for e in pres.pending: modes.append(str(e.get("mode", "?")))
	print("EVENTS one draw produced: pending=%d modes=%s" % [pres.pending.size(), ",".join(modes)])
	var arrivals := 0
	var was_visible := false
	var two_at_once := 0
	var trace := 0
	for f in 50:
		duel.exec_commands()
		_pump()
		var pos := []
		var n := _count_visible(viewer, drawn_id, pos) if drawn_id >= 0 else 0
		if n > 1: two_at_once += 1
		if n >= 1 and not was_visible: arrivals += 1
		was_visible = n >= 1
		if f < 40:
			print("F%02d visible=%d at=%s pending=%d active=%s" % [f, n, str(pos), pres.pending.size(), str(pres.active.get("mode", "-"))])
	print("TALLY draw arrivals=%d frames_with_two_visible=%d" % [arrivals, two_at_once])
	print("VERDICT %s" % ("TWO ARRIVALS ON ONE DRAW" if arrivals > 1 else
		("TWO VISIBLE COPIES AT ONCE" if two_at_once > 0 else "ONE ARRIVAL: not reproduced at the board")))
