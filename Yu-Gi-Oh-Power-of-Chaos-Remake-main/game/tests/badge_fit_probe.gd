extends Node
## Dev tool: does every string the level badge can print fit the free band on the duel board?
##
## Instantiates the real badge (duel_level_badge.gd), asks it for its own width and position, and
## fails loudly with the string and the two numbers when it does not fit. It reads the badge, not a
## copy of the badge's constants: a probe that rebuilds the thing is always one commit behind.

const BAND_LEFT := 180.0
const BAND_RIGHT := 286.0

var _fails := 0


func _ready() -> void:
	Assets.lang = "a"
	for lang in ["a", "e"]:
		Assets.lang = lang
		for case in _cases():
			_measure(str(case["tag"]), str(case["game"]), str(case["prog"]), str(case["rival"]),
					int(case["level"]), int(case["beaten"]))
	print("BADGE_FIT fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)


func _cases() -> Array:
	return [
		{"tag": "orig level alone", "game": "yugi", "prog": "orig", "rival": "", "level": 3, "beaten": 0},
		{"tag": "new 0 of 4", "game": "yugi", "prog": "new", "rival": "", "level": 1, "beaten": 0},
		{"tag": "new 3 of 5", "game": "kaiba", "prog": "new", "rival": "", "level": 2, "beaten": 3},
		{"tag": "new 6 of 6 at the cap", "game": "joey", "prog": "new", "rival": "", "level": 8, "beaten": 6},
		{"tag": "chosen deck", "game": "yugi", "prog": "orig", "rival": "yugi/file/cpu04.json", "level": 3, "beaten": 0},
	]


func _measure(tag: String, game: String, prog: String, rival: String, level: int, beaten: int) -> void:
	LauncherSettings.set_offline_setup(game, prog, rival, "")
	if not SaveData.data.has("stats"):
		SaveData.data["stats"] = {}
	var st: Dictionary = SaveData.data["stats"].get(game, {})
	st["level"] = level
	st["progress"] = {"level": level, "beaten": []}
	st[NewLadder.SAVE_KEY] = {"level": level, "beaten": []}
	SaveData.data["stats"][game] = st
	for i in beaten:
		var groups: Array = NewLadder.groups_for(game, level)
		if i < groups.size():
			NewLadder.apply_result(game, 1, str(groups[i]["path"]))
	var badge: Node2D = load("res://scenes/duel/duel_level_badge.gd").new()
	badge.set("game", game)
	badge.call("setup_on_duel", game, Vector2(196, 540))
	add_child(badge)
	var label := str(badge.call("text"))
	var box := float(badge.call("badge_width"))
	var x := badge.position.x
	var right := x + box
	var ok := x >= BAND_LEFT and right <= BAND_RIGHT
	if not ok:
		_fails += 1
	print("%s [%s] lang=%s text=[%s] box=%.1f x=%.1f right=%.1f band=%.0f..%.0f"
			% ["OK  " if ok else "FAIL", tag, Assets.lang, label, box, x, right, BAND_LEFT, BAND_RIGHT])
	badge.queue_free()
	LauncherSettings.set_offline_setup(game, "orig", "", "")
