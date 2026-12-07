class_name NewLadder
extends RefCounted
## New ladder: a second progression that plays the new cards (internal_id >= 2500), separate
## from the original DuelLevel so nothing about that one changes.
##
## The decks are data, not files per group: assets/decks/new_ladder.json holds 150 of them
## (50 per character, 4/5/5/6/6/7/8/9 groups per level) keyed "newladder:<game>:<level>:<index>".
## The registry lives in res:// on purpose: the nine new_*.json presets vanished at runtime
## because the data pack did not carry them, and a ladder whose decks disappear is no ladder.
##
## Saved separately from the original ladder (stats.<game>.level is never touched):
##   stats.<game>.new_level                level 1..8
##   stats.<game>.new_progress = {"level": N, "beaten": ["NL1G0", ...]}

const REGISTRY := "res://assets/decks/new_ladder.json"
const MAX_LEVEL := 8
## One group per level, eight levels: the new ladder is eight decks, not fifty.
const LEVEL_COUNTS := [1, 1, 1, 1, 1, 1, 1, 1]
const PATH_PREFIX := "newladder:"
## Same spelling as LauncherSettings.NEW_LADDER_PREFIX ("nl" + level).
const NEW_LADDER_PREFIX := "nl"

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


## True when THIS duelist was given a "-جديد" difficulty in his own setup overlay: the new ladder
## owns his strip and his rival deck, and the original ladder keeps its own level untouched.
##
## The new ladder is a per-duelist mode. A pick made on another duelist's setup screen belongs to
## that duelist and must never change what this one plays: reading every character's key is how a
## level picked for Kaiba silently became Yugi's level-8 deck while the player believed he was at
## the start of the ladder.
static func is_active(game: String) -> bool:
	return active_level(game) > 0


## The new-ladder level this duelist was given, or 0 when the new ladder is off for him.
static func active_level(game: String) -> int:
	if not is_instance_valid(LauncherSettings):
		return 0
	var own := str(LauncherSettings.get_offline_difficulty(game))
	if own.begins_with(NEW_LADDER_PREFIX):
		return clampi(int(own.substr(NEW_LADDER_PREFIX.length())), 1, MAX_LEVEL)
	return 0


## Level the player picked in the setup overlay ("nlN"), or 0 when the new ladder is not active.
static func level_from_difficulty(game: String) -> int:
	return active_level(game)


static func beaten_count(game: String) -> int:
	return beaten(game).size()


static func total_cells(game: String) -> int:
	return group_count(current(game)) if game != "" else 0


static func group_count(level: int) -> int:
	return int(LEVEL_COUNTS[clampi(level, 1, MAX_LEVEL) - 1])


## The level PLAYED, which is the save's level and not merely the entry that was picked:
## set_offline_setup writes the picked level into the save, and apply_result raises it, so a win
## advances the ladder instead of being pinned to the entry the player chose. The strip reads this,
## so the number under the title is the level the duel is actually fought at.
static func current(game: String) -> int:
	if game == "" or not SaveData.data.has("stats"):
		return 1
	var stats: Dictionary = SaveData.data.get("stats", {}).get(game, {})
	return clampi(int(stats.get("new_level", 1)), 1, MAX_LEVEL)


## [{key, index, path}] for the level, straight from the registry (no pool juggling: the ladder
## owns its decks, so a level never repeats one).
## Eight decks per duelist, one per level, same shape as the original ladder.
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
	if game == "" or not SaveData.data.has("stats"):
		return []
	var stats: Dictionary = SaveData.data.get("stats", {}).get(game, {})
	var raw: Variant = stats.get("new_progress", {})
	if not (raw is Dictionary):
		return []
	var p: Dictionary = raw
	if int(p.get("level", 0)) != current(game):
		return []
	var valid := {}
	for group: Dictionary in groups_for(game, current(game)):
		valid[str(group["key"])] = true
	var out: Array = []
	for key: Variant in p.get("beaten", []):
		if valid.has(str(key)):
			out.append(str(key))
	return out


static func next_group(game: String) -> Dictionary:
	var done := beaten(game)
	for group: Dictionary in groups_for(game, current(game)):
		if not done.has(str(group["key"])):
			return group
	return {}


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


## Win (1) or loss (0) in a group of the new ladder: the level rises only when every group of
## the level is beaten, exactly like the original ladder.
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
	var stats: Dictionary = SaveData.data.get("stats", {}).get(game, {})
	if done.size() >= group_count(level):
		stats["new_level"] = mini(level + 1, MAX_LEVEL)
		stats["new_progress"] = {"level": int(stats["new_level"]), "beaten": []}
		# The setup screen shows the difficulty entry the player picked; keep it on the level now
		# being played, or the label would keep naming a level the ladder has already left.
		_sync_difficulty(game, int(stats["new_level"]))
	else:
		stats["new_progress"] = {"level": level, "beaten": done}
	var all: Dictionary = SaveData.data.get("stats", {})
	all[game] = stats
	SaveData.data["stats"] = all


## Keeps the saved difficulty entry naming the level the ladder is actually on.
static func _sync_difficulty(game: String, level: int) -> void:
	if not is_instance_valid(LauncherSettings):
		return
	LauncherSettings.offline_difficulty[game] = NEW_LADDER_PREFIX + str(level)
	LauncherSettings.save_preferences()
