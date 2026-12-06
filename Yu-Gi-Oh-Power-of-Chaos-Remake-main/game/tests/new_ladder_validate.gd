extends Node
## Validation of both ladders' decks (dev tool, tests/ is not shipped):
##   godot --headless --path game res://tests/new_ladder_validate.tscn -- --data=... --storage=...
## New ladder: eight levels, one deck each, shared by the three duelists.
## Original ladder: eight levels per duelist, one authentic pack deck each.
## Every id must resolve in CardDB, every deck must be 40 cards with at most three copies,
## every card must carry its one-line reason, no deck may repeat, and a win must credit the
## ladder and the level it belongs to. Exits 1 if anything fails.

const REGISTRY := "res://assets/decks/new_ladder.json"

var _fails := 0


func _check(ok: bool, line: String) -> void:
	if ok:
		print("OK   " + line)
	else:
		_fails += 1
		print("FAIL " + line)


func _deck_facts(where: String, cards: Array, reasons: Dictionary, mixed := true) -> void:
	var copies := {}
	var missing := 0
	var originals := 0
	var pool := 0
	for raw: Variant in cards:
		var id := int(raw)
		if CardDB.by_id(id).is_empty():
			missing += 1
			if missing <= 3:
				print("FAIL MISSING %s card id %d not in CardDB" % [where, id])
		if id < 1924:
			originals += 1
		else:
			pool += 1
		copies[id] = int(copies.get(id, 0)) + 1
	_check(missing == 0, "EXISTS %s missing=%d" % [where, missing])
	var over := 0
	for id: Variant in copies:
		if int(copies[id]) > 3:
			over += 1
			print("FAIL COPIES %s id %d x%d" % [where, int(id), int(copies[id])])
	_check(over == 0, "COPIES %s over=%d" % [where, over])
	if mixed:
		_check(originals > 0, "MIXED %s original cards=%d" % [where, originals])
		_check(pool > 0, "MIXED %s pool cards=%d" % [where, pool])


func _ready() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(REGISTRY))
	_check(parsed is Dictionary, "registry parses")
	if not (parsed is Dictionary):
		print("VALIDATE done fails=%d" % _fails)
		get_tree().quit(1)
		return
	var reg: Dictionary = parsed
	_check(int(reg.get("format", 0)) == 2, "registry format=%s" % str(reg.get("format")))

	# ---- new ladder: eight decks per duelist, one per level
	var chars: Dictionary = reg.get("characters", {})
	_check(chars.size() == 3, "NEW characters=%d want 3" % chars.size())
	var sigs := {}
	for game: String in ["yugi", "kaiba", "joey"]:
		var groups: Dictionary = chars.get(game, {}).get("groups", {})
		_check(groups.size() == 8, "NEW %s levels=%d want 8" % [game, groups.size()])
		for li in 8:
			var level := li + 1
			var entries: Array = groups.get(str(level), [])
			_check(entries.size() == 1, "NEW %s level %d decks=%d want 1" % [game, level, entries.size()])
			if entries.is_empty():
				continue
			var entry: Dictionary = entries[0]
			var cards: Array = entry.get("cards", [])
			var where := "new %s %d" % [game, level]
			_check(cards.size() == 40, "SIZE %s size=%d want 40" % [where, cards.size()])
			var reasons: Dictionary = entry.get("reasons", {})
			var unreasoned := 0
			for raw: Variant in cards:
				if str(reasons.get(str(int(raw)), "")) == "":
					unreasoned += 1
			_check(unreasoned == 0, "REASON %s cards without a reason=%d" % [where, unreasoned])
			_check(int(entry.get("plan_cards", 0)) >= 3, "ENGINE %s plan cards=%d want >=3" % [where, int(entry.get("plan_cards", 0))])
			_check(str(entry.get("engine", "")) != "", "ENGINE %s named" % where)
			var fusion: Array = entry.get("fusion", [])
			var bad_fusion := 0
			for raw: Variant in fusion:
				if CardDB.by_id(int(raw)).is_empty():
					bad_fusion += 1
			_check(bad_fusion == 0, "FUSION %s unresolved=%d" % [where, bad_fusion])
			_deck_facts(where, cards, reasons)
			var sorted_ids: Array = cards.duplicate()
			sorted_ids.sort()
			var sig := str(sorted_ids)
			_check(not sigs.has(sig), "DUP %s repeats %s" % [where, str(sigs.get(sig, ""))])
			sigs[sig] = where
			print("NEW %s level %d engine=%s plan=%d staple=%d fusion=%d"
					% [game, level, str(entry.get("engine", "")), int(entry.get("plan_cards", 0)), int(entry.get("staple_cards", 0)), fusion.size()])

	# ---- original ladder: eight authentic decks per duelist, no repeats
	var original: Dictionary = reg.get("original", {})
	_check(original.size() == 3, "ORIG chars=%d want 3" % original.size())
	for game: String in ["yugi", "kaiba", "joey"]:
		var list: Array = original.get(game, [])
		_check(list.size() == 8, "ORIG %s decks=%d want 8" % [game, list.size()])
		var seen := {}
		for entry: Dictionary in list:
			var level := int(entry.get("level", 0))
			var path := str(entry.get("deck", ""))
			_check(not seen.has(path), "ORIG %s level %d repeats %s" % [game, level, str(seen.get(path, ""))])
			seen[path] = level
			var deck: Variant = Assets.read_json(path)
			_check(deck is Dictionary, "ORIG %s level %d loads %s" % [game, level, path])
			if deck is Dictionary:
				var main: Array = deck.get("main", [])
				_check(main.size() >= 20, "ORIG %s level %d main=%d" % [game, level, main.size()])
				_deck_facts("orig %s %d" % [game, level], main, {}, false)
		# the ladder hands out exactly that deck at that level
		for level in range(1, 9):
			var groups := DuelLevel.groups_for(game, level)
			_check(groups.size() == 1, "PICKER orig %s level %d groups=%d want 1" % [game, level, groups.size()])
			if groups.size() == 1:
				var want := str(DuelLevel.deck_for(game, level))
				_check(str(groups[0]["deck"]) == want, "PICKER orig %s level %d deck=%s" % [game, level, str(groups[0]["deck"])])
		print("ORIG %s decks=%s" % [game, ", ".join(list.map(func(e): return str(e.get("deck", "")).get_file()))])

	# ---- picker: eight levels per ladder
	for game: String in ["yugi", "kaiba", "joey"]:
		for li in 8:
			var level := li + 1
			_check(NewLadder.group_count(level) == 1, "PICKER new level %d count=%d" % [level, NewLadder.group_count(level)])
			var groups := NewLadder.groups_for(game, level)
			_check(groups.size() == 1, "PICKER new %s level %d groups=%d want 1" % [game, level, groups.size()])
			if groups.size() == 1:
				var dd: Dictionary = NewLadder.deck_dict(str(groups[0]["path"]))
				_check(dd.get("main", []).size() == 40, "PICKER new %s level %d deck_dict main=%d" % [game, level, dd.get("main", []).size()])
				_check(dd.get("main", []).size() == 40, "PICKER new %s level %d deck_dict 40" % [game, level])

	# ---- a win credits the right ladder and the right level
	for game: String in ["yugi", "kaiba", "joey"]:
		LauncherSettings.offline_difficulty[game] = "auto"
		_reset(game, 3, 6)
		var ngroups := NewLadder.groups_for(game, 6)
		NewLadder.apply_result(game, 1, str(ngroups[0]["path"]))
		_check(NewLadder.current(game) == 7, "CREDIT new %s win at 6 -> level %d want 7" % [game, NewLadder.current(game)])
		_check(DuelLevel.current(game) == 3, "CREDIT new %s left original at level %d want 3" % [game, DuelLevel.current(game)])
		_check(DuelLevel.beaten_count(game) == 0, "CREDIT new %s original beaten=%d want 0" % [game, DuelLevel.beaten_count(game)])
		_reset(game, 3, 6)
		var ogroups := DuelLevel.groups_for(game, 3)
		DuelLevel.apply_result(game, 1, str(ogroups[0]["deck"]))
		# Joey keeps his native level (RivalDeckChoice.joey_after_result writes stats.joey.level),
		# so the original ladder hands out his decks but does not advance him.
		var want_orig := 3 if game == "joey" else 4
		_check(DuelLevel.current(game) == want_orig, "CREDIT orig %s win at 3 -> level %d want %d" % [game, DuelLevel.current(game), want_orig])
		_check(NewLadder.current(game) == 6, "CREDIT orig %s left new at level %d want 6" % [game, NewLadder.current(game)])
		_check(NewLadder.beaten_count(game) == 0, "CREDIT orig %s new beaten=%d want 0" % [game, NewLadder.beaten_count(game)])

	# ---- the strip reads the ACTIVE ladder's level
	for g: String in ["yugi", "kaiba", "joey"]:
		LauncherSettings.offline_difficulty[g] = "auto"
	_reset("yugi", 3, 6)
	for diff: String in ["auto", "nl6"]:
		LauncherSettings.offline_difficulty["yugi"] = diff
		var strip: Node = load("res://scenes/title/duel_level_strip.gd").new()
		strip.set("game", "yugi")
		var line := str(strip.call("text"))
		strip.free()
		var want := "6" if diff.begins_with("nl") else "3"
		print("STRIP difficulty=%s -> %s" % [diff, line])
		_check(line.contains(want), "STRIP %s shows level %s in %s" % [diff, want, line])
	LauncherSettings.offline_difficulty["yugi"] = "auto"
	_reset("yugi", 1, 1)
	print("TOTAL new decks=8 original decks=24")
	print("VALIDATE done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _reset(game: String, original_level: int, new_level: int) -> void:
	if not SaveData.data.has("stats"):
		SaveData.data["stats"] = {}
	if not SaveData.data["stats"].has(game):
		SaveData.data["stats"][game] = {}
	var stats: Dictionary = SaveData.data["stats"][game]
	stats["level"] = original_level
	stats["progress"] = {"level": original_level, "beaten": []}
	stats["new_level"] = new_level
	stats["new_progress"] = {"level": new_level, "beaten": []}
