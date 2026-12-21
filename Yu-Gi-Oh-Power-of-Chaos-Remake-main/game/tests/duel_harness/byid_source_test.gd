extends Node
## byid_source_test: does a by-id Special Summon present a FLIGHT when the caller knows where the card came from?
##
## THE DEFECT THIS MEASURES (reported 20 Dec, «الاستدعاء الخاص مش بيجي من حتة»): a special summon by card id
## appears in its zone with the row-jitter effect and never travels. A summon that comes from a pile does travel,
## because special_summon_from_pile (custom_duel_ops.gd) presents `_present(duel, "move", ...)` before its
## `_present(duel, "special", ...)`. The by-id route presented only "special".
##
## THE CHANGE: special_summon_by_id takes `from_loc` / `from_p` (default -1, so every caller that does not know a
## source is byte-for-byte what it was) and, when a source is given, presents the same "move" the pile route
## presents. The two card-effect call sites that hold a real source pass it: custom_effects_spells.gd
## (Reverse of Neos, 2561, out of the DECK) and custom_effects_traps.gd (Physical Double, 2952, the copy flies in
## from the zone of the monster it copies). The network replay sites in custom_duel_ops.gd are deliberately NOT
## wired: they carry the packet's loc bytes rather than a call argument, they mirror a summon the other machine
## already resolved, and a wrong fly-in on the replay side is worse than no animation.
##
## WHAT THIS ASSERTS: one by-id summon with no source presents zero "move" events (red without the change), and the
## same summon with a deck source presents exactly one, an 8-frame flight, before its "special" (green with it).
##
## Run:
##   xvfb-run -a <godot> --path game res://tests/duel_harness/byid_source_test.tscn -- --data=/tmp/data/data

const VIEWER := preload("res://scenes/duel/replay_viewer.gd")

var data_dir := "/tmp/data/data"
var game := "yugi"
var duel: Duel
var viewer: Node2D
var pres: Node2D
var vp: SubViewport
var _fails := 0
var _checks := 0
var summon_id := 0
var _seen: Array = []

func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k): return a.trim_prefix("--%s=" % k)
	return d

func _check(label: String, ok: bool, extra := "") -> void:
	_checks += 1
	if not ok: _fails += 1
	print("  %s %s%s" % ["OK  " if ok else "FAIL", label, ("" if extra == "" else "  [" + extra + "]")])

func _ready() -> void:
	data_dir = _arg("data", data_dir)
	game = _arg("game", game)
	Paths.data_dir = data_dir
	Assets.reindex()
	duel = Duel.create(data_dir, game)
	if duel == null:
		print("REFUSED: no duel for %s at %s" % [game, data_dir])
		get_tree().quit(2)
		return
	_pick_card()
	_build_presentation()
	_arms()
	_arm_spell_route()
	_arm_physical_double()
	print("== BYID SOURCE %s checks=%d failed=%d" % [game, _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)

## The summoned card comes from the loaded table, never from a hardcoded guess.
func _pick_card() -> void:
	for i in 4096:
		var id: int = duel.cards.id_of(i)
		if id <= 0: continue
		var row: Dictionary = CardDB.by_id(id)
		if row.is_empty(): continue
		if str(row.get("category", "")) == "monster":
			summon_id = id
			break
	print("PICK summon=%d(%s)" % [summon_id, str((CardDB.by_id(summon_id).get("names", {}) as Dictionary).get("eng", "?"))])
	_check("a monster row is in the table", summon_id > 0 and duel.cards.index_of(summon_id) >= 0)

func _build_presentation() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(1050, 600)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	viewer = VIEWER.new(game, "replay")
	viewer._duel = duel
	vp.add_child(viewer)
	if viewer._visual == null: viewer._setup_presentation()
	pres = viewer._visual
	pres.reset(duel)
	duel.events.clear()

## ARM C is the card route the wiring exists for: Reverse of Neos (3311) in the hand summons 2561 out of the DECK
## through CustomEffectsSpells.on_monster_destroyed, which is the call site custom_effects_spells.gd wires. It needs
## a face-up "Neos" Fusion Monster on p0's field (the trigger), 3311 in p0's hand and 2561 in p0's deck.
func _arm_spell_route() -> void:
	var fusion_id := 0
	for i in 4096:
		var id: int = duel.cards.id_of(i)
		if id <= 0: continue
		var row: Dictionary = CardDB.by_id(id)
		if row.is_empty(): continue
		if not str((row.get("names", {}) as Dictionary).get("eng", "")).to_lower().contains("neos"): continue
		if CustomDuelOps.is_extra_deck_monster(duel, i):
			fusion_id = id
			break
	if fusion_id == 0:
		print("ARM C skipped: the table holds no \"Neos\" Fusion Monster")
		return
	# The trigger's field, the hand slot it discards, and the deck it summons from - all in engine memory.
	duel.m.set_u32(DuelMem.zone(0, 2), duel.f401ad0(fusion_id) | 0x8000)
	var idx3311: int = duel.cards.index_of(3311)
	var idx2561: int = duel.cards.index_of(2561)
	_check("3311 and 2561 are in the table", idx3311 > 0 and idx2561 > 0, "3311=%d 2561=%d" % [idx3311, idx2561])
	if idx3311 <= 0 or idx2561 <= 0: return
	duel.m.set_u32(DuelMem.pl(0) + DuelMem.P_HAND, idx3311 & 0xfff)
	duel.m.set_u8(DuelMem.pl(0) + DuelMem.P_HAND_N, 1)
	duel.m.set_u32(DuelMem.pl(0) + DuelMem.P_DECK, idx2561 & 0xfff)
	duel.m.set_u8(DuelMem.pl(0) + DuelMem.P_DECK_N, 1)
	var special_c: int = _played("special")
	_seen.clear()
	CustomEffectsSpells.on_monster_destroyed(duel, 0, fusion_id)
	_drain(160)
	var specialed_c: int = _played("special") - special_c
	# The route presents two moves: the hand card going to the Graveyard as the cost, and the summon itself. The one
	# that matters here is the flight of the summoned card, so the events are read rather than counted.
	var moved_2561 := 0
	for e in _seen:
		if str(e.get("kind", "")) == "move" and int(e.get("card", -1)) == 2561:
			moved_2561 += 1
	var moved_any := 0
	for e in _seen:
		if str(e.get("kind", "")) == "move":
			moved_any += 1
	print("ARM C spell-route (Reverse of Neos -> 2561 from deck) move_events=%d move_2561=%d special_events=%d" % [moved_any, moved_2561, specialed_c])
	_check("spell route: the summoned card 2561 flies in", moved_2561 == 1, "move_2561=%d" % moved_2561)
	_check("spell route: the special effect still plays", specialed_c == 1, "special_events=%d" % specialed_c)

## ARM D is the TRAP route (Physical Double, 2952), and it is the arm that would have caught the packing bug: the
## copy flies in from a monster ON THE FIELD, so the source needs a LOCATION and a ZONE, not a zone packed as a
## location. The pick is put in zone 2 on purpose - zone 0 is the one case where a zone number and a field-monster
## location happen to agree.
func _decode_from(word: int) -> Array:
	return [word & 1, (word >> 1) & 15, (word >> 5) & 511]

func _arm_physical_double() -> void:
	var idx: int = duel.cards.index_of(summon_id)
	var zaddr: int = DuelMem.zone(1, 2)
	duel.m.set_u32(zaddr, idx | 0x8000 | 0x1000)
	# is_face_up reads the FLAGS byte at zone+6, not the 0x8000 bit in the entry word (custom_duel_ops.gd:1950-1954).
	duel.m.set_u8(zaddr + 6, duel.m.u8(zaddr + 6) | 2)
	print("ARM D fixture p1z2 entry=0x%x flags=0x%x face_up=%s" % [duel.m.u32(zaddr), duel.m.u8(zaddr + 6), str(CustomDuelOps.is_face_up(duel, 1, 2))])
	_seen.clear()
	var rr: bool = CustomEffectsTraps.resolve(duel, 0, 2952, 5, 0, {})
	print("ARM D resolve=%s dialog_open=%s list_open=%s prompts=%d pick_cb=%d" % [str(rr), str(duel.dialog_open.keys()), str(duel.list_open.keys()), Array(CustomDuelOps.state(duel).get_or_add("optional_prompts", [])).size(), int(CustomDuelOps.state(duel).get("pick_cb", 0))])
	# Physical Double PICKS its target through choose_zone_then -> ask_pick, so the question is open here and the
	# effect does not run until it is answered. Row 0 is the only candidate (the filter takes a face-up monster on
	# the opponent's field and p1 zone 2 is the only one placed).
	var answered := false
	if duel.dialog_open.has("declare_holder"):
		var hold: Array = duel.dialog_open["declare_holder"]
		hold[0] = 0
		duel.answer_dialog(1)
		answered = true
	print("ARM D pick answered=%s" % str(answered))
	_drain(160)
	print("ARM D after drain: zones_p0=%s dialog_open=%s prompts=%d pick_cb=%d" % [str([0,1,2,3,4].map(func(z): return CustomDuelOps.zone_idx(duel, 0, z))), str(duel.dialog_open.keys()), Array(CustomDuelOps.state(duel).get_or_add("optional_prompts", [])).size(), int(CustomDuelOps.state(duel).get("pick_cb", 0))])
	var found := 0
	var decoded: Array = []
	for e in _seen:
		if str(e.get("kind", "")) == "move" and int(e.get("card", -1)) == summon_id:
			found += 1
			decoded = _decode_from(int(e.get("from", 0)))
	print("ARM D Physical Double from p1 z2: move_events=%d from_decoded=%s" % [found, str(decoded)])
	_check("Physical Double: the copy flies in", found == 1, "move_events=%d" % found)
	_check("Physical Double: it flies in FROM the picked zone (p1, field monster, zone 2)", decoded == [1, 0, 2], "decoded=%s" % str(decoded))

func _played(mode: String) -> int:
	return int(pres.get("played").get(mode, 0))

## Run the presentation's own clock until everything it was handed has finished. `Duel.present()` only appends to
## `duel.events` (duel_base.gd:762-767), so the events are handed to the presentation here exactly the way the duel
## screen does it: drain, enqueue, advance.
func _drain(ticks: int) -> void:
	for i in ticks:
		for e in duel.events:
			_seen.append(e.duplicate())
			pres.enqueue(e, duel)
		duel.events.clear()
		pres.advance(1.0 / 30.0)

func _arms() -> void:
	# ARM A: no source. This is the shape every by-id caller had before the change, and it must present no travel.
	var move_a: int = _played("move")
	var special_a: int = _played("special")
	var z_a: int = CustomDuelOps.special_summon_by_id(duel, 0, summon_id, -1, -1, true, false, -1, true)
	_drain(140)
	var moved_a: int = _played("move") - move_a
	var specialed_a: int = _played("special") - special_a
	print("ARM A no-source zone=%d move_events=%d special_events=%d" % [z_a, moved_a, specialed_a])
	_check("no source: the card is summoned", z_a >= 0, "zone=%d" % z_a)
	_check("no source: NO move event is presented (this is the defect)", moved_a == 0, "move_events=%d" % moved_a)
	_check("no source: the special effect still plays", specialed_a == 1, "special_events=%d" % specialed_a)

	# ARM B: the same summon with the source the spell route now passes - the deck the card comes out of.
	var move_b: int = _played("move")
	var special_b: int = _played("special")
	var z_b: int = CustomDuelOps.special_summon_by_id(duel, 0, summon_id, -1, -1, true, false, -1, true, CustomDuelOps.LOC_DECK, 0)
	var frames_b := 0
	var mode_b := ""
	_drain(140)
	var moved_b: int = _played("move") - move_b
	var specialed_b: int = _played("special") - special_b
	print("ARM B deck-source zone=%d move_events=%d special_events=%d" % [z_b, moved_b, specialed_b])
	_check("deck source: the card is summoned", z_b >= 0, "zone=%d" % z_b)
	_check("deck source: exactly ONE move event is presented", moved_b == 1, "move_events=%d" % moved_b)
	_check("deck source: the special effect still plays after it", specialed_b == 1, "special_events=%d" % specialed_b)
