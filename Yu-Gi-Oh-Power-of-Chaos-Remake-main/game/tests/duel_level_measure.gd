extends Node
## Medida del nivel del duelista ORIGINAL (herramienta de desarrollo, tests/ no entra en los builds):
##   godot --headless --path game res://tests/duel_level_measure.tscn -- --data=... --storage=...
## Una linea por nivel con los grupos que cuenta el panel (LEVEL/STRIP), la subida de nivel solo
## al ganar el ultimo grupo (ADVANCE), y los mazos que se repiten dentro de cada nivel (REPEAT).
## Sale con 1 si alguna comprobacion falla.

const EXPECTED := {1: 1, 2: 1, 3: 1, 4: 1, 5: 1, 6: 1, 7: 1, 8: 1}

var _fails := 0


func _ready() -> void:
	# The strip reads the ACTIVE ladder: force the original one so the levels printed are its own.
	for game: String in ["yugi", "kaiba", "joey"]:
		LauncherSettings.offline_difficulty[game] = "auto"
	for level in range(1, 9):
		var count := DuelLevel.group_count(level)
		var want: int = int(EXPECTED[level])
		_check(count == want, "LEVEL %d groups=%d expected=%d" % [level, count, want])
	for game: String in ["yugi", "kaiba"]:
		_reset(game, 1)
		for level in range(1, 9):
			_reset(game, level)
			var strip: Node = load("res://scenes/title/duel_level_strip.gd").new()
			strip.set("game", game)
			print("STRIP %s level %d -> %s" % [game, level, str(strip.call("text"))])
			strip.free()
	for level: int in [1, 5, 8]:
		_reset("yugi", level)
		var groups := DuelLevel.groups_for("yugi", level)
		for i in groups.size():
			DuelLevel.apply_result("yugi", 1, str(groups[i]["deck"]))
			var now := DuelLevel.current("yugi")
			var want: int = level if i < groups.size() - 1 else mini(level + 1, DuelLevel.MAX_LEVEL)
			_check(now == want, "ADVANCE level %d win %d/%d -> level %d (want %d)"
					% [level, i + 1, groups.size(), now, want])
	for game: String in ["yugi", "kaiba"]:
		for level: int in [5, 6, 7, 8]:
			var groups := DuelLevel.groups_for(game, level)
			var seen := {}
			var repeats := 0
			var names: Array[String] = []
			for group: Dictionary in groups:
				var deck := str(group["deck"])
				if seen.has(deck):
					repeats += 1
				seen[deck] = true
				names.append(deck.get_file())
			print("REPEAT %s level %d slots=%d distinct=%d repeats=%d decks=%s"
					% [game, level, groups.size(), seen.size(), repeats, ", ".join(names)])
	# Deja el guardado de prueba en el nivel que pide --level=N (para la captura del panel).
	var level_arg := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--level="):
			level_arg = arg.substr(8)
	if level_arg.is_valid_int():
		_reset("yugi", int(level_arg))
		SaveData.save()
		print("SAVED yugi level %s" % level_arg)
	print("MEASURE done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _reset(game: String, level: int) -> void:
	if not SaveData.data.has("stats"):
		SaveData.data["stats"] = {}
	if not SaveData.data["stats"].has(game):
		SaveData.data["stats"][game] = {}
	SaveData.data["stats"][game]["level"] = level
	SaveData.data["stats"][game]["progress"] = {"level": level, "beaten": []}


func _check(ok: bool, line: String) -> void:
	print("%s %s" % ["OK  " if ok else "FAIL", line])
	if not ok:
		_fails += 1
