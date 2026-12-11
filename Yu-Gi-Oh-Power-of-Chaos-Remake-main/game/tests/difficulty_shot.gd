extends Node
## Dev tool (tests/ is excluded from builds): photograph the restored difficulty row on the
## match-mode screen at the fixed 800x600 canvas, and probe that a tier is an override of the
## ladder - it picks that tier preset, credits nothing, and carries the chosen-deck marker.
##   godot --path game res://tests/difficulty_shot.tscn -- --storage=... --shots=/abs/dir --lang=a

var _shots := "/tmp/diff"
var _fails := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(ok: bool, label: String) -> void:
	if not ok:
		_fails += 1
	print("CHECK %s %s" % ["ok  " if ok else "FAIL", label])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [_shots, name]
	img.save_png(path)
	print("SHOT ", path)


func _tier_of(game: String, path: String) -> String:
	for e: Dictionary in RivalDeckChoice.available_presets(game, true):
		if str(e["path"]) == path:
			return str(e.get("tier", ""))
	return ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shots = _arg("shots", "/tmp/diff")
	var lang := _arg("lang", "")
	if lang != "":
		Assets.set_language(lang)
	DirAccess.make_dir_recursive_absolute(_shots)
	_run.call_deferred()


func _run() -> void:
	await _frames(4)
	LauncherSettings.set_offline_tier("yugi", "auto")

	# 1. auto walks the ladder exactly as before
	var auto_deck := Game.choose_rival_deck("yugi")
	var ladder_deck := ""
	if NewLadder.is_active("yugi"):
		var g := NewLadder.next_group("yugi")
		if not g.is_empty():
			ladder_deck = str(g["path"])
	else:
		var g2 := DuelLevel.next_group("yugi")
		if not g2.is_empty():
			ladder_deck = str(g2["deck"])
	_check(ladder_deck != "" and auto_deck == ladder_deck, "auto plays the ladder group (%s)" % auto_deck)

	# 2. a tier overrides it with that tier preset
	var lvl_before := NewLadder.current("yugi")
	var orig_before := DuelLevel.current("yugi")
	LauncherSettings.set_offline_tier("yugi", "hard")
	var hard_deck := Game.choose_rival_deck("yugi")
	_check(hard_deck != ladder_deck, "hard plays a different deck than the ladder (%s)" % hard_deck)
	_check(_tier_of("yugi", hard_deck) == "hard", "hard plays a hard-tier preset (tier=%s)" % _tier_of("yugi", hard_deck))
	_check(NewLadder.current("yugi") == lvl_before and DuelLevel.current("yugi") == orig_before,
			"picking a tier moves no level (new=%d orig=%d)" % [NewLadder.current("yugi"), DuelLevel.current("yugi")])

	# 3. the strip and the mode screen both say so, from one reader
	var strip: Node = load("res://scenes/title/duel_level_strip.gd").new()
	strip.set("game", "yugi")
	var marker := "مجموعة مختارة" if Assets.lang == "a" else "Chosen deck"
	_check(str(strip.call("board_line")) == marker, "strip board_line carries the marker (%s)" % str(strip.call("board_line")))

	# 4. back to auto restores the ladder line
	LauncherSettings.set_offline_tier("yugi", "auto")
	_check(str(strip.call("board_line")) != marker, "auto drops the marker (%s)" % str(strip.call("board_line")))

	# 5. the screen: row 1 is the difficulty row, above the four entries, and it opens a picker
	var screen: Node2D = load("res://scenes/title/duel_mode_screen.gd").new()
	add_child(screen)
	screen.call("setup", "yugi")
	await _frames(4)
	var rows: Array = screen.get("_rows")
	_check(rows.size() == 4 and str(rows[0]["action"]) == "difficulty", "row 1 is difficulty (rows=%d)" % rows.size())
	_check(rows.size() > 1 and str(rows[1]["action"]) == "single", "single duel sits under it")
	var panel: Rect2 = screen.get("PANEL")
	var last := screen.call("_back_rect") as Rect2
	_check(last.position.y + last.size.y <= panel.position.y + panel.size.y, "panel holds the back row (%.0f <= %.0f)" % [last.position.y + last.size.y, panel.position.y + panel.size.y])
	_shot("mode-auto")
	LauncherSettings.set_offline_tier("yugi", "hard")
	screen.call("setup", "yugi")
	await _frames(3)
	_shot("mode-hard-row")
	screen.call("_open_difficulty")
	await _frames(3)
	_shot("picker-open")
	var opts: Array = screen.get("TIER_OPTIONS")
	_check(opts.size() == 5, "picker offers five entries (auto + four tiers)")
	var ids := []
	for o: Dictionary in opts:
		ids.append(str(o["id"]))
	_check(ids == ["auto", "easy", "normal", "hard", "expert"], "no nl1..nl8 shortcuts came back: %s" % str(ids))
	screen.call("_choose_tier", 4)
	await _frames(3)
	_check(LauncherSettings.get_offline_tier("yugi") == "expert", "picking expert stores the tier")
	_shot("mode-expert-row")
	LauncherSettings.set_offline_tier("yugi", "auto")
	print("FAILS %d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
