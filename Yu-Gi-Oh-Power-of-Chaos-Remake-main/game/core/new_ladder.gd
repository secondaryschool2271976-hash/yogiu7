class_name NewLadder
extends RefCounted
## The new progression: a second ladder that plays the new cards (internal_id >= 2500), separate
## from the original DuelLevel so nothing about that one changes.
##
## The setup screen offers two entries, تدرج أصلي and تدرج جديد, and the only difference between
## them is which cards the decks are built from. Both walk levels 1..8 and both rise by play.
##
## FOUR STAGES A LEVEL. A level is four stages, numbered 0..3 and read to the player as "1 of 4"
## through "4 of 4". Stage 1 is open from the start of a level, each further stage opens when the
## one before it is cleared, and the next level opens when all four of this one are cleared. A
## finished level keeps all four stages open, so a cleared level can be replayed stage by stage.
##
## The decks are data: assets/decks/new_ladder.json holds 32 decks per duelist, four per level,
## keyed "newladder:<game>:<level>:<index>". One stage is one deck and one match. Every stage is one
## archetype with one boss, and the label names both.
##
## Saved under its own key, and the old one is never read:
##   stats.<game>.new_ladder = {"level": N, "stages": {"1": ["NL1G0", ...], ...}}
## The shape before this one was {"level": N, "beaten": ["NL1G0", ...]}, where the list belonged to
## the level in "level" and was emptied whenever the level rose. _migrate() reads it once.

const REGISTRY := "res://assets/decks/new_ladder.json"
const MAX_LEVEL := 8
## Four stages in every level: stage 4 of level 8 is the last match of the ladder.
const STAGES := 4
const LEVEL_COUNTS := [STAGES, STAGES, STAGES, STAGES, STAGES, STAGES, STAGES, STAGES]
## The counts the previous shape used, needed to read an old save honestly (see _migrate).
const LEGACY_COUNTS := [4, 5, 6, 4, 5, 6, 4, 6]
const PATH_PREFIX := "newladder:"
## Same spelling as LauncherSettings.PROGRESSION_NEW.
const PROGRESSION_NEW := "new"
const SAVE_KEY := "new_ladder"

static var _registry := {}
## The stage the player picked on the levels screen, waiting for the duel to start.
static var _picked := {}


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
	var st := _migrate(game)
	return clampi(int(st.get("level", 1)), 1, MAX_LEVEL)


static func group_count(_level: int) -> int:
	return STAGES


static func total_cells(_game: String) -> int:
	return STAGES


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


## The stages of one level the player has cleared, in the order they sit in the registry. Keys that
## are no longer in the table (an older deck list) are dropped rather than counted.
static func cleared(game: String, level: int) -> Array:
	var st := _migrate(game)
	var stages: Dictionary = st.get("stages", {}) if st.get("stages", {}) is Dictionary else {}
	var valid := {}
	for group: Dictionary in groups_for(game, level):
		valid[str(group["key"])] = true
	var out: Array = []
	for key: Variant in stages.get(str(level), []):
		if valid.has(str(key)):
			out.append(str(key))
	return out


static func cleared_count(game: String, level: int) -> int:
	return cleared(game, level).size()


static func is_cleared(game: String, level: int, index: int) -> bool:
	var groups := groups_for(game, level)
	if index < 0 or index >= groups.size():
		return false
	return cleared(game, level).has(str(groups[index]["key"]))


## A level is open once every stage of the one before it is cleared. Level 1 is always open.
static func is_level_open(game: String, level: int) -> bool:
	if level <= 1:
		return true
	if level > MAX_LEVEL:
		return false
	var prev := level - 1
	return cleared_count(game, prev) >= groups_for(game, prev).size()


static func is_level_complete(game: String, level: int) -> bool:
	return cleared_count(game, level) >= groups_for(game, level).size()


## Stage 1 is open with its level, and each stage after it needs the one before it cleared.
static func is_stage_open(game: String, level: int, index: int) -> bool:
	if not is_level_open(game, level):
		return false
	if index <= 0:
		return index == 0
	return is_cleared(game, level, index - 1)


## The stage the player would play next in a level: the first one still cleared, else the first.
static func next_open_index(game: String, level: int) -> int:
	var groups := groups_for(game, level)
	for i in groups.size():
		if not is_cleared(game, level, i):
			return i
	return 0


## Remember the stage the player picked on the levels screen. The duel reads it through
## next_group(), so a replay plays the deck that was picked, not the first uncleared one.
static func pick(game: String, level: int, index: int) -> bool:
	if not is_stage_open(game, level, index):
		return false
	var groups := groups_for(game, level)
	if index < 0 or index >= groups.size():
		return false
	_picked[game] = str(groups[index]["path"])
	return true


static func picked(game: String) -> String:
	return str(_picked.get(game, ""))


static func clear_pick(game: String) -> void:
	_picked.erase(game)


static func beaten(game: String) -> Array:
	return cleared(game, current(game))


static func beaten_count(game: String) -> int:
	return cleared_count(game, current(game))


## First stage of the level still uncleared, the picked stage first. When the level is fully cleared
## it hands out the level's first stage again, so a duel is always playable.
static func next_group(game: String) -> Dictionary:
	var chosen := picked(game)
	if chosen != "":
		# a stage picked on the levels screen wins over "the next uncleared one", including a stage
		# of an old, already cleared level: that is what replaying an old level is
		var level := level_of(game, chosen)
		var group := cell_for(game, level, chosen)
		if not group.is_empty():
			return group
	var groups := groups_for(game, current(game))
	for group: Dictionary in groups:
		if not is_cleared(game, current(game), int(group["index"])):
			return group
	return groups[0] if groups.size() > 0 else {}


static func cell_for(game: String, level: int, deck_path: String) -> Dictionary:
	for group: Dictionary in groups_for(game, level):
		if str(group["path"]) == deck_path:
			return group
	return {}


## The level a deck path belongs to, 0 when it belongs to none.
static func level_of(game: String, deck_path: String) -> int:
	for level in range(1, MAX_LEVEL + 1):
		if not cell_for(game, level, deck_path).is_empty():
			return level
	return 0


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


## A win in a stage of the new progression marks that stage, in the level the stage belongs to, and
## the level only rises when all four of its stages are cleared. A replay of a cleared stage changes
## nothing. Clearing an old level again never moves the ladder backwards.
static func apply_result(game: String, result: int, deck_path: String) -> void:
	if game == "" or not SaveData.data.has("stats"):
		return
	var level := level_of(game, deck_path)
	if level == 0:
		return
	var group := cell_for(game, level, deck_path)
	if group.is_empty():
		return
	var st := _migrate(game)
	var stages: Dictionary = st.get("stages", {})
	var done: Array = stages.get(str(level), [])
	if result == 1 and not done.has(str(group["key"])):
		done.append(str(group["key"]))
	stages[str(level)] = done
	st["stages"] = stages
	var cur := clampi(int(st.get("level", 1)), 1, MAX_LEVEL)
	if cur == level and done.size() >= groups_for(game, level).size() and level < MAX_LEVEL:
		st["level"] = level + 1
		_picked.erase(game)
	st["level"] = clampi(int(st.get("level", cur)), 1, MAX_LEVEL)
	_write_state(game, st)
	if str(_picked.get(game, "")) == deck_path:
		_picked.erase(game)


## Reads an old save once and writes the new shape. What a save earned is kept and what it did not
## clear is not granted:
##   - every level below "level" was cleared in full, so all four of its stages are cleared here;
##   - the level the player is on keeps no stage: its old list indexed decks that no longer exist,
##     so counting them would open stages (and, through them, the next level) he never played;
##   - a level that was finished completely (its whole old list beaten, which is what a finished
##     level 8 looks like) is carried over as four cleared stages.
## Nothing here moves "level": the ladder he reached is the ladder he keeps.
static func _migrate(game: String) -> Dictionary:
	var st := _state(game)
	if st.has("stages"):
		return st
	var level := clampi(int(st.get("level", 1)), 1, MAX_LEVEL)
	var old_done := 0
	for key: Variant in st.get("beaten", []):
		if str(key).begins_with("NL%dG" % level):
			old_done += 1
	var out := {"level": level, "stages": {}}
	for l in range(1, MAX_LEVEL + 1):
		var keys: Array = []
		if l < level:
			keys = _all_keys(game, l)
		elif l == level:
			var want := int(LEGACY_COUNTS[clampi(l, 1, MAX_LEVEL) - 1])
			if old_done > 0 and old_done >= want:
				keys = _all_keys(game, l)
		if not keys.is_empty():
			out["stages"][str(l)] = keys
	_write_state(game, out)
	return out


static func _all_keys(game: String, level: int) -> Array:
	var out: Array = []
	for group: Dictionary in groups_for(game, level):
		out.append(str(group["key"]))
	return out
