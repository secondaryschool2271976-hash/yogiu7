extends Node
## Dev tool (tests/ is excluded from builds): every ready-made rival preset must name a deck this build
## can actually load, and that deck must be a legal 40-card list. One line per preset with the size it
## resolved to and the strongest ATK in it, so a swap can be read off a terminal instead of a phone.
##
##   godot --headless --path game res://tests/preset_decks_probe.tscn -- --data=<data dir>
##
## A preset that names a ladder deck resolves through NewLadder.deck_dict; a preset that names a file in
## the data pack resolves through Assets. Both are the paths the duel itself uses.

const RivalDeckChoice := preload("res://scenes/duel/rival_deck_choice.gd")


func _ready() -> void:
	var total := 0
	var failed := 0
	var empty_legacy := 0
	for game: String in ["yugi", "kaiba", "joey"]:
		for raw: Variant in RivalDeckChoice.PRESET_DECKS.get(game, []):
			var e: Dictionary = raw
			var path := str(e.get("path", ""))
			var tier := str(e.get("tier", ""))
			var rival := bool(e.get("rival", true))
			var deck: Dictionary = RivalDeckChoice.preset_deck(path)
			var main: Array = deck.get("main", [])
			# A data-pack file that is not on this box (no data dir) is reported, not failed: the ladder
			# presets are the ones this change is about, and they need no pack at all.
			if main.is_empty() and not RivalDeckChoice.is_preset_path(path):
				empty_legacy += 1
				print("PRESET %-5s %-6s %-6s %-34s NO PACK FILE" % [game, tier, "rival" if rival else "starter", path])
				continue
			total += 1
			var max_atk := 0
			var bodies := 0
			for id: Variant in main:
				var card: Dictionary = CardDB.by_id(int(id))
				var atk := int(card.get("atk", 0))
				max_atk = maxi(max_atk, atk)
				if atk >= 2500:
					bodies += 1
			var ok := main.size() == 40
			if not ok:
				failed += 1
			print("PRESET %-5s %-6s %-6s %-34s n=%2d max_atk=%4d bodies2500=%2d %s" % [
				game, tier, "rival" if rival else "starter", path, main.size(), max_atk, bodies,
				"OK" if ok else "!! NOT 40"])
	# THE TWO INTEGRATION POINTS THIS SWAP TOUCHES, asked directly rather than assumed.
	for game: String in ["yugi", "kaiba", "joey"]:
		for tier: String in ["easy", "normal", "hard", "expert"]:
			var picked: String = RivalDeckChoice.pick_by_difficulty(game, tier, func() -> int: return 0)
			var n: int = (RivalDeckChoice.preset_deck(picked).get("main", []) as Array).size()
			var ok := RivalDeckChoice.is_preset_path(picked) and n == 40
			if not ok:
				failed += 1
			print("TIER PICK %-5s %-6s -> %-34s n=%2d %s" % [game, tier, picked, n, "OK" if ok else "!! BROKEN"])
	# Every script this swap edits must still parse; load() is the parse.
	for path: String in ["res://scenes/duel/normal_duel.gd", "res://scenes/card_effect_test/card_effect_test.gd",
			"res://scenes/launcher/reward_modals.gd", "res://scenes/title/duel_level_strip.gd"]:
		var script: Variant = load(path)
		if script == null:
			failed += 1
		print("PARSE %-46s %s" % [path, "ok" if script != null else "!! FAILED"])
	# NO LADDER CREDIT FROM A PRESET. Both ladders key the credit on the deck path, so a preset path must
	# match no cell of either. Asked here rather than argued from the call site.
	for game: String in ["yugi", "kaiba", "joey"]:
		var p := "preset:newladder:%s:8:1" % game
		var new_cell: Dictionary = NewLadder.cell_for(game, 8, p)
		var old_cell: Dictionary = DuelLevel.cell_for(game, 1, p)
		var credits: bool = NewLadder.is_new_path(p) or not new_cell.is_empty() or not old_cell.is_empty()
		if credits:
			failed += 1
		print("NO CREDIT %-5s %-34s new_cell=%s old_cell=%s bare_newladder=%s %s" % [
			game, p, "yes" if not new_cell.is_empty() else "no", "yes" if not old_cell.is_empty() else "no",
			str(NewLadder.is_new_path(p)), "!! CREDITS A STAGE" if credits else "OK"])
	print("PRESET PROBE decks=%d failed=%d legacy_without_pack=%d" % [total, failed, empty_legacy])
	get_tree().quit(0 if failed == 0 else 1)
