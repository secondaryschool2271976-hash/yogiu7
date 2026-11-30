extends SceneTree
## Offline assistant search checks: direct names, synonyms, vague effect phrases, and image data.

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


func _names(cards: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for card: Dictionary in cards:
		var names: Dictionary = card.get("names", {})
		out.append(str(names.get("eng", names.get("spa", names.get("ara", "")))).to_lower())
	return out


func _has(cards: Array[Dictionary], needle: String) -> bool:
	for name: String in _names(cards):
		if name.contains(needle):
			return true
	return false


func _run() -> void:
	var card_db: Node = root.get_node_or_null("/root/CardDB")
	_check("card database autoload is available", card_db != null)
	var engine_script: GDScript = load("res://core/card_search_engine.gd")
	_check("search engine loads", engine_script != null)
	if engine_script == null or card_db == null:
		print("card search engine: 1 fallo")
		quit(1)
		return
	_check("card database is available offline", card_db.cards.size() > 100, "cards=%d" % card_db.cards.size())

	var steals: Array[Dictionary] = engine_script.search("a card that steals the opponent's cards", 12)
	_check("vague steal/control query finds control cards", _has(steals, "change of heart") or _has(steals, "brain control") or _has(steals, "snatch steal"), str(_names(steals)))
	_check("vague steal/control query returns multiple cards", steals.size() >= 3, "count=%d" % steals.size())

	var draws: Array[Dictionary] = engine_script.search("draw two cards", 8)
	_check("synonym query finds draw cards", _has(draws, "pot of greed") or _has(draws, "graceful charity"), str(_names(draws)))

	var direct: Array[Dictionary] = engine_script.search("dark magician", 8)
	_check("direct card-name query still works", _has(direct, "dark magician"), str(_names(direct)))

	var textures_ok := true
	for card: Dictionary in steals.slice(0, 3):
		if card_db.card_texture(int(card.get("internal_id", -1)), true, true) == null:
			textures_ok = false
	_check("results have card image textures", textures_ok)

	var ui_script: GDScript = load("res://scenes/title/card_search_assistant.gd")
	_check("assistant UI loads", ui_script != null)
	if ui_script != null:
		var assistant: Control = ui_script.new()
		assistant.call("setup", "yugi")
		root.add_child(assistant)
		assistant.call("open")
		assistant._query.text = "a card that steals the opponent's cards"
		assistant._run_search()
		await process_frame
		_check("assistant UI opens", assistant.visible)
		_check("assistant UI shows image result cells", assistant._grid.get_child_count() >= 3, "cells=%d" % assistant._grid.get_child_count())
		var first: Node = assistant._grid.get_child(0)
		_check("assistant result includes card image node", first != null and first.get_child_count() >= 2 and first.get_child(0) is TextureRect)
		assistant.queue_free()

	if _fail == 0:
		print("card search engine: ok")
	quit(_fail)
