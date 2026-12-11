extends Control
## Visor de una partida en directo. Dibuja lo que manda el anfitrion (PublicView) y nada mas: no hay
## motor aqui, ni memoria del duelo, ni cartas ocultas que mirar aunque quisiera.
##
## Lo importante de esta pantalla no es el tablero, es que el tablero no mienta. Si el emisor deja de
## dar senales, el estado pasa a CONGELADO y el aviso va encima del tablero, no en una esquina: un
## tablero viejo que parece vivo es peor que uno cerrado, porque el que mira discute con un amigo
## sobre una partida que termino hace dos minutos.
##
##   godot --path game res://scenes/duel/spectate_view.tscn -- --url=ws://127.0.0.1:10000 --code=123456
##   (--name=, --png=, --png-after-ms= y --size=WxH son para las pruebas)
##
## Tres formas de tablero que ya se probaron y por que no valen, para no repetirlas:
##   1. Once columnas en una fila con un minimo fijo de 64 px: en un telefono en vertical la fila pide
##      780 px, empuja la columna fuera de la pantalla y se recortan el LP, el estado y la ultima zona.
##   2. Once columnas con el minimo calculado del ancho: cabe, pero en vertical da cartas de 55 px
##      dentro de cajas altas y vacias, y los nombres se parten a media palabra.
##   3. Colocar las zonas con la geometria del juego y las leyendas creadas entre las zonas: la zona
##      vacia de una fila se dibuja encima de la leyenda de la fila de arriba y la tapa. Por eso ahora
##      van primero todas las zonas y despues todas las leyendas.
## La forma que vale es la de abajo: las coordenadas salen de DuelGeometry.zone, las dos filas del
## juego, el espejo del rival y la zona de campo en su lado, y la leyenda va debajo de la carta con
## sitio para dos lineas de nombre, para que las estadisticas queden en una fila recta.
##
## Un id que la base de datos no conoce se dibuja como "?" con la placa vacia, nunca como una zona
## vacia: un hueco se lee "aqui no hay carta" y una interrogacion se lee "no se que es". Es a
## proposito, no un fallo de carga que se pueda tapar.
##
## Un nombre de una sola palabra que no entra en la placa no se recorta con puntos suspensivos: el
## nombre es lo unico que identifica la carta, asi que "Shapesnatc..." identifica menos que la palabra
## partida. Se hace en este orden, y no en otro: primero la placa respira hacia el hueco entre columnas
## (28 px de hueco, la placa crece a lo sumo la mitad de su ancho y nunca pisa la vecina), luego esa
## leyenda baja el tamano de punto en punto con suelo en 8 px, y solo por debajo del suelo se parte.
## El suelo no es un adorno: en apaisado el tamano base ya es 8, asi que bajar la letra no puede
## arreglar nada por si solo (a 8 px "Shapesnatch" mide 50,0 px y la placa de la carta son 48,8).
## Medido con tests/duel_harness: base 12 y placa de 75 px deja "Interplanetary" en una linea a 10 px
## donde sin bajar la letra ocupa dos; una palabra de 34 letras se queda en el suelo y se parte.

const ZONES := 11
const MONSTER_ZONES := 5

## Pedido de volver: solo lo emite el boton que existe cuando el visor se abre desde dentro de la app
## (el boton "ver" del hub). Lanzado desde la linea de comandos no hay a donde volver.
signal exit_requested

var _client: SpectateClient
var _url := ""
var _code := ""
var _display_name := ""
## true cuando la escena la instancia la app con la sala ya elegida (open_match). Es lo unico que
## enciende el boton de volver: una prueba lanzada por linea de comandos no debe tenerlo.
var _in_app := false
var _shot_path := ""
var _shot_after_ms := 2500
## Tamano de lienzo pedido por una prueba (--size=720x1280). Vacio: el del proyecto.
var _want_size := Vector2i.ZERO
var _started_msec := 0
var _shot_taken := false

var _title: Label
var _status: Label
var _overlay: ColorRect
var _overlay_label: Label
var _boards: Array = []
var _counts: Array = []
var _slots: Array = [[], []]
## Los dos lienzos donde se colocan las zonas. Cada uno lleva el tablero de un jugador con las
## coordenadas del propio juego, no con una rejilla inventada para el visor.
var _fields: Array = []
## Una leyenda por zona, hermana de la zona y no hija: se coloca debajo de la carta.
var _captions: Array = [[], []]
## Tamano base de la leyenda de cada jugador, el que fija _fit_slots. Una leyenda puede bajarlo para
## que una palabra larga quepa entera, pero la fila de numeros se coloca siempre con este.
var _font_size: Array = [10, 10]


## Abre una sala concreta desde dentro de la app. Se llama ANTES de anadir la escena al arbol, para que
## _ready() construya el cliente con la sala ya puesta en vez de leer una linea de comandos que no existe.
func open_match(relay_url: String, room_code: String, display_name: String) -> void:
	_url = relay_url
	_code = room_code
	if display_name.strip_edges() != "":
		_display_name = display_name
	_in_app = true


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--url="):
			_url = arg.substr(6)
		elif arg.begins_with("--code="):
			_code = arg.substr(7)
		elif arg.begins_with("--name="):
			_display_name = arg.substr(7)
		elif arg.begins_with("--png="):
			# Deliberadamente no se llama --shot: autoload/debug.gd ya toma ese nombre y dispara su
			# propia captura al arrancar, antes de que llegue ningun tablero.
			_shot_path = arg.substr(6)
		elif arg.begins_with("--png-after-ms="):
			_shot_after_ms = int(arg.substr(15))
		elif arg.begins_with("--size="):
			var parts: PackedStringArray = arg.substr(7).split("x")
			if parts.size() == 2:
				_want_size = Vector2i(int(parts[0]), int(parts[1]))
	_started_msec = Time.get_ticks_msec()
	if _display_name == "":
		_display_name = _tr("متفرج", "Espectador", "Spectator")
	if _want_size != Vector2i.ZERO:
		# Una prueba puede pedir el lienzo de un telefono en vertical. Se cambia el tamano de diseno y
		# el de la ventana: con el estiramiento "keep" del proyecto basta uno de los dos para que el
		# tablero se dibuje en horizontal con bandas negras, que es justo lo que no queremos medir.
		get_window().content_scale_size = _want_size
		get_window().size = _want_size
	_build_ui()
	_client = SpectateClient.new()
	_client.snapshot_arrived.connect(_on_snapshot)
	_client.state_changed.connect(_on_state)
	if _url != "" and _code != "":
		_client.connect_to(_url, _code, _display_name)
	else:
		_set_status(_tr("بدون غرفة", "SIN SALA", "NO ROOM"), Color(0.9, 0.3, 0.3))
	_fit_slots.call_deferred()
	if _shot_path != "":
		_take_shot_when_ready()


func _process(_delta: float) -> void:
	if _client != null:
		_client.poll(Time.get_ticks_msec())
		_refresh_status()


# --- UI -----------------------------------------------------------------------------------------

func _build_ui() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.09)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	add_child(margin)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)

	var top := HBoxContainer.new()
	column.add_child(top)
	if _in_app:
		var back := Button.new()
		back.name = "Back"
		back.text = _tr("رجوع", "Volver", "Back")
		back.custom_minimum_size = Vector2(96, 44)
		back.pressed.connect(func() -> void: exit_requested.emit())
		top.add_child(back)
	_title = Label.new()
	_title.text = _tr("مباراة مباشرة", "Partida en directo", "Live match")
	_title.add_theme_font_size_override("font_size", 22)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_title)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 20)
	top.add_child(_status)

	for p in 2:
		var board := VBoxContainer.new()
		board.add_theme_constant_override("separation", 4)
		board.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(board)
		_boards.append(board)

		var head := HBoxContainer.new()
		board.add_child(head)
		var name_label := Label.new()
		name_label.name = "Name"
		name_label.add_theme_font_size_override("font_size", 18)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name_label)
		var lp_label := Label.new()
		lp_label.name = "LP"
		lp_label.add_theme_font_size_override("font_size", 18)
		head.add_child(lp_label)

		var field := Control.new()
		field.clip_contents = true
		field.size_flags_vertical = Control.SIZE_EXPAND_FILL
		field.custom_minimum_size = Vector2(0, 140)
		field.resized.connect(_fit_slots)
		board.add_child(field)
		_fields.append(field)
		var slots: Array = []
		for z in ZONES:
			var slot := _make_slot()
			field.add_child(slot)
			slots.append(slot)
		# Todas las zonas primero y todas las leyendas despues: una leyenda que se dibuja antes que la
		# fila de abajo queda tapada por ella.
		var captions: Array = []
		for z in ZONES:
			var caption := _make_caption()
			field.add_child(caption)
			captions.append(caption)
		_slots[p] = slots
		_captions[p] = captions

		var counts := Label.new()
		counts.add_theme_font_size_override("font_size", 13)
		board.add_child(counts)
		_counts.append(counts)

	# Un telefono en vertical no da 11 columnas de 64 px: sin esto la fila pide 780 px, empuja toda la
	# columna fuera de la pantalla y se recortan el LP, el estado y la ultima zona. El minimo se
	# recalcula con el ancho real en vez de quedarse en el de escritorio.
	resized.connect(_fit_slots)
	_fit_slots()

	_overlay = ColorRect.new()
	_overlay.color = Color(0.02, 0.02, 0.03, 0.72)
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.visible = false
	add_child(_overlay)

	_overlay_label = Label.new()
	_overlay_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_overlay_label.add_theme_font_size_override("font_size", 34)
	_overlay_label.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	_overlay.add_child(_overlay_label)


## Coloca las once zonas de cada jugador donde el juego las dibuja (DuelGeometry.zone): las dos filas
## del tablero, el orden de las columnas, el espejo del rival y la zona de campo en su lado. El visor
## no inventa una rejilla: si el jugador ve sus monstruos en una fila y sus magias y trampas en otra, el
## espectador ve lo mismo en el mismo sitio, y reconoce la partida que esta mirando.
func _fit_slots() -> void:
	# Durante la construccion cada lienzo avisa de su tamano antes de que exista el segundo.
	if _fields.size() < 2 or (_slots[0] as Array).is_empty() or (_slots[1] as Array).is_empty():
		return
	var game: String = _client.game if _client != null else ""
	var half: Vector2 = DuelGeometry.FIELD_SIZE * 0.5
	for p in 2:
		var field: Control = _fields[p]
		if field.size.x <= 1.0 or field.size.y <= 1.0:
			continue
		var bounds := _field_bounds(p, game)
		# Dos pasadas: la leyenda de la fila de abajo vive dentro del lienzo, asi que el alto que se
		# reparte entre las dos filas es el del lienzo menos la banda. Sin esto la ultima leyenda
		# queda cortada por el borde.
		var band: float = 34.0
		var scale: float = 0.0
		var font_size: int = 10
		for pass_i in 2:
			var h_avail: float = maxf(field.size.y - band, 1.0)
			scale = minf(field.size.x / bounds.size.x, h_avail / bounds.size.y)
			font_size = clampi(int(round(DuelGeometry.FIELD_SIZE.x * scale / 8.6)), 8, 12)
			band = float(font_size) * 1.35 * 3.0 + 2.0
		_font_size[p] = font_size
		var offset: Vector2 = -bounds.position * scale + (field.size - bounds.size * scale) * 0.5
		offset.y = -bounds.position.y * scale + 1.0
		for z in ZONES:
			var slot: PanelContainer = (_slots[p] as Array)[z]
			slot.position = offset + (DuelGeometry.zone(p, z, game) - half) * scale
			slot.size = DuelGeometry.FIELD_SIZE * scale
			var caption: Control = (_captions[p] as Array)[z]
			var line_h: float = float(font_size) * 1.35
			# La placa respira hacia el hueco entre columnas: a 8 px el suelo, "Shapesnatch" mide
			# 50 px y no entra en los 48,8 de la carta. El hueco es de 28 px y la placa crece a lo
			# sumo la mitad de su ancho, asi que nunca pisa la columna vecina.
			var pitch: float = float(DuelGeometry.COLUMNS[1] - DuelGeometry.COLUMNS[0]) * scale
			var pad: float = clampf((pitch - slot.size.x) * 0.5, 0.0, slot.size.x * 0.25)
			var cap_w: float = slot.size.x + pad * 2.0
			caption.position = slot.position + Vector2(-pad, slot.size.y + 1.0)
			caption.size = Vector2(cap_w, line_h * 3.0)
			var name_label: Label = caption.get_node("Name")
			name_label.add_theme_font_size_override("font_size", font_size)
			name_label.size = Vector2(cap_w, line_h * 2.0)
			var stats_label: Label = caption.get_node("Stats")
			stats_label.add_theme_font_size_override("font_size", font_size)
			stats_label.position = Vector2(0.0, line_h * 2.0)
			stats_label.size = Vector2(cap_w, line_h)
			_fit_one_word(p, z)


## El rectangulo que ocupan las once zonas de un jugador, en unidades del juego. Se mide en vez de
## escribirse a mano para que un cambio de geometria en el juego mueva tambien al visor.
func _field_bounds(p: int, game: String) -> Rect2:
	var half: Vector2 = DuelGeometry.FIELD_SIZE * 0.5
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for z in ZONES:
		var c: Vector2 = DuelGeometry.zone(p, z, game)
		lo = Vector2(minf(lo.x, c.x - half.x), minf(lo.y, c.y - half.y))
		hi = Vector2(maxf(hi.x, c.x + half.x), maxf(hi.y, c.y + half.y))
	return Rect2(lo, hi - lo)


func _make_slot() -> PanelContainer:
	var slot := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.11, 0.13, 0.17)
	style.border_color = Color(0.24, 0.28, 0.34)
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	slot.add_theme_stylebox_override("panel", style)
	var face := TextureRect.new()
	face.name = "Face"
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	slot.add_child(face)
	return slot


## La leyenda de una zona va debajo de la carta, como el nombre en el tablero del juego, no encima:
## dentro de la zona le robaba alto a la ilustracion y a este tamano eso se nota.
## El nombre tiene dos lineas reservadas siempre, aunque le sobre una: si el alto dependiera del texto,
## "Pyramid Turtle" empujaria su linea de estadisticas mas abajo que las de al lado y la fila de numeros
## dejaria de estar recta.
func _make_caption() -> Control:
	var block := Control.new()
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_label := Label.new()
	name_label.name = "Name"
	_style_caption(name_label)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	name_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	block.add_child(name_label)
	var stats_label := Label.new()
	stats_label.name = "Stats"
	_style_caption(stats_label)
	stats_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	stats_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	block.add_child(stats_label)
	return block


func _style_caption(label: Label) -> void:
	label.add_theme_color_override("font_color", Color(0.88, 0.9, 0.94))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _on_snapshot(snap: Dictionary) -> void:
	_title.text = "%s vs %s  ·  %s" % [_client.host_name, _client.guest_name,
		_tr("غرفة %s", "sala %s", "room %s") % _client.room_code]
	var players: Variant = snap.get("players", null)
	if not (players is Array) or (players as Array).size() < 2:
		return
	for p in 2:
		_draw_player(p, (players as Array)[p])


func _draw_player(p: int, player: Dictionary) -> void:
	var board: VBoxContainer = _boards[p]
	var head: HBoxContainer = board.get_child(0)
	(head.get_node("Name") as Label).text = str(_client.host_name if p == 0 else _client.guest_name)
	(head.get_node("LP") as Label).text = "LP %d" % int(player.get("lp", 0))
	(_counts[p] as Label).text = _tr("اليد %d   المجموعة %d   المقبرة %d   المنفي %d",
		"Mano %d   Mazo %d   Cementerio %d   Desterradas %d",
		"Hand %d   Deck %d   Grave %d   Banished %d") % [
		int(player.get("hand", 0)), int(player.get("deck", 0)),
		int(player.get("grave", []).size()), int(player.get("banished", 0))]
	var zones: Array = player.get("zones", [])
	for z in ZONES:
		var zone: Dictionary = zones[z] if z < zones.size() else {}
		_draw_zone(p, z, zone)


func _draw_zone(p: int, z: int, zone: Dictionary) -> void:
	var face: TextureRect = (_slots[p] as Array)[z].get_node("Face")
	var caption: Control = (_captions[p] as Array)[z]
	var name_label: Label = caption.get_node("Name")
	var stats_label: Label = caption.get_node("Stats")
	if not bool(zone.get("occupied", false)):
		face.texture = null
		name_label.text = ""
		stats_label.text = ""
		return
	if not bool(zone.get("face_up", false)):
		# The snapshot carries no identity for a set card, so there is nothing to draw but the back.
		face.texture = Assets.texture("common/mini/card_ura.png")
		name_label.text = _tr("مقلوبة", "boca abajo", "face down")
		stats_label.text = ""
		return
	var id: int = int(zone.get("id", 0))
	face.texture = CardDB.card_texture(id, true)
	name_label.text = CardDB.name_of(id)
	_fit_one_word(p, z)
	stats_label.text = "" if not zone.has("atk") else "%d/%d%s" % [
		int(zone.get("atk", 0)), int(zone.get("def", 0)),
		_tr(" دفاع", " DEF", " DEF") if bool(zone.get("defense", false)) else ""]


## Un nombre de una sola palabra que no cabe en la placa se baja de punto en punto hasta que entra
## (suelo 8 px) antes de partirse: "Shapesnatc/h" no identifica la carta, y recortarla con puntos
## suspensivos identifica menos todavia. Las de dos palabras se dejan partir, que ya tienen su linea
## reservada y no mueven la fila de numeros.
func _fit_one_word(p: int, z: int) -> void:
	var caption: Control = (_captions[p] as Array)[z]
	var name_label: Label = caption.get_node("Name")
	var base: int = int(_font_size[p])
	var text: String = name_label.text
	if text == "" or text.contains(" "):
		name_label.add_theme_font_size_override("font_size", base)
		return
	var font: Font = name_label.get_theme_font("font")
	var width: float = caption.size.x
	var size: int = base
	while size > 8 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	name_label.add_theme_font_size_override("font_size", size)


func _on_state(_state: int) -> void:
	_refresh_status()


func _refresh_status() -> void:
	if _client == null:
		return
	match _client.state:
		SpectateClient.State.WATCHING:
			if _client.quiet_without_beat(Time.get_ticks_msec()):
				# El relevo no manda latido: no se puede distinguir una partida tranquila de un emisor
				# muerto, asi que no se afirma ninguna de las dos. Ni "en vivo" ni "congelado".
				_set_status(_tr("SIN LATIDO", "SIN LATIDO", "NO HEARTBEAT"), Color(1, 0.8, 0.3))
				_show_overlay("")
			else:
				_set_status(_tr("مباشر", "EN VIVO", "LIVE"), Color(0.4, 0.9, 0.5))
				_show_overlay("")
		SpectateClient.State.STALE:
			var secs: float = float(_client.stale_for(Time.get_ticks_msec())) / 1000.0
			_set_status(_tr("متوقف", "CONGELADO", "FROZEN"), Color(1, 0.8, 0.3))
			_show_overlay(_tr("اللوحة متوقفة\nلا بيانات منذ %.0f ث",
				"TABLERO CONGELADO\nsin datos desde hace %.0f s",
				"BOARD FROZEN\nno data for %.0f s") % secs)
		SpectateClient.State.CONNECTING:
			_set_status(_tr("جار الاتصال", "CONECTANDO", "CONNECTING"), Color(0.8, 0.8, 0.8))
			_show_overlay("")
		SpectateClient.State.UNSUPPORTED:
			_set_status(_tr("غير مدعوم", "SIN SOPORTE", "UNSUPPORTED"), Color(1, 0.5, 0.3))
			_show_overlay(_tr("هذا الخادم لا يسمح بمشاهدة المباريات بعد",
				"Este servidor todavia no permite ver partidas",
				"This server does not allow watching matches yet"))
		SpectateClient.State.ENDED:
			_set_status(_tr("انتهت", "FIN", "OVER"), Color(1, 0.4, 0.4))
			_show_overlay(_tr("انتهت المباراة (%s)", "La partida termino (%s)",
				"The match ended (%s)") % _client.ended_reason)
		_:
			_set_status(_tr("بدون غرفة", "SIN SALA", "NO ROOM"), Color(0.8, 0.8, 0.8))
			_show_overlay("")


func _set_status(text: String, color: Color) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", color)


func _show_overlay(text: String) -> void:
	_overlay.visible = text != ""
	_overlay_label.text = text


# --- screenshot (tests) -------------------------------------------------------------------------

func _take_shot_when_ready() -> void:
	await get_tree().create_timer(float(_shot_after_ms) / 1000.0).timeout
	await RenderingServer.frame_post_draw
	if _shot_taken:
		return
	_shot_taken = true
	var image: Image = get_viewport().get_texture().get_image()
	var err: int = image.save_png(_shot_path)
	print("SPECTATE_SHOT %s %s" % [_shot_path, "ok" if err == OK else error_string(err)])
	get_tree().quit(0 if err == OK else 1)


# --- idioma -------------------------------------------------------------------------------------

## El proyecto no usa gettext: cada pantalla lleva su propia tabla de tres columnas y elige con
## Assets.lang. Las tres cadenas van juntas para que ninguna se quede atras al anadir un texto.
func _lang() -> String:
	var l: String = Assets.lang if is_instance_valid(Assets) else "e"
	return l if l in ["a", "s", "e"] else "e"


func _tr(a: String, s: String, e: String) -> String:
	var l := _lang()
	if l == "a":
		return a
	if l == "s":
		return s
	return e
