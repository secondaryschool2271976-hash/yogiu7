extends Node
## Dev tool: the save shape before four-stages-per-level becomes the shape after it, and nothing a
## player cleared is lost or granted.  godot --headless --path game res://tests/levels_migrate_test.tscn

var _fails := 0


func _check(ok: bool, line: String) -> void:
	print(("OK   " if ok else "FAIL ") + line)
	if not ok:
		_fails += 1


func _save(level: int, beaten: Array) -> void:
	SaveData.data["stats"] = {"yugi": {"new_ladder": {"level": level, "beaten": beaten}}}


func _line() -> String:
	var out := ""
	for l in range(1, 9):
		out += "L%d=%d/4%s " % [l, NewLadder.cleared_count("yugi", l),
				"" if NewLadder.is_level_open("yugi", l) else "x"]
	return out


func _ready() -> void:
	# old save: level 3, two of the old six decks of level 3 beaten
	_save(3, ["NL3G0", "NL3G1"])
	print("OLD level3 2of6 -> level=%d %s" % [NewLadder.current("yugi"), _line()])
	_check(NewLadder.current("yugi") == 3, "keeps the level he reached")
	_check(NewLadder.cleared_count("yugi", 1) == 4 and NewLadder.cleared_count("yugi", 2) == 4,
			"levels he finished stay finished")
	_check(NewLadder.cleared_count("yugi", 3) == 0, "the level he is on starts at 0/4, not granted")
	_check(NewLadder.is_level_open("yugi", 3) and not NewLadder.is_level_open("yugi", 4),
			"level 3 open, level 4 still locked")

	# old save at level 8 with the whole level beaten: a finished ladder stays finished
	_save(8, ["NL8G0", "NL8G1", "NL8G2", "NL8G3", "NL8G4", "NL8G5"])
	print("OLD level8 6of6 -> level=%d %s" % [NewLadder.current("yugi"), _line()])
	_check(NewLadder.is_level_complete("yugi", 8), "a fully cleared level 8 stays cleared")

	# an untouched old save at level 1 with nothing beaten
	_save(1, [])
	print("OLD level1 none -> level=%d %s" % [NewLadder.current("yugi"), _line()])
	_check(NewLadder.current("yugi") == 1 and NewLadder.cleared_count("yugi", 1) == 0,
			"a fresh save stays fresh")

	# the new shape is read as written and never re-migrated
	SaveData.data["stats"] = {"yugi": {"new_ladder": {"level": 2, "stages": {"1": ["NL1G0", "NL1G1"]}}}}
	_check(NewLadder.cleared_count("yugi", 1) == 2, "new shape read as written")
	_check(NewLadder.is_stage_open("yugi", 1, 2) and not NewLadder.is_stage_open("yugi", 1, 3),
			"stage 3 open, stage 4 locked")

	print("MIGRATE done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
