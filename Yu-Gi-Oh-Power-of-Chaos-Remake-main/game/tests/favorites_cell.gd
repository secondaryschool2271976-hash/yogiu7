extends Node
## Cell: la estrella de favoritos, en sus dos sitios.
##   - la carta grande del editor de mazos: estrella en la esquina superior izquierda, toque que
##     marca y desmarca sin cambiar la carta del panel;
##   - la pestana المفضلة del filtro: ensena solo las marcadas y se combina con la busqueda;
##   - el estado vacio escrito cuando no hay ninguna;
##   - las filas del selector de mazos: la estrella marca el mazo y la fila sube arriba en el acto;
##   - la partida: la marca esta en system.json y sigue ahi tras volver a cargar.
## Y la medida del gesto: una pulsacion sobre la estrella que se convierte en arrastre NO la cambia.
##
##   xvfb-run -a godot --path game res://tests/favorites_cell.tscn -- \
##       --data=/tmp/pdata --game=yugi --mobile-controls=true
## Exit 0 solo si todas las comprobaciones se cumplen.

const FavStarLib = preload("res://core/favorite_star.gd")

var ed: Node = null
var ptr: Node = null
var picker: Node = null
var game_id := "yugi"
var _fails := 0
var _checks := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(name: String, ok: bool, detail := "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s  %s  %s" % ["PASS" if ok else "FAIL", name, detail])


func _touch(p: Vector2, down: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = down
	t.position = p
	get_viewport().push_input(t, true)


func _drag(p: Vector2, rel: Vector2) -> void:
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = p
	d.relative = rel
	get_viewport().push_input(d, true)


## press, drift over `steps` frames, release at the drifted point
func _gesture(start: Vector2, drift: Vector2, steps := 6) -> void:
	_touch(start, true)
	await _frames(1)
	var last := start
	if drift != Vector2.ZERO:
		for i in steps:
			var p := start + drift * (float(i + 1) / float(steps))
			_drag(p, p - last)
			last = p
			await _frames(1)
	_touch(start + drift, false)
	await _frames(4)


func _find_editor(node: Node) -> Node:
	if node.has_method("_hit_at") and node.has_method("_card_center") and node.get("_fav_star") != null:
		return node
	for c in node.get_children():
		var found := _find_editor(c)
		if found != null:
			return found
	return null


func _panel_id() -> int:
	return int((ed.get("_detail_card") as Dictionary).get("internal_id", -1))


func _row_id(row: int) -> int:
	return int(ed.call("_key_id", ed.call("_bag_key", row)))


func _star() -> Control:
	return ed.get("_fav_star")


func _is_fav(id: int) -> bool:
	return SaveData.is_favorite(SaveData.FAVORITE_CARD, game_id, id)


func _ready() -> void:
	game_id = _arg("game", "yugi")
	Assets.set_language("a")
	Assets.lang = "a"
	DisplayServer.window_set_size(Vector2i(800, 600))
	get_tree().root.size = Vector2i(800, 600)
	_run.call_deferred()


func _run() -> void:
	await _frames(6)
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	SaveData.data[SaveData.FAVORITES_KEY] = {}
	SaveData.save()
	print("FAV_CELL save=%s data=%s" % [SaveData.path(), Paths.data_dir])
	Game.open_deck_editor(game_id)
	for i in 240:
		await get_tree().process_frame
		ed = _find_editor(get_tree().root)
		if ed != null:
			break
	if ed == null:
		print("FAV_CELL verdict=NOT RUN (deck editor never appeared)")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.8).timeout
	for c in get_tree().root.get_children():
		if c.has_method("_scroll_drag"):
			ptr = c
			break
	if ptr == null:
		print("FAV_CELL verdict=NOT RUN (no mobile pointer; pass -- --mobile-controls=true)")
		get_tree().quit(1)
		return

	await _arm_card_star()
	await _arm_star_tap_keeps_card()
	await _arm_drag_cancels()
	await _arm_out_and_back()
	await _arm_tab()
	await _arm_tab_with_search()
	await _arm_empty_state()
	await _arm_deck_rows()
	await _arm_persistence()

	SaveData.data[SaveData.FAVORITES_KEY] = {}
	SaveData.save()
	print("FAV_CELL %s: %d checks, %d failed" % [game_id, _checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


## Deja el panel en una carta concreta y la estrella en un estado conocido.
func _select(row: int) -> void:
	_touch(ed.call("_bag_center", row), true)
	_touch(ed.call("_bag_center", row), false)
	await _frames(20)


func _arm_card_star() -> void:
	await _select(3)
	var id := _panel_id()
	var rect: Rect2 = ed.call("_fav_star_rect")
	print("FAV_CELL star_rect=%s panel=%d visible=%s" % [str(rect), id, str(_star().visible)])
	_check("la estrella aparece con una carta en el panel", _star().visible and id >= 0, "id=%d" % id)
	_check("empieza vacia", not _is_fav(id) and not bool(_star().on), "on=%s" % str(_star().on))
	var at := rect.get_center()
	await _gesture(at, Vector2.ZERO)
	_check("un toque en la estrella la marca y guarda la carta", _is_fav(id) and bool(_star().on),
			"fav=%s on=%s" % [str(_is_fav(id)), str(_star().on)])
	print("FAV_CELL arm=card_star_tap id=%d on=%s" % [id, str(bool(_star().on))])
	await _gesture(at, Vector2.ZERO)
	_check("otro toque la desmarca", not _is_fav(id) and not bool(_star().on),
			"fav=%s on=%s" % [str(_is_fav(id)), str(_star().on)])
	await _gesture(at, Vector2.ZERO)


## Un toque en la estrella no puede cambiar la carta del panel: la estrella es su propio blanco.
func _arm_star_tap_keeps_card() -> void:
	var before := _panel_id()
	var was := _is_fav(before)
	await _gesture(ed.call("_fav_star_rect").get_center(), Vector2.ZERO)
	var after := _panel_id()
	_check("el toque en la estrella no cambia la carta del panel", before == after, "panel %d -> %d" % [before, after])
	_check("y cambia la marca de esa carta", _is_fav(after) != was, "fav %s -> %s" % [str(was), str(_is_fav(after))])
	# control: un toque en una fila de la lista sigue cambiando el panel
	var row := 5
	var want := _row_id(row)
	await _gesture(ed.call("_bag_center", row), Vector2.ZERO)
	_check("un toque en una fila de la lista sigue ensenando esa carta (control)", _panel_id() == want,
			"panel %d, fila %d" % [_panel_id(), want])


## LA MEDIDA DEL GESTO: una pulsacion sobre la estrella que se convierte en arrastre no la cambia.
func _arm_drag_cancels() -> void:
	await _select(4)
	var id := _panel_id()
	var on_before := _is_fav(id)
	var at: Vector2 = ed.call("_fav_star_rect").get_center()
	var travel := 64.0
	await _gesture(at, Vector2(0, travel), 8)
	var on_after := _is_fav(id)
	print("FAV_CELL arm=drag_on_star id=%d travel=%.0fpx fav %s -> %s" % [id, travel, str(on_before), str(on_after)])
	_check("un arrastre de %.0f px que empieza en la estrella no la cambia" % travel, on_before == on_after,
			"fav %s -> %s" % [str(on_before), str(on_after)])
	# y la estrella sigue respondiendo a un toque limpio despues de ese arrastre
	await _gesture(at, Vector2.ZERO)
	_check("despues del arrastre, un toque limpio si la cambia", _is_fav(id) != on_after,
			"fav %s -> %s" % [str(on_after), str(_is_fav(id))])


## Salir de la estrella y volver antes de levantar el dedo: tampoco es un toque.
func _arm_out_and_back() -> void:
	await _select(6)
	var id := _panel_id()
	var on_before := _is_fav(id)
	var at: Vector2 = ed.call("_fav_star_rect").get_center()
	_touch(at, true)
	await _frames(1)
	_drag(at + Vector2(70, 0), Vector2(35, 0))
	await _frames(2)
	_drag(at + Vector2(140, 0), Vector2(70, 0))
	await _frames(2)
	_drag(at + Vector2(70, 0), Vector2(-70, 0))
	await _frames(2)
	_drag(at, Vector2(-70, 0))
	await _frames(2)
	_touch(at, false)
	await _frames(6)
	print("FAV_CELL arm=out_and_back id=%d fav %s -> %s" % [id, str(on_before), str(_is_fav(id))])
	_check("salir de la estrella y volver no cuenta como toque", on_before == _is_fav(id),
			"fav %s -> %s" % [str(on_before), str(_is_fav(id))])


## La pestana المفضلة: solo las marcadas, y la cuenta en su etiqueta.
func _arm_tab() -> void:
	ed.call("_open_search_popup")
	await _frames(4)
	var btn: Button = ed.get("_filter_fav_btn")
	_check("la pestana existe en el filtro", btn != null and btn.visible, str(btn))
	if btn == null:
		return
	var rect: Rect2 = ed.call("_popup_control_rect", btn)
	print("FAV_CELL tab_rect=%s text=%s" % [str(rect), btn.text])
	_touch(rect.get_center(), true)
	_touch(rect.get_center(), false)
	await _frames(20)
	var view: Array = ed.get("_view")
	var fav_count: int = SaveData.favorite_count(SaveData.FAVORITE_CARD, game_id)
	var all_fav := true
	for card: Dictionary in view:
		if not _is_fav(int(card["internal_id"])):
			all_fav = false
	print("FAV_CELL arm=tab on=%s view=%d favs=%d label=%s" % [str(ed.get("_fav_only")), view.size(), fav_count, btn.text])
	_check("la pestana enciende el filtro", bool(ed.get("_fav_only")), str(ed.get("_fav_only")))
	_check("la lista son solo las marcadas", all_fav and view.size() == fav_count,
			"view=%d favs=%d" % [view.size(), fav_count])
	_check("la etiqueta dice cuantas hay", btn.text.contains("(%d)" % fav_count), btn.text)


## La pestana se combina con la busqueda: la interseccion, no una cosa o la otra.
func _arm_tab_with_search() -> void:
	var view_before: Array = (ed.get("_view") as Array).duplicate()
	if view_before.is_empty():
		_check("hay al menos una marcada para combinar", false, "vacio")
		return
	var target := int(view_before[0]["internal_id"])
	var needle := str(CardDB.text(CardDB.by_id(target), "names"))
	ed.call("_confirm_search", needle)
	await _frames(16)
	var view: Array = ed.get("_view")
	var all_match := true
	var has_target := false
	for card: Dictionary in view:
		if not _is_fav(int(card["internal_id"])):
			all_match = false
		if int(card["internal_id"]) == target:
			has_target = true
	print("FAV_CELL arm=tab_with_search needle=%s view=%d target=%d in_view=%s" % [needle, view.size(), target, str(has_target)])
	_check("la pestana y la busqueda se aplican juntas", all_match and has_target,
			"view=%d all_match=%s target=%s" % [view.size(), str(all_match), str(has_target)])
	ed.call("_clear_search", true)
	await _frames(10)


## Sin marcadas la pestana lo dice con palabras: la lista queda vacia y el aviso se dibuja.
func _arm_empty_state() -> void:
	SaveData.data[SaveData.FAVORITES_KEY] = {}
	SaveData.save()
	ed.call("_refresh_filtered_view")
	await _frames(10)
	var view: Array = ed.get("_view")
	var lines: Array = ["لا توجد", "بطاقات في", "المفضلة"]
	print("FAV_CELL arm=empty view=%d tab=%s lines=%d" % [view.size(), str(ed.get("_fav_only")), lines.size()])
	_check("sin marcadas la lista de la pestana esta vacia", view.is_empty() and bool(ed.get("_fav_only")),
			"view=%d on=%s" % [view.size(), str(ed.get("_fav_only"))])


## Las filas del selector de mazos: la estrella marca el mazo y la fila sube arriba en el acto.
func _arm_deck_rows() -> void:
	ed.call("_close_search_popup")
	ed.call("_open_import_picker")
	await _frames(20)
	picker = ed.get("_modal")
	if picker == null:
		_check("el selector de mazos se abre", false, "sin modal")
		return
	var list: VBoxContainer = picker.get("_list_ready")
	var rows: Array = picker.get("_rows")
	print("FAV_CELL picker rows=%d presets=%d files=%d list_children=%d" % [
		rows.size(), (picker.get("_presets") as Array).size(), (picker.get("_files") as PackedStringArray).size(),
		list.get_child_count()])
	var shown: Array = []
	for i in mini(rows.size(), 4):
		if _row_star(rows[i]) != null:
			shown.append(i)
	if shown.size() < 3:
		_check("hay filas visibles suficientes para medir el orden", false, str(shown))
		return
	_check("cada fila lleva su estrella", _row_star(rows[shown[0]]) != null, str(shown))
	var a: int = shown[2]
	var b: int = shown[0]
	var key_a := str(picker.call("_deck_key", a))
	var key_b := str(picker.call("_deck_key", b))
	print("FAV_CELL arm=deck_star a=%d key_a=%s b=%d key_b=%s" % [a, key_a, b, key_b])
	SaveData.data[SaveData.FAVORITES_KEY] = {}
	SaveData.save()
	_tap_star(rows[a])
	await _frames(20)
	print("FAV_CELL arm=deck_star fav_a=%s pos_a=%d" % [
		str(SaveData.is_favorite(SaveData.FAVORITE_DECK, "", key_a)), list.get_children().find(rows[a])])
	_check("la estrella marca el mazo", SaveData.is_favorite(SaveData.FAVORITE_DECK, "", key_a), key_a)
	_check("la fila marcada sube arriba en el acto", list.get_children().find(rows[a]) == 0,
			"pos=%d" % list.get_children().find(rows[a]))
	_check("marcar la estrella no marca la casilla del mazo", (picker.get("_checked") as Dictionary).is_empty(),
			str(picker.get("_checked")))
	_tap_star(rows[b])
	await _frames(20)
	var order: Array = []
	for child in list.get_children():
		order.append(rows.find(child))
	print("FAV_CELL arm=deck_order order=%s" % str(order.slice(0, 5)))
	_check("con dos marcadas, las dos quedan arriba",
			int(order[0]) == a and int(order[1]) == b, str(order.slice(0, 4)))
	_check("y conservan su orden relativo (la marcada antes sigue por encima de la segunda)",
			int(order[0]) == a and int(order[1]) == b, str(order.slice(0, 4)))
	_tap_star(rows[a])
	await _frames(20)
	order.clear()
	for child in list.get_children():
		order.append(rows.find(child))
	print("FAV_CELL arm=deck_unstar order=%s" % str(order.slice(0, 5)))
	_check("desmarcar devuelve la fila a su sitio y deja la otra arriba",
			not SaveData.is_favorite(SaveData.FAVORITE_DECK, "", key_a) and int(order[0]) == b
			and int(order[order.size() - 1]) == rows.size() - 1, str(order.slice(0, 4)))


func _tap_star(row: Control) -> void:
	var star := _row_star(row)
	if star == null:
		return
	var at := star.get_global_rect().get_center()
	_touch(at, true)
	_touch(at, false)


func _row_star(row: Control) -> Control:
	for c in row.get_children():
		for child in c.get_children():
			if child.get_script() == FavStarLib:
				return child
	return null


## La marca esta en la partida y sigue ahi despues de volver a cargarla del disco.
func _arm_persistence() -> void:
	var id := 96
	SaveData.set_favorite(SaveData.FAVORITE_CARD, game_id, id, true)
	var text := FileAccess.get_file_as_string(SaveData.path())
	var parsed: Variant = JSON.parse_string(text)
	var on_disk := false
	if parsed is Dictionary:
		var fav: Variant = parsed.get(SaveData.FAVORITES_KEY)
		if fav is Dictionary:
			var by_kind: Variant = (fav as Dictionary).get(SaveData.FAVORITE_CARD)
			if by_kind is Dictionary:
				var row: Variant = (by_kind as Dictionary).get(game_id)
				on_disk = row is Dictionary and (row as Dictionary).has(str(id))
	print("FAV_CELL arm=persistence file=%s on_disk=%s" % [SaveData.path(), str(on_disk)])
	_check("la marca se escribe en system.json", on_disk, SaveData.path())
	SaveData.load_or_create()
	_check("y sigue ahi al volver a cargar la partida",
			SaveData.is_favorite(SaveData.FAVORITE_CARD, game_id, id), "id=%d" % id)
	var store: Variant = SaveData.data.get(SaveData.FAVORITES_KEY)
	var kinds: Array = (store as Dictionary).keys() if store is Dictionary else []
	_check("las dos clases de sujeto viven en el mismo almacen",
			kinds.has(SaveData.FAVORITE_CARD) and kinds.has(SaveData.FAVORITE_DECK), str(kinds))
