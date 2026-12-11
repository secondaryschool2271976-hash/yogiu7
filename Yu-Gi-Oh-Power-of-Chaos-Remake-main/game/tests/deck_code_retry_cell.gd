extends Node
## Cell del reintento por codigo: un fallo deja el dialogo vivo, y el segundo intento corregido
## entra de verdad.
##
##   A (defecto) primer intento con un codigo que no existe: el mensaje empieza por
##               "فشل استرداد الكود" y el dialogo sigue aceptando un segundo intento. Sin esto el
##               jugador corrige la errata, pulsa استرداد y no pasa nada: el caso mas frecuente,
##               porque el error tipico es un codigo que esta intentando arreglar.
##   B (control) segundo intento con un codigo valido en el MISMO dialogo: el dike entra, el aviso
##               dice "تم استرداد الديك بالكود" y el archivo queda en disco. Sin B, una
##               "correccion" que cerrara el dialogo tambien pasaria A.
##
## Necesita el relay en linea: publica el codigo de B y consulta el de A. No corre en --headless
## porque abre el editor de dikes real.
##
##   xvfb-run -a godot --path game res://tests/deck_code_retry_cell.tscn
## Sale con 1 si alguna comprobacion falla.

var _fails := 0
var _checks := 0


func _ready() -> void:
	_run.call_deferred()


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])


func _wait(ms: int) -> void:
	var end := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _status_of(dlg) -> String:
	if dlg == null or not is_instance_valid(dlg):
		return ""
	var lbl: Label = dlg.get("_status")
	return lbl.text if lbl != null else ""


func _notice_of(screen) -> String:
	if screen == null or not is_instance_valid(screen):
		return ""
	var lbl = screen.get("_notice")
	if lbl == null or not is_instance_valid(lbl):
		return ""
	return str(lbl.text)


func _run() -> void:
	Assets.set_language("a")
	Assets.lang = "a"
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var good := DeckCode.generate_code(rng)
	var missing := DeckCode.generate_code(rng)
	# Nombre propio de esta corrida: un dike que quedo de una corrida anterior no puede hacer pasar
	# la comprobacion de "quedo escrito en disco".
	var deck_label := "celda reintento %d" % (Time.get_ticks_msec() % 1000000)
	var pub: Dictionary = await Online.publish_deck_code(good, deck_label,
			{"main": [1, 2, 3, 2500], "fusion": [], "side": []})
	_check("preparacion: el codigo de control esta publicado", bool(pub.get("ok", false)),
			"code=%s error=%s" % [good, str(pub.get("error", ""))])
	if not bool(pub.get("ok", false)):
		print("== CELL RESULT: FAIL (%d failed)" % _fails)
		get_tree().quit(1)
		return

	Game.open_deck_editor("yugi")
	await _wait(2500)
	var ed = Game._screen
	var is_editor: bool = ed != null and is_instance_valid(ed) and ed.get_script() != null \
			and str(ed.get_script().resource_path).ends_with("deck_editor.gd")
	_check("preparacion: el editor de dikes esta abierto", is_editor)
	if not is_editor:
		print("== CELL RESULT: FAIL (%d failed)" % _fails)
		get_tree().quit(1)
		return

	ed.call("_open_recover_deck_code_dialog")
	await _wait(400)
	var dlg = ed.get("_modal")
	var edit: LineEdit = dlg.get("_code_edit") if dlg != null else null
	_check("preparacion: el dialogo de recuperar esta abierto", edit != null)
	if edit == null:
		print("== CELL RESULT: FAIL (%d failed)" % _fails)
		get_tree().quit(1)
		return

	# --- A: primer intento, un codigo que no existe ---
	edit.text = missing
	dlg.call("_confirm_pressed")
	await _wait(6000)
	var first := _status_of(dlg)
	_check("A: el primer fallo dice que fallo y por que",
			first.begins_with("فشل استرداد الكود"), "texto=" + first.replace("\n", " / "))
	_check("A: el dialogo sigue abierto despues del fallo",
			dlg != null and is_instance_valid(dlg) and dlg.is_inside_tree())
	_check("A: el dialogo acepta seguir escribiendo",
			edit != null and is_instance_valid(edit) and edit.editable,
			"editable=%s" % str(edit.editable if edit != null else "sin campo"))

	# --- B: segundo intento, ya corregido, en el mismo dialogo ---
	edit.text = good
	dlg.call("_confirm_pressed")
	await _wait(7000)
	var picker = ed.get("_modal")
	var notice := _notice_of(picker)
	_check("B: el segundo intento entra", notice.begins_with("تم استرداد الديك بالكود"), "aviso=" + notice)
	var deck_path := Paths.save_dir.path_join("decks").path_join(deck_label + ".ydc")
	_check("B: el dike quedo escrito en disco", FileAccess.file_exists(deck_path), deck_path)

	if FileAccess.file_exists(deck_path):
		DirAccess.remove_absolute(deck_path)
	print("== CELL RESULT: %s (%d failed of %d)" % ["PASS" if _fails == 0 else "FAIL", _fails, _checks])
	get_tree().quit(1 if _fails > 0 else 0)
