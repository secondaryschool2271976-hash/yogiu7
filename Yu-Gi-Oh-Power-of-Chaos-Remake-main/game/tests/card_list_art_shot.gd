extends Node
## Dev tool: abre la LISTA DE CARTAS real, busca un nombre y fotografia la rejilla, para ver el
## arte nuevo en el sitio donde el jugador lo mira. Ademas imprime, por cada busqueda, los primeros
## ids de la rejilla con su campo image, que es lo que se esta viendo en la foto.
##   godot --path game res://tests/card_list_art_shot.tscn -- --data=... --out=/tmp/art --size=800x600

var _out := "/tmp/art"
var _size := Vector2i(800, 600)
var _game := "yugi"
var _queries := ["Dark Magician", "Kanan", "Zera", "Obelisk", "Polymerization"]

func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback

func _ready() -> void:
	_out = _arg("out", _out)
	_game = _arg("game", _game)
	var q := _arg("queries", "")
	if q != "":
		_queries = Array(q.split(","))
	var size_arg := _arg("size", "")
	if size_arg != "":
		var parts := size_arg.split("x")
		_size = Vector2i(int(parts[0]), int(parts[1]))
	# El idioma se puede pedir por argumento: la prueba del contrato de arte necesita la MISMA
	# tarjeta en ingles y en arabe, y fijarlo a "a" hacia que las dos fotos fueran la misma.
	var lang_arg := _arg("lang", "")
	Assets.lang = lang_arg if lang_arg != "" else "a"
	print("ART_LANG lang=%s" % Assets.lang)
	# Sin la carta en la coleccion la rejilla pinta el dorso, y una prueba de arte sobre un dorso no
	# prueba nada. --own=id1,id2 la mete antes de abrir la lista.
	var own_arg := _arg("own", "")
	if own_arg != "":
		for part in own_arg.split(","):
			if part.strip_edges().is_valid_int():
				SaveData.add_card(int(part.strip_edges()), 1)
		print("ART_OWN seeded=%s" % own_arg)
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	DisplayServer.window_set_size(_size)
	get_tree().root.size = _size
	Game.open_card_list(_game)
	var list: Node = null
	for i in 120:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n != self and n.has_method("_rebuild") and n.has_method("_set_page"):
				list = n
				break
		if list != null:
			break
	if list == null:
		printerr("!! ART_SHOT card list never appeared")
		get_tree().quit(1)
		return
	await get_tree().create_timer(0.6).timeout
	var saved := 0
	for query in _queries:
		list.set("_search_query", "" if str(query) == "-" else CardDB.normalize_search_text(str(query)))
		list.call("_rebuild")
		list.call("_set_page", 0, false)
		# Las texturas de la rejilla se piden en diferido: sin esta espera la foto ensena el reverso
		# de la carta, que es "aun no cargada" y no "sin arte". La sonda tiene que preguntar lo
		# mismo que pregunta el producto: _mini() llama a card_texture(id, true, true), y con
		# allow_defer el reverso llega como textura valida, asi que "no es null" no significa lista.
		var ura: Texture2D = Assets.texture("common/mini/card_ura.png")
		for i in 240:
			await get_tree().process_frame
			var pending := 0
			for c2 in list.get("_cards"):
				var t2 := CardDB.card_texture(int(c2.get("internal_id", 0)), true, true)
				if t2 == null or t2 == ura:
					pending += 1
			if pending == 0:
				break
		await get_tree().create_timer(0.4).timeout
		var cc: Array = list.get("_cards")
		if cc.size() > 0:
			var c0: Dictionary = cc[0]
			var i0 := int(c0.get("internal_id", 0))
			var ta := CardDB.card_texture(i0, true, true)
			var tb := CardDB.card_texture(i0, true)
			print("ART_SHOT tex id=%d defer=%s defer_is_ura=%s nodefer=%s nodefer_is_ura=%s image=%s arab=%s" % [
				i0, str(ta), ta == ura, str(tb), tb == ura,
				str(c0.get("image", null)), str(c0.get("arab_image", null))])
		var cards: Array = list.get("_cards")
		var first: Array[String] = []
		for i in mini(6, cards.size()):
			var c: Dictionary = cards[i]
			var names: Dictionary = c.get("names", {})
			first.append("%d:%s:%s" % [int(c.get("internal_id", 0)),
				str(names.get("eng", "")).substr(0, 18), str(c.get("image", null)).substr(0, 22)])
		print("ART_SHOT query=[%s] cells=%d page=%s pages=%s counter=%s first=%s" % [query, cards.size(),
			str(list.get("_page")), str(list.get("_pages")), str(list.get("_total_all")) + "/" + str(list.get("_owned_count")), " | ".join(first)])
		await _shot("%s" % str(query).replace(" ", "_"))
		saved += 1
	print("ART_SHOT ok %d files" % saved)
	get_tree().quit()

func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path := "%s_%dx%d_%s.png" % [_out, _size.x, _size.y, tag]
	img.save_png(path)
	print("ART_SHOT saved ", path, " ", img.get_size())
