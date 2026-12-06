extends Node
## Dev probe: what deck does a duel actually load for the CPU? Prints, per character and per
## ladder setting, the path choose_rival_deck returns, the path the ladder's group names, and the
## card ids of the deck that would be loaded.
##   godot --headless --path game res://tests/route_probe.tscn -- --data=... --storage=...

func _ready() -> void:
	print("== ROUTE PROBE")
	for game: String in ["yugi", "kaiba", "joey"]:
		for diff: String in ["auto", "nl8"]:
			LauncherSettings.set_offline_setup(game, diff, "", "")
			var chosen := Game.choose_rival_deck(game)
			var ladder_path := ""
			var ladder_deck := {}
			if diff.begins_with("nl"):
				var groups := NewLadder.groups_for(game, int(diff.substr(2)))
				if not groups.is_empty():
					ladder_path = str(groups[0]["path"])
					ladder_deck = NewLadder.deck_dict(ladder_path)
			else:
				var level := DuelLevel.current(game)
				var groups := DuelLevel.groups_for(game, level)
				if not groups.is_empty():
					ladder_path = str(groups[0]["deck"])
			var loaded: Variant = null
			if NewLadder.is_new_path(chosen):
				loaded = NewLadder.deck_dict(chosen)
			elif chosen != "" and Assets.exists(chosen):
				loaded = Assets.read_json(chosen)
			var ids: Array = []
			if loaded is Dictionary:
				ids = (loaded.get("main", []) as Array).duplicate()
				ids.sort()
			print("ROUTE %s diff=%s active=%s chosen=%s ladder=%s same=%s size=%d ids_head=%s"
					% [game, diff, str(NewLadder.is_active(game)), chosen, ladder_path,
					   str(chosen == ladder_path), ids.size(), str(ids.slice(0, 12))])
			if diff.begins_with("nl") and ladder_deck is Dictionary:
				var want: Array = (ladder_deck.get("main", []) as Array).duplicate()
				want.sort()
				print("ROUTE %s diff=%s ladder_ids_head=%s match=%s"
						% [game, diff, str(want.slice(0, 12)), str(ids == want)])
	LauncherSettings.set_offline_setup("yugi", "auto", "", "")
	LauncherSettings.set_offline_setup("kaiba", "auto", "", "")
	LauncherSettings.set_offline_setup("joey", "auto", "", "")
	print("== ROUTE PROBE done")
	get_tree().quit(0)
