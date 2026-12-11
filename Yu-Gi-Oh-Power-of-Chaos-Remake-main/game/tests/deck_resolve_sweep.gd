extends SceneTree
## Dev tool: every deck in the ladder through the product's own deck validator
## (core/deck_code.gd unresolved_ids), against the real card table, in one headless run.
##
## This is NOT tests/new_ladder_validate.tscn: that one validates the ladder's shape and counts its
## own PICK failures, and says nothing per deck. This one answers one question: how many decks in
## assets/decks/new_ladder.json does the installed pack fail to resolve, and which.
##
##   godot --headless --path game --script res://tests/deck_resolve_sweep.gd -- --data=/tmp/data
##
## Prints one UNRESOLVED line per bad deck (path, card count, whether it names card 0, the ids that
## did not resolve) and a trailer:
##   RESOLVE_SWEEP decks=120 with_id0=1 unresolved_decks=0
##   INDEX_OF_0=<row for card id 0> NOT_FOUND_const=<sentinel> index_of_exact_0=<row> index_of_exact_9999=-1

func _init() -> void:
	_run.call_deferred()


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _deck_of(row: Dictionary) -> Dictionary:
	var main: Array = []
	for c: Variant in row.get("cards", []):
		main.append(int(c))
	var fusion: Array = []
	for c: Variant in row.get("fusion", []):
		fusion.append(int(c))
	return {"main": main, "fusion": fusion, "side": []}


func _run() -> void:
	var data_dir := _arg("data", "/tmp/data")
	var t = load("res://duel/core/card_tables.gd").new()
	if not t.load_from(data_dir):
		print("TABLES_FAIL dir=%s" % data_dir)
		quit(1)
		return
	var code = load("res://core/deck_code.gd")
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/decks/new_ladder.json"))
	var reg: Dictionary = parsed
	var total := 0
	var bad_decks := 0
	var id0_decks := 0
	for ladder: String in ["characters", "original"]:
		var games: Dictionary = reg.get(ladder, {})
		for game: String in games.keys():
			var rows: Array = []
			var node: Variant = games[game]
			if node is Dictionary:
				var groups: Dictionary = node.get("groups", {})
				for lvl: String in groups.keys():
					for row: Variant in groups[lvl]:
						rows.append(row)
			elif node is Array:
				for row: Variant in node:
					rows.append(row)
			for row: Variant in rows:
				if not row is Dictionary:
					continue
				var deck := _deck_of(row)
				var bad: Array = code.unresolved_ids(deck, t)
				total += 1
				var has0: bool = (deck["main"] as Array).has(0)
				if has0:
					id0_decks += 1
				if not bad.is_empty():
					bad_decks += 1
					print("UNRESOLVED %s %s %s n=%d has0=%s bad=%s" % [ladder, game,
							str(row.get("path", row.get("key", "?"))), (deck["main"] as Array).size(),
							str(has0), code.describe(bad)])
	print("RESOLVE_SWEEP decks=%d with_id0=%d unresolved_decks=%d" % [total, id0_decks, bad_decks])
	var not_found := -1
	var exact0 := -2
	var exact_absent := -2
	if "NOT_FOUND" in t:
		not_found = int(t.NOT_FOUND)
	if t.has_method("index_of_exact"):
		exact0 = int(t.index_of_exact(0))
		exact_absent = int(t.index_of_exact(9999))
	print("INDEX_OF_0=%d NOT_FOUND_const=%d index_of_exact_0=%d index_of_exact_9999=%d" % [
			int(t.index_of(0)), not_found, exact0, exact_absent])
	quit(0)
