extends Node

## Offline player deck source test. Runs headless:
##   godot --headless --path . res://tests/offline_deck_test.tscn
## Checks normal_duel.resolve_offline_player_deck without touching the user's saved deck.

var failures := 0


func _check(name: String, ok: bool, detail: String) -> void:
	print(("PASS " if ok else "FAIL ") + name + ("   [" + detail + "]" if detail != "" else ""))
	if not ok:
		failures += 1


func _deck(marker: int, size: int = 40) -> Dictionary:
	var main: Array = []
	for _i in size - 1:
		main.append(2521)
	main.append(marker)
	return {"main": main, "side": [], "fusion": []}


func _has(deck: Dictionary, card: int) -> bool:
	for c in deck.get("main", PackedInt32Array()):
		if int(c) == card:
			return true
	return false


func _ready() -> void:
	var nd: Script = load("res://scenes/duel/normal_duel.gd")

	# 1. Editor deck only: the duel must use the deck built in the deck editor.
	var s1: Dictionary = nd.resolve_offline_player_deck(_deck(1411))
	_check("editor deck used when nothing else is saved", s1["kind"] == "active" and _has(s1["deck"], 1411), str(s1["kind"]))

	# 2. A stale saved player preset must not beat the editor deck (the tester's bug).
	#    resolve_offline_player_deck no longer takes a preset at all; the caller must not read one.
	var src: String = FileAccess.get_file_as_string("res://scenes/duel/normal_duel.gd")
	_check("normal_duel no longer reads a saved player preset",
			not src.contains("get_offline_player_deck") and not src.contains("preset_player"), "get_offline_player_deck refs")

	# 2b. The setup modal (option removed) still parses.
	var modal: Script = load("res://scenes/title/offline_setup_modal.gd")
	_check("offline setup modal parses without the player option", modal != null, "")

	# 3. Editor deck outside 40..80 must say so instead of silently using the starter deck.
	var s3: Dictionary = nd.resolve_offline_player_deck(_deck(1411, 39))
	_check("editor deck outside 40..80 reports an error", str(s3["error"]) != "", str(s3["error"]))

	print("== offline deck: %d failed" % failures)
	get_tree().quit(1 if failures > 0 else 0)
