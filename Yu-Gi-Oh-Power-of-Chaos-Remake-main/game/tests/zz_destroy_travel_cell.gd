extends Node
## zz_destroy_travel_cell: A DESTROYED CARD MUST TRAVEL TO THE GRAVEYARD, NOT VANISH AND REAPPEAR.
##
## THE DEFECT IT MEASURES (owner's words, 20 Dec: «الكارت بيختفي وبعدين بيروح الجراف»). The destroy route wrote the
## card into the Graveyard and then presented the motion with `instant: true`, so the presentation jumped the card
## from its zone to the pile: one frame with nothing drawn, then the card at the pile while no flight existed.
## The fix (edf69490) drops that flag, so the zone_to_grave arm builds the flight it already knows how to build,
## and the pile withholds the arriving card until it lands (duel_presentation.pile_arrivals, replay_viewer:1346).
##
## WHY THIS CELL EXISTS AT ALL: the commit that fixed it cites tests/duel_destroy_travel_probe.gd, which is not in
## the tree on any branch. So the property has not been re-run since the 28 Dec restore put the file back. This is
## that arm, rebuilt against the real consumer.
##
## HOW IT DRIVES IT: no engine destroy call and no field plumbing - the producer's own event is posted verbatim
## through the real consumer (duel_port_a.gd:592-596 posts exactly this dict for the zone_to_grave route), with
## the Graveyard memory already holding the arriving card the way the engine writes it before presenting. Then the
## real viewer is ticked one frame at a time (replay_viewer._process -> _advance_visual) and every frame is read
## the same way the viewer reads it: the pile draws `count - arrivals` and takes its top from _pile_top_below.
##
## WHAT IT PRINTS: one line per frame, then the verdict
##   DESTROY_TRAVEL flight_frames=N nowhere_frames=N two_visible_frames=N arrivals_left=N
## Before the fix: nowhere_frames>=1 and two_visible_frames>0. After: nowhere_frames is the shatter's own frames,
## two_visible_frames=0, and the flight runs from the zone to the pile.
##
## Run:
##   xvfb-run -a <godot> --path game res://tests/zz_destroy_travel_cell.tscn -- --data=<shipped_data>

const VIEWER := preload("res://scenes/duel/replay_viewer.gd")

var data_dir := "/tmp/shipped_data"
var game := "yugi"
var duel: Duel
var viewer: Node2D
var pres: Node2D
var vp: SubViewport
var _fails := 0
var _checks := 0

var monster_id := 0
var other_id := 0


func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k): return a.trim_prefix("--%s=" % k)
	return d


func _check(label: String, ok: bool, extra := "") -> void:
	_checks += 1
	if not ok: _fails += 1
	print("  %s %s%s" % ["OK  " if ok else "FAIL", label, ("" if extra == "" else "  [" + extra + "]")])


func _name(id: int) -> String:
	var row: Dictionary = CardDB.by_id(id)
	if row.is_empty(): return "?"
	return str((row.get("names", {}) as Dictionary).get("eng", "?"))


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	data_dir = _arg("data", data_dir)
	game = _arg("game", game)
	Paths.data_dir = data_dir
	Assets.reindex()
	duel = Duel.create(data_dir, game)
	if duel == null:
		print("REFUSED: no duel for %s at %s" % [game, data_dir])
		get_tree().quit(2)
		return
	_pick_cards()
	_build_board()
	_build_presentation()
	await _arm_one_destroy("A", false)
	await _arm_one_destroy("B", true)
	await _arm_two_destroys()
	await _arm_instant_flag()
	print("== DESTROY TRAVEL %s checks=%d failed=%d" % [game, _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


## Cards come from the loaded table, never from a hardcoded guess.
func _pick_cards() -> void:
	var monsters: Array[int] = []
	for i in 4096:
		var id: int = duel.cards.id_of(i)
		if id <= 0: continue
		var row: Dictionary = CardDB.by_id(id)
		if row.is_empty(): continue
		if str(row.get("category", "")) == "monster": monsters.append(id)
		if monsters.size() >= 4: break
	if monsters.is_empty():
		print("REFUSED: no monster row in the table")
		get_tree().quit(2)
		return
	monster_id = monsters[0]
	other_id = monsters[1] if monsters.size() > 1 else monsters[0]
	print("PICK monster=%d(%s) other=%d(%s)" % [monster_id, _name(monster_id), other_id, _name(other_id)])
	_check("two distinct monster rows are in the table", monster_id > 0 and other_id > 0 and monster_id != other_id)


func _build_board() -> void:
	var decks: Array[Dictionary] = []
	for p in 2:
		var main := PackedInt32Array()
		for id in [monster_id, other_id, monster_id, other_id, monster_id]:
			main.append(id)
		while main.size() < 40:
			main.append(other_id)
		decks.append({"main": main, "side": PackedInt32Array(), "fusion": PackedInt32Array()})
	duel.start_normal(decks, 0, 1234)
	var warnings := duel.apply_scenario({
		"hands": [[], []],
		"field": [[{"zone": 0, "card": monster_id, "c": 0}], []],
		"grave": [[], []],
		"lp": [8000, 8000],
	})
	for w in warnings: print("SCENARIO WARNING %s" % w)
	var placed_at := -1
	for i in 400:
		duel.frame()
		if i > 10 and not duel.is_running() and duel.m.u16(DuelMem.QUEUE_COUNT) == 0 and CustomDuelOps.zone_id(duel, 0, 0) == monster_id:
			placed_at = i
			break
	print("BOARD placed_at=%d zone0=%d grave_n=%d" % [placed_at, CustomDuelOps.zone_id(duel, 0, 0), _grave_count(0)])
	_check("zone 0 holds the monster", CustomDuelOps.zone_id(duel, 0, 0) == monster_id)
	_check("the grave starts empty", _grave_count(0) == 0)


## The pile-arrival list and its reader were added BY the fix: on a tree without it neither exists, and the cell
## must report that as the property failing rather than crash on the missing member.
func _arrivals() -> int:
	if pres != null and pres.has_method("pile_arrivals"):
		return int(pres.pile_arrivals(0, DuelMem.LOC_GRAVE))
	return 0


func _clear_arrivals() -> void:
	if pres != null and pres.get("_pending_arrivals") != null:
		pres._pending_arrivals.clear()


func _grave_count(p: int) -> int:
	return int(duel.m.u8(DuelMem.pl(p) + DuelMem.P_GRAVE_N))


func _build_presentation() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1050, 600)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	viewer = VIEWER.new(game, "replay")
	viewer._duel = duel
	vp.add_child(viewer)
	viewer._setup_presentation(true)
	pres = viewer._visual
	pres.reset(duel)
	duel.events.clear()


## The engine writes the Graveyard BEFORE it presents the motion (that ordering is what made the pile draw the
## arriving card on top of the flight). Reproduced here so the double the fix removes is reachable.
func _write_grave(p: int, card: int) -> void:
	var n: int = _grave_count(p)
	duel.m.set_u32(DuelMem.pl(p) + DuelMem.P_GRAVE + n * 4, duel.cards.index_of(card) & 0xfff)
	duel.m.set_u8(DuelMem.pl(p) + DuelMem.P_GRAVE_N, n + 1)
	pres.table.piles[p][DuelMem.LOC_GRAVE]["count"] = n + 1
	pres.table.piles[p][DuelMem.LOC_GRAVE]["top"] = card


## The producer's own event, field for field from duel_port_a.gd:592-596. `instant` is absent - that absence IS
## the fix, so a cell that passes `instant: true` here would measure the old behaviour.
func _post_destroy(p: int, zone: int, card: int) -> void:
	duel.m.set_u16(DuelMem.MOVING_CARD, (p & 1) << 12)
	duel.m.set_u8(DuelMem.MOVING_CARD + 6, 0)
	pres.enqueue({"kind": "zone_to_grave", "p": p, "zone": zone, "card": card}, duel)


## One frame, read the way the viewer reads it (replay_viewer.gd:1344-1356).
func _sample(card: int) -> Dictionary:
	var flying := 0
	if not pres.active.is_empty() and str(pres.active.get("mode", "")) == "move" and int(pres.active.get("card", -1)) == card:
		flying = 1
	for p in 2:
		for row in [pres.table.field[p], pres.table.hand[p]]:
			for c in row:
				if c is Dictionary and int(c.get("card", -1)) == card and bool(c.get("moving", false)): flying += 1
	var grave: Dictionary = pres.table.piles[0][DuelMem.LOC_GRAVE]
	var arriving: int = _arrivals()
	var shown: int = maxi(0, int(grave.get("count", 0)) - arriving)
	var pile_draws := 0
	if shown > 0:
		var top: int = int(grave.get("top", 0))
		if arriving > 0: top = DuelCardTable._pile_top_below(duel, 0, DuelMem.LOC_GRAVE, shown)
		if top == card: pile_draws = 1
	var active_mode: String = str(pres.active.get("mode", pres.active.get("kind", "-")))
	return {"flying": flying, "pile": pile_draws, "arriving": arriving, "shown": shown,
		"count": int(grave.get("count", 0)), "mode": active_mode,
		"frame": int(pres.active.get("frame", -1)), "frames": int(pres.active.get("frames", -1))}


func _arm_one_destroy(tag: String, second_card_in_grave: bool) -> void:
	# Reset the board for each arm: zone 0 holds the monster, the grave is empty (or holds the other card).
	duel.m.set_u8(DuelMem.pl(0) + DuelMem.P_GRAVE_N, 0)
	pres.table.piles[0][DuelMem.LOC_GRAVE]["count"] = 0
	pres.table.piles[0][DuelMem.LOC_GRAVE]["top"] = 0
	pres.active = {}
	pres.pending.clear()
	pres.overlays.clear()
	_clear_arrivals()
	var pre_other := 0
	if second_card_in_grave:
		_write_grave(0, other_id)
		pre_other = 1
	var zone_before: int = CustomDuelOps.zone_id(duel, 0, 0)
	_write_grave(0, monster_id)
	_post_destroy(0, 0, monster_id)
	var flight := 0
	var nowhere := 0
	var two := 0
	var other_visible := 0
	var first_line := ""
	for f in 80:
		viewer._advance_visual(1.0 / 60.0)
		await get_tree().process_frame
		var s := _sample(monster_id)
		if f < 6:
			print("  DBG f=%d active=%s pending=%d busy=%s arrivals=%d tablecount=%d mode=%s" % [
				f + 1, str(pres.active.keys()), pres.pending.size(), str(pres.busy()),
				_arrivals(), int(pres.table.piles[0][DuelMem.LOC_GRAVE]["count"]), str(s["mode"])])
		var flying: int = int(s["flying"])
		var pile: int = int(s["pile"])
		if flying > 0: flight += 1
		if flying == 0 and pile == 0 and f > 0: nowhere += 1
		if flying > 0 and pile > 0: two += 1
		if second_card_in_grave and pre_other == 1 and pile == 0 and flying > 0: other_visible += 1
		if first_line == "" and (flying > 0 or pile > 0):
			first_line = "f=%d mode=%s frame=%d/%d flying=%d pile=%d arriving=%d count=%d shown=%d" % [
				f + 1, str(s["mode"]), int(s["frame"]), int(s["frames"]), flying, pile,
				int(s["arriving"]), int(s["count"]), int(s["shown"])]
		if pres.active.is_empty() and pres.pending.is_empty() and f > 4: break
	print("ARM %s zone_before=%d second_card=%s first=%s" % [tag, zone_before, str(second_card_in_grave), first_line])
	print("ARM %s flight_frames=%d nowhere_frames=%d two_visible_frames=%d other_visible_frames=%d arrivals_left=%d" % [
		tag, flight, nowhere, two, other_visible, _arrivals()])
	if tag == "A":
		_check("A the destroy flies instead of jumping", flight > 0, str(flight))
		_check("A the card is never drawn twice at once", two == 0, str(two))
	elif tag == "B":
		_check("B a card already in the grave stays drawn during the flight", other_visible > 0, str(other_visible))
		_check("B the arriving card is not drawn twice", two == 0, str(two))


## ARM D: the PRE-FIX producer shape. Before edf69490 the route posted this same event with `instant: true`, and
## the consumer still honours that flag (duel_presentation.gd:1282 - the object changes list at once). So this arm
## shows the defect's original shape on a FIXED tree: it must not fly. If it ever starts flying, the flag stopped
## being honoured and this cell's other arms would no longer be measuring the route the engine takes.
func _arm_instant_flag() -> void:
	duel.m.set_u8(DuelMem.pl(0) + DuelMem.P_GRAVE_N, 0)
	pres.table.piles[0][DuelMem.LOC_GRAVE]["count"] = 0
	pres.table.piles[0][DuelMem.LOC_GRAVE]["top"] = 0
	pres.active = {}
	pres.pending.clear()
	pres.overlays.clear()
	_clear_arrivals()
	_write_grave(0, monster_id)
	duel.m.set_u16(DuelMem.MOVING_CARD, 0)
	duel.m.set_u8(DuelMem.MOVING_CARD + 6, 0)
	pres.enqueue({"kind": "zone_to_grave", "p": 0, "zone": 0, "card": monster_id, "from_mailbox": true, "instant": true}, duel)
	var flight := 0
	var drawn_at_pile := 0
	for f in 30:
		viewer._advance_visual(1.0 / 60.0)
		await get_tree().process_frame
		var s := _sample(monster_id)
		if int(s["flying"]) > 0: flight += 1
		if int(s["pile"]) > 0: drawn_at_pile += 1
		if pres.active.is_empty() and pres.pending.is_empty() and f > 4: break
	print("ARM D instant=true flight_frames=%d drawn_at_pile_frames=%d" % [flight, drawn_at_pile])
	_check("D the pre-fix instant shape is the one that does not fly (the flag is still honoured)", flight == 0, str(flight))


func _arm_two_destroys() -> void:
	duel.m.set_u8(DuelMem.pl(0) + DuelMem.P_GRAVE_N, 0)
	pres.table.piles[0][DuelMem.LOC_GRAVE]["count"] = 0
	pres.table.piles[0][DuelMem.LOC_GRAVE]["top"] = 0
	pres.active = {}
	pres.pending.clear()
	pres.overlays.clear()
	_clear_arrivals()
	_write_grave(0, other_id)
	_write_grave(0, monster_id)
	_post_destroy(0, 0, monster_id)
	_post_destroy(0, 1, other_id)
	var flight := 0
	var two := 0
	for f in 120:
		viewer._advance_visual(1.0 / 60.0)
		await get_tree().process_frame
		var s := _sample(monster_id)
		if int(s["flying"]) > 0: flight += 1
		if int(s["flying"]) > 0 and int(s["pile"]) > 0: two += 1
		if pres.active.is_empty() and pres.pending.is_empty() and f > 4: break
	print("ARM C flight_frames=%d two_visible_frames=%d arrivals_left=%d pile_count=%d" % [
		flight, two, _arrivals(), int(pres.table.piles[0][DuelMem.LOC_GRAVE]["count"])])
	_check("C two destroys in one turn leave no arrival behind", _arrivals() == 0)
	_check("C two destroys in one turn draw no card twice", two == 0, str(two))
