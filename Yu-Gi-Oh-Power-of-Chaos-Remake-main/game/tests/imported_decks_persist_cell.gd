extends Node
## Cell del defecto "los dikes borrados vuelven y el contador no cuadra".
##
##   A  el editor escribe Deck.ydc al abrirse: ?sale en la lista de importados?
##   B  borrar todos los dikes importados deja el disco vacio, ?que dice el pie?
##   C  la copia de la cuenta, que es lo que la sesion siguiente vuelve a fusionar,
##      ?devuelve los borrados?
##   D  lo que el cliente manda a la cuenta, ?lleva el borrado?
##   E  reabrir el editor (un "refresco"): ?vuelve algo a la lista?
##
##   xvfb-run -a godot --path game res://tests/imported_decks_persist_cell.tscn -- --data=/tmp/pack_data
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


func _park_pointer() -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = Vector2(24, 578)
	ev.global_position = ev.position
	get_viewport().push_input(ev, true)
	await get_tree().process_frame


func _shot(name: String) -> void:
	if shots == "":
		return
	await _park_pointer()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(name + ".png"))
	print("shot: ", name)


func _notice_of(screen) -> String:
	if screen == null or not is_instance_valid(screen):
		return ""
	var lbl = screen.get("_notice")
	if lbl == null or not is_instance_valid(lbl):
		return ""
	return str(lbl.text)


## Los .ydc que hay en la carpeta, tal cual.
func _raw(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(dir):
		return out
	for f: String in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() == "ydc":
			out.append(f.get_basename())
	out.sort()
	return out


## Lo que la pestana de importados muestra: los mismos filtros que usa el panel.
func _imported(dir: String) -> PackedStringArray:
	var all := PackedStringArray()
	for f: String in DirAccess.get_files_at(dir):
		if f.get_extension().to_lower() == "ydc":
			all.append(f.get_basename())
	var out: PackedStringArray = SaveData.user_imported_deck_names(all)
	out.sort()
	return out


func _open_picker() -> void:
	ed.call("_open_import_picker")
	await _wait(400)
	var picker = ed.get("_modal")
	picker.call("_show_tab", false)
	await _wait(250)


func _presets_for(game: String) -> int:
	# Los conjuntos listos que el panel ofrece: los del editor mas los del rival (sin los "easy").
	var n: int = ReadyDecks.keys().size()
	for entry: Dictionary in RivalDeckChoice.available_presets(game):
		if str(entry.get("tier", "")) == "easy":
			continue
		n += 1
	return n


func _run() -> void:
	Game.open_deck_editor("yugi")
	await _wait(2200)
	ed = Game._screen
	var dir: String = ed.call("_decks_dir")
	DirAccess.make_dir_recursive_absolute(dir)
	# Apartar lo que hubiera para ver el estado real; se devuelve al final.
	var stash := "/tmp/stash_persist"
	DirAccess.make_dir_recursive_absolute(stash)
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".ydc"):
			DirAccess.rename_absolute(dir.path_join(f), stash.path_join(f))

	# El editor acaba de abrirse: su espejo del dike activo ya esta escrito.
	print("A) al abrir el editor, .ydc en disco=%s  lista de importados=%s"
			% [str(_raw(dir)), str(_imported(dir))])
	_check("el espejo Deck.ydc no se ofrece como dike importado",
			not _imported(dir).has("Deck"), str(_imported(dir)))

	# Tres dikes importados como las filas de su captura.
	for n: String in ["1", "2", "3"]:
		Ydc.save(dir.path_join(n + ".ydc"), {"main": [1, 2, 3, 2500], "fusion": [], "side": []}, SaveData.deck_file_header(true))
		SaveData.data.get_or_add("user_imported_decks", {})[n] = true
	SaveData.save()
	print("B) antes de borrar: disco=%s  importados=%s" % [str(_raw(dir)), str(_imported(dir))])

	# Lo que la cuenta guarda ahora mismo: es exactamente lo que la proxima sesion fusiona.
	var cloud: Dictionary = Online.call("_decks_snapshot", true)
	var cloud_items: Dictionary = cloud.get("items", {})
	print("C) copia de la cuenta: items=%s  deleted=%s"
			% [str(cloud_items.keys()), str(cloud.get("deleted", "<no se manda>"))])
	_check("la copia de la cuenta incluye los dikes del jugador",
			cloud_items.has("1") and cloud_items.has("2") and cloud_items.has("3"), str(cloud_items.keys()))

	for g: String in ["yugi", "kaiba", "joey"]:
		print("   conjuntos listos que ofrece el panel en %s: %d" % [g, _presets_for(g)])

	await _open_picker()
	var p = ed.get("_modal")
	var presets: int = (p.get("_presets") as Array).size()
	var files: PackedStringArray = p.get("_files")
	var count_lbl: Label = p.get("_count_lbl")
	print("D) pestana importados: conjuntos_listos=%d importados=%d  pie='%s'"
			% [presets, files.size(), count_lbl.text])
	_check("el pie cuenta solo los importados que se ven",
			count_lbl.text.ends_with("من %d" % files.size()), count_lbl.text)
	await _shot("persist_1_list")

	# Marcar todos y borrarlos con el camino real del panel.
	var circles: Array = p.get("_circles")
	for i in files.size():
		circles[presets + i].button_pressed = true
	await _wait(200)
	p.call("_ask_delete")
	await _wait(250)
	var btns: Array = p.get("_confirm_btns")
	btns[1].pressed.emit()
	await _wait(1000)
	var after = ed.get("_modal")
	var notice := _notice_of(after)
	print("E) borrar todo: aviso='%s'  disco=%s  importados=%s"
			% [notice, str(_raw(dir)), str(_imported(dir))])
	_check("el disco queda sin dikes importados", _imported(dir).is_empty(), str(_imported(dir)))
	var lbl2: Label = after.get("_count_lbl")
	var files2: PackedStringArray = after.get("_files")
	print("F) pie despues de borrar todo: '%s'  (importados=%d, conjuntos_listos=%d)"
			% [lbl2.text, files2.size(), (after.get("_presets") as Array).size()])
	_check("despues de borrar todo el pie dice 0 de 0", lbl2.text.ends_with("من 0"), lbl2.text)
	await _shot("persist_2_after_delete")

	# Sesion siguiente: el primer sync fusiona la copia de la cuenta.
	var restored: int = Online.call("merge_cloud_decks", cloud)
	print("G) sync de la sesion siguiente: devueltos=%d  importados=%s"
			% [restored, str(_imported(dir))])
	_check("la copia de la cuenta no devuelve un dike borrado", _imported(dir).is_empty(), str(_imported(dir)))

	var payload: Dictionary = Online.call("_decks_snapshot", true)
	print("H) lo que se manda a la cuenta: claves=%s  deleted=%s"
			% [str(payload.keys()), str(payload.get("deleted", "<no se manda>"))])
	var sent: Variant = payload.get("deleted", {})
	_check("el sync lleva el borrado de los tres dikes",
			sent is Dictionary and (sent as Dictionary).size() >= 3, str(sent))

	# "Refresco": se vuelve a abrir el editor.
	Game.open_deck_editor("yugi")
	await _wait(2200)
	ed = Game._screen
	await _wait(300)
	print("I) tras reabrir el editor: disco=%s  importados=%s" % [str(_raw(dir)), str(_imported(dir))])
	_check("reabrir el editor no devuelve nada a la lista de importados",
			_imported(dir).is_empty(), str(_imported(dir)))
	await _shot("persist_3_reopen")

	# Devolver lo que habia.
	for f: String in DirAccess.get_files_at(stash):
		if f.ends_with(".ydc"):
			DirAccess.rename_absolute(stash.path_join(f), dir.path_join(f))
	print("== CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0)
