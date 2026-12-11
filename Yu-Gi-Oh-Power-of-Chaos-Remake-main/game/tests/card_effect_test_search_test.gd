extends SceneTree
## Card-testing screen checks: full card coverage, language-aware name search
## (Arabic translation pack + English fallback), Arabic-Indic digit ids, and
## build-version visibility (title label pinned above the art, launcher footer).
##
## Needs card data: run with `-- --data=<dir>` pointing at a data folder with
## common/db/cards.json, like the other engine tests.

var _fail := 0


func _init() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	print("%s %s%s" % ["ok  " if ok else "FAIL", name, "" if ok else " -> " + detail])
	if not ok:
		_fail += 1


func _ids(screen: Control) -> Array:
	var out: Array = []
	for row: Node in screen._list_box.get_children():
		out.append(int(row.get_meta("id", -1)))
	return out


func _status_total(screen: Control) -> int:
	var re := RegEx.create_from_string("(\\d+)")
	var m := re.search(str(screen._status.text))
	return int(m.get_string(1)) if m != null else -1


func _row_label(screen: Control, id: int) -> String:
	for row: Node in screen._list_box.get_children():
		if int(row.get_meta("id", -1)) == id:
			var btn := row.get_child(0) as Button
			return str(btn.text) if btn != null else ""
	return ""


func _run() -> void:
	await process_frame
	var card_db: Node = root.get_node_or_null("/root/CardDB")
	_check("card database autoload is available", card_db != null)
	if card_db == null:
		print("card effect test search: 1 fallo")
		quit(1)
		return
	var assets: Node = root.get_node("/root/Assets")
	var translations: Node = root.get_node("/root/CardTranslations")
	var total_cards: int = card_db.cards.size()
	_check("card database is available", total_cards > 1400, "cards=%d" % total_cards)
	var blue: Dictionary = card_db.by_id(0)
	_check("fixture has Blue-Eyes as card 0", str((blue.get("names", {}) as Dictionary).get("eng", "")) == "Blue-Eyes White Dragon")

	# --- Arabic UI ---
	assets.lang = "a"
	var scr: Control = load("res://scenes/card_effect_test/card_effect_test.tscn").instantiate()
	root.add_child(scr)
	await process_frame
	_check("search index covers every card", scr._index.size() == total_cards, "%d/%d" % [scr._index.size(), total_cards])
	scr._refresh("")
	_check("unfiltered list totals every card", _status_total(scr) == total_cards, str(scr._status.text))
	scr._refresh("التنين الأبيض")
	_check("arabic UI: arabic name finds the card", 0 in _ids(scr), str(scr._status.text))
	_check("arabic UI: row shows the arabic name", _row_label(scr, 0).contains("التنين"), _row_label(scr, 0))
	scr._refresh("blue-eyes")
	_check("arabic UI: english name still finds the card", 0 in _ids(scr), str(scr._status.text))
	scr._refresh("test dragon alpha")
	_check("arabic UI: card without arabic name found by english name", 4 in _ids(scr), str(scr._status.text))
	scr._refresh("٢٥٠٠")
	_check("arabic UI: arabic-indic digits find the card id", 2500 in _ids(scr), str(scr._status.text))
	var dark: Dictionary = {}
	for c: Dictionary in card_db.cards:
		if str((c.get("names", {}) as Dictionary).get("eng", "")) == "Dark Magician":
			dark = c
			break
	if not dark.is_empty():
		var ar_name: String = translations.text(dark, "names", "ara")
		_check("translation pack gives Dark Magician an arabic name", ar_name != "", ar_name)
		scr._refresh(ar_name)
		_check("arabic UI: translated arabic name finds Dark Magician", int(dark.get("internal_id", -1)) in _ids(scr), "%s -> %s" % [ar_name, scr._status.text])
	scr.queue_free()

	# --- English UI ---
	assets.lang = "e"
	var scr2: Control = load("res://scenes/card_effect_test/card_effect_test.tscn").instantiate()
	root.add_child(scr2)
	await process_frame
	scr2._refresh("blue-eyes")
	_check("english UI: english name finds the card", 0 in _ids(scr2), str(scr2._status.text))
	_check("english UI: row shows the english name", _row_label(scr2, 0).contains("Blue-Eyes"), _row_label(scr2, 0))
	scr2._refresh("التنين الأبيض")
	_check("english UI: arabic name still matches (fallback)", 0 in _ids(scr2), str(scr2._status.text))
	scr2.queue_free()

	# --- Version visibility ---
	var lbl := BuildInfo.make_label()
	_check("version label has text and renders above the scene art", lbl.text.strip_edges() != "" and lbl.z_index == 4096, "text=%s z=%d" % [lbl.text, lbl.z_index])
	lbl.queue_free()
	var footer: Control = load("res://scenes/launcher/release_footer.gd").new()
	root.add_child(footer)
	await process_frame
	await process_frame
	_check("launcher footer shows the build version", footer._version.visible and footer._version.text.strip_edges() != "", str(footer._version.text))
	footer.queue_free()

	if _fail == 0:
		print("card effect test search: ok")
	quit(_fail)
