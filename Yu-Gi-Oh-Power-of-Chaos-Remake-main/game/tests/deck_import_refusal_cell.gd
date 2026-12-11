extends Node
## Cell del import que se niega en vez de perder cartas en silencio.
##
##   A (defecto) un id que no resuelve a ninguna carta: el import se niega, se dice el id, y no
##               se escribe nada ni se toca la coleccion.
##   B (defecto) un id que existe pero esta version no puede jugar: igual, y con su propio motivo.
##   C (defecto) un dike que no cabe en su zona (81 en el principal): se niega y se dice cuantas
##               cartas trae y cual es el limite, en vez de importar 80 y decir que fue bien.
##   D (control) un dike entero jugable entra, escribe su archivo y aparece en los importados.
##   E (control) un dike raro pero legal entra: un Ritual en el principal, Fusiones en el dike de
##               dmg, y las dos zonas exactamente en el limite. Nada de esto se puede negar.
##   F (texto) el aviso distingue "no existe en tu version" de "tu version no puede jugarla", y
##               nombra el numero que se pasa del limite.
##
##   xvfb-run -a godot --path game res://tests/deck_import_refusal_cell.tscn
## Sale con 1 si alguna comprobacion falla.

var ed = null
var _fails := 0
var src_dir := ""
var decks_dir := ""
var stash := ""


func _ready() -> void:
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


func _write_source(file_name: String, deck: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(src_dir)
	var path := src_dir.path_join(file_name + ".ydc")
	Ydc.save(path, deck, SaveData.deck_file_header(true))
	return path


func _run() -> void:
	Game.open_deck_editor("yugi")
	await _wait(2000)
	ed = Game._screen
	decks_dir = str(ed.call("_decks_dir"))
	DirAccess.make_dir_recursive_absolute(decks_dir)
	src_dir = Paths.save_dir.path_join("cell_import_src")
	stash = Paths.save_dir.path_join("cell_import_stash")
	DirAccess.make_dir_recursive_absolute(stash)
	for f: String in DirAccess.get_files_at(decks_dir):
		if f.ends_with(".ydc"):
			DirAccess.rename_absolute(decks_dir.path_join(f), stash.path_join(f))

	# --- cartas de trabajo: jugables, fusiones, rituales, y una que no se puede jugar ---
	var playable: Array[int] = []
	var fusions: Array[int] = []
	var rituals: Array[int] = []
	var unplayable := -1
	for c: Dictionary in CardDB.cards:
		var cid := int(c.get("internal_id", 0))
		if cid <= 0:
			continue
		if not SaveData.is_playable_card(cid):
			if unplayable < 0:
				unplayable = cid
			continue
		var g: int = CardDB.group_of(c)
		if g == CardDB.Group.FUSION:
			if fusions.size() < 20:
				fusions.append(cid)
		elif g == CardDB.Group.RITUAL:
			if rituals.size() < 2:
				rituals.append(cid)
		elif playable.size() < 200:
			playable.append(cid)
	print("cartas: jugables=%d fusiones=%d rituales=%d no_jugable=%d" % [playable.size(), fusions.size(), rituals.size(), unplayable])
	if playable.size() < 100 or fusions.size() < 16 or rituals.is_empty() or unplayable < 0:
		_check("hay cartas suficientes para la celda", false, "faltan cartas")
		_restore()
		return

	# --- A: un id que no resuelve (el .ydc guarda ids de 16 bits: se usa uno que quepa) ---
	var top := 0
	for c: Dictionary in CardDB.cards:
		top = maxi(top, int(c.get("internal_id", 0)))
	var ghost := top + 1
	var a_deck := {"main": playable.slice(0, 40) + [ghost], "fusion": [], "side": []}
	var a_path := _write_source("cell refus fantasma", a_deck)
	var a_res: Dictionary = SaveData.import_ydc_to_all_games(a_path)
	_check("A se niega el dike con un id que no existe", not bool(a_res.get("ok", false)), str(a_res.get("error", "")))
	_check("A el motivo nombra el id", (a_res.get("unknown", []) as Array).has(ghost), str(a_res.get("unknown", [])))
	_check("A no se escribe el archivo", not FileAccess.file_exists(decks_dir.path_join("cell refus fantasma.ydc")), "")
	_check("A no entra en los importados", not SaveData.user_imported_deck_names(ed.call("_deck_files")).has("cell refus fantasma"), "")

	# --- B: existe pero no se puede jugar ---
	var b_deck := {"main": playable.slice(0, 40) + [unplayable], "fusion": [], "side": []}
	var b_path := _write_source("cell refus injugable", b_deck)
	var before_count := SaveData.card_count(unplayable)
	var b_res: Dictionary = SaveData.import_ydc_to_all_games(b_path)
	_check("B se niega el dike con una carta que no se puede jugar", not bool(b_res.get("ok", false)), str(b_res.get("error", "")))
	_check("B el motivo nombra el id", (b_res.get("unplayable", []) as Array).has(unplayable), str(b_res.get("unplayable", [])))
	_check("B no toca la coleccion", SaveData.card_count(unplayable) == before_count, "%d -> %d" % [before_count, SaveData.card_count(unplayable)])
	_check("B no se escribe el archivo", not FileAccess.file_exists(decks_dir.path_join("cell refus injugable.ydc")), "")

	# --- C: no cabe en su zona ---
	var c_main: Array[int] = []
	for i in 81:
		c_main.append(playable[i % 40])
	var c_deck := {"main": c_main, "fusion": [], "side": []}
	var c_path := _write_source("cell refus grande", c_deck)
	var c_res: Dictionary = SaveData.import_ydc_to_all_games(c_path)
	var c_over: Dictionary = c_res.get("overflow", {})
	_check("C se niega el dike que no cabe", not bool(c_res.get("ok", false)), str(c_res.get("error", "")))
	_check("C el motivo dice cuantas y el limite", int((c_over.get("main", {}) as Dictionary).get("cards", 0)) == 81 and int((c_over.get("main", {}) as Dictionary).get("cap", 0)) == 80, str(c_over))
	_check("C no se escribe el archivo", not FileAccess.file_exists(decks_dir.path_join("cell refus grande.ydc")), "")

	# --- D: control, un dike jugable entra ---
	var d_deck := {"main": playable.slice(0, 40), "fusion": [], "side": []}
	var d_path := _write_source("cell control", d_deck)
	var d_res: Dictionary = SaveData.import_ydc_to_all_games(d_path)
	_check("D un dike jugable entra", bool(d_res.get("ok", false)), str(d_res.get("error", "")))
	_check("D escribe su archivo", FileAccess.file_exists(decks_dir.path_join("cell control.ydc")), "")
	_check("D aparece en los importados", SaveData.user_imported_deck_names(ed.call("_deck_files")).has("cell control"), "")

	# --- E: control, raro pero legal: ritual en el principal, fusiones en su zona, y en el limite ---
	var e_main: Array[int] = [rituals[0]]
	for i in 79:
		e_main.append(playable[i % 40])
	var e_deck := {"main": e_main, "fusion": fusions.slice(0, 15), "side": []}
	var e_path := _write_source("cell control raro", e_deck)
	var e_res: Dictionary = SaveData.import_ydc_to_all_games(e_path)
	_check("E un ritual en el principal y 15 fusiones entran", bool(e_res.get("ok", false)), str(e_res.get("error", "")))
	_check("E el principal queda en 80 y el dmg en 15", int(e_res.get("main_count", 0)) == 80 and int(e_res.get("fusion_count", 0)) == 15, "%s / %s" % [str(e_res.get("main_count", -1)), str(e_res.get("fusion_count", -1))])

	# --- F: el texto del aviso distingue los tres motivos ---
	var t_ghost := str(ed.call("_import_refusal_text", a_res))
	var t_unplay := str(ed.call("_import_refusal_text", b_res))
	var t_over := str(ed.call("_import_refusal_text", c_res))
	print("aviso A: ", t_ghost.replace("\n", " | "))
	print("aviso B: ", t_unplay.replace("\n", " | "))
	print("aviso C: ", t_over.replace("\n", " | "))
	_check("F el aviso del id que no existe lo dice como codigo tonto", t_ghost.contains(str(ghost)) and t_ghost.contains("تالف"), "%s / %s" % [str(ghost), t_ghost])
	_check("F el aviso de la carta injugable habla de tu version", t_unplay.contains(str(unplayable)) and t_unplay.contains("لا تستطيع"), t_unplay)
	_check("F el aviso del tamano nombra 81 y 80", t_over.contains("81") and t_over.contains("80"), t_over)
	_check("F los tres avisos son distintos", t_ghost != t_unplay and t_unplay != t_over and t_ghost != t_over, "")

	_restore()
	print("== CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)


func _restore() -> void:
	for f: String in DirAccess.get_files_at(decks_dir):
		if f.ends_with(".ydc") and not FileAccess.file_exists(stash.path_join(f)):
			DirAccess.remove_absolute(decks_dir.path_join(f))
	for f: String in DirAccess.get_files_at(stash):
		if f.ends_with(".ydc"):
			DirAccess.rename_absolute(stash.path_join(f), decks_dir.path_join(f))
	SaveData.save()
