extends SceneTree
## Build gate: every id in every deck must resolve back to itself through card_tables.
##
## duel.gd:_load_deck stores cards.index_of(id) with no validation (duel/core/duel.gd:200-215). An id that is not in
## the tables resolves to index 0 and the duel plays the wrong card, which is worse than a crash. This gate refuses to
## let a build out when any deck names such an id.
##
## Run: godot --headless --path <game> --script res://tests/deck_id_gate.gd -- --data=<PoC Data dir>
## Exit code 0 = every id resolves, 1 = at least one does not (or the tables/decks could not be read).

const GAMES := ["yugi", "kaiba", "joey"]
const DECK_PARTS := ["main", "fusion", "side"]

var _failures := 0
var _checked_parts := 0
var _checked_ids := 0
var _cards: CardTables


func _init() -> void:
	var data_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--data="):
			data_dir = arg.substr("--data=".length())
	if data_dir == "":
		printerr("GATE ERROR: falta --data=<PoC Data dir>")
		quit(1)
		return
	_cards = CardTables.new()
	if not _cards.load_from(data_dir):
		printerr("GATE ERROR: no se pudieron leer las tablas de cartas de %s" % data_dir)
		quit(1)
		return
	print("gate: tables loaded, ids=%d props=%d packs=%d extra=%d" % [
		_cards.ids.size(), _cards.props.size(), _cards.packs.size(), _cards.extra_id_to_index.size()])
	_check_extra_card_rows()
	_check_one_index_per_id()
	_check_ready_decks()
	_check_data_decks(data_dir)
	print("gate: %d deck parts, %d ids checked, %d failures" % [_checked_parts, _checked_ids, _failures])
	quit(1 if _failures > 0 else 0)


## Every row of assets/cards/extra_cards.json must resolve too: a row whose index or internal_id is wrong
## makes a card play as another one, and a deck naming it would pass the deck check by accident.
func _check_extra_card_rows() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cards/extra_cards.json"))
	if not (parsed is Dictionary) or not (parsed as Dictionary).get("cards") is Array:
		_fail("extra_cards.json", "no se pudo leer")
		return
	for raw: Variant in (parsed as Dictionary)["cards"]:
		if not raw is Dictionary:
			continue
		var row: Dictionary = raw
		var iid := int(row.get("internal_id", 0))
		var index := int(row.get("index", 0))
		_checked_ids += 1
		if _cards.extra_id_to_index.get(iid, -1) != index:
			_fail("extra_cards.json", "internal %d: la fila dice index %d, la tabla dice %d" % [iid, index, int(_cards.extra_id_to_index.get(iid, -1))])
			continue
		if _cards.id_of(index) != iid:
			_fail("extra_cards.json", "internal %d: index %d resuelve a %d" % [iid, index, _cards.id_of(index)])
	print("gate: extra_cards rows checked=%d" % (parsed as Dictionary)["cards"].size())


## One internal id, one index. Two rows for the same id is how 3400-3408 came to sit at both
## 1897-1905 and 1950-1958: the merge wrote both, the last write won, and index 1897 was a second home
## nothing resolved to while the engine re-expressed the card at 1950 mid-command. This gate asserts the
## file cannot do that again: every id names exactly one index, and that index resolves back to the id.
func _check_one_index_per_id() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cards/extra_cards.json"))
	if not (parsed is Dictionary) or not (parsed as Dictionary).get("cards") is Array:
		return
	var by_id := {}
	for raw: Variant in (parsed as Dictionary)["cards"]:
		if not raw is Dictionary:
			continue
		var row: Dictionary = raw
		var iid := int(row.get("internal_id", 0))
		var index := int(row.get("index", 0))
		if not by_id.has(iid):
			by_id[iid] = []
		(by_id[iid] as Array).append(index)
	var duplicated := 0
	for iid: int in by_id.keys():
		var indices: Array = by_id[iid]
		if indices.size() > 1:
			duplicated += 1
			indices.sort()
			_fail("one index per id", "internal %d carries %d indices %s" % [iid, indices.size(), str(indices)])
			continue
		var only := int(indices[0])
		if _cards.id_of(only) != iid:
			_fail("one index per id", "internal %d: index %d resolves to %d" % [iid, only, _cards.id_of(only)])
	print("gate: one index per id checked=%d ids duplicated=%d" % [by_id.size(), duplicated])


## The ready decks shipped in the game (scenes/deck_editor/ready_decks.gd).
func _check_ready_decks() -> void:
	var decks: Dictionary = ReadyDecks.DECKS
	for key: String in decks.keys():
		var deck: Dictionary = decks[key]
		for part in DECK_PARTS:
			var ids: Variant = deck.get(part, [])
			if ids is Array:
				_check_ids("ready:%s/%s" % [key, part], ids)


## Every deck json the data dir carries for a game (file/starter_deck.json, cpu*.json, rival_deck.json, ...).
func _check_data_decks(data_dir: String) -> void:
	for game in GAMES:
		var dir := data_dir.path_join(game).path_join("file")
		var names := DirAccess.get_files_at(dir)
		names.sort()
		for name in names:
			if not name.ends_with(".json"):
				continue
			var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(name)))
			if not (parsed is Dictionary) or not (parsed as Dictionary).has("main"):
				continue # layouts, not decks
			var deck: Dictionary = parsed
			var empty := true
			for part in DECK_PARTS:
				var ids: Variant = deck.get(part, [])
				if ids is Array and not (ids as Array).is_empty():
					empty = false
					_check_ids("%s/file/%s:%s" % [game, name, part], ids)
			if empty:
				_fail("data:%s/file/%s" % [game, name], "deck sin cartas")


func _check_ids(label: String, ids: Array) -> void:
	_checked_parts += 1
	for raw: Variant in ids:
		var id := int(raw)
		_checked_ids += 1
		var index := _cards.index_of(id)
		if index == 0xffff or index < 0 or index > CardTables.MAX_INDEX or index >= _cards.ids.size():
			_fail(label, "id %d -> index %d fuera de la tabla" % [id, index])
			continue
		var resolved := _cards.id_of(index)
		if resolved != (id & 0xffff):
			_fail(label, "id %d -> index %d -> id %d (no resuelve a si mismo)" % [id, index, resolved])


func _fail(label: String, message: String) -> void:
	_failures += 1
	printerr("GATE FAIL %s: %s" % [label, message])
