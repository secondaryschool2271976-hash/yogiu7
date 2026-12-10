extends Node
## Dev tool: deal ONE ladder stage and say what the engine actually dealt, compared with that
## stage's own 40-card list. This is tests/ladder_deal_sweep.gd with a `--stage=` argument: the
## sweep deals groups[0] only, so it cannot reach stage 3 of a level, which is the stage that was
## dead (Kaiba L8 stage 3, Blue-Eyes x3, card id 0).
##
## One board per process: Game._screen does not follow a second duel in a loop.
##
##   xvfb-run -a <godot> --path game res://tests/ladder_deal_stage.tscn -- \
##       --data=/tmp/data --storage=/tmp/save_deal --game=kaiba --level=8 --stage=3
##
## Prints:
##   START <game> L<level> stage_path=newladder:<game>:<level>:<stage> rival_deck=...
##   P1IDS <the rival's dealt deck+hand, as card ids>
##   WANT  <the stage's own list, as card ids>
##   DEAL  <game> L<level> engine=... | p0 deck=.. hand=.. match=.. | p1 deck=.. hand=.. match=.. | want=40
## The rival is p1: match=true there is the claim. It settles for 6 s after open_normal_duel,
## because the duel scene builds its board over several frames.

var _game := "yugi"
var _level := 1
var _stage := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _pile(duel, p: int, loc: int) -> Array:
	var out: Array = []
	for i in CustomDuelOps.pile_count(duel, p, loc):
		out.append(int(CustomDuelOps.raw_id(duel, CustomDuelOps.pile_idx(duel, p, loc, i))))
	return out


func _ids(arr: Array) -> String:
	var parts := PackedStringArray()
	for v in arr:
		parts.append(str(int(v)))
	return ",".join(parts)


func _expected() -> Array:
	var txt := FileAccess.get_file_as_string("res://assets/decks/new_ladder.json")
	var reg: Variant = JSON.parse_string(txt)
	if reg == null or not (reg is Dictionary):
		return []
	var rows: Array = reg.get("characters", {}).get(_game, {}).get("groups", {}).get(str(_level), [])
	if rows.is_empty():
		return []
	# JSON numbers parse as floats and the engine hands back ints: the comparison below is an
	# array search, so both sides have to be the same numeric type or every card reads as extra.
	var out: Array = []
	for c in (rows[mini(_stage, rows.size() - 1)].get("cards", []) as Array):
		out.append(int(c))
	return out


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_game = _arg("game", "yugi")
	_level = int(_arg("level", "1"))
	_stage = int(_arg("stage", "0"))
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	var want := _expected()
	var groups: Array = NewLadder.groups_for(_game, _level)
	if groups.is_empty() or want.is_empty():
		print("DEAL %s L%d NO_STAGE want=%d groups=%d" % [_game, _level, want.size(), groups.size()])
		get_tree().quit(0)
		return
	var stage: Dictionary = groups[mini(_stage, groups.size() - 1)]
	# Exactly what title_screen.gd:1127 does when a stage is picked on the levels screen: the pick is
	# already stored, the setup is written from the STORED rival path, then start_normal_duel.
	# start_normal_duel runs a bust-up and janken first, so the board is not up for several seconds.
	# open_normal_duel skips that and deals straight away; the rival deck is set to the stage's own
	# ladder path (newladder:<game>:<level>:<stage>), which is what the ladder start ends up playing.
	LauncherSettings.set_offline_setup(_game, LauncherSettings.PROGRESSION_NEW, str(stage["path"]),
			LauncherSettings.get_offline_player_deck(_game))
	Game.rival_deck = str(stage["path"])
	print("START %s L%d stage_path=%s rival_deck=%s" % [_game, _level, str(stage["path"]), Game.rival_deck])
	Game.open_normal_duel(_game, 0)
	var screen: Node = null
	var duel: Variant = null
	await get_tree().create_timer(6.0).timeout
	await _frames(8)
	screen = Game._screen
	duel = null if screen == null else screen.get("_duel")
	if duel == null:
		print("DEAL %s L%d NO_DUEL" % [_game, _level])
		get_tree().quit(0)
		return
	var report := []
	var matched_player := -1
	for p in 2:
		var deck := _pile(duel, p, CustomDuelOps.LOC_DECK)
		var hand := _pile(duel, p, CustomDuelOps.LOC_HAND)
		var dealt := deck + hand
		var left := want.duplicate()
		var diffs: Array = []
		for id in dealt:
			var at := left.find(id)
			if at >= 0:
				left.remove_at(at)
			elif diffs.size() < 3:
				diffs.append("extra:%d" % int(id))
		for id in left:
			if diffs.size() < 3:
				diffs.append("missing:%d" % int(id))
		var ok := diffs.is_empty() and dealt.size() == want.size()
		if ok and matched_player < 0:
			matched_player = p
		report.append("p%d deck=%d hand=%d match=%s%s" % [p, deck.size(), hand.size(),
				str(ok), "" if diffs.is_empty() else " diffs=" + ", ".join(diffs)])
	print("P1IDS %s" % _ids(_pile(duel, 1, CustomDuelOps.LOC_DECK) + _pile(duel, 1, CustomDuelOps.LOC_HAND)))
	print("WANT %s" % _ids(want))
	print("DEAL %s L%d engine=%s | %s | want=%d" % [_game, _level, str(stage["engine"]),
			" | ".join(report), want.size()])
	get_tree().quit(0)
