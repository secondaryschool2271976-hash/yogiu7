extends Node
## Cell: a saved deck that holds more copies of a card than the native limit allows is REFUSED, not
## pruned. Nothing is taken off the save, and the refusal names the card and by how much.
##
##   A (defecto) mazo de 40 con 2 copias de la carta 20 (limite nativo 1), sembrado desde fuera del
##               editor: tras el cambio de pantalla el guardado en disco sigue con 40 cartas y 2
##               copias, el editor dice que carta se pasa y por cuanto, y el duelo se niega con el
##               mismo aviso.
##   B (control) el mazo inicial, legal: el editor dice "Active deck", el guardado no cambia y el
##               duelo arranca con 40 cartas.
##
##   xvfb-run -a godot --path game res://tests/deck_copy_limit_refusal_cell.tscn -- --data=DIR --storage=DIR
## Sale con 1 si alguna comprobacion falla.

var game_id := "yugi"
var lang := "e"
var _fails := 0
var _shots := ""

const LIMIT_CARD := 20


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(name: String, ok: bool, detail := "") -> void:
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _wait(ms: int) -> void:
	var end := Time.get_ticks_msec() + ms
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(_shots.path_join(name + ".png"))
		print("SHOT ", _shots.path_join(name + ".png"))


func _watchdog() -> void:
	await get_tree().create_timer(150.0).timeout
	print("CELL RESULT: FAIL (watchdog: the run never finished)")
	get_tree().quit(2)


func _save_path() -> String:
	return Paths.save_dir.path_join("system.json")


func _save_md5() -> String:
	return FileAccess.get_md5(_save_path())


func _saved_deck() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_save_path()))
	if not (parsed is Dictionary):
		return {}
	var decks: Variant = (parsed as Dictionary).get("decks", {})
	if not (decks is Dictionary):
		return {}
	var deck: Variant = (decks as Dictionary).get(game_id, {})
	return deck if deck is Dictionary else {}


func _copies_of(deck: Dictionary, id: int) -> int:
	var n := 0
	for zone: String in ["main", "fusion", "side"]:
		for raw: Variant in deck.get(zone, []):
			if int(raw) == id:
				n += 1
	return n


## Escribe el guardado desde fuera del editor: es lo que hace un guardado viejo o una importacion.
func _seed(deck: Dictionary, owned: Dictionary) -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_save_path()))
	var save: Dictionary = parsed
	save["decks"][game_id] = deck
	for id: int in owned.keys():
		save["collection"][str(id)] = int(owned[id])
	var file := FileAccess.open(_save_path(), FileAccess.WRITE)
	file.store_string(JSON.stringify(save, "\t"))
	file.close()


func _reload() -> void:
	SaveData.load_or_create()


func _open_editor() -> Node:
	Game.open_deck_editor(game_id)
	await _wait(2500)
	return Game._screen


## El texto que el jugador ve en el editor. Se lee del Label real, no del calculo.
func _header_text() -> String:
	var screen: Node = Game._screen
	if screen == null:
		return ""
	var label: Variant = screen.get("_deck_source")
	return str(label.text) if label != null else ""


## Arranca el duelo offline real y devuelve {decks, dialog, source} sin pasar por Game.goto.
func _start_duel() -> Dictionary:
	Game.current_game = game_id
	Game.duel_mode = 0
	Game.rival_deck = ""
	var scene: Node = load("res://scenes/duel/normal_duel.gd").new(game_id, 0)
	get_tree().root.add_child(scene)
	await _wait(4000)
	var out := {"decks": scene.get("_replay_decks"), "dialog": "", "source": str(scene.get("_source")), "scene": scene}
	var labels: Array = []
	_collect_labels(scene, labels)
	for l: Label in labels:
		var t := str(l.text)
		if t.contains("limit") or t.contains("límite") or t.contains("الحد"):
			out["dialog"] = t
			break
	return out


func _collect_labels(node: Node, out: Array) -> void:
	if node is Label:
		out.append(node)
	for child in node.get_children():
		_collect_labels(child, out)


func _run() -> void:
	_shots = Paths.storage_dir.path_join("shots")
	DirAccess.make_dir_recursive_absolute(_shots)
	Assets.set_language(lang)
	Assets.lang = lang
	var expect_refusal: String = {"e": "can't start", "s": "no puede empezar", "a": "لا يمكن بدء المبارزة"}.get(lang, "can't start")
	var expect_active: String = {"e": "Active deck", "s": "Tu mazo activo", "a": "مجموعتك النشطة"}.get(lang, "Active deck")
	var expect_limit: String = {"e": "the limit is 1", "s": "el límite es 1", "a": "الحد 1"}.get(lang, "the limit is 1")
	print("CELL data=%s save=%s" % [Paths.data_dir, _save_path()])
	# Arranque normal una vez: el mazo inicial y las estadisticas quedan escritos, para que el unico
	# cambio posible despues sea el que prueba la celda.
	SaveData.load_or_create()
	SaveData.ensure_game(game_id)
	# Un guardado mas: el cliente normaliza el archivo (cabecera del mazo) en la primera escritura, y eso
	# no es un cambio del mazo. Sembrar despues deja el unico delta posible en el mazo.
	SaveData.save()
	SaveData.load_or_create()
	var starter: Dictionary = SaveData.data["decks"][game_id].duplicate(true)
	_check("el mazo inicial tiene 40 cartas", (starter.get("main", []) as Array).size() == 40, str((starter.get("main", []) as Array).size()))
	var limit := NativeCardLimits.copy_limit(game_id, LIMIT_CARD, SaveData.data.get("native_system", {}))
	_check("la carta %d tiene limite nativo 1" % LIMIT_CARD, limit == 1, "limit=%d" % limit)

	# --- A: mazo por encima del limite, sembrado desde fuera ---
	var over: Dictionary = starter.duplicate(true)
	var main_ids: Array = (over["main"] as Array).duplicate()
	main_ids[0] = LIMIT_CARD
	main_ids[1] = LIMIT_CARD
	over["main"] = main_ids
	_seed(over, {LIMIT_CARD: 2})
	var md5_seeded := _save_md5()
	var seeded_text := FileAccess.get_file_as_string(_save_path())
	var seeded_dump := FileAccess.open(_shots.path_join("A_seeded_system.json"), FileAccess.WRITE)
	if seeded_dump != null:
		seeded_dump.store_string(seeded_text)
		seeded_dump.close()
	var before := _saved_deck()
	_check("A el guardado sembrado tiene 40 cartas y 2 copias de %d" % LIMIT_CARD,
		(before.get("main", []) as Array).size() == 40 and _copies_of(before, LIMIT_CARD) == 2,
		"%d cartas / %d copias" % [(before.get("main", []) as Array).size(), _copies_of(before, LIMIT_CARD)])
	_reload()
	# Cambio de pantalla al menu: pasa por Game.goto -> SaveData.ensure_game, que es donde se podaba.
	Game.open_title(game_id)
	await _wait(2500)
	var title_text := FileAccess.get_file_as_string(_save_path())
	var title_dump := FileAccess.open(_shots.path_join("A_after_title_system.json"), FileAccess.WRITE)
	if title_dump != null:
		title_dump.store_string(title_text)
		title_dump.close()
	_check("A el archivo del guardado queda igual tras el cambio de pantalla", title_text == seeded_text,
		"md5 %s -> %s" % [md5_seeded, FileAccess.get_md5(_save_path())])
	var editor: Node = await _open_editor()
	_check("A el editor abrio", editor != null and str(editor.get_script().resource_path).ends_with("deck_editor.gd"), str(editor))
	var header := _header_text()
	var card_name := CardDB.name_of(LIMIT_CARD)
	print("HEADER ", header)
	print("CARD ", card_name)
	_check("A el editor dice que el duelo no arranca", header.contains(expect_refusal), header)
	_check("A el aviso nombra la carta", header.contains(card_name), header)
	_check("A el aviso dice cuantas copias y el limite", header.contains("2") and header.contains("1"), header)
	await _shot("A_editor_refusal")
	var after := _saved_deck()
	var after_text := FileAccess.get_file_as_string(_save_path())
	var after_dump := FileAccess.open(_shots.path_join("A_after_system.json"), FileAccess.WRITE)
	if after_dump != null:
		after_dump.store_string(after_text)
		after_dump.close()
	print("SAVE md5 %s -> %s (bytes %d -> %d)" % [md5_seeded, _save_md5(), seeded_text.length(), after_text.length()])
	var seeded_profile: Dictionary = JSON.parse_string(seeded_text)
	var after_profile: Dictionary = JSON.parse_string(after_text)
	seeded_profile.erase("deck_header")
	after_profile.erase("deck_header")
	_check("A el unico cambio en el archivo es la cabecera del mazo que escribe el editor",
		JSON.stringify(after_profile) == JSON.stringify(seeded_profile), "keys %s" % str(after_profile.keys()))
	_check("A el mazo guardado es identico al que dejo el jugador", JSON.stringify(after) == JSON.stringify(before), str(after == before))
	_check("A el guardado conserva 40 cartas", (after.get("main", []) as Array).size() == 40, str((after.get("main", []) as Array).size()))
	_check("A el guardado conserva 2 copias de %d" % LIMIT_CARD, _copies_of(after, LIMIT_CARD) == 2, str(_copies_of(after, LIMIT_CARD)))

	var active: Dictionary = SaveData.data["decks"][game_id]
	var patched: bool = SaveData.has_method("deck_copy_overruns")
	if patched:
		var sel: Dictionary = load("res://scenes/duel/normal_duel.gd").resolve_offline_player_deck(active, game_id)
		_check("A el duelo resuelve el mazo como rechazado", str(sel.get("kind", "")) == "copy_limit", str(sel.get("kind", "")))
		var long_text := str(load("res://scenes/duel/normal_duel.gd").deck_refusal_text(game_id, active))
		print("REFUSAL ", long_text.replace("\n", " | "))
		_check("A el aviso largo nombra la carta y el limite", long_text.contains(card_name) and long_text.contains(expect_limit), long_text)
	else:
		print("SKIP (arbol sin el arreglo: SaveData no tiene deck_copy_overruns)")

	var duel: Dictionary = await _start_duel()
	print("DUEL A source=%s dialog=%s" % [duel["source"], str(duel["dialog"]).replace("\n", " | ")])
	_check("A el duelo no arranca con ese mazo", duel["decks"] == null or (duel["decks"] as Array).is_empty(), str(duel["decks"]))
	_check("A el duelo muestra el aviso que nombra la carta", str(duel["dialog"]).contains(card_name), str(duel["dialog"]))
	await _shot("A_duel_refusal")
	if duel["scene"] is Node:
		(duel["scene"] as Node).queue_free()
		await _frames(10)

	# --- B: control, el mazo inicial legal ---
	_reload()
	_seed(starter.duplicate(true), {})
	# Un arranque y un guardado antes de medir: deja el archivo en la forma que escribe el cliente, para
	# que el unico cambio posible despues sea el del mazo.
	_reload()
	SaveData.ensure_game(game_id)
	SaveData.save()
	_reload()
	var md5_legal := _save_md5()
	_reload()
	var title_b := FileAccess.get_file_as_string(_save_path())
	var b_seeded_dump := FileAccess.open(_shots.path_join("B_seeded_system.json"), FileAccess.WRITE)
	if b_seeded_dump != null:
		b_seeded_dump.store_string(title_b)
		b_seeded_dump.close()
	Game.open_title(game_id)
	await _wait(2500)
	var b_title_text := FileAccess.get_file_as_string(_save_path())
	var b_after_dump := FileAccess.open(_shots.path_join("B_after_title_system.json"), FileAccess.WRITE)
	if b_after_dump != null:
		b_after_dump.store_string(b_title_text)
		b_after_dump.close()
	_check("B el archivo del mazo legal queda igual tras el cambio de pantalla", b_title_text == title_b,
		"md5 %s -> %s" % [md5_legal, FileAccess.get_md5(_save_path())])
	var editor_b: Node = await _open_editor()
	_check("B el editor abrio", editor_b != null, str(editor_b))
	var header_b := _header_text()
	print("HEADER B ", header_b)
	_check("B el editor acepta el mazo", header_b.contains(expect_active), header_b)
	await _shot("B_editor_active")
	var duel_b: Dictionary = await _start_duel()
	var decks_b: Variant = duel_b["decks"]
	var size_b := -1
	if decks_b is Array and (decks_b as Array).size() == 2:
		size_b = ((decks_b as Array)[0].get("main", []) as Array).size()
	print("DUEL B source=%s decks=%s dialog=%s" % [duel_b["source"], str(size_b), str(duel_b["dialog"])])
	_check("B el duelo arranca con el mazo del editor", size_b == 40, str(size_b))
	_check("B el duelo no muestra aviso", str(duel_b["dialog"]) == "", str(duel_b["dialog"]))
	await _shot("B_duel_started")

	print("== CELL RESULT: %s (%d failed)" % ["PASS" if _fails == 0 else "FAIL", _fails])
	get_tree().quit(0 if _fails == 0 else 1)


func _ready() -> void:
	if _arg("game") != "":
		game_id = _arg("game")
	lang = _arg("lang", "e")
	get_window().size = Vector2i(800, 600)
	_watchdog.call_deferred()
	_run.call_deferred()
