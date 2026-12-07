class_name NewLadder
extends RefCounted
## The new progression: a second ladder that plays the new cards (internal_id >= 2500), separate
## from the original DuelLevel so nothing about that one changes.
##
## The setup screen offers two entries, تدرج أصلي and تدرج جديد, and the only difference between
## them is which cards the decks are built from. Both walk levels 1..8 and both rise by play: a
## level is cleared when every group of it is beaten. Each progression keeps its own level; this
## file owns the new one and never touches stats.<game>.level.
##
## The decks are data: assets/decks/new_ladder.json holds 40 groups per duelist, four to six per
## level, keyed "newladder:<game>:<level>:<index>". One group is one deck and one match; every
## match inside a level plays a different deck, easiest to hardest. The registry lives in res:// on
## purpose: the nine new_*.json presets vanished at runtime because the data pack did not carry
## them, and a ladder whose decks disappear is no ladder.
##
## Saved under its own key, and the old one is never read:
##   stats.<game>.new_ladder = {"level": N, "beaten": ["NL1G0", ...]}
## stats.<game>.new_level / new_progress held a level that could be set by tapping an entry in the
## old flat difficulty list ("level 8 with nothing played"), so the new progression starts at
## level 1 for everyone instead of inheriting it.

const REGISTRY := "res://assets/decks/new_ladder.json"
const MAX_LEVEL := 8
## Groups per level, in level order: four to six, 40 groups per duelist.
const LEVEL_COUNTS := [4, 5, 6, 4, 5, 6, 4, 6]
const PATH_PREFIX := "newladder:"
## Same spelling as LauncherSettings.PROGRESSION_NEW.
const PROGRESSION_NEW := "new"
const SAVE_KEY := "new_ladder"

static var _registry := {}


static func registry() -> Dictionary:
	if _registry.is_empty():
		# A registry that is not in this build is a state, not an error: JSON.parse_string("") logs
		# "Parse JSON failed" every call, and the Android bundle test counts any error line as a failure.
		if not FileAccess.file_exists(REGISTRY):
			return _registry
		var text := FileAccess.get_file_as_string(REGISTRY)
		if text.strip_edges() == "":
			return _registry
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Dictionary:
			_registry = parsed
	return _registry


static func is_new_path(path: String) -> bool:
	return path.begins_with(PATH_PREFIX)


## True when this duelist was given the new progression in his own setup screen.
static func is_active(game: String) -> bool:
	if not is_instance_valid(LauncherSettings):
		return false
	return LauncherSettings.get_offline_progression(game) == PROGRESSION_NEW


static func _state(game: String) -> Dictionary:
	if game == "" or not SaveData.data.has("stats"):
		return {}
	var stats: Dictionary = SaveData.data.get("stats", {}).get(game, {})
	var raw: Variant = stats.get(SAVE_KEY, {})
	return raw if raw is Dictionary else {}


static func _write_state(game: String, state: Dictionary) -> void:
	if game == "" or not SaveData.data.has("stats"):
		return
	var all_stats: Dictionary = SaveData.data.get("stats", {})
	var stats: Dictionary = all_stats.get(game, {})
	stats[SAVE_KEY] = state
	all_stats[game] = stats
	SaveData.data["stats"] = all_stats


## The level being played in the new progression. 1 until play moves it.
static func current(game: String) -> int:
	var st := _state(game)
	return clampi(int(st.get("level", 1)), 1, MAX_LEVEL)


static func group_count(level: int) -> int:
	return int(LEVEL_COUNTS[clampi(level, 1, MAX_LEVEL) - 1])


static func total_cells(game: String) -> int:
	return group_count(current(game)) if game != "" else 0


## [{key, index, path, engine}] for the level, straight from the registry.
static func groups_for(game: String, level: int) -> Array:
	var out: Array = []
	var chars: Dictionary = registry().get("characters", {})
	var entries: Array = chars.get(game, {}).get("groups", {}).get(str(level), [])
	for i in entries.size():
		var entry: Dictionary = entries[i]
		out.append({"key": str(entry.get("key", "NL%dG%d" % [level, i])), "index": i,
				"path": str(entry.get("path", "")), "engine": str(entry.get("engine", ""))})
	return out


static func beaten(game: String) -> Array:
	var st := _state(game)
	if st.is_empty() or int(st.get("level", 1)) != current(game):
		return []
	var valid := {}
	for group: Dictionary in groups_for(game, current(game)):
		valid[str(group["key"])] = true
	var out: Array = []
	for key: Variant in st.get("beaten", []):
		if valid.has(str(key)):
			out.append(str(key))
	return out


static func beaten_count(game: String) -> int:
	return beaten(game).size()


## First group of the level still unbeaten. When the level is fully cleared it hands out the level's
## first group again, so a duel is always playable.
static func next_group(game: String) -> Dictionary:
	var done := beaten(game)
	var groups := groups_for(game, current(game))
	for group: Dictionary in groups:
		if not done.has(str(group["key"])):
			return group
	return groups[0] if groups.size() > 0 else {}


static func cell_for(game: String, level: int, deck_path: String) -> Dictionary:
	var done := beaten(game)
	for group: Dictionary in groups_for(game, level):
		if str(group["path"]) == deck_path and not done.has(str(group["key"])):
			return group
	return {}


## {"main": [...], "side": [], "fusion": []} for a "newladder:" path, {} if unknown.
static func deck_dict(path: String) -> Dictionary:
	var chars: Dictionary = registry().get("characters", {})
	for game: Variant in chars:
		var groups: Dictionary = chars[game].get("groups", {})
		for level: Variant in groups:
			for entry: Dictionary in groups[level]:
				if str(entry.get("path", "")) == path:
					return {"main": entry.get("cards", []), "fusion": entry.get("fusion", []), "side": []}
	return {}


## Win (1) or loss (0) in a group of the new progression. The level rises by play, exactly like the
## original ladder: a win marks the group, and the level only moves when every group is beaten.
## At level 8 a cleared level stays cleared and the counter reads the full count.
static func apply_result(game: String, result: int, deck_path: String) -> void:
	if game == "" or not SaveData.data.has("stats"):
		return
	var level := current(game)
	var group := cell_for(game, level, deck_path)
	if group.is_empty():
		return
	var done: Array = beaten(game)
	if result == 1 and not done.has(str(group["key"])):
		done.append(str(group["key"]))
	var st: Dictionary = _state(game)
	if done.size() >= group_count(level) and level < MAX_LEVEL:
		st["level"] = level + 1
		st["beaten"] = []
	else:
		st["level"] = level
		st["beaten"] = done
	_write_state(game, st)
