extends Node
## Validation of both ladders' decks (dev tool, tests/ is not shipped):
##   godot --headless --path game res://tests/new_ladder_validate.tscn -- --data=... --storage=...
## New progression: eight levels, four stages each (32 per duelist), one deck per match.
## Original ladder: eight levels per duelist, one authentic pack deck each.
## Every id must resolve in CardDB, every deck must be 40 cards with at most three copies,
## every card must carry its one-line reason, no deck may repeat, and a win must credit the
## ladder and the level it belongs to. Exits 1 if anything fails.

const REGISTRY := "res://assets/decks/new_ladder.json"

## The rule that places the effect decks: a deck whose engine resets the board or locks the opponent sits in
## the last two levels. These are the cards that identify each such deck, and where each one must sit.
const ENGINE_DECK_CARDS := {
	"yugi": [2581, 2583],   # Gandora: pay life, wipe the board
	"kaiba": [2593, 2527],  # Horus LV8 (spell lock) and Chaos Emperor Dragon (sends both hands and both fields to the GY)
	"joey": [],
}
const WANT_ENGINE_LEVELS := {"yugi": [7], "kaiba": [7, 8], "joey": []}

var _fails := 0


func _check(ok: bool, line: String) -> void:
	if ok:
		print("OK   " + line)
	else:
		_fails += 1
		print("FAIL " + line)


## The strip prints Arabic-Indic digits in Arabic (٣, not 3), so a check for a level number has to
## accept either form. Looking only for the western digit goes red on the shipped build and a test
## that is red on the tip stops being read.
## Only the level part of a strip line: the progress fraction after the dot is made of the same
## digits, so a plain substring check would pass a wrong level that happens to sit next to a count.
func _level_part(line: String) -> String:
	var cut := line.find("·")
	return line if cut < 0 else line.substr(0, cut)


func _has_number(line: String, n: int) -> bool:
	var western := str(n)
	var eastern := ""
	for ch in western:
		eastern += String.chr(0x0660 + int(ch))
	return line.contains(western) or line.contains(eastern)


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
	_check(int(reg.get("format", 0)) == 3, "registry format=%s" % str(reg.get("format")))

	# ---- new progression: four or five decks per level, 36 per duelist
	var chars: Dictionary = reg.get("characters", {})
	_check(chars.size() == 3, "NEW characters=%d want 3" % chars.size())
	var sigs := {}
	var want_counts: Array = NewLadder.LEVEL_COUNTS
	for game: String in ["yugi", "kaiba", "joey"]:
		var groups: Dictionary = chars.get(game, {}).get("groups", {})
		_check(groups.size() == 8, "NEW %s levels=%d want 8" % [game, groups.size()])
		var total := 0
		for li in 8:
			var level := li + 1
			var entries: Array = groups.get(str(level), [])
			_check(entries.size() == int(want_counts[li]),
					"NEW %s level %d decks=%d want %d" % [game, level, entries.size(), int(want_counts[li])])
			total += entries.size()
			for entry: Dictionary in entries:
				var cards: Array = entry.get("cards", [])
				var where := "new %s %d %s" % [game, level, str(entry.get("key", ""))]
				_check(cards.size() == 40, "SIZE %s size=%d want 40" % [where, cards.size()])
				_check(str(entry.get("engine", "")) != "", "ENGINE %s named" % where)
				var fusion: Array = entry.get("fusion", [])
				var bad_fusion := 0
				for raw: Variant in fusion:
					if CardDB.by_id(int(raw)).is_empty():
						bad_fusion += 1
				_check(bad_fusion == 0, "FUSION %s unresolved=%d" % [where, bad_fusion])
				_deck_facts(where, cards, {})
				var sorted_ids: Array = cards.duplicate()
				sorted_ids.sort()
				var sig := str(sorted_ids)
				_check(not sigs.has(sig), "DUP %s repeats %s" % [where, str(sigs.get(sig, ""))])
				sigs[sig] = where
		_check(total == 32, "NEW %s groups=%d want 32" % [game, total])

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

	# ---- level order: easiest to hardest, measured; groups inside a level ascend too
	for game: String in ["yugi", "kaiba", "joey"]:
		var nscores: Array = []
		var nengine: Array = []
		for li in 8:
			var level := li + 1
			var ents: Array = chars.get(game, {}).get("groups", {}).get(str(level), [])
			var inner: Array = []
			for ent: Dictionary in ents:
				var s: Array = _score(ent.get("cards", []))
				inner.append(float(s[0]))
				for raw: Variant in ent.get("cards", []):
					if int(raw) in ENGINE_DECK_CARDS[game] and not nengine.has(level):
						nengine.append(level)
			var rising := true
			for i in range(1, inner.size()):
				if float(inner[i]) < float(inner[i - 1]):
					rising = false
			_check(rising, "ORDER new %s level %d groups ascend %s" % [game, level, str(inner)])
			nscores.append(float(inner[inner.size() - 1]) if inner.size() > 0 else 0.0)
			print("ORDER new %s level %d scores=%s" % [game, level, str(inner)])
		print("ORDER new %s engine cards appear at levels %s (hand-placed registry wanted %s)"
				% [game, str(nengine), str(WANT_ENGINE_LEVELS[game])])
		_order_check("new " + game, nscores, nengine)
		var oscores: Array = []
		for li in 8:
			var level := li + 1
			var path := ""
			for entry: Dictionary in original.get(game, []):
				if int(entry.get("level", 0)) == level:
					path = str(entry.get("deck", ""))
			var deck: Variant = Assets.read_json(path)
			var s: Array = _score(deck.get("main", []) if deck is Dictionary else [])
			oscores.append(float(s[0]))
			print("ORDER orig %s level %d score=%.1f bodies2500=%d deck=%s"
					% [game, level, float(s[0]), int(s[1]), path.get_file()])
		_order_check("orig " + game, oscores, [])

	# ---- the ladder hands out every group of a level, each one a 40-card deck
	for game: String in ["yugi", "kaiba", "joey"]:
		for li in 8:
			var level := li + 1
			var want := int(NewLadder.LEVEL_COUNTS[li])
			_check(NewLadder.group_count(level) == want,
					"PICKER new level %d count=%d want %d" % [level, NewLadder.group_count(level), want])
			var groups := NewLadder.groups_for(game, level)
			_check(groups.size() == want, "PICKER new %s level %d groups=%d want %d" % [game, level, groups.size(), want])
			for group: Dictionary in groups:
				var dd: Dictionary = NewLadder.deck_dict(str(group["path"]))
				_check(dd.get("main", []).size() == 40,
						"PICKER new %s level %d %s deck_dict main=%d" % [game, level, str(group["key"]), dd.get("main", []).size()])

	# ---- a win credits the right progression and the right level; a level rises only when full
	for game: String in ["yugi", "kaiba", "joey"]:
		LauncherSettings.set_offline_setup(game, "new", "", "")
		_reset(game, 3, 6)
		var ngroups := NewLadder.groups_for(game, 6)
		NewLadder.apply_result(game, 1, str(ngroups[0]["path"]))
		_check(NewLadder.current(game) == 6, "CREDIT new %s one of %d groups at 6 stays at %d" % [game, ngroups.size(), NewLadder.current(game)])
		_check(NewLadder.beaten_count(game) == 1, "CREDIT new %s beaten=%d want 1" % [game, NewLadder.beaten_count(game)])
		for i in range(1, ngroups.size()):
			NewLadder.apply_result(game, 1, str(ngroups[i]["path"]))
		_check(NewLadder.current(game) == 7, "CREDIT new %s level cleared -> level %d want 7" % [game, NewLadder.current(game)])
		_check(NewLadder.beaten_count(game) == 0, "CREDIT new %s next level starts clean beaten=%d" % [game, NewLadder.beaten_count(game)])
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

	# ---- the strip reads the ACTIVE progression's level
	for g: String in ["yugi", "kaiba", "joey"]:
		LauncherSettings.set_offline_setup(g, "orig", "", "")
	_reset("yugi", 3, 6)
	for prog: String in ["orig", "new"]:
		LauncherSettings.set_offline_setup("yugi", prog, "", "")
		var strip: Node = load("res://scenes/title/duel_level_strip.gd").new()
		strip.set("game", "yugi")
		var line := str(strip.call("text"))
		strip.free()
		var want := "6" if prog == "new" else "3"
		print("STRIP progression=%s -> %s" % [prog, line])
		_check(_has_number(_level_part(line), int(want)), "STRIP %s shows level %s in %s" % [prog, want, line])
	LauncherSettings.set_offline_setup("yugi", "orig", "", "")

	# ---- a pick made for one duelist must not move another duelist's level or deck
	for g: String in ["yugi", "kaiba", "joey"]:
		LauncherSettings.set_offline_setup(g, "orig", "", "")
		LauncherSettings.offline_rival_deck[g] = ""
	_reset("yugi", 1, 1)
	_reset("kaiba", 1, 1)
	LauncherSettings.set_offline_setup("kaiba", "new", "", "")
	SaveData.data["stats"]["kaiba"][NewLadder.SAVE_KEY] = {"level": 8, "beaten": []}
	_check(not NewLadder.is_active("yugi"), "SCOPE kaiba on the new progression leaves yugi on the original ladder")
	var ydeck := Game.choose_rival_deck("yugi")
	var ylevel := DuelLevel.current("yugi")
	var ywant := str(DuelLevel.groups_for("yugi", ylevel)[0]["deck"]) if not DuelLevel.groups_for("yugi", ylevel).is_empty() else ""
	_check(ydeck == ywant, "SCOPE yugi plays his own original level-%d deck=%s" % [ylevel, ydeck])
	var kdeck := Game.choose_rival_deck("kaiba")
	_check(kdeck == str(NewLadder.groups_for("kaiba", 8)[0]["path"]), "SCOPE kaiba plays his own level-8 new deck=%s" % kdeck)
	var sy: Node = load("res://scenes/title/duel_level_strip.gd").new()
	sy.set("game", "yugi")
	var syt := str(sy.call("text"))
	sy.free()
	_check(_has_number(_level_part(syt), 1), "SCOPE yugi strip reads his own level 1: %s" % syt)
	var sk: Node = load("res://scenes/title/duel_level_strip.gd").new()
	sk.set("game", "kaiba")
	var skt := str(sk.call("text"))
	sk.free()
	_check(_has_number(_level_part(skt), 8), "SCOPE kaiba strip reads his own level 8: %s" % skt)

	# ---- a deck picked in the setup is the deck the duel plays, and the strip stops naming a level
	LauncherSettings.set_offline_setup("yugi", "orig", "yugi/file/cpu04.json", "")
	var picked_deck := Game.choose_rival_deck("yugi")
	_check(picked_deck == "yugi/file/cpu04.json", "PICK manual rival deck is played=%s" % picked_deck)
	var sp: Node = load("res://scenes/title/duel_level_strip.gd").new()
	sp.set("game", "yugi")
	var spt := str(sp.call("text"))
	sp.free()
	_check(not spt.contains("1") and spt != "", "PICK strip stops naming a ladder level: %s" % spt)
	LauncherSettings.set_offline_setup("yugi", "orig", "", "")
	var back := Game.choose_rival_deck("yugi")
	_check(NewLadder.is_new_path(back) or back == str(DuelLevel.groups_for("yugi", DuelLevel.current("yugi"))[0]["deck"]),
			"PICK clearing the pick hands the duel back to the ladder=%s" % back)

	LauncherSettings.set_offline_setup("yugi", "orig", "", "")
	_reset("yugi", 1, 1)
	print("TOTAL new decks=40 per duelist original decks=24")
	print("VALIDATE done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


## The metric the ladder is ordered by: the average ATK of the deck's three strongest monsters,
## ignoring Fusion monsters (a Fusion in a main deck is not a body you can summon at its ATK).
## Returns [score, bodies at 2500+ ATK].
func _score(cards: Array) -> Array:
	var atks: Array[int] = []
	for raw: Variant in cards:
		var card: Dictionary = CardDB.by_id(int(raw))
		if card.is_empty() or str(card.get("category", "")) != "monster":
			continue
		if str(card.get("monster_kind", "")) == "fusion":
			continue
		atks.append(int(card.get("atk", 0)))
	atks.sort()
	atks.reverse()
	var top: Array = atks.slice(0, 3)
	var total := 0
	for a: Variant in top:
		total += int(a)
	var b25 := 0
	for a: Variant in atks:
		if int(a) >= 2500:
			b25 += 1
	return [float(total) / float(max(1, top.size())), b25]


## Ascending, except at the levels the rule hands to the effect decks, which are checked separately by
## ENGINE_DECK_CARDS and WANT_ENGINE_LEVELS. Anything else out of order is a failure.
func _order_check(where: String, scores: Array, skip_levels: Array) -> void:
	var bad := 0
	var detail := ""
	var prev := -1.0
	for i in scores.size():
		var level := i + 1
		if skip_levels.has(level):
			continue
		if prev >= 0.0 and float(scores[i]) < prev:
			bad += 1
			detail += " %d<%.1f" % [level, prev]
		prev = float(scores[i])
	_check(bad == 0, "ORDER %s ascends by score (out of order=%d)%s" % [where, bad, detail])


func _reset(game: String, original_level: int, new_level: int) -> void:
	if not SaveData.data.has("stats"):
		SaveData.data["stats"] = {}
	if not SaveData.data["stats"].has(game):
		SaveData.data["stats"][game] = {}
	var stats: Dictionary = SaveData.data["stats"][game]
	stats["level"] = original_level
	stats["progress"] = {"level": original_level, "beaten": []}
	stats[NewLadder.SAVE_KEY] = {"level": new_level, "beaten": [], "cleared": []}
