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
const Geometry := preload("res://scenes/duel/duel_geometry.gd")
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
			elif ch is Sprite2D and ch.visible and ch.texture != null and _card_of(ch.texture) == -2:
				# Effect art (explosion, shine, set flash): a sprite, not a card face. The destruction is drawn this
				# way on the battle route, so a reader that only counts card faces calls those frames empty.
				if ch.position.distance_to(c) < 120.0: n += 1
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


func _collect_ids(n: Node, out: Array) -> void:
	if n is Sprite2D and n.visible and n.texture != null:
		var id := _card_of(n.texture)
		var tag := "%s@%s" % [str(id), str(n.position.round())]
		if not out.has(tag): out.append(tag)
	for ch in n.get_children():
		_collect_ids(ch, out)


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


var _fails := 0


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["PASS" if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fails += 1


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
	elif arm == "sn":
		_arm_snatch()
	elif arm == "a2":
		_arm_activate()
	elif arm == "p":
		_arm_phantom()
	elif arm == "t":
		_arm_set_monster()
	elif arm == "n":
		_arm_summon()
	elif arm == "s":
		_arm_set_spell()
	elif arm == "m":
		_arm_move()
	elif arm == "b":
		_arm_battle()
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


## ARM T: a SET MONSTER (0xc4, face-up bit clear) - the arm where zone_stale actually runs. The card is placed
## face down, so the placement's own copy is a card BACK; the question is whether that copy is drawn and whether
## the zone keeps something drawn once the placement ends.
func _arm_set_monster() -> void:
	var pl0 := DuelMem.pl(0)
	var idx: int = duel.f401ad0(CARD_ID)
	duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 1)
	duel.m.set_u16(pl0 + DuelMem.P_HAND, idx & 0xfff)
	pres.table.sync_from_memory(duel)
	viewer._redraw()
	for i in 2: _pump()
	print("SETUP set-monster hand[0]=%d" % CARD_ID)
	duel.issue(0xc4, CARD_ID, 0x000, 0)
	print("ISSUE 0xc4 set zone0 queue=%d" % duel.m.u16(DuelMem.QUEUE_COUNT))
	var backs := 0
	var after := 0
	var settled := -1
	for f in 60:
		duel.exec_commands()
		_pump()
		var at: Vector2 = pres.zone(0, 0)
		var n_back := 0
		for ch in viewer._board.get_children():
			if ch is Sprite2D and ch.visible and ch.texture != null and ch.position.distance_to(at) < 60.0 \
					and _card_of(ch.texture) == -2:
				n_back += 1
		if n_back > 0: backs += 1
		if settled < 0 and str(pres.active.get("mode", "-")) == "-" and _tab(0) >= 0:
			settled = f
			after = n_back
		if f >= 18 and f < 40:
			var ids: Array = []
			_collect_ids(viewer, ids)
			print("T%02d zone0 tab=%d backs=%d active=%s drawn_ids=%s" % [f, _tab(0), n_back,
				str(pres.active.get("mode", "-")), str(ids)])
	print("TALLY set_monster frames_with_a_back_at_zone0=%d settled_frame=%d backs_when_settled=%d" % [
		backs, settled, after])
	print("VERDICT %s" % ("THE SET MONSTER IS DRAWN" if backs > 0 and after > 0 else
		("THE PLACEMENT DRAWS NOTHING" if backs == 0 else "THE ZONE IS EMPTY AFTER THE PLACEMENT")))


## ARM SN: Snatch Steal (1068). Two questions, kept apart: WHERE the stolen monster ends up (monster zone or S/T
## zone, in memory and in the table), and HOW MUCH LP the opponent gains on one standby tick of the clause.
func _arm_snatch() -> void:
	var m1 := DuelMem.zone(1, 0)
	duel.m.set_u16(m1, duel.f401ad0(CARD_ID) & 0xfff)
	duel.m.set_u8(m1 + 6, 0x02)
	var st := DuelMem.zone(0, 5)
	duel.m.set_u16(st, duel.f401ad0(1068) & 0xfff)
	duel.m.set_u8(st + 6, 0x02)
	pres.table.sync_from_memory(duel)
	viewer._redraw()
	for i in 2: _pump()
	print("SETUP p1 zone0 mem=%d | p0 zone5 mem=%d | lp p0=%d p1=%d" % [_mem_zone(0), _mem_zone(5),
		CustomDuelOps.get_lp(duel, 0), CustomDuelOps.get_lp(duel, 1)])
	CustomDuelOps.set_lp(duel, 0, 8000)
	CustomDuelOps.set_lp(duel, 1, 8000)
	var okc: bool = CustomEffectsSpells.can_activate(duel, 0, 1068, CustomDuelOps.LOC_FIELD_ST, 5, {"cmd_c5": true})
	print("CAN_ACTIVATE 1068 -> %s" % str(okc))
	var okr: bool = CustomEffectsSpells.resolve(duel, 0, 1068, CustomDuelOps.LOC_FIELD_ST, 5, {"cmd_c5": true})
	print("RESOLVE CustomEffectsSpells.resolve(1068) -> %s" % str(okr))
	for i in 6: _pump()
	var where := []
	for z in 11:
		var a := DuelCardTable.memory_zone(duel, 0, z)
		var b := DuelCardTable.memory_zone(duel, 1, z)
		if not a.is_empty(): where.append("p0z%d=%d" % [z, int(a.get("card", -1))])
		if not b.is_empty(): where.append("p1z%d=%d" % [z, int(b.get("card", -1))])
	print("AFTER snatch memory holds: %s" % str(where))
	var tab := []
	for z in 11:
		var t: Dictionary = pres.table.field[0][z]
		if not t.is_empty(): tab.append("p0z%d=%d" % [z, int(t.get("card", -1))])
	print("AFTER snatch table draws: %s" % str(tab))
	var lp_before := CustomDuelOps.get_lp(duel, 1)
	CustomEffectsSpells.on_standby_tick(duel, 1)
	var lp_after := CustomDuelOps.get_lp(duel, 1)
	print("STANDBY one tick with tp=1 (the opponent): opponent lp %d -> %d (delta %d)" % [lp_before, lp_after, lp_after - lp_before])
	CustomEffectsSpells.on_standby_tick(duel, 1)
	var lp_after2 := CustomDuelOps.get_lp(duel, 1)
	print("STANDBY second tick: opponent lp %d -> %d (delta %d)" % [lp_after, lp_after2, lp_after2 - lp_after])
	var zones := []
	for z in range(5, 11):
		var f: Dictionary = CustomDuelOps.zflags(duel, 0, z)
		if int(f.get("equip_from_opponent", 0)) != 0: zones.append("p0z%d=%d" % [z, int(f["equip_from_opponent"])])
	print("FLAGGED zones on p0: %s" % str(zones))


## ARM A2: a Spell ACTIVATED from the hand, run through to the Graveyard write. His point 2 - «بيختفي أول ما بطاقة
## السحر تتفعل». The only frame that would be his sentence is one where MEMORY HOLDS THE CARD AT THE ZONE and
## nothing is drawn at the zone: a card in flight is drawn, just not at the zone, and a portrait is drawn in the
## middle. So the portrait and the zone card are separated by POSITION, never by count.
func _arm_activate() -> void:
	var pl0 := DuelMem.pl(0)
	duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 1)
	duel.m.set_u16(pl0 + DuelMem.P_HAND, duel.f401ad0(2521) & 0xfff)
	pres.table.sync_from_memory(duel)
	viewer._redraw()
	for i in 2: _pump()
	var zone_at: Vector2 = pres.zone(0, 5)
	duel.issue(0xc5, 2521, 0x100, 0)
	print("ISSUE 0xc5 activate 2521 queue=%d" % duel.m.u16(DuelMem.QUEUE_COUNT))
	var holds_draws_nothing := 0
	var first_hn := -1
	var ever_at_zone := 0
	for f in 120:
		duel.exec_commands()
		_pump()
		var at_zone := 0
		var elsewhere := 0
		for ch in viewer._board.get_children():
			if ch is Sprite2D and ch.visible and ch.texture != null and _card_of(ch.texture) == 2521:
				if ch.position.distance_to(zone_at) < 60.0: at_zone += 1
				else: elsewhere += 1
		var mem := _mem_zone(5)
		if at_zone > 0: ever_at_zone += 1
		if mem == 2521 and at_zone == 0:
			holds_draws_nothing += 1
			if first_hn < 0: first_hn = f
		if f < 72:
			print("A2%02d mem=%d tab=%d at_zone=%d elsewhere=%d active=%s" % [f, mem, _tab_zone(5), at_zone,
				elsewhere, str(pres.active.get("mode", "-"))])
	print("TALLY activation frames_with_card_at_zone=%d frames_memory_holds_it_at_the_zone_and_nothing_drawn=%d first=%d" % [
		ever_at_zone, holds_draws_nothing, first_hn])
	print("VERDICT %s" % ("THE CARD IS GONE FROM ITS ZONE WHILE MEMORY HOLDS IT THERE" if holds_draws_nothing > 0
		else "the zone draws the card whenever memory holds it there"))


## ARM P: a card_effect naming a card that is nowhere - not on the field, not in the hand, not in the deck. This is
## symptom 4 ("cards appear in the middle of the screen") and symptom 5, and the ledger says the fix for it
## (f716e938) was measured as "no event produced" rather than as frames. This counts what is DRAWN at the middle of
## the board (525, 300) on every frame, which is the thing the eye sees.
func _arm_phantom() -> void:
	var centre := Vector2(525, 300)
	print("SETUP phantom card_effect for 2556, which is nowhere on the board")
	pres.enqueue({"kind": "card_effect", "mode": "card_effect", "p": 0, "card": 2556, "loc": 0, "c": 0}, duel)
	var frames_with_a_card_at_centre := 0
	var first := -1
	for f in 40:
		_pump()
		var n := 0
		for ch in viewer._board.get_children():
			if ch is Sprite2D and ch.visible and ch.texture != null and ch.position.distance_to(centre) < 80.0:
				if _card_of(ch.texture) != -2: n += 1
		if n > 0:
			frames_with_a_card_at_centre += 1
			if first < 0: first = f
		if f < 12:
			print("P%02d cards_at_centre=%d active=%s" % [f, n, str(pres.active.get("mode", "-"))])
	print("TALLY phantom frames_with_a_card_drawn_at_the_centre=%d first=%d" % [frames_with_a_card_at_centre, first])
	print("VERDICT %s" % ("A CARD IS DRAWN IN THE MIDDLE FOR A CARD THAT IS NOWHERE" if frames_with_a_card_at_centre > 0
		else "nothing is drawn in the middle for a card that is nowhere"))


## ARM N: a normal summon from the hand into monster zone 0 (0xc4, face-up bit set). Symptom 1 is "a card comes
## down and disappears": the placement hides its zone while its own copy is drawn, so the question is whether any
## frame after the card is on the field leaves the zone empty while the table and memory hold it.
func _arm_summon() -> void:
	var pl0 := DuelMem.pl(0)
	var idx: int = duel.f401ad0(CARD_ID)
	duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 1)
	duel.m.set_u16(pl0 + DuelMem.P_HAND, idx & 0xfff)
	pres.table.sync_from_memory(duel)
	viewer._redraw()
	for i in 2: _pump()
	print("SETUP summon hand[0]=%d zone0 mem=%d" % [CARD_ID, _mem(0)])
	duel.issue(0xc4, CARD_ID, 0x100, 0)
	print("ISSUE 0xc4 summon zone0 queue=%d" % duel.m.u16(DuelMem.QUEUE_COUNT))
	var blank_on_field := 0
	var first_blank := -1
	var settled := -1
	for f in 60:
		duel.exec_commands()
		_pump()
		var m := _mem(0)
		var t := _tab(0)
		var d := _drawn(0)
		if d >= 0 and settled < 0: settled = f
		var anywhere: Array = []
		var n_anywhere := _count_visible(viewer, CARD_ID, anywhere)
		if t >= 0 and d < 0 and n_anywhere == 0:
			blank_on_field += 1
			if first_blank < 0: first_blank = f
		if f < 34:
			var ids: Array = []
			_collect_ids(viewer, ids)
			print("N%02d zone0 mem=%d tab=%d drawn=%d active=%s drawn_ids=%s" % [f, m, t, d,
				str(pres.active.get("mode", "-")), str(ids)])
	print("TALLY summon first_drawn_frame=%d frames_table_holds_card_but_nothing_drawn=%d first_blank=%d" % [
		settled, blank_on_field, first_blank])
	# "At the zone" is not the same question as "on screen": a card in flight is at neither end. The tally above
	# counts only frames where the card is drawn NOWHERE while the table already holds it, which is the vanish.
	print("VERDICT %s" % ("THE CARD IS NOWHERE WHILE THE TABLE HOLDS IT" if blank_on_field > 0 else
		"the card is drawn somewhere on every frame the table holds it (in flight, then at the zone)"))


## ARM S: a Spell SET into a Spell/Trap zone (field zone 5) while monster zone 4 holds a different card, against
## the same set with zone 4 empty. BasicEffects.zone_stale clamps the zone to 0..4 and reads table.field[p][z], so
## a placement in zone 5-9 is judged against monster zone 4 - the wrong slot. What that would cost, if anything, is
## a frame fact: does the placement's own card copy get drawn.
func _mem_zone(z: int) -> int:
	var o: Dictionary = DuelCardTable.memory_zone(duel, 0, z)
	return -1 if o.is_empty() else int(o.get("card", -1))


func _tab_zone(z: int) -> int:
	var t: Dictionary = pres.table.field[0][z]
	return -1 if t.is_empty() else int(t.get("card", -1))


func _arm_set_spell() -> void:
	var with_monster := _arg("monster4", "1") == "1"
	if with_monster:
		var m4 := DuelMem.zone(0, 4)
		duel.m.set_u16(m4, duel.f401ad0(CARD_ID) & 0xfff)
		duel.m.set_u8(m4 + 6, 0x02)
	var pl0 := DuelMem.pl(0)
	var sidx: int = duel.f401ad0(2521)
	duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 1)
	duel.m.set_u16(pl0 + DuelMem.P_HAND, sidx & 0xfff)
	pres.table.sync_from_memory(duel)
	viewer._redraw()
	for i in 2: _pump()
	print("SETUP monster_zone4=%s hand[0]=2521" % str(with_monster))
	var activate := _arg("activate", "0") == "1"
	duel.issue(0xc5, 2521, 0x100 if activate else 0x00, 0)
	print("ISSUE 0xc5 %s spell zone5 queue=%d" % ["activate" if activate else "set", duel.m.u16(DuelMem.QUEUE_COUNT)])
	var backs := 0
	var face_frames := 0
	for f in 40:
		duel.exec_commands()
		_pump()
		var at: Vector2 = pres.zone(0, 5)
		var n_back := 0
		var n_face := 0
		for ch in viewer._board.get_children():
			if ch is Sprite2D and ch.visible and ch.texture != null and ch.position.distance_to(at) < 60.0:
				var id := _card_of(ch.texture)
				if id == -2: n_back += 1
				elif id >= 0: n_face += 1
		if n_back > 0: backs += 1
		if n_face > 0: face_frames += 1
		if f < 30:
			print("S%02d zone5 mem=%d tab=%d backs=%d faces=%d active=%s" % [f, _mem_zone(5), _tab_zone(5),
				n_back, n_face, str(pres.active.get("mode", "-"))])
	print("TALLY set_spell monster_zone4=%s frames_with_a_card_back_at_zone5=%d frames_with_a_face=%d" % [
		str(with_monster), backs, face_frames])
	print("VERDICT %s" % ("THE PLACEMENT ANIMATION DRAWS NO CARD COPY" if backs == 0 else "the placement draws its own copy"))


## ARM M: the generic move arm - a card that arrives in the hand from somewhere that is NOT the draw command
## (a search out of the deck, a return from the Graveyard). Same question as the draw, same frame assertions: does
## the destination hand slot draw a copy at rest while the flight's own copy is still in the air?
func _arm_move() -> void:
	var pl0 := DuelMem.pl(0)
	var fidx: int = duel.f401ad0(FILLER)
	duel.m.set_u8(pl0 + DuelMem.P_HAND_N, 0)
	duel.m.set_u8(pl0 + DuelMem.P_DECK_N, 4)
	for i in 4: duel.m.set_u16(pl0 + DuelMem.P_DECK + i * 4, fidx & 0xfff)
	pres.table.sync_from_memory(duel)
	viewer._redraw()
	for i in 2: _pump()
	print("SETUP move deck_n=%d hand_n=%d top=%d" % [duel.m.u8(pl0 + DuelMem.P_DECK_N),
		duel.m.u8(pl0 + DuelMem.P_HAND_N), duel.cards.id_of(duel.m.u16(pl0 + DuelMem.P_DECK) & 0xfff)])
	var got: int = CustomDuelOps.add_from_pile_to_hand(duel, 0, CustomDuelOps.LOC_DECK, 0)
	print("MOVE add_from_pile_to_hand(deck,0) returned %d queue=%d" % [got, duel.m.u16(DuelMem.QUEUE_COUNT)])
	var drawn_id := FILLER
	var two_at_once := 0
	var flight_frames := 0
	var hide_missing := 0
	var saw_flight := false
	var landing_frame := -1
	var after_landing := -1
	for f in 50:
		duel.exec_commands()
		_pump()
		var pos := []
		var n := _count_visible(viewer, drawn_id, pos)
		var mode := str(pres.active.get("mode", "-"))
		if n > 1: two_at_once += 1
		if mode == "move":
			saw_flight = true
			flight_frames += 1
			if not pres.hides(pres.hand(0, 0, 1)): hide_missing += 1
		elif saw_flight and landing_frame < 0:
			landing_frame = f
			after_landing = n
		if f < 40:
			print("M%02d visible=%d at=%s active=%s" % [f, n, str(pos), mode])
	print("TALLY move frames_with_two_visible=%d flight_frames=%d landing_frame=%d visible_after_landing=%d hide_missing=%d" % [
		two_at_once, flight_frames, landing_frame, after_landing, hide_missing])
	_check("move: no frame draws two visible copies of the arriving card", two_at_once == 0, "two_at_once=%d" % two_at_once)
	_check("move: the flight runs at least one frame", flight_frames > 0, "flight_frames=0")
	# NOT an assertion on this arm. The draw needs a hide because the engine writes the card into the hand BEFORE it
	# presents the motion; a search writes it only when the move lands (the table syncs on the landing frame), so
	# there is no copy at rest to double and no hide to add. Measured, not assumed: hide_missing=19 and
	# frames_with_two_visible=0 on the same run.
	print("NOTE move: no hide at the destination (hide_missing=%d) and none is needed - the card is not written into the hand until the move lands" % hide_missing)
	_check("move: exactly one copy is visible on the frame after the flight lands", after_landing == 1, "visible_after_landing=%d" % after_landing)
	print("RESULT %s" % ("GREEN" if _fails == 0 else "RED fails=%d" % _fails))


## ARM B: battle destruction, 0x7a (duel_port_a.gd:615) - its own handler and its own animation. The card is
## cleared from the zone at step 3, after a wait for the animation; the question is what the board shows on each
## frame in between, and whether the destruction is drawn on the frames where the card is not.
func _arm_battle() -> void:
	var index: int = duel.f401ad0(CARD_ID)
	var zone := DuelMem.zone(0, 0)
	duel.m.set_u16(zone, index & 0xfff)
	duel.m.set_u8(zone + 6, 0x02)
	pres.table.sync_from_memory(duel)
	viewer._redraw()
	print("SETUP zone0 mem=%d drawn=%d" % [_mem(0), _drawn(0)])
	duel.issue(0x7a, 0, 0, 0)
	print("ISSUE 0x7a zone0 queue=%d" % duel.m.u16(DuelMem.QUEUE_COUNT))
	var blank := 0
	var first_blank := -1
	var gone_at := -1
	var fx_at := -1
	var mem_cleared_at := -1
	var grave_first := -1
	for f in 60:
		duel.exec_commands()
		_pump()
		var m := _mem(0)
		var d := _drawn(0)
		var fx := _fx_near(0)
		if d < 0 and gone_at < 0: gone_at = f
		if fx > 0 and fx_at < 0: fx_at = f
		if m < 0 and mem_cleared_at < 0: mem_cleared_at = f
		if d < 0 and fx == 0 and f > 0:
			blank += 1
			if first_blank < 0: first_blank = f
		var grave_pos: Vector2 = Geometry.GRAVE[0]
		var at_grave := 0
		for ch in viewer._board.get_children():
			if ch is Sprite2D and ch.visible and ch.texture != null and ch.position.distance_to(grave_pos) < 50.0 \
					and _card_of(ch.texture) == CARD_ID:
				at_grave += 1
		if at_grave > 0 and grave_first < 0: grave_first = f
		if f < 34:
			print("B%02d mem=%d tab=%d drawn=%d fx=%d grave=%d active=%s" % [f, m, _tab(0), d, fx, at_grave,
				str(pres.active.get("mode", "-"))])
	print("TALLY battle sprite_gone_at=%d fx_first_at=%d memory_cleared_at=%d blank_nothing_drawn=%d first_blank=%d card_first_drawn_in_the_grave_at=%d" % [
		gone_at, fx_at, mem_cleared_at, blank, first_blank, grave_first])
	print("VERDICT %s" % ("THE CARD GOES BEFORE ITS DESTRUCTION IS DRAWN" if (gone_at >= 0 and (fx_at < 0 or fx_at > gone_at)) else
		("NOTHING DRAWN AT THE ZONE WHILE THE CARD IS GONE" if blank > 0 else "the destruction covers every frame the card is gone")))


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
	var saw_flight := false
	var landing_frame := -1
	var after_landing := -1
	var flight_frames := 0
	var hide_missing := 0
	for f in 50:
		duel.exec_commands()
		_pump()
		var pos := []
		var n := _count_visible(viewer, drawn_id, pos) if drawn_id >= 0 else 0
		var mode := str(pres.active.get("mode", "-"))
		if n > 1: two_at_once += 1
		if n >= 1 and not was_visible: arrivals += 1
		was_visible = n >= 1
		if mode == "move":
			saw_flight = true
			flight_frames += 1
			if not pres.hides(pres.hand(0, 0, 1)): hide_missing += 1
		elif saw_flight and landing_frame < 0:
			landing_frame = f
			after_landing = n
		if f < 40:
			var ids: Array = []
			_collect_ids(viewer, ids)
			print("F%02d visible=%d at=%s active=%s drawn_ids=%s card=%s" % [f, n, str(pos), mode, str(ids), str(pres.active.get("card", "-"))])
	print("TALLY draw arrivals=%d frames_with_two_visible=%d flight_frames=%d landing_frame=%d visible_after_landing=%d hide_missing=%d" % [
		arrivals, two_at_once, flight_frames, landing_frame, after_landing, hide_missing])
	# FRAME assertions, not event assertions: a cell that counts draw events passes on the tree that draws the card
	# twice, which is the mistake this branch exists to stop.
	_check("no frame draws two visible copies of the drawn card", two_at_once == 0, "two_at_once=%d" % two_at_once)
	_check("the flight runs at least one frame (the assertion above is not vacuous)", flight_frames > 0, "flight_frames=0")
	_check("the destination slot is hidden on every frame of the flight", hide_missing == 0, "hide_missing=%d" % hide_missing)
	_check("exactly one copy is visible on the frame after the flight lands", after_landing == 1, "visible_after_landing=%d" % after_landing)
	print("RESULT %s" % ("GREEN" if _fails == 0 else "RED fails=%d" % _fails))
	# arrivals counts visible FACE transitions, and the flight draws the card BACK for its first half, so arrivals=2
	# on a tree where nothing is wrong. The verdict is on the two frame facts, not on that counter.
	print("VERDICT %s" % ("TWO COPIES OR A DRAWN-THROUGH SLOT" if (two_at_once > 0 or hide_missing > 0) else "ONE ARRIVAL: the card reaches the hand once"))
