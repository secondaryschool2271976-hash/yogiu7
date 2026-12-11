extends Node
## Cell del borrado de dikes importados: la lista deja borrar los que el jugador ya no quiere, y
## solo esos.
##
##   A (defecto) marcar dos dikes importados y borrarlos: se van los dos archivos, se van sus
##               marcas, y el aviso dice cuantos fueron ("تم حذف ديكين").
##   B (control) el tercero sigue en su sitio, y el dike activo del juego no cambia: borrar de la
##               lista no puede tocar un mazo del juego ni una partida en curso.
##   C (defecto) marcar filas de la pestana de conjuntos listos no pone nada en el borrado.
##   D (defecto) borrar el ultimo deja la lista en su estado vacio, no en un hueco.
##
##   xvfb-run -a godot --path game res://tests/deck_delete_cell.tscn [--shots=DIR]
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


func _open_picker() -> void:
	ed.call("_open_import_picker")
	await _wait(400)
	var picker = ed.get("_modal")
	picker.call("_show_tab", false)
	await _wait(250)


func _run() -> void:
	Game.open_deck_editor("yugi")
	await _wait(2000)
	ed = Game._screen
	var dir: String = ed.call("_decks_dir")
	DirAccess.make_dir_recursive_absolute(dir)
	# Apartar los dikes que ya hubiera (todos de corridas mias de hoy) para ver el estado vacio
	# de verdad; se devuelven al final.
	var stash := "/tmp/stash_decks"
	DirAccess.make_dir_recursive_absolute(stash)
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".ydc"):
			DirAccess.rename_absolute(dir.path_join(f), stash.path_join(f))
	# Tres dikes importados de prueba, con su marca en user_imported_decks.
	var names := ["ديك تجربة 1", "ديك تجربة 2", "ديك تجربة 3"]
	for n: String in names:
		Ydc.save(dir.path_join(n + ".ydc"), {"main": [1, 2, 3, 2500], "fusion": [], "side": []}, SaveData.deck_file_header(true))
		SaveData.data.get_or_add("user_imported_decks", {})[n] = true
	SaveData.save()

	var game_decks_before: Dictionary = (SaveData.data.get("decks", {}) as Dictionary).duplicate(true)
	await _open_picker()
	var picker = ed.get("_modal")
	var presets: int = (picker.get("_presets") as Array).size()
	var files: PackedStringArray = picker.get("_files")
	var delete_btn: Button = picker.get("_delete_btn")
	print("presets=%d files=%s" % [presets, str(files)])
	_check("nada marcado: el boton de borrar no se ve", not delete_btn.visible, "visible=%s" % str(delete_btn.visible))
	await _shot("delete_1_none")

	# Marcar dos filas importadas.
	var circles: Array = picker.get("_circles")
	var idx_a := files.find("ديك تجربة 1")
	var idx_b := files.find("ديك تجربة 2")
	circles[presets + idx_a].button_pressed = true
	circles[presets + idx_b].button_pressed = true
	await _wait(200)
	_check("dos marcados: el boton de borrar aparece con la cuenta", delete_btn.visible and delete_btn.text.contains("2"),
			"visible=%s texto=%s" % [str(delete_btn.visible), delete_btn.text])
	await _shot("delete_2_two_selected")

	# Una fila de la otra pestana no cuenta para borrar.
	picker.call("_show_tab", true)
	await _wait(150)
	_check("pestana de conjuntos listos: el boton de borrar no se ve", not delete_btn.visible,
			"visible=%s" % str(delete_btn.visible))
	var preset_sel: PackedStringArray = picker.call("_selected_imported")
	var only_files := true
	for n: String in preset_sel:
		if n.begins_with("preset:") or not files.has(n):
			only_files = false
	_check("el borrado solo ve dikes importados, nunca conjuntos listos", only_files,
			"seleccionados_importados=%s" % str(preset_sel))
	picker.call("_show_tab", false)
	await _wait(150)

	# Confirmacion.
	picker.call("_ask_delete")
	await _wait(250)
	var btns: Array = picker.get("_confirm_btns")
	_check("la confirmacion tiene dos botones", btns.size() == 2, "botones=%d" % btns.size())
	if btns.size() == 2:
		print("confirmacion: '%s' / '%s'" % [btns[0].text, btns[1].text])
	await _shot("delete_3_confirm")

	# Borrar de verdad.
	btns[1].pressed.emit()
	await _wait(900)
	var after = ed.get("_modal")
	var notice := _notice_of(after)
	print("aviso despues de borrar: %s" % notice)
	_check("el aviso dice cuantos se borraron", notice.begins_with("تم حذف") and notice.contains("ديكين"), notice)
	_check("el archivo del primero ya no esta", not FileAccess.file_exists(dir.path_join("ديك تجربة 1.ydc")))
	_check("el archivo del segundo ya no esta", not FileAccess.file_exists(dir.path_join("ديك تجربة 2.ydc")))
	_check("el tercero sigue en su sitio", FileAccess.file_exists(dir.path_join("ديك تجربة 3.ydc")))
	_check("la marca de importado del primero se fue", not (SaveData.data.get("user_imported_decks", {}) as Dictionary).has("ديك تجربة 1"))
	var list_photo = after.get("_list_photo")
	_check("despues de borrar sigue en la pestana de importados", list_photo != null and list_photo.visible)
	_check("el dike activo del juego no se toca",
			(SaveData.data.get("decks", {}) as Dictionary) == game_decks_before)
	await _shot("delete_4_after")

	# Borrar el ultimo: la lista tiene que quedar en su estado vacio.
	await _open_picker()
	var p2 = ed.get("_modal")
	var files2: PackedStringArray = p2.get("_files")
	var circles2: Array = p2.get("_circles")
	var presets2: int = (p2.get("_presets") as Array).size()
	var j := files2.find("ديك تجربة 3")
	_check("queda un dike importado", j >= 0, str(files2))
	if j >= 0:
		circles2[presets2 + j].button_pressed = true
		await _wait(150)
		p2.call("_ask_delete")
		await _wait(200)
		var btns2: Array = p2.get("_confirm_btns")
		btns2[1].pressed.emit()
		await _wait(900)
		var after2 = ed.get("_modal")
		print("aviso del ultimo: %s" % _notice_of(after2))
		_check("el ultimo borrado dice que fue uno", _notice_of(after2).begins_with("تم حذف الديك"), _notice_of(after2))
		var files3: PackedStringArray = after2.get("_files")
		_check("la lista de importados queda vacia", files3.is_empty(), str(files3))
		var lp = after2.get("_list_photo")
		var empty_shown: bool = lp != null and lp.get_child_count() == 1 and lp.get_child(0) is Label
		_check("la lista vacia muestra su estado vacio, no un hueco", empty_shown,
				"hijos=%d" % (lp.get_child_count() if lp != null else -1))
		await _shot("delete_5_empty")

	for f: String in DirAccess.get_files_at(stash):
		if f.ends_with(".ydc"):
			DirAccess.rename_absolute(stash.path_join(f), dir.path_join(f))
	print("== CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0)
