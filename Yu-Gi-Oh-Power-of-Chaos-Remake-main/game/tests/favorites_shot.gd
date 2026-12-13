extends Node
## Capturas de la funcion de favoritos, para mirar los pixeles:
##   fav_1_star_empty    la carta grande con la estrella vacia (esquina superior izquierda)
##   fav_2_star_tab      la misma carta marcada, y la pestana المفضلة del filtro ensenando solo esa
##   fav_3_empty         la pestana sin nada marcado: el aviso escrito, no una rejilla vacia
##   fav_4_deck_list     el selector de mazos con un mazo marcado arriba y los demas debajo
##
##   xvfb-run -a godot --path game res://tests/favorites_shot.tscn -- \
##       --data=/tmp/pdata --game=yugi --mobile-controls=true --out=/downloads/fav

var ed: Node = null
var ptr: Node = null
var out_prefix := "/downloads/fav"
var game_id := "yugi"


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _touch(p: Vector2, down: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.pressed = down
	t.position = p
	get_viewport().push_input(t, true)


func _tap(p: Vector2) -> void:
	_touch(p, true)
	_touch(p, false)
	await _frames(6)


func _find_editor(node: Node) -> Node:
	if node.has_method("_hit_at") and node.has_method("_card_center") and node.get("_fav_star") != null:
		return node
	for c in node.get_children():
		var found := _find_editor(c)
		if found != null:
			return found
	return null


func _ready() -> void:
	game_id = _arg("game", "yugi")
	out_prefix = _arg("out", out_prefix)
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
	Game.open_deck_editor(game_id)
	for i in 240:
		await get_tree().process_frame
		ed = _find_editor(get_tree().root)
		if ed != null:
			break
	if ed == null:
		printerr("!! FAV_SHOT deck editor never appeared")
		get_tree().quit(1)
		return
	for c in get_tree().root.get_children():
		if c.has_method("_scroll_drag"):
			ptr = c
			break
	await get_tree().create_timer(1.0).timeout

	# 1. la carta grande, con la estrella vacia
	await _tap(ed.call("_bag_center", 3))
	await _frames(30)
	print("FAV_SHOT 1 panel=%d star_visible=%s on=%s" % [
		int((ed.get("_detail_card") as Dictionary).get("internal_id", -1)),
		str(ed.get("_fav_star").visible), str(ed.get("_fav_star").on)])
	await _park_cursor()
	await _shot("1_star_empty")

	# 2. la misma carta marcada, con la pestana المفضلة encendida ensenando solo esa
	await _tap(ed.call("_fav_star_rect").get_center())
	await _frames(20)
	ed.call("_open_search_popup")
	await _frames(10)
	var btn: Button = ed.get("_filter_fav_btn")
	var rect: Rect2 = ed.call("_popup_control_rect", btn)
	await _tap(rect.get_center())
	await _frames(24)
	print("FAV_SHOT 2 fav=%s tab=%s view=%d label=%s" % [
		str(ed.get("_fav_star").on), str(ed.get("_fav_only")), (ed.get("_view") as Array).size(), btn.text])
	await _park_cursor()
	await _shot("2_star_tab")
	# 2b: cerrada la ventana, la lista ensena solo la marcada
	ed.call("_close_search_popup")
	await _frames(16)
	await _park_cursor()
	await _shot("2b_tab_list")

	# 3. la pestana sin nada marcado: el aviso escrito
	SaveData.data[SaveData.FAVORITES_KEY] = {}
	SaveData.save()
	ed.call("_refresh_filtered_view")
	ed.call("_update_filter_button_labels")
	await _frames(24)
	print("FAV_SHOT 3 view=%d tab=%s" % [(ed.get("_view") as Array).size(), str(ed.get("_fav_only"))])
	await _shot("3_empty")

	# 4. el selector de mazos con un mazo marcado arriba
	ed.call("_close_search_popup")
	ed.call("_open_import_picker")
	await _frames(24)
	var picker: Node = ed.get("_modal")
	if picker == null:
		printerr("!! FAV_SHOT no picker")
		get_tree().quit(1)
		return
	var rows: Array = picker.get("_rows")
	var scroll: ScrollContainer = picker.get("_scroll")
	# Una fila sin la estrella decorativa del nombre (los conjuntos listos del juego la llevan en
	# el texto), para que en la captura solo se vea la estrella de la funcion.
	# Una fila del medio de la ventana visible: en la captura se ve subir hasta arriba.
	var picked: int = 2 if rows.size() > 3 else 0
	print("FAV_SHOT 4 picked=%d label=%s" % [picked, str(rows[picked].get_child(0).get_child(2).text)])
	scroll.scroll_vertical = maxi(0, (picked - 1) * 74)
	await _frames(8)
	var star: Control = rows[picked].get_child(0).get_child(1)
	await _tap(star.get_global_rect().get_center())
	await _frames(20)
	scroll.scroll_vertical = 0
	await _frames(10)
	await _park_cursor()
	print("FAV_SHOT 4 picked=%d fav=%s pos=%d" % [picked,
		str(SaveData.is_favorite(SaveData.FAVORITE_DECK, "", str(picker.call("_deck_key", picked)))),
		(picker.get("_list_ready") as VBoxContainer).get_children().find(rows[picked])])
	await _shot("4_deck_list")

	SaveData.data[SaveData.FAVORITES_KEY] = {}
	SaveData.save()
	print("FAV_SHOT done")
	get_tree().quit()


## Aparta el puntero de la pantalla: la estrella se mira sin una mano encima.
func _park_cursor() -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(400, 588)
	motion.global_position = motion.position
	get_viewport().push_input(motion, true)
	ed.set("_mouse", Vector2(400, 588))
	await _frames(12)


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path := "%s_%s.png" % [out_prefix, tag]
	img.save_png(path)
	print("FAV_SHOT saved %s %s" % [path, str(img.get_size())])
