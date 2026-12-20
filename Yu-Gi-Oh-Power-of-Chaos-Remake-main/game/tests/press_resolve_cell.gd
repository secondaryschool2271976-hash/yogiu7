extends Node
## WHAT IT MEASURES: whether a press can resolve to a card the ENGINE would reject, in real play.
##
## A press resolves through the presentation's hit list (_hit_cards, built at replay_viewer.gd:1591,
## read at :942); the engine answers from its own memory (DuelCardTable.memory_zone / memory_hand,
## duel_card_table.gd:67/:76). This plays a real duel - draws, summons, sets, battle, the rival's turn,
## phases advanced through the scene's own press path - and every frame compares the two, in both
## directions:
##   MISMATCH  the hit list names a card where memory holds nothing (a press there resolves to a card
##             the engine rejects)
##   MISSING   memory holds a card with no hit entry at all (a press there resolves to nothing)
## It forces nothing and asserts nothing: it prints what it sees and exits 0.
##
## WHAT A RED WOULD MEAN: this cell has no red. It becomes the arm for a guard the day someone adds
## press-time revalidation - then the guard's cell is red when MISMATCH frames are non-zero, and this
## sampler is what shows the states that reproduce them. Measured 20 Dec, four runs: MISMATCH seen
## once (ten frames, rival monster zone 0, table=3072, memory=-1, active='hand_set'), MISSING
## systematic during every draw. On today's tree neither direction plays a card.
##
##   xvfb-run -a -s "-screen 0 1400x800x24" godot --path game res://tests/press_resolve_cell.tscn \
##     --quit-after 4000 -- --mobile-controls=true --data=<pack>

var _scene: Node
var _duel
var _frames_sampled := 0
var _frames_bad := 0
var _slots_checked := 0
var _seen := {}
var _printed := 0
var _point_hits := 0
var _dead_presses := 0
var _missing := 0
var _missing_seen := {}


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	_run.call_deferred()


func _memory_id(p: int, loc: int, i: int) -> int:
	if loc == 11:
		var h: Array = DuelCardTable.memory_hand(_duel, p)
		if i < 0 or i >= h.size():
			return -1
		return int(h[i]["card"])
	if loc == 0 or loc == 5 or loc == 10:
		var z: int = i if loc == 0 else (5 + i if loc == 5 else 10)
		if z < 0 or z > 10:
			return -1
		var zone: Dictionary = DuelCardTable.memory_zone(_duel, p, z)
		if zone.is_empty():
			return -1
		return int(zone["card"])
	return -2  # a pile: not a press target for play, left out


func _sample(tag: String) -> void:
	_frames_sampled += 1
	var hits: Array = _scene.get("_hit_cards")
	if hits == null:
		return
	var busy: bool = _scene._visual.busy() if _scene.get("_visual") != null else false
	var active_kind: String = ""
	if _scene.get("_visual") != null and _scene._visual.get("active") is Dictionary:
		active_kind = str(_scene._visual.active.get("kind", ""))
	var bad := 0
	for c in hits:
		var p := int(c.get("p", -1))
		var loc := int(c.get("loc", -1))
		var i := int(c.get("i", -1))
		var id := int(c.get("id", 0))
		if id == 0 or p < 0:
			continue
		var mem := _memory_id(p, loc, i)
		if mem == -2:
			continue
		_slots_checked += 1
		if mem == id:
			continue
		bad += 1
		# Does a press at this slot actually resolve to the table's card? That is what "resolves to"
		# means: the pointer asks _card_identity at the point, not the hit list directly.
		# Probe a grid inside the rect: the hit test uses a transparency mask, so the centre of a
		# card's rect is not always a point that hits. A press resolves only where _hit_card returns
		# this very entry.
		var ident := ""
		var probe_hit := false
		var hit_pt := Vector2.ZERO
		var rect: Rect2 = c["rect"]
		for gx in 3:
			for gy in 3:
				var pt := rect.position + rect.size * Vector2((gx + 0.5) / 3.0, (gy + 0.5) / 3.0)
				var h: Dictionary = _scene._hit_card(pt)
				if h.is_empty() or int(h.get("id", -1)) != id or int(h.get("i", -2)) != i:
					continue
				probe_hit = true
				hit_pt = pt
				if is_instance_valid(Game._mobile_pointer):
					# _card_identity takes a WINDOW point and inverts duel_transform() on it
					# (mobile_pointer.gd:140-141), so the canvas point must be scaled by the root.
					var one := str(Game._mobile_pointer._card_identity(get_tree().root.get_final_transform() * pt))
					if one.begins_with("duel:"):
						ident = one
				break
			if probe_hit:
				break
		var key := "%d:%d:%d:%d>%d" % [p, loc, i, id, mem]
		if not _seen.has(key):
			_seen[key] = 0
			if _printed < 12:
				_printed += 1
				var qb := false
				var oh := false
				if is_instance_valid(Game._mobile_pointer):
					qb = bool(Game._mobile_pointer._quiet_board_no_card(hit_pt if probe_hit else rect.get_center()))
					oh = bool(Game._mobile_pointer._own_hand_under(hit_pt if probe_hit else rect.get_center()))
				print("MISMATCH quiet_board_no_card=%s own_hand_under=%s %s p=%d loc=%d i=%d table=%d memory=%d ident_at_centre='%s' busy=%s active='%s' executed=%d mask=0x%x" % [str(qb), str(oh), tag, p, loc, i, id, mem, ident, str(busy), active_kind, int(_duel.executed), int(_duel.ui_target_selection_mask)])
		_seen[key] += 1
		if ident.begins_with("duel:"):
			_point_hits += 1
		elif probe_hit:
			_dead_presses += 1
	# THE OTHER DIRECTION, which the hit-list walk cannot see: a card the ENGINE holds that has no hit
	# entry at all. A press there names nothing, falls to the raw-click branch, and the engine answers
	# about a card that is not under the finger.
	for p2 in 2:
		for loc2 in [0, 5, 10, 11]:
			var n2: int = DuelCardTable.memory_hand(_duel, p2).size() if loc2 == 11 else 5
			for i2 in n2:
				var mem2 := _memory_id(p2, loc2, i2)
				if mem2 <= 0:
					continue
				var found := false
				for c2 in hits:
					if int(c2.get("p", -1)) == p2 and int(c2.get("loc", -1)) == loc2 and int(c2.get("i", -1)) == i2 and int(c2.get("id", 0)) == mem2:
						found = true
						break
				if found:
					continue
				var key2 := "MISS %d:%d:%d>%d" % [p2, loc2, i2, mem2]
				if not _missing_seen.has(key2):
					_missing_seen[key2] = 0
					if _missing < 12:
						_missing += 1
						print("MISSING %s p=%d loc=%d i=%d memory=%d has_no_hit_entry busy=%s active='%s' executed=%d" % [tag, p2, loc2, i2, mem2, str(busy), active_kind, int(_duel.executed)])
				_missing_seen[key2] += 1
	if bad > 0:
		_frames_bad += 1


func _run() -> void:
	await _frames(6)
	LauncherSettings.aspect = "balanced"
	get_tree().root.content_scale_aspect = LauncherSettings.gameplay_aspect()
	get_window().size = Vector2i(1280, 720)
	Assets.set_language("a")
	Assets.lang = "a"
	await _frames(4)
	Game.current_game = "yugi"
	SaveData.ensure_game("yugi")
	Game.open_normal_duel("yugi")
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
	_duel = _scene._duel
	await _frames(30)
	if is_instance_valid(PatchBoot) and PatchBoot.patch_notice_visible():
		PatchBoot._dialog.visible = false
	print("BOOT hand=%d executed=%d" % [DuelCardTable.memory_hand(_duel, 0).size(), int(_duel.executed)])
	# Play: advance the phase through the scene's own press path when it is his turn and nothing is
	# running, so draws, summons, battle and the rival's turn all pass under the sampler.
	for f in 1200:
		await get_tree().process_frame
		if not is_instance_valid(_scene) or Game._screen != _scene:
			print("SCENE GONE at f=%d (the duel left the screen)" % f)
			break
		_sample("f%d" % f)
		if f % 24 == 0 and _duel != null and not _scene._finished:
			var local_turn: bool = (_duel.m.u16(0xa133f2) & 1) == 0
			var idle: bool = not _scene._visual.busy() and _duel.dialog_open.is_empty() and _duel.list_open.is_empty()
			if local_turn and idle and int(_duel.ui_target_selection_mask) == 0:
				_scene.set("_probe_phase", 5)
				_scene.set("_press_bits", 0x200)
				_scene.set("_press_last_msec", Time.get_ticks_msec())
		if f % 100 == 0:
			print("PROGRESS f=%d hand=%d executed=%d frames_bad=%d" % [f, DuelCardTable.memory_hand(_duel, 0).size(), int(_duel.executed), _frames_bad])
	print("== PRESS RESOLVE: frames=%d frames_with_mismatch=%d slots_checked=%d distinct_table_only=%d press_resolved_to_table_card=%d dead_press_slots=%d missing_slots=%d" % [_frames_sampled, _frames_bad, _slots_checked, _seen.size(), _point_hits, _dead_presses, _missing_seen.size()])
	print("== RESULT: %s" % ("DISAGREEMENT FOUND" if _frames_bad > 0 else "no disagreement seen"))
	get_tree().quit(0)
