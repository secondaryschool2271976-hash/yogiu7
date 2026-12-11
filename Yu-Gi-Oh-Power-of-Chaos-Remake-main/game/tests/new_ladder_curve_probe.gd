extends Node
## Dev tool: the new ladder's curve, read through the game's own loader (NewLadder.deck_dict +
## CardDB.by_id), so the numbers in the report are the ones the duel will actually play.
##   godot --path game res://tests/new_ladder_curve_probe.tscn -- --storage=... --lang=a

var _fails := 0
const OLD_L1 := {"yugi": 792.0, "kaiba": 758.0, "joey": 771.0}
const OLD_L8 := {"yugi": 3039.0, "kaiba": 2833.0, "joey": 2850.0}


func _check(ok: bool, label: String) -> void:
	if not ok:
		_fails += 1
	print("CHECK %s %s" % ["ok  " if ok else "FAIL", label])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _top3(ids: Array) -> float:
	var atks: Array = []
	for id: Variant in ids:
		var c: Dictionary = CardDB.by_id(int(id))
		if c.is_empty():
			continue
		if str(c.get("category", "")) != "monster":
			continue
		var kind := str(c.get("monster_kind", ""))
		if kind in ["fusion", "ritual"]:
			continue
		atks.append(int(c.get("atk", 0)))
	atks.sort()
	atks.reverse()
	if atks.size() < 3:
		return 0.0
	return (float(atks[0]) + float(atks[1]) + float(atks[2])) / 3.0


func _run() -> void:
	var first := true
	for game in ["yugi", "kaiba", "joey"]:
		var prev := 0.0
		var prev_l1 := 0.0
		for level in range(1, 9):
			var groups: Array = NewLadder.groups_for(game, level)
			_check(groups.size() == int(NewLadder.LEVEL_COUNTS[level - 1]),
					"%s L%d has %d groups" % [game, level, groups.size()])
			var sum := 0.0
			for group: Dictionary in groups:
				var path := str(group["path"])
				var deck: Dictionary = NewLadder.deck_dict(path)
				var main: Array = deck.get("main", [])
				_check(main.size() == 40, "%s has 40 cards" % path)
				_check(main.size() == 40 and _distinct(main) == 40, "%s has 40 distinct cards" % path)
				var missing := 0
				for id: Variant in main:
					if CardDB.by_id(int(id)).is_empty():
						missing += 1
				_check(missing == 0, "%s resolves every card (missing %d)" % [path, missing])
				var t3 := _top3(main)
				sum += t3
				if first and path == "newladder:yugi:1:0":
					print("CARD KEYS ", CardDB.by_id(int(main[0])).keys())
					first = false
			var mean := sum / maxf(1.0, groups.size())
			print("LEVEL %s L%d top3=%.0f" % [game, level, mean])
			if level == 1:
				prev_l1 = mean
				_check(mean > OLD_L1[game] + 300.0, "%s L1 rose a real step: %.0f (was %.0f)" % [game, mean, OLD_L1[game]])
			else:
				_check(mean > prev, "%s L%d above L%d: %.0f > %.0f" % [game, level, level - 1, mean, prev])
			if level == 8:
				_check(mean > OLD_L8[game] + 100.0, "%s L8 rose: %.0f (was %.0f)" % [game, mean, OLD_L8[game]])
			prev = mean
	print("CURVE fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _distinct(ids: Array) -> int:
	var seen := {}
	for id: Variant in ids:
		seen[int(id)] = true
	return seen.size()
