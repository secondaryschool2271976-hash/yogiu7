extends Node
## Cell del alcance del import: un dike importado desde el editor de un duelista tiene que quedar como
## dike activo de ESE duelista, no de los tres.
##
##   xvfb-run -a godot --path game res://tests/deck_import_scope_cell.tscn -- --data=/tmp/pack_data
## Sale con 1 si alguna comprobacion falla.

var shots := ""
var ed = null
var _fails := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.substr(8)
	get_window().size = Vector2i(1280, 605)
	Assets.set_language("a")
	Assets.lang = "a"
	_run.call_deferred()


func _wait(ms: int) -> void:
	var end := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])


func _ids(d: Dictionary) -> Array:
	var out := []
	for z: String in ["main", "fusion", "side"]:
		var zone := []
		for v: Variant in (d.get(z, []) as Array):
			zone.append(int(v))
		out.append(zone)
	return out


func _run() -> void:
	Game.open_deck_editor("yugi")
	await _wait(2200)
	ed = Game._screen
	var dir: String = ed.call("_decks_dir")
	DirAccess.make_dir_recursive_absolute(dir)
	var kaiba_before := _ids(SaveData.deck("kaiba"))
	var joey_before := _ids(SaveData.deck("joey"))
	var yugi_before := _ids(SaveData.deck("yugi"))
	print("A) antes: yugi=%s" % str(yugi_before))
	print("   antes: kaiba=%s" % str(kaiba_before))
	print("   antes: joey=%s" % str(joey_before))

	# Un dike jugable, distinto del activo de yugi: el mismo mazo con el principal al reves.
	var deck: Dictionary = SaveData.deck("yugi")
	var main_copy: Array = (deck.get("main", []) as Array).duplicate()
	main_copy.reverse()
	var test_deck := {"main": main_copy, "fusion": (deck.get("fusion", []) as Array).duplicate(), "side": []}
	Ydc.save(dir.path_join("ScopeTest.ydc"), test_deck, SaveData.deck_file_header(true))
	SaveData.data.get_or_add("user_imported_decks", {})["ScopeTest"] = true
	SaveData.save()
	print("B) dike a importar: main=%d cartas" % (test_deck["main"] as Array).size())

	# El camino real del panel: confirmar el import de una fila.
	ed.call("_import_many", PackedStringArray(["ScopeTest"]))
	await _wait(2500)

	var yugi_after := _ids(SaveData.deck("yugi"))
	var kaiba_after := _ids(SaveData.deck("kaiba"))
	var joey_after := _ids(SaveData.deck("joey"))
	print("C) despues: yugi=%s" % str(yugi_after))
	print("   despues: kaiba=%s" % str(kaiba_after))
	print("   despues: joey=%s" % str(joey_after))
	# El import limpia el dike (limites de copias), asi que se compara con lo que el editor tiene abierto.
	_check("el duelista en el que se importa recibe el dike",
			yugi_after != yugi_before and yugi_after == _ids(ed.get("_deck")), str(yugi_after))
	_check("kaiba conserva su dike activo", kaiba_after == kaiba_before, str(kaiba_after))
	_check("joey conserva su dike activo", joey_after == joey_before, str(joey_after))
	_check("el import no toca el dike activo de otra edicion",
			kaiba_after != _ids(test_deck) and joey_after != _ids(test_deck), "")

	DirAccess.remove_absolute(dir.path_join("ScopeTest.ydc"))
	SaveData.data.get_or_add("user_imported_decks", {}).erase("ScopeTest")
	SaveData.save()
	print("== CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0)
