extends Node
## Dev probe: the decks a LIVE offline duel actually hands the engine.
##   godot --headless --path game res://tests/live_deck_probe.tscn -- --data=... --storage=...
## Starts Joey's real duel scene with the new ladder active, then prints _replay_decks - the array
## normal_duel.gd hands the engine at line 329 - for both sides, with card ids.

const GAME := "joey"
const DIFF := "nl8"


func _ready() -> void:
	_run.call_deferred()


func _ids(main: Variant) -> Array:
	var out: Array = []
	if main is PackedInt32Array:
		for v in main:
			out.append(int(v))
	elif main is Array:
		for v in main:
			out.append(int(v))
	out.sort()
	return out


func _run() -> void:
	await get_tree().process_frame
	LauncherSettings.set_offline_setup(GAME, DIFF, "", "")
	Game.current_game = GAME
	Game.duel_mode = 0
	Game.joey_demo = false
	Game.match_duel = 1
	Game.match_results = [0, 0, 0]
	Game.match_outcome = 0
	var chosen := Game.choose_rival_deck(GAME)
	Game.rival_deck = chosen
	var groups := NewLadder.groups_for(GAME, int(DIFF.substr(2)))
	var ladder_path := str(groups[0]["path"]) if not groups.is_empty() else ""
	var ladder_ids := _ids(NewLadder.deck_dict(ladder_path).get("main", []))
	print("LIVE setup game=%s diff=%s active=%s chosen=%s ladder=%s" % [GAME, DIFF, str(NewLadder.is_active(GAME)), chosen, ladder_path])
	if not SaveData.data.has("decks"):
		SaveData.data["decks"] = {}
	var ready: Dictionary = (load("res://scenes/deck_editor/ready_decks.gd") as GDScript).DECKS["aggressive"]
	if (SaveData.data["decks"].get(GAME, {}).get("main", []) as Array).size() < 40:
		SaveData.data["decks"][GAME] = {"main": (ready["main"] as Array).duplicate(), "side": [], "fusion": (ready["fusion"] as Array).duplicate()}
		print("LIVE seeded player deck from ReadyDecks.aggressive main=%d" % (ready["main"] as Array).size())
	var active: Dictionary = SaveData.data.get("decks", {}).get(GAME, {})
	print("LIVE player_deck_saved main=%d" % (active.get("main", []) as Array).size())
	var scene: Node = load("res://scenes/duel/joey_native_normal.gd").new(0)
	get_tree().root.add_child(scene)
	for i in 240:
		await get_tree().process_frame
	var decks: Variant = scene.get("_replay_decks")
	if not (decks is Array) or (decks as Array).size() < 2:
		print("LIVE FAIL no decks handed to the engine (replay_decks=%s)" % str(decks))
		get_tree().quit(1)
		return
	var rival_ids := _ids((decks as Array)[1].get("main", []))
	var player_ids := _ids((decks as Array)[0].get("main", []))
	print("LIVE rival size=%d ids=%s" % [rival_ids.size(), str(rival_ids.slice(0, 16))])
	print("LIVE ladder size=%d ids=%s" % [ladder_ids.size(), str(ladder_ids.slice(0, 16))])
	print("LIVE rival_matches_ladder=%s" % str(rival_ids == ladder_ids))
	print("LIVE player size=%d ids=%s" % [player_ids.size(), str(player_ids.slice(0, 16))])
	var sel: Dictionary = load("res://scenes/duel/normal_duel.gd").resolve_offline_player_deck(active)
	var sel_ids := _ids(sel.get("deck", {}).get("main", []))
	print("LIVE player_source=%s resolve_ids=%s match=%s" % [str(sel.get("kind", "")), str(sel_ids.slice(0, 16)), str(sel_ids == player_ids)])
	LauncherSettings.set_offline_setup(GAME, "auto", "", "")
	print("LIVE done")
	get_tree().quit(0 if rival_ids == ladder_ids else 1)
