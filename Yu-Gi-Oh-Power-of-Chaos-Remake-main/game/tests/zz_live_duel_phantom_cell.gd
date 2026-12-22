extends Node
## zz_live_duel_phantom_cell: a live duel in the REAL scene, watching for a card the duel does not have.
##
## STATUS: UNPROVEN INSTRUMENT. It boots normal_duel the way hand_tap_paths_cell does and watches the four
## things below for as long as it runs. It does NOT yet drive p0's own plays: the card menu is built by the
## scene (normal_duel._menu) from engine state after a tap, and pressing a row needs the row rect the scene
## computes - so an activation from p0 has to be produced by tapping through the scene, which is the next
## step, not done here. Until then a zero below is a zero with no power: report it with the activation count
## printed beside it and do not read it as a clean result.
##
## READERS, every frame:
##   FOREIGN  a zone whose engine memory holds a card that is in NEITHER deck. This is the one that would
##            explain "it stays until I restart the app": the board's self-heal compares the table against
##            memory, so it agrees and never corrects it.
##   RIVAL    p's zone holds a card that only the other player's deck has.
##   PHANTOM  the board draws a card in a zone whose memory is empty.
##   PANEL    every card the detail panel holds, whenever it holds anything, with whether each deck has it
##            ("the panel never cleared" and "the panel shows a foreign card" are two different defects).
##   FLASH    every card_effect presented, with whether its card is at the named location.
##
## RUN (needs a display: the scene boots a real window and reads touch events)
##   xvfb-run -a <godot> --path game res://tests/zz_live_duel_phantom_cell.tscn -- --data=/tmp/repo --frames=1800

var data_dir := "/tmp/repo"
var game := "yugi"
var max_frames := 1800

var _scene: Node
var _host: Node
var _foreign := {}
var _rival := {}
var _phantom_first := {}
var _phantom_frames := {}
var _phantom_cur := {}
var _panel_held := {}
var _flashes := 0
var _flash_bad_place := 0
var _frames_run := 0
var _last_panel := -1
var _deck_ids := [{}, {}]


func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % k): return a.trim_prefix("--%s=" % k)
	return d


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	data_dir = _arg("data", data_dir)
	game = _arg("game", game)
	max_frames = int(_arg("frames", str(max_frames)))
	await _frames(6)
	LauncherSettings.aspect = "balanced"
	get_tree().root.content_scale_aspect = LauncherSettings.gameplay_aspect()
	get_window().size = Vector2i(2400, 1080)
	Assets.set_language("a")
	Assets.lang = "a"
	await _frames(4)
	Game.current_game = game
	SaveData.ensure_game(game)
	Game.open_normal_duel(game)
	for i in 400:
		await get_tree().process_frame
		var scr := Game._screen
		if scr != null and scr.get("_duel") != null and not scr.get("_finished"):
			_scene = scr
			break
	if _scene == null:
		print("REFUSED no duel")
		get_tree().quit(2)
		return
	_host = Game._screen_host
	await _frames(60)
	if is_instance_valid(PatchBoot) and PatchBoot.patch_notice_visible():
		PatchBoot._dialog.visible = false
	var duel: Duel = _scene._duel
	_read_decks(duel)
	print("BOOT hand0=%d hand1=%d" % [int(duel.m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N)), int(duel.m.u8(DuelMem.pl(1) + DuelMem.P_HAND_N))])
	for f in max_frames:
		await get_tree().process_frame
		_frames_run = f + 1
		_watch(duel, f + 1)
	_report(duel)
	get_tree().quit(0)


## The two deck lists, straight out of engine memory at boot: every row of each pile, hand included.
func _read_decks(duel: Duel) -> void:
	for p in 2:
		var base: int = DuelMem.pl(p)
		for pair: Array in [[DuelMem.P_DECK_N, DuelMem.P_DECK], [DuelMem.P_HAND_N, DuelMem.P_HAND],
				[DuelMem.P_GRAVE_N, DuelMem.P_GRAVE], [DuelMem.P_FUSION_N, DuelMem.P_FUSION],
				[DuelMem.P_BANISH_N, DuelMem.P_BANISH]]:
			var n: int = int(duel.m.u8(base + int(pair[0])))
			for i in n:
				var id: int = duel.cards.id_of(duel.m.u16(base + int(pair[1]) + i * 4) & 0xfff)
				if id > 0: _deck_ids[p][id] = true


func _name(id: int) -> String:
	var row: Dictionary = CardDB.by_id(id)
	if row.is_empty(): return "?"
	return str((row.get("names", {}) as Dictionary).get("eng", "?"))


func _watch(duel: Duel, f: int) -> void:
	for p in 2:
		for z in 11:
			var obj := DuelCardTable.memory_zone(duel, p, z)
			var mem: int = int(obj.get("card", -1)) if not obj.is_empty() else -1
			var key := "%d:%d" % [p, z]
			if mem > 0 and not _deck_ids[0].has(mem) and not _deck_ids[1].has(mem):
				var fk := "%d:%d:%d" % [p, z, mem]
				if not _foreign.has(fk):
					_foreign[fk] = {"first": f, "frames": 0, "name": _name(mem)}
				_foreign[fk]["frames"] = int(_foreign[fk]["frames"]) + 1
			if mem > 0 and not _deck_ids[p].has(mem) and _deck_ids[1 - p].has(mem):
				var rk := "%d:%d:%d" % [p, z, mem]
				_rival[rk] = int(_rival.get(rk, 0)) + 1
			var drawn := -1
			var loc_family: int = 0 if z < 5 else 5
			for card: Dictionary in _scene._hit_cards:
				if int(card["p"]) == p and int(card["loc"]) == loc_family and int(card["i"]) == z:
					drawn = int(card["id"])
			if mem < 0 and drawn >= 0:
				_phantom_frames[key] = int(_phantom_frames.get(key, 0)) + 1
				_phantom_cur[key] = int(_phantom_cur.get(key, 0)) + 1
				if not _phantom_first.has(key): _phantom_first[key] = {"first": f, "id": drawn}
			else:
				_phantom_cur[key] = 0
	var panel := int(_scene._preview_card_id)
	if panel != _last_panel:
		_last_panel = panel
		if panel > 0:
			_panel_held[panel] = {"first": f, "in0": _deck_ids[0].has(panel), "in1": _deck_ids[1].has(panel), "name": _name(panel)}
	var items: Array = []
	if _scene._visual != null:
		if not _scene._visual.active.is_empty(): items.append(_scene._visual.active)
		for e in _scene._visual.pending: items.append(e)
	for e: Dictionary in items:
		if str(e.get("mode", "")) != "card_effect": continue
		_flashes += 1
		if not bool(e.get("at_location", true)): _flash_bad_place += 1


func _report(duel: Duel) -> void:
	print("== frames=%d executed=%d activations=%d FOREIGN=%d RIVAL=%d PHANTOM=%d PANEL=%d" % [
		_frames_run, duel.executed, _flashes, _foreign.size(), _rival.size(), _phantom_first.size(), _panel_held.size()])
	print("-- FOREIGN")
	if _foreign.is_empty(): print("   none")
	for k in _foreign.keys():
		print("   %s first_frame=%d frames=%d name=%s" % [str(k), int(_foreign[k]["first"]), int(_foreign[k]["frames"]), str(_foreign[k]["name"])])
	print("-- RIVAL")
	if _rival.is_empty(): print("   none")
	for k in _rival.keys(): print("   %s frames=%d" % [str(k), int(_rival[k])])
	print("-- PHANTOM")
	if _phantom_first.is_empty(): print("   none")
	for k in _phantom_first.keys():
		print("   %s first_frame=%d id=%d frames=%d" % [str(k), int(_phantom_first[k]["first"]), int(_phantom_first[k]["id"]), int(_phantom_frames[k])])
	print("-- PANEL held")
	if _panel_held.is_empty(): print("   none")
	for k in _panel_held.keys():
		print("   id=%d first_frame=%d name=%s in_deck0=%s in_deck1=%s" % [int(k), int(_panel_held[k]["first"]), str(_panel_held[k]["name"]), str(_panel_held[k]["in0"]), str(_panel_held[k]["in1"])])
	print("-- FLASH activations=%d not_at_location=%d" % [_flashes, _flash_bad_place])
	print("== DONE")
