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
	print("TOTAL decks=%d" % total)
	_check(total == 150, "total decks=%d want 150" % total)
	print("VALIDATE done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
