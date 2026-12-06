extends Node
## Validation of the new ladder's decks (dev tool, tests/ is not shipped):
##   godot --headless --path game res://tests/new_ladder_validate.tscn -- --data=... --storage=...
## Every card id in every deck must exist in CardDB (pack + extra pool), every deck must be a
## legal 40-card list, and no deck may repeat inside a level or across a character's levels.
## Exits 1 if anything fails.

const REGISTRY := "res://assets/decks/new_ladder.json"
const LEVEL_COUNTS := [4, 5, 5, 6, 6, 7, 8, 9]

var _fails := 0


func _check(ok: bool, line: String) -> void:
	if not ok:
		_fails += 1
		print("FAIL " + line)


func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(REGISTRY))
	_check(parsed is Dictionary, "registry parses")
	if not (parsed is Dictionary):
		print("VALIDATE done fails=%d" % _fails)
		get_tree().quit(1)
		return
	var reg: Dictionary = parsed
	var chars: Dictionary = reg.get("characters", {})
	_check(chars.size() == 3, "three characters, got %d" % chars.size())
	var all_signatures := {}
	var total := 0
	for game: String in ["yugi", "kaiba", "joey"]:
		_check(chars.has(game), "character %s present" % game)
		var data: Dictionary = chars.get(game, {})
		var groups: Dictionary = data.get("groups", {})
		var char_signatures := {}
		var char_decks := 0
		for li in LEVEL_COUNTS.size():
			var level := li + 1
			var entries: Array = groups.get(str(level), [])
			var want: int = LEVEL_COUNTS[li]
			_check(entries.size() == want, "GROUP %s level %d count=%d want=%d" % [game, level, entries.size(), want])
			var new_counts: Array[int] = []
			var avg_atks: Array[int] = []
			var missing_ids := 0
			for entry: Dictionary in entries:
				total += 1
				char_decks += 1
				var cards: Array = entry.get("cards", [])
				_check(cards.size() == 40, "SIZE %s %s size=%d" % [game, str(entry.get("key")), cards.size()])
				var copies := {}
				var new_cards := 0
				var atk_sum := 0
				var monsters := 0
				for raw: Variant in cards:
					var id := int(raw)
					var card := CardDB.by_id(id)
					if card.is_empty():
						missing_ids += 1
						if missing_ids <= 3:
							print("FAIL MISSING %s %s card id %d not in CardDB" % [game, str(entry.get("key")), id])
					else:
						var atk := int(card.get("atk", 0))
						if atk > 0 or int(card.get("defense", 0)) > 0:
							atk_sum += atk
							monsters += 1
					if id >= 2500:
						new_cards += 1
					copies[id] = int(copies.get(id, 0)) + 1
				_check(missing_ids == 0, "EXISTS %s %s missing=%d" % [game, str(entry.get("key")), missing_ids])
				missing_ids = 0
				for id: Variant in copies:
					_check(int(copies[id]) <= 3, "COPIES %s %s id %d x%d" % [game, str(entry.get("key")), int(id), int(copies[id])])
				_check(new_cards >= 1, "NEWCARDS %s %s has none" % [game, str(entry.get("key"))])
				var sig := ""
				var sorted_ids: Array = cards.duplicate()
				sorted_ids.sort()
				sig = str(sorted_ids)
				_check(not char_signatures.has(sig), "DUP-LEVEL %s %s repeats %s" % [game, str(entry.get("key")), str(char_signatures.get(sig, ""))])
				_check(not all_signatures.has(sig), "DUP-CHAR %s %s repeats %s" % [game, str(entry.get("key")), str(all_signatures.get(sig, ""))])
				char_signatures[sig] = str(entry.get("key"))
				all_signatures[sig] = "%s %s" % [game, str(entry.get("key"))]
				new_counts.append(new_cards)
				avg_atks.append(int(atk_sum / maxi(1, monsters)))
			print("LEVEL %s %d groups=%d new=%s avg_atk=%s" % [game, level, entries.size(), str(new_counts), str(avg_atks)])
		print("DECKS %s total=%d" % [game, char_decks])
	# The ladder itself: counts per level, and winning every group advances the level.
	for game: String in ["yugi", "kaiba", "joey"]:
		for li in LEVEL_COUNTS.size():
			var level := li + 1
			_check(NewLadder.group_count(level) == int(LEVEL_COUNTS[li]),
					"LADDER count %s level %d = %d" % [game, level, NewLadder.group_count(level)])
			var groups := NewLadder.groups_for(game, level)
			_check(groups.size() == int(LEVEL_COUNTS[li]),
					"LADDER groups %s level %d = %d" % [game, level, groups.size()])
			var dd: Dictionary = NewLadder.deck_dict(str(groups[0]["path"])) if not groups.is_empty() else {}
			_check(dd.get("main", []).size() == 40, "LADDER deck_dict %s level %d" % [game, level])
	for game: String in ["yugi", "kaiba", "joey"]:
		for level in [1, 4, 8]:
			SaveData.data["stats"][game]["new_level"] = level
			SaveData.data["stats"][game]["new_progress"] = {"level": level, "beaten": []}
			var groups := NewLadder.groups_for(game, level)
			for i in groups.size():
				NewLadder.apply_result(game, 1, str(groups[i]["path"]))
				var now := NewLadder.current(game)
				var want: int = level if i < groups.size() - 1 else mini(level + 1, NewLadder.MAX_LEVEL)
				_check(now == want, "LADDER advance %s level %d win %d/%d -> %d want %d"
						% [game, level, i + 1, groups.size(), now, want])
			SaveData.data["stats"][game]["new_level"] = 1
			SaveData.data["stats"][game]["new_progress"] = {"level": 1, "beaten": []}
	# The strip must read the ACTIVE ladder: level 6 is where the two differ (6 groups vs 7).
	SaveData.data["stats"]["yugi"]["level"] = 6
	SaveData.data["stats"]["yugi"]["progress"] = {"level": 6, "beaten": []}
	SaveData.data["stats"]["yugi"]["new_level"] = 6
	SaveData.data["stats"]["yugi"]["new_progress"] = {"level": 6, "beaten": []}
	for diff: String in ["auto", "nl6"]:
		LauncherSettings.offline_difficulty["yugi"] = diff
		var strip: Node = load("res://scenes/title/duel_level_strip.gd").new()
		strip.set("game", "yugi")
		var line := str(strip.call("text"))
		strip.free()
		print("STRIP difficulty=%s -> %s" % [diff, line])
		var want := "/7" if diff.begins_with("nl") else "/6"
		_check(line.ends_with(want), "STRIP %s reads %s" % [diff, line])
	LauncherSettings.offline_difficulty["yugi"] = "nl6"
	var first: Dictionary = NewLadder.groups_for("yugi", 6)[0]
	NewLadder.apply_result("yugi", 1, str(first["path"]))
	print("AFTER new-ladder win: new=%d/7 original=%d/6"
			% [NewLadder.beaten_count("yugi"), DuelLevel.beaten_count("yugi")])
	_check(NewLadder.beaten_count("yugi") == 1, "new ladder credited")
	_check(DuelLevel.beaten_count("yugi") == 0, "original ladder untouched")
	LauncherSettings.offline_difficulty["yugi"] = "auto"
	SaveData.data["stats"]["yugi"]["level"] = 1
	SaveData.data["stats"]["yugi"]["progress"] = {"level": 1, "beaten": []}
	SaveData.data["stats"]["yugi"]["new_level"] = 1
	SaveData.data["stats"]["yugi"]["new_progress"] = {"level": 1, "beaten": []}
	print("TOTAL decks=%d" % total)
	_check(total == 150, "total decks=%d want 150" % total)
	print("VALIDATE done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
