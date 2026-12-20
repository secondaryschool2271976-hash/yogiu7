extends "res://scenes/duel/replay_viewer.gd"
## Partida humana: reutiliza el tablero del visor y responde al motor original.
## El mazo activo se lee; esta escena no guarda premios ni modifica la partida.

var _source := ""
var _event_pos := 0
## Peticion ui_request ya avisada (ninguna rutina portada la usa ya; 56a460 usa cursor y cuadros).
var _ui_reported := false
## Clics desde el ultimo fotograma del motor (0x200 izquierdo, 0x100 derecho; ver 0x5407f0).
var _press_bits := 0
## Probe hook (tests only): --probe-phase=N forces the phase hover; -1 keeps normal behaviour.
var _probe_phase := -1
var _chat_panel: CanvasLayer = null
var _chat_touch_finger := -1
## True when the press on the rail was run by the panel itself (handle_tap), so the release is ours too.
var _chat_tap_owned := false
var _press_last_msec := 0
# A PRESS THAT WAS DELIVERED AND NOT YET CONSUMED (2026-12-17). Kept apart from _press_bits on purpose: _press_bits is
# what :734-736 reads to FORCE a step online, so a press left in it would force one step per frame for the whole
# buffer. The held copy is delivered again on the next real step and forces nothing.
var _press_held := 0
var _press_held_msec := 0
## Last phase plate under the pointer and the process frame it was seen on. A touch click arrives
## a couple of frames after the finger lands, by which time a stale card hover can have hidden the
## plate; the press is paired with the plate seen in the last PHASE_PRESS_GRACE_FRAMES frames, only
## while the pointer has not moved since (a pointer that left the plate must not click it).
var _ph_seen := -1
var _ph_seen_frame := -100
var _ph_seen_pos := Vector2.ZERO
const PHASE_PRESS_GRACE_FRAMES := 3
const PRESS_BUFFER_MS := 1000
## Ventana de la lista de seleccion (duel_list_window.gd) mientras existe.
var _list_window: Node2D = null
## El diccionario duel.list_open con el que se construyo _list_window. El motor crea uno
## nuevo por cada lista que abre (duel/core/duel_port_a.gd:896), asi que la identidad del
## diccionario dice si la ventana sigue sirviendo a la lista que el motor tiene delante.
var _list_window_src: Dictionary = {}
## Panel de fases (objeto DAT_005af874, 0x4614b0): phase.txt da las posiciones x*1000+y
## (207,49+82n) de las hojas pha_s_* (2x2 celdas de 40x90) y las tiras de volteo pha_b_*/pha_r_*
## (9 celdas de 40x90) usadas al cambiar de jugador.
const PHASE_ORIGIN := Vector2(207, 49)
const PHASE_STEP := 82
const PHASE_CELL := Vector2(40, 90)
var _ph_clock := 0.0
static var _phase_add_material: CanvasItemMaterial
var _ph_blend := NativeBlend.new()   # fundido y pulso de la ficha de la fase entre ticks
## Ticks nativos pendientes para el motor (un paso de 53dbf0 por tick).
var _engine_clock := 0.0
## El motor compartido completa op14 al emitirlo; Kaiba aun debe consumir
## la vuelta de acuse405450 despues de retirarse el objeto.
var _start_banner_ack := false
var _phase_mask: Image
## `start_options`: opciones de 0x5418a0 (bit 0 = quien empieza) que deja el piedra-papel-tijera
## en DAT_005af770; -1 = sin janken (empieza la CPU, como hasta ahora).
var _start_options := -1
var _replay_decks: Array[Dictionary] = []
var _replay_options := 0
var _replay_seed := 0
## Duelo LAN (Game.duel_mode 3 con sesion activa).
var _lan := false
## Online peer build, kept in the gap between both monster rows.
var _peer_pill: ColorRect
var _peer_build: Label
var _peer_local_stamp := ""
var _peer_displayed_stamp := ""
const PEER_STRIP_RECT := Rect2(355, 283, 340, 20)
## Card Effect Test Core: este dispositivo controla los dos lados del duelo normal.
var _hot_seat := false
## Cartel de espera del rival en red (Joey 456360).
var _wait_label: DuelWaitLabel = null
## Debounce of the "waiting for opponent" banner and of the paused HUD caption: net_waiting() and the presentation state
## flip from frame to frame while the opponent plays, which made the text flicker. On after 0.25 s steady, off after 0.6 s steady.
var _wait_on_t := 0.0
var _wait_off_t := 0.0
var _wait_shown := false
const ONLINE_TURN_LIMIT_SEC := OnlineTurnTimer.TURN_LIMIT_SEC
const ONLINE_OPPONENT_GRACE_SEC := OnlineTurnTimer.OPPONENT_GRACE_SEC
## Reloj del duelo en red (turno propio, respuesta a una carta del rival y espera del rival).
var _online_timer := OnlineTurnTimer.new()
var _online_timer_enabled := false
var _online_turn_left := ONLINE_TURN_LIMIT_SEC
## Tiempo que le queda al rival, contado desde este lado.
var _online_opp_left := ONLINE_TURN_LIMIT_SEC
var _online_turn_owner := -1
var _online_auto_ending := false
var _online_auto_tick := 0
var _online_resp_auto_decline := false
var _online_timer_paused := false
## Ultimo paquete recibido y ultimo paso del motor vistos por el reloj (progreso del rival).
var _online_rx_seen := 0
var _online_exec_seen := -1
var _forfeit_handled := false
## Disconnect window: the rival dropped, count down Lan.PEER_GRACE_MSEC from the last packet, then the forfeit win. No rejoin exists yet.
var _grace_active := false
var _grace_label: Label = null
var _grace_shown := -1
## Transport lost on THIS side with the duel undecided (a relay restart, a dead socket): the notice over the frozen board,
## or null. The other side is deliberately offered no rejoin, so this one must not promise one either.
var _lost_notice: CanvasLayer = null
var _online_timer_panel: Control = null
var _online_timer_border: ColorRect = null
var _online_timer_who_label: Label = null
var _online_timer_label: Label = null
var _online_timer_bar: ColorRect = null
var _online_timer_bar_w := 76.0
var _online_rtt_label: Label = null
var _resume_snapshot: Dictionary = {}
var _cached_resume_snapshot: Dictionary = {}
var _last_saved_executed := -1


func _init(game_id: String, start_options := -1, resume_snapshot: Dictionary = {}) -> void:
	super(game_id, "demo")
	_phase_layer = Node2D.new()
	_start_options = start_options
	_resume_snapshot = resume_snapshot


func _create_duel() -> Duel:
	return Duel.create(Paths.data_dir, game)


func _prepare_duel_decks(decks: Array[Dictionary]) -> Array[Dictionary]:
	return decks

## Offline player deck source. The deck built in the deck editor is SaveData decks[game]; a ready-made
## preset file may override it. Returns {deck, kind, path, error}; kind is "preset", "active" or "original",
## plus "copy_limit" when the saved deck holds more copies of a card than the native limit allows. A
## copy-limit deck is refused, never pruned: SaveData keeps it exactly as the player left it.
static func resolve_offline_player_deck(active: Dictionary, game := "") -> Dictionary:
	if game != "":
		var overruns: Array = SaveData.deck_copy_overruns(game, active)
		if not overruns.is_empty():
			return {"deck": {}, "kind": "copy_limit", "path": "", "error": "deck_copy_limit", "cards": overruns}
	var size: int = active.get("main", []).size()
	if size >= 40 and size <= 80:
		return {"deck": {"main": PackedInt32Array(active.get("main", [])), "side": PackedInt32Array(active.get("side", [])),
				"fusion": PackedInt32Array(active.get("fusion", []))}, "kind": "active", "path": "", "error": ""}
	# The editor deck cannot be used: say so instead of silently duelling with the starter deck.
	return {"deck": {}, "kind": "error", "path": "", "error": "deck_size_%d" % size}


## The rival's name for the deck-source line. A ready-made preset that names a ladder deck has no file
## name to show ("preset:newladder:yugi:8:1"), so it prints its own label instead of that path.
func _rival_name() -> String:
	if RivalDeckChoice.is_preset_path(Game.rival_deck):
		for g: String in ["yugi", "kaiba", "joey"]:
			for raw: Variant in RivalDeckChoice.PRESET_DECKS.get(g, []):
				var e: Dictionary = raw
				if str(e.get("path", "")) == Game.rival_deck:
					if Assets.lang == "a":
						return str(e.get("ar", ""))
					if Assets.lang == "s":
						return str(e.get("es", ""))
					return str(e.get("en", ""))
	return Game.rival_deck.get_file()


## The refusal shown when the saved deck holds more copies of a card than the native limit allows:
## which card, how many copies, and the limit. "" when the deck is fine. `short` is the deck editor
## header line; the long form is the dialog shown when the duel refuses to start.
static func deck_refusal_text(game: String, active: Dictionary, short := false) -> String:
	var overruns: Array = SaveData.deck_copy_overruns(game, active)
	if overruns.is_empty():
		return ""
	var parts := PackedStringArray()
	for entry: Dictionary in overruns:
		var card_name := CardDB.name_of(int(entry.get("id", 0)))
		var copies := int(entry.get("copies", 0))
		var limit := int(entry.get("limit", 0))
		if Assets.lang == "a":
			parts.append("%s ×%d (الحد %d)" % [card_name, copies, limit])
		elif Assets.lang == "s":
			parts.append("%s ×%d (límite %d)" % [card_name, copies, limit])
		else:
			parts.append("%s ×%d (limit %d)" % [card_name, copies, limit])
	var joined := ", ".join(parts)
	if short:
		if Assets.lang == "a":
			return "لا يمكن بدء المبارزة: " + joined
		elif Assets.lang == "s":
			return "El duelo no puede empezar: " + joined
		return "Duel can't start: " + joined
	var lines := PackedStringArray()
	if Assets.lang == "a":
		lines.append("لا يمكن بدء المبارزة: في مجموعتك نسخ أكتر من الحد المسموح.")
		for entry: Dictionary in overruns:
			lines.append("• %s: %d نسخة، الحد %d" % [CardDB.name_of(int(entry.get("id", 0))), int(entry.get("copies", 0)), int(entry.get("limit", 0))])
		lines.append("افتح محرر المجموعات، شيل النسخ الزيادة، وجرب تاني.")
	elif Assets.lang == "s":
		lines.append("El duelo no puede empezar: tu mazo tiene más copias de las que permite el límite.")
		for entry: Dictionary in overruns:
			lines.append("• %s: %d copias, el límite es %d" % [CardDB.name_of(int(entry.get("id", 0))), int(entry.get("copies", 0)), int(entry.get("limit", 0))])
		lines.append("Abre el editor de mazos, quita las copias de más y vuelve a intentarlo.")
	else:
		lines.append("The duel can't start: your deck has more copies of a card than the limit allows.")
		for entry: Dictionary in overruns:
			lines.append("• %s: %d copies, the limit is %d" % [CardDB.name_of(int(entry.get("id", 0))), int(entry.get("copies", 0)), int(entry.get("limit", 0))])
		lines.append("Open the Deck Editor, remove the extra copies, then try again.")
	return "\n".join(lines)

## Deck problems stop the duel before it is built. Show a readable, wrapped dialog over the board and
## return to the title menu when it is dismissed; the scene is never left frozen with no duel running.
## n >= 0 is the current editor deck size; n == -1 means the original deck data is missing;
## n == -2 means both duel decks could not be prepared.
func _deck_error_dialog(n: int) -> void:
	var text := ""
	if n >= 0:
		text = ("لا يمكن بدء المبارزة: مجموعتك في محرر المجموعات تحتاج من 40 إلى 80 بطاقة (الحالية %d).\nافتح محرر المجموعات، عدّل مجموعتك، ثم حاول مرة أخرى." % n) if Assets.lang == "a" else (("No se puede empezar el duelo: tu mazo del editor necesita entre 40 y 80 cartas (ahora %d).\nAbre el editor de mazos, ajústalo y vuelve a intentarlo." % n) if Assets.lang == "s" else ("The duel can't start: your deck in the Deck Editor needs 40 to 80 cards (currently %d).\nOpen the Deck Editor, fix your deck, then try again." % n))
	elif n == -1:
		text = ("لا يمكن بدء المبارزة: مجموعة اللعبة الأصلية لـ %s غير موجودة." % game) if Assets.lang == "a" else (("No se puede empezar el duelo: falta el mazo original de " + game + ".") if Assets.lang == "s" else ("The duel can't start: the original " + game + " deck data is missing."))
	else:
		text = "تعذر تجهيز مجموعتي المبارزة." if Assets.lang == "a" else ("No se pudieron preparar los dos mazos del duelo." if Assets.lang == "s" else "Could not prepare both duel decks.")
	_show_deck_error_text(text)


## Ready text for a deck that cannot start for a reason other than its size (a card over its copy
## limit). Same panel, same way back to the title menu.
## El motor dice el MOTIVO ("empty" o "unresolved:<ids>"); aqui se convierte en la frase que lee
## el jugador, con el nombre de la carta. Y si hay un parche descargado esperando, la frase es la
## otra: esa carta existe, esta a un reinicio - que es el caso que el jugador describio (baja el
## parche, entra a un duelo, mano vacia, derrota; sale y vuelve a entrar y esta bien).
func _deck_refusal_phrase(marker: String, for_rival := false) -> String:
	var lang := Assets.lang
	if for_rival:
		# El mazo que falla es el del RIVAL: el jugador no puede arreglarlo, asi que la frase no le
		# manda al editor ni le dice que su dike esta mal.
		if marker == "empty":
			if lang == "a":
				return "ديك الخصم وصل فاضي، فالمبارزة مش هتبدأ. مفيش حاجة تتصلح من عندك."
			elif lang == "s":
				return "El mazo del rival llego vacio, asi que el duelo no puede empezar. No hay nada que arreglar de tu lado."
			return "The rival's deck arrived empty, so the duel cannot start. There is nothing to fix on your side."
		var rnames := PackedStringArray()
		for part in marker.trim_prefix("unresolved:").split(",", false):
			var rcid := int(part)
			var rnm := str(CardDB.name_of(rcid, lang))
			rnames.append(rnm if rnm != "" and rnm != "?" else str(rcid))
		var rjoined := ", ".join(rnames)
		if lang == "a":
			return "ديك الخصم فيه بطاقة النسخة اللي عندك ما تعرفهاش: %s. المبارزة مش هتبدأ، ومفيش حاجة تتصلح من عندك." % rjoined
		elif lang == "s":
			return "El mazo del rival tiene una carta que esta version no reconoce: %s. El duelo no puede empezar, y no hay nada que arreglar de tu lado." % rjoined
		return "The rival's deck has a card this version cannot read: %s. The duel cannot start, and there is nothing to fix on your side." % rjoined
	if marker == "empty":
		if lang == "a":
			return "الديک فاضي — مفيش بطاقات تتحمل، فالمباراة مش هتبدأ. راجع الديک في محرر الأديک."
		elif lang == "s":
			return "El mazo esta vacio: no hay cartas que cargar, asi que el duelo no puede empezar. Revisa el mazo en el editor."
		return "The deck is empty: there are no cards to load, so the duel can't start. Check the deck in the deck editor."
	var names := PackedStringArray()
	for part in marker.trim_prefix("unresolved:").split(",", false):
		var cid := int(part)
		var nm := str(CardDB.name_of(cid, lang))
		names.append(nm if nm != "" and nm != "?" else str(cid))
	var joined := ", ".join(names)
	var pending: bool = PatchFetch != null and PatchFetch.patch_pending()
	if pending:
		if lang == "a":
			return "الديک فيه بطاقة مش في النسخة اللي شغالة دلوقتي: %s. فيه تحديث نزّل خلاص ومستني تشغيل تاني — اقفل اللعبة وافتحها تاني وجرب المباراة." % joined
		elif lang == "s":
			return "Tu mazo tiene una carta que esta version en marcha no trae: %s. Ya hay una actualizacion descargada esperando: cierra el juego, vuelve a abrirlo y prueba el duelo." % joined
		return "Your deck has a card this running version doesn't have: %s. An update has already downloaded and is waiting: close the game, open it again, then try the duel." % joined
	if lang == "a":
		return "الديک فيه بطاقة مش موجودة في النسخة دي: %s. المباراة مش هتبدأ لحد ما تشيلها." % joined
	elif lang == "s":
		return "Tu mazo tiene una carta que esta version no trae: %s. El duelo no puede empezar hasta que la quites." % joined
	return "Your deck has a card this version doesn't have: %s. The duel can't start until you remove it." % joined


## `to_editor` manda al editor de mazos en vez del titulo: el mensaje que lo llama dice que
## carta falta, y el unico sitio donde se arregla es el editor.
func _show_deck_error_text(text: String, to_editor := false) -> void:
	set_process(false)
	var ok_text := "حسناً" if Assets.lang == "a" else ("Aceptar" if Assets.lang == "s" else "OK")
	var layer := CanvasLayer.new()
	layer.layer = 200
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	margin.add_child(box)
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(520, 0)
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", Color(0.93, 0.95, 1.0))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if Assets.lang == "a" else HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(lbl)
	var btn := Button.new()
	btn.text = ok_text
	btn.custom_minimum_size = Vector2(180, 44)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(btn)
	btn.pressed.connect(func() -> void:
		if is_instance_valid(Audio):
			Audio.play_sfx("%s/voice/internal/decide.wav" % game)
		if to_editor:
			Game.goto(load("res://scenes/deck_editor/deck_editor.gd").new(game))
		else:
			Game.open_title(game))


func _ready() -> void:
	if _visual != null:
		_visual.phase_gate_fn = Callable(self, "_phase_gate")
	var probe := Paths.cmdline_value("probe-phase")
	if probe != "":
		_probe_phase = probe.to_int()
	var dialogs: Variant = Assets.dialog_texts()
	_dialogs = dialogs if dialogs is Array else []
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.1)
	bg.size = Vector2(800, 600)
	# Sin esto el ColorRect se queda el raton y no llega a las ventanas modales (PocDialog).
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	add_child(BuildInfo.make_label(true))
	_setup_detail()
	# Nivel del duelista en el tablero. Se salta en LAN y en los escenarios de carta: ahi el
	# nivel del ladder no describe la partida, y las celdas del arnes no deben cambiar.
	if Game.duel_mode != 3 and Game.card_test_scenario.is_empty():
		var badge: Node2D = load("res://scenes/duel/duel_level_badge.gd").new()
		badge.name = "DuelLevelBadge"
		badge.setup_on_duel(game, Vector2(196, 540))
		add_child(badge)
	_setup_field()
	#481040: fases0xf0 (Kaiba/Yugi0xff), pilas0x100: las cartas tapan
	#el fondo opaco de las fichas que alcanza los primeros pixeles de las pilas.
	_setup_phase_panel()
	add_child(_board)
	_setup_cursor()
	_info = _label(Vector2(238, 66), Vector2(552, 22), 12)
	_log = _label(Vector2(240, 280), Vector2(300, 60), 12)
	_log.clip_text = true
	# El original no escribe turno, fase ni mensajes sobre el tablero: solo el panel de
	# fases, los cuadros y el panel de detalle. Estas etiquetas solo se usan si faltan datos.
	_info.visible = false
	_log.visible = false
	_peer_local_stamp = BuildInfo.text().strip_edges()
	_peer_pill = ColorRect.new()
	_peer_pill.position = PEER_STRIP_RECT.position - Vector2(5, 2)
	_peer_pill.size = PEER_STRIP_RECT.size + Vector2(10, 4)
	_peer_pill.visible = false
	_peer_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_peer_pill)
	_peer_build = _label(PEER_STRIP_RECT.position, PEER_STRIP_RECT.size, 12)
	_peer_build.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_peer_build.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_peer_build.autowrap_mode = TextServer.AUTOWRAP_OFF
	_peer_build.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_peer_build.text_direction = Control.TEXT_DIRECTION_RTL if Assets.lang == "a" else Control.TEXT_DIRECTION_LTR
	_peer_build.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_peer_build.visible = false
	_duel = _create_duel()
	if _duel == null:
		_log.text = "بيانات محرك المبارزة غير موجودة." if Assets.lang == "a" else ("Faltan los datos del motor de duelo." if Assets.lang == "s" else "Duel engine data is missing.")
		_log.visible = true
		return
	_hot_seat = ["yugi", "kaiba"].has(game) and bool(Game.card_test_scenario.get("hot_seat", false)) and Game.duel_mode == 0
	if _duel is Duel:
		_duel.hot_seat = _hot_seat
	if not _resume_snapshot.is_empty():
		if DuelResume.restore_duel(_duel, _resume_snapshot):
			_lan = false
			var raw_decks: Variant = _resume_snapshot.get("replay_decks", [])
			_replay_decks.clear()
			if raw_decks is Array:
				for deck_entry: Variant in raw_decks:
					if deck_entry is Dictionary:
						_replay_decks.append((deck_entry as Dictionary).duplicate(true))
			_replay_options = int(_resume_snapshot.get("replay_options", 0))
			_replay_seed = int(_resume_snapshot.get("replay_seed", 0))
			_ph_p = int(_resume_snapshot.get("ph_p", _duel.m.u16(0xa133f2) & 1))
			_ph_phase = int(_resume_snapshot.get("ph_phase", (_duel.m.u16(0xa133f2) >> 1) & 7))
			_ph_intro = 0x200
			_ph_fade = 0x100
			_last_saved_executed = _duel.executed
			_cached_resume_snapshot = _resume_snapshot.duplicate(true)
			var resume_mask_tex := Assets.texture("kaiba/duel/phase/ph_b_dr.png" if game == "kaiba" else "%s/duel/phase/pha_s_dr.png" % game)
			_phase_mask = resume_mask_tex.get_image() if resume_mask_tex != null else null
			_duel.input_right_held_query = func() -> bool: return PlatformInput.mouse_pressed(MOUSE_BUTTON_RIGHT)
			_setup_presentation(true)
			_visual._phase_player = _ph_p
			_visual._field_value = preload("res://scenes/duel/duel_field_visual.gd").terrain(_duel)
			if _ph_phase == 3:
				_visual._battle = {"state": 1, "counter": 0, "p": _ph_p, "zone": -1}
				_visual._phase_was_battle = true
			_hand_positions.clear()
			_sync_hand_layout()
			_help = DuelHelp.new()
			_help.setup(game)
			add_child(_help)
			Audio.play_music(preload("res://scenes/duel/duel_music.gd").path(game, Game.duel_mode, _shown_lp()))
			_redraw()
			return
		DuelResume.clear()
		_resume_snapshot = {}
	# Deck.ydc y file/deck_y/k/j.txt convertidos por pocx; Joey no trae demos.ydr.
	var decks: Array[Dictionary] = []
	for name in ["starter_deck", "rival_deck"]:
		var original: Variant = Assets.read_json("%s/file/%s.json" % [game, name])
		if not original is Dictionary:
			push_error("Mazo original no encontrado: %s/file/%s.json" % [game, name])
			_deck_error_dialog(-1)
			return
		decks.append({"main": PackedInt32Array(original.get("main", [])), "side": PackedInt32Array(original.get("side", [])), "fusion": PackedInt32Array(original.get("fusion", []))})
	# Mazo de Yugi elegido por 0x437c60 al entrar desde el menu (cpu*.ydc convertido a json).
	var is_scenario := Paths.cmdline_value("scenario") != "" or not Game.card_test_scenario.is_empty()
	var rival: Variant = null
	if Game.rival_deck != "" and not is_scenario:
		if RivalDeckChoice.is_preset_path(Game.rival_deck):
			# A ready-made preset that names a ladder deck (see RivalDeckChoice.PRESET_PREFIX). Read
			# before the bare-newladder branch so a preset never falls through to it: this path is what
			# keeps a preset duel from crediting a ladder stage.
			rival = RivalDeckChoice.preset_deck(Game.rival_deck)
		elif NewLadder.is_new_path(Game.rival_deck):
			rival = NewLadder.deck_dict(Game.rival_deck)
		else:
			rival = RivalDeckChoice.load_my_deck(Game.rival_deck, game) if RivalDeckChoice.is_my_deck(Game.rival_deck) else Assets.read_json(Game.rival_deck)
	if rival is Dictionary:
		decks[1] = {"main": PackedInt32Array(rival.get("main", [])), "side": PackedInt32Array(rival.get("side", [])),
				"fusion": PackedInt32Array(rival.get("fusion", []))}
	var active: Dictionary = SaveData.data.get("decks", {}).get(game, {})
	var is_lan_mode := Game.duel_mode == 3 and Lan.active()
	# The offline player deck is always the deck built in the deck editor (SaveData decks[game]).
	var sel := resolve_offline_player_deck(active, game)
	if sel["kind"] == "active":
		decks[0] = sel["deck"]
		_source = (("مجموعتك النشطة · الخصم: " + _rival_name() if rival is Dictionary else "المجموعة الأصلية") if Assets.lang == "a" else (("Tu mazo activo · rival: " + _rival_name() if rival is Dictionary else "mazo original") if Assets.lang == "s" else ("Active deck · rival: " + _rival_name() if rival is Dictionary else "original deck")))
	elif is_lan_mode or is_scenario:
		# LAN duels and card-test scenarios bring their own decks further down: the editor deck never
		# gates them. Fall back to the original starter deck here, exactly like Abdo.58.
		_source = "المجموعات الأصلية (لا توجد مجموعة نشطة صالحة)" if Assets.lang == "a" else ("Mazos originales (sin mazo activo válido)" if Assets.lang == "s" else "Original decks (no valid active deck)")
	else:
		# Offline: the editor deck is the only player deck, so an out-of-range one cannot start a duel.
		# Say it in a readable dialog and go back to the menu instead of leaving a frozen board.
		if str(sel.get("kind", "")) == "copy_limit":
			_show_deck_error_text(deck_refusal_text(game, active))
		else:
			_deck_error_dialog(active.get("main", []).size())
		return
	decks = _prepare_duel_decks(decks)
	if decks.size() != 2:
		_deck_error_dialog(-2)
		return
	# Herramienta de desarrollo: --scenario=<nombre> prepara mano y campo (ver DuelScenario).
	var scenario: DuelScenario = null
	var scenario_name := Paths.cmdline_value("scenario")
	if scenario_name != "":
		scenario = DuelScenario.load_named(scenario_name)
		if scenario == null:
			printerr("Escenario no encontrado: ", scenario_name, " (disponibles: ", ", ".join(DuelScenario.list()), ")")
	elif not Game.card_test_scenario.is_empty():
		scenario = DuelScenario.from_dict(Game.card_test_scenario)
		scenario_name = "card_test"
		Game.card_test_scenario = {}
	var first := 1 if _start_options < 0 else _start_options
	# Con --ui-replay, la semilla del duel_start de la traza (la que el original pasa a 5418a0).
	var rand_seed := Debug.next_duel_seed()
	if rand_seed < 0:
		rand_seed = int(Time.get_unix_time_from_system()) & 0x7fffffff
	if scenario != null:
		decks = scenario.build_decks(decks)
		first = scenario.first
		if scenario.seed >= 0:
			rand_seed = scenario.seed
		_source = ("السيناريو: " if Assets.lang == "a" else ("Escenario: " if Assets.lang == "s" else "Scenario: ")) + scenario_name
		_scenario_start_phase = scenario.start_phase
		_scenario_start_turn = scenario.start_turn
		if _hot_seat:
			_source += " · " + ("التحكم بالجانبين" if Assets.lang == "a" else ("Ambos lados" if Assets.lang == "s" else "Both sides"))
	# Duelo LAN de Joey (D17, modo 3): mazo del rival recibido con 0xf004 y semilla de la
	# sesion (0xf005); cada lado se ve como jugador 0 y el rival llega por la red.
	_lan = Game.duel_mode == 3 and Lan.active()
	if _lan:
		var local_lan: Dictionary = Game.lan_local_deck
		if local_lan.get("main", []).size() >= 40:
			decks[0] = {"main": PackedInt32Array(local_lan.get("main", [])), "side": PackedInt32Array(local_lan.get("side", [])),
					"fusion": PackedInt32Array(local_lan.get("fusion", []))}
		var remote: Dictionary = Game.lan_rival_deck
		decks[1] = {"main": PackedInt32Array(remote.get("main", [])), "side": PackedInt32Array(remote.get("side", [])),
				"fusion": PackedInt32Array(remote.get("fusion", []))}
		rand_seed = Game.lan_seed
		if Lan.is_online():
			_source = ("مبارزة أونلاين ضد " if Assets.lang == "a" else ("Duelo Online contra " if Assets.lang == "s" else "Online Duel vs ")) + Lan.remote_name
		else:
			_source = ("مبارزة LAN ضد " if Assets.lang == "a" else ("Duelo LAN contra " if Assets.lang == "s" else "LAN Duel vs ")) + Lan.remote_name
		if scenario != null:
			printerr("Escenario ignorado en el duelo LAN")
			scenario = null
		_duel.start_network(decks, first, rand_seed, Lan)
		_duel.command_popping.connect(_on_command_popping)
		if _duel.deck_refusal != "":
			# El motor NO arranco (duel.gd _load_deck: f5418a0 no se llama). Antes esto solo se miraba
			# en la rama offline, asi que un duelo en red con un mazo que no carga dejaba un tablero
			# con el motor a cero, sin turno, sin resultado y sin una palabra que dijera por que, y al
			# rival esperando una partida que este lado no iba a jugar. Se cierra la sesion y se dice.
			_online_deck_refusal(_duel.deck_refusal, _duel.deck_refusal_player)
			return
		# Espectadores: solo el anfitrion emite la vista publica, y solo mientras el rele diga que
		# hay un observador enganchado (ver Lan._send_public_view). El invitado no emite nada: una
		# sola fuente, para que dos tableros no puedan contradecirse.
		if Lan.is_host:
			Lan.set_public_view_source(func() -> Dictionary: return PublicView.snapshot(_duel))
		_wait_label = DuelWaitLabel.new()
		_wait_label.setup(game)
		_online_timer_enabled = true
		add_child(_wait_label)
	else:
		_duel.start_normal(decks, first, rand_seed)
		if _duel.deck_refusal != "":
			# El mazo no se pudo cargar: el duelo NO empezo (duel.gd _load_deck). Se le dice que
			# carta falta y se vuelve al titulo, en vez de ensenar un tablero vacio con derrota.
			_show_deck_error_text(_deck_refusal_phrase(_duel.deck_refusal), true)
			return
	_replay_decks = decks
	_replay_options = first
	_replay_seed = rand_seed
	_warm_deck_art(decks)
	if scenario != null:
		for warning in scenario.apply(_duel):
			printerr("Escenario: ", warning)
	_ph_p = _duel.options & 1
	# Hoja con la que se comprueba el raton: pha_s_dr en Yugi, ph_b_dr (indice 0) en Kaiba.
	var mask_tex := Assets.texture("kaiba/duel/phase/ph_b_dr.png" if game == "kaiba" else "%s/duel/phase/pha_s_dr.png" % game)
	_phase_mask = mask_tex.get_image() if mask_tex != null else null
	_duel.input_right_held_query = func() -> bool: return PlatformInput.mouse_pressed(MOUSE_BUTTON_RIGHT)
	_setup_presentation(true)
	# Duelos en red (online o LAN): la presentacion acelerada aplica a todos los
	# juegos, no solo a Joey en red. The general pacing layer speeds every event;
	# net_fast still accelerates long move/summon queues on top.
	if _lan and _visual != null:
		_visual.net_fast = true
		_visual.set_online_pacing(true)
	_help = DuelHelp.new()
	_help.setup(game)
	add_child(_help)
	if _online_timer_enabled:
		_setup_online_timer_hud()
	if _lan:
		_chat_panel = preload("res://scenes/duel/duel_chat_panel.gd").new()
		add_child(_chat_panel)
	Audio.play_music(preload("res://scenes/duel/duel_music.gd").path(game, Game.duel_mode, _shown_lp()))
	_redraw()

## DEV ONLY: escenario que empieza en una fase concreta (ver DuelScenario.start_phase). -1 = apagado.
var _scenario_start_phase := -1
var _scenario_start_turn := -1
var _scenario_start_done := false
var _scenario_start_diag := 0

## Real-time budget for the scene-side watchdog above. Longer than the window's own floor (1.5 s) so the
## window still finishes its animation first when it can; this is the backstop for when it cannot.
const CLOSE_WATCH_SECONDS := 2.0
var _close_watch := 0.0
## Real time a window may go without advancing before the screen steps it. A healthy window advances at the
## native 30 Hz, so at 60 fps its counter moves every other frame and this never accumulates past ~33 ms.
## 100 ms is three native ticks: a live window cannot be pumped, and a frozen one is recovered in a tenth of
## a second. The window's own loop is never paused on purpose anywhere - not by a root dialog, not by the
## pause menu, not by a card animation (nothing in the tree sets get_tree().paused), so a window that has
## not moved for 100 ms is a window that cannot move.
const LIST_PUMP_SECONDS := 0.1
var _list_pump_seen := -1
var _list_pump_wait := 0.0
var _list_pump_logged := 0
## Same shape and same reason for the dialog box (duel_dialog_window.gd): its answer (_request_answer), its
## close countdown (_t) and, for the selection dialogs 8 and 9, the board selection it hands to the engine all live
## in its own native tick, reached only from its own clock. A box whose clock stops keeps drawing and keeps flashing
## a press while the engine is never answered - a prompt that shows and never applies. 100 ms is three native ticks,
## so a live box can never be pumped.
const DIALOG_PUMP_SECONDS := 0.1
var _dialog_pump_seen := -1
var _dialog_pump_wait := 0.0
var _dialog_pump_logged := 0


func _process(_delta: float) -> void:
	# _visual is built by the base screen after this scene's _ready, so the gate is attached here.
	if _visual != null and not _visual.phase_gate_fn.is_valid():
		_visual.phase_gate_fn = Callable(self, "_phase_gate")
	_perf_tick()
	if _duel == null or _forfeit_handled:
		return
	# OJO: escribir la fase NO entra en la fase. El motor entra en la End Phase por un paso propio
	# ({"op": "end_phase", "p": 0} en st_native, ver reborn_ra.json); un fixture que solo escribe 0xa133f2
	# parece una prueba de fase y no mide nada (medido en el carril HERO: 3153 Lady Heat quema 8000 -> 7600
	# con dos HEROs boca arriba, 7800 con uno, y ese quemado SI es una entrada de fase real). Este bloque
	# pone el ESTADO de arranque de la interfaz y del motor, no ejecuta la entrada: no sirve para probar
	# clausulas de entrada de fase.
	# DEV ONLY (escenario "start_phase"/"start_turn"): salta el primer turno del jugador a la fase pedida,
	# una vez que el motor esta en su Main Phase 1 con el tablero ya colocado. Apagado por defecto y sin
	# camino en un duelo normal: solo lo arma un JSON de escenario, y lo que un jugador veria si alguna vez
	# se activara es un duelo que se comporta como si fuera el turno 2 (el contador de turno manda en las
	# comprobaciones de fase y en las cartas que dependen del turno).
	if not _scenario_start_done and _scenario_start_phase >= 0 and _scenario_start_diag < 30:
		_scenario_start_diag += 1
		print("DEV diag turn_p=%d phase=%d handler=%d st=%d turn=%d ph=0x%x" % [_duel.m.u16(0xa133f2) & 1, (_duel.m.u16(0xa133f2) >> 1) & 7, _duel.m.u8(0xa16180), _duel.m.u8(0xa133f4), _duel.m.u16(0xa133f0), _duel.m.u16(0xa133f2)])
	if not _scenario_start_done and _scenario_start_phase >= 0 and (_duel.m.u16(0xa133f2) & 1) == 0 \
			and ((_duel.m.u16(0xa133f2) >> 1) & 7) == 2 and _duel.m.u8(0xa16180) == 5:
		_scenario_start_done = true
		if _scenario_start_turn > 0:
			_duel.m.set_u16(0xa133f0, _scenario_start_turn)
		_duel.m.set_u16(0xa133f2, (_duel.m.u16(0xa133f2) & ~0xe) | ((_scenario_start_phase & 7) << 1))
		# La escena guarda su propia copia de la fase (_ph_phase) y es la que decide si el campo acepta
		# clics; sin esto el motor esta en BP y la interfaz sigue en M1.
		_ph_phase = _scenario_start_phase & 7
		print("DEV scenario start: turn=%d phase=%d" % [_duel.m.u16(0xa133f0), (_duel.m.u16(0xa133f2) >> 1) & 7])
	if _lan:
		Lan._poll()
	if _grace_active:
		_tick_grace()
		return
	if _lan and not _finished and _result == null:
		if Lan.is_online() and bool(_duel.get("engine") != null and _duel.engine.get("surrender_requested")):
			_duel.engine.set("surrender_requested", false)
			_finish_online_forfeit_win("surrender", true)
			return
		if _online_timer_enabled and Lan.peer_forfeited and not _forfeit_handled:
			# El aviso llega con el socket todavia abierto. Se resuelve AQUI y no cuando el rival cierra,
			# porque la reclamacion de este lado (empate) necesita un socket por el que salir.
			_resolve_forfeit_notice()
			return
		if Lan.peer_surrendered:
			_finish_online_forfeit_win("surrender")
			return
		if Lan.peer_timed_out:
			# El rival se cerro el turno hasta el umbral y concedio: gano yo, y el cartel dice que se
			# le acabo el tiempo, no que se rindio.
			_finish_online_forfeit_win("timeout_peer")
			return
		var net_lost := Lan.terminated or (_duel.m.u8(0xa133f2) & 0x10) != 0
		if net_lost and _duel.winner() == 0:
			_handle_online_disconnect()
			return
	var vis_delta := _delta * (1.65 if _lan else 1.0)
	# Ka437f80 / Jo44dd00: los objetos de mascara1 solo avanzan con
	# sombreado apagado y contador0. El tick que crea op14 ya paso por aqui;
	# el que termina de cerrarlo sigue congelado y se reanuda en el siguiente.
	var mask_one_active: bool = _visual == null or not _visual._start_banner_shade
	if mask_one_active:
		_tick_card_stats(vis_delta)
	if _visual != null:
		_visual.pointer = _pointer_pos
	if mask_one_active:
		_ph_clock += NativeClock.ticks(vis_delta)
		while _ph_clock >= 1.0:
			_ph_clock -= 1.0
			_ph_blend.tick()
			_phase_panel_tick()
			if _duel.dialog_open.is_empty() and _duel.list_open.is_empty():
				_step_pointer()
		_ph_blend.fraction = _ph_clock
		_draw_phase_panel()
	# El original llama a 53dbf0 una vez por vuelta del bucle principal (NativeClock.HZ): el
	# motor da un paso por tick nativo, aunque la pantalla se dibuje mas a menudo.
	# Online (Joey): a burst of queued commands (Card Destruction discards/draws, tributes) runs the engine ticks faster.
	var engine_scale := 1.0
	if _lan and _duel is JoeyPresentationAdapter and (_duel as JoeyPresentationAdapter).net_burst():
		engine_scale = 4.0
	_engine_clock = minf(_engine_clock + NativeClock.ticks(vis_delta) * engine_scale, 4.0 * engine_scale)
	var steps := int(_engine_clock)
	_engine_clock -= steps
	if _help != null: _help.show_between(_engine_clock)
	var start_shade: bool = _visual != null and _visual._start_banner_shade
	var perf_pres := Time.get_ticks_usec()
	var presenting := _advance_visual(vis_delta)
	_perf_pres_us += Time.get_ticks_usec() - perf_pres
	if _lan:
		if _press_bits != 0 and not NetLatencyTrace.active():
			NetLatencyTrace.begin("action")
			_trace_exec = _duel.executed
		if presenting and not _was_presenting:
			NetLatencyTrace.mark("anim_begin")
		elif not presenting and _was_presenting:
			NetLatencyTrace.mark("anim_end")
		_was_presenting = presenting
		# La accion termina cuando el motor vuelve a pedir entrada al jugador local. En Joey ese
		# "me toca" NO es el test de DuelMem: el adaptador espeja 0xa16180 desde 0xa577fd, donde 1
		# significa esperar al jugador (joey_presentation_adapter.gd:560, :475-478), asi que
		# _waiting_for_player() es falso justo cuando si le toca. Y el cierre va AQUI: el que habia
		# al final de _process no se alcanza mientras la presentacion tiene la palabra (medido en un
		# duelo online de Joey: la accion abierta en la pulsacion no se cerraba nunca y el registro
		# salia con cabecera y cero lineas).
		var trace_waits := _waiting_for_player()
		if _duel is JoeyPresentationAdapter:
			trace_waits = (_duel as JoeyPresentationAdapter).waiting_for_player()
		# Solo se cierra cuando el motor ya ha ejecutado algo desde la pulsacion: en el mismo
		# fotograma de la pulsacion el adaptador de Joey todavia dice "me toca", y cerrar ahi deja
		# una accion de 0 ms sin marcas.
		if NetLatencyTrace.active() and trace_waits and not _trace_open and _duel.executed != _trace_exec:
			_trace_open = true
			NetLatencyTrace.finish("input_open")
		elif not trace_waits:
			_trace_open = false
	if game in ["yugi", "kaiba"] and start_shade and not _visual._start_banner_shade:
		_start_banner_ack = true
	if _wait_label != null:
		# 44ba10: sin cartel mientras hay objetos de presentacion activos.
		var raw_wait: bool = not presenting and _duel.net_waiting()
		if raw_wait:
			_wait_on_t += _delta
			_wait_off_t = 0.0
			if _wait_on_t >= 0.25:
				_wait_shown = true
		else:
			_wait_off_t += _delta
			_wait_on_t = 0.0
			if _wait_off_t >= 0.6:
				_wait_shown = false
		_wait_label.waiting = _wait_shown
	if _online_timer_enabled and not _finished and _result == null:
		_step_online_timer(_delta, presenting)
		if _forfeit_handled:
			return
	if presenting and _net_decouple_enabled() and _lan and _visual != null and _visual.only_effect_events_playing():
		# EXPERIMENT (default off): do not freeze the engine while only effect/chain/confirm
		# events animate. Invariants relied on: packets are still consumed in order by the same
		# engine steps (only their timing moves earlier); no move/summon/flip/battle visual is
		# playing, so no visual depends on engine state that the extra steps would change;
		# the presentation queue is untouched, so events still play in order.
		presenting = false
	if _lan and _duel is JoeyPresentationAdapter and not _finished:
		# Entrada de Joey en red, con pestillo. Se abre cuando el motor espera al jugador, no hay
		# carta viajando y el motor ya ha entregado todos sus eventos a la imagen; y NO se cierra
		# hasta que el motor acepta un comando. Un movimiento nuevo despues de la apertura no la
		# vuelve a cerrar: pertenece al mismo comando del que ya se le solto.
		if not _waiting_for_player():
			_joey_input_latch = false
		elif not _card_motion_busy() and _visual_event_pos >= _duel.events.size():
			_joey_input_latch = true
		if _joey_input_latch:
			presenting = false
		elif _card_motion_busy() or _visual_event_pos < _duel.events.size():
			# Carta viajando, o eventos del motor aun sin entregar a la cola (la cola se lee un
			# fotograma antes de que el paso los añada): se mantiene cerrada.
			presenting = true
	if presenting:
		if _lan and not _finished and not (_duel is JoeyPresentationAdapter):
			if _duel.has_method("f53eda0"):
				_duel.call("f53eda0")
		# El motor no lee el raton mientras la presentacion lo detiene: el clic
		# reciente se conserva un instante y se entrega al terminar la animacion.
		if steps > 0 and _press_bits != 0 and Time.get_ticks_msec() - _press_last_msec > PRESS_BUFFER_MS:
			_press_bits = 0
			_press_held = 0
		# En red el motor sigue avanzando mientras se reproduce el evento (ver NetResolveGate):
		# sin esto cada comando de una accion espera su animacion y la confirmacion del rival.
		if _lan and not _finished:
			_net_step_through(steps)
		return
	if _start_banner_ack:
		if steps > 0:
			_start_banner_ack = false
			_press_bits = 0
			_press_held = 0
		return
	if _finished:
		if _forfeit_handled:
			return
		# 53eda0 sin sesion (bit 4 de a133f2): el rival se fue; vuelta al titulo o victoria por abandono en online.
		if _lan and (_duel.m.u8(0xa133f2) & 0x10) != 0 and _duel.winner() == 0:
			_handle_online_disconnect()
			return
		if _online_timer_panel != null and is_instance_valid(_online_timer_panel):
			_online_timer_panel.visible = false
		_start_result()
		return
	if steps == 0:
		if _lan and (not Lan._incoming.is_empty() or _press_bits != 0):
			steps = 1
		else:
			return
	# El aviso de respuesta sin contestar se rechaza solo: en el turno del rival a los 25 s, y en MI
	# turno tambien (el reloj del aviso, no el de turno: OnlineTurnTimer). Solo cuando la ventana
	# abierta es el aviso; una decision propia no llega aqui con el flag puesto.
	if _online_resp_auto_decline:
		_press_bits = 0
		_press_held = 0
		_online_step_auto_end(steps, true)
		return
	if _online_auto_ending and (_duel.m.u16(0xa133f2) & 1) == 0:
		_press_bits = 0
		_press_held = 0
		_online_step_auto_end(steps, false)
		return
	var before := _duel.executed
	if not _duel.dialog_open.is_empty():
		# THE DIALOG BRANCH IS AGE-CHECKED ON THE SAME BUFFER (2026-12-17). A held press is delivered here because a
		# dialog may be the window the player was pressing into, but an answer is a DECISION, not a dropped press: if
		# the held copy is older than PRESS_BUFFER_MS this delivers 0 instead, so a dialog that opened a second later
		# from the opponent's action cannot be answered by a stale press.
		var dlg_deliver := _press_bits
		if dlg_deliver == 0 and Time.get_ticks_msec() - _press_held_msec <= PRESS_BUFFER_MS:
			dlg_deliver = _press_held
		_duel.set_frame_input(dlg_deliver, 0, _hover_input(), -1)
		_press_bits = 0
		_press_held = 0
		# 53dbf0 ejecuta la cola antes de540db0. Los selectores8/9 emiten
		# descartes/materiales mientras la ventana sigue ocupando la ranura.
		if int(_duel.dialog_open.get("type", 0)) in [8, 9]:
			for _i in range(steps):
				_perf_engine_step()
			_collect_visual_events()
			_redraw()
		# IF THE BOX STOPS ADVANCING, THE SCREEN STEPS IT (2026-12-19). Same shape as the list pump below and for
		# the same reason: the press is latched by the box's own _input, but the answer and the close are both
		# produced inside its own native tick, so a box whose clock stops can never answer and can never close.
		if _dialog_box != null and is_instance_valid(_dialog_box):
			var db_done: int = int(_dialog_box.get("_ticks_done"))
			if db_done == _dialog_pump_seen:
				_dialog_pump_wait += get_process_delta_time()
			else:
				_dialog_pump_wait = 0.0
				_dialog_pump_seen = db_done
			if _dialog_pump_wait >= DIALOG_PUMP_SECONDS:
				_dialog_pump_wait = 0.0
				# One line per box, not one per pump: this can run every three scene frames while a box is stalled.
				var db_id := int(_dialog_box.get_instance_id())
				if db_id != _dialog_pump_logged:
					_dialog_pump_logged = db_id
					CustomDuelOps.pick_trace_append("dialog pump: box has not advanced for %.2fs -> stepping its own tick (id=%d)" % [DIALOG_PUMP_SECONDS, db_id])
				if _dialog_box.has_method("pump_tick"):
					_dialog_box.call("pump_tick")
					# THE PUMPED TICK CAN CLOSE AND FREE THE BOX (found by running the cell, not by reading it):
					# the box answers and closes inside the tick this just ran, so reading its counter afterwards
					# raised "Cannot call method 'get' on a null value" at this line and aborted the rest of the
					# scene's _process for that frame. Guarded, nothing else changed.
					if is_instance_valid(_dialog_box):
						_dialog_pump_seen = int(_dialog_box.get("_ticks_done"))
		_show_dialog()
		return
	if not _duel.list_open.is_empty():
		# IF THE WINDOW STOPS ADVANCING, THE SCREEN STEPS IT (2026-12-19). The window's own animation and its
		# press handling both live inside its _frame(), reached from its own tick loop; if that loop stops being
		# entered, nothing in the window can recover itself and the list sits there with the engine answered.
		# This screen keeps running while the duel is alive, so it watches the window's frame counter and steps
		# the window's own frame when the counter has not moved for a few scene frames - the same code path the
		# window would have run, not a copy of it. A window that is advancing normally is never touched: three
		# scene frames at 60 Hz is 50 ms, less than two native ticks.
		if _list_window != null and is_instance_valid(_list_window):
			var lw_done: int = int(_list_window.get("_frames_done"))
			if lw_done == _list_pump_seen:
				_list_pump_wait += get_process_delta_time()
			else:
				_list_pump_wait = 0.0
				_list_pump_seen = lw_done
			if _list_pump_wait >= LIST_PUMP_SECONDS:
				_list_pump_wait = 0.0
				# One line per window, not one per pump: this can run every three scene frames for as long as the
				# window is stalled, and a flood would push the press and close lines out of the 32 KB trail.
				var lw_id := int(_list_window.get_instance_id())
				if lw_id != _list_pump_logged:
					_list_pump_logged = lw_id
					CustomDuelOps.pick_trace_append("pump: window has not advanced for %.2fs -> stepping its own frame (id=%d)" % [LIST_PUMP_SECONDS, lw_id])
				if _list_window.has_method("_frame"):
					_list_window.call("_frame")
					_list_pump_seen = int(_list_window.get("_frames_done"))
		# THE WATCHDOG (2026-12-19). A list that has been answered but has not finished closing keeps the
		# engine answered and the duel stopped: list_close has set "closing": true, list_open is still
		# non-empty, this branch keeps returning, _cursor_action() stays -1 and every press highlights and
		# does nothing. His phone showed exactly that, with the window still on screen. The window's own
		# floor (duel_list_window._process) cannot help if the window has stopped processing - it lives in
		# that window's _process. This one lives in the SCREEN's _process, which keeps running while the
		# duel is alive, and it is measured in real time from the scene's own delta, not from any clock.
		if bool(_duel.list_open.get("closing", false)):
			_close_watch += get_process_delta_time()
			if _close_watch > CLOSE_WATCH_SECONDS:
				# THE WINDOW'S OWN STATE, WRITTEN BY THE THING THAT IS STILL RUNNING (2026-12-19). The
				# diagnostics report is copied from the launcher's settings row (launcher_controls.gd:473),
				# so by then this duel screen is gone and a live "list window" section there would read
				# nothing. The only channel that survives is this trail, and the only moment worth recording
				# is when the watchdog finds the window still there: whether it is in the tree, whether it can
				# process, and where its close counter stopped. Every read here is guarded and none of them
				# changes anything.
				var lw_state := "window=none"
				if _list_window != null and is_instance_valid(_list_window):
					var lw_t: Variant = _list_window.get("t")
					lw_state = "window=process_mode=%d inside_tree=%s can_process=%s t=%s" % [
						int(_list_window.process_mode), str(_list_window.is_inside_tree()),
						str(_list_window.can_process()), str(lw_t)]
				CustomDuelOps.pick_trace_append("watchdog: list closing for %.2fs, %s -> list_gone" % [_close_watch, lw_state])
				if _list_window != null and is_instance_valid(_list_window):
					_list_window.set_process(false)
					_list_window.queue_free()
				_list_window = null
				_modal = null
				_close_watch = 0.0
				_duel.list_gone()
				return
		else:
			_close_watch = 0.0
		_show_list()
		return
	var hover := _hover_input()
	var phase_hover := _phase_hover()
	var frame_now := Engine.get_process_frames()
	if phase_hover >= 0:
		_ph_seen = phase_hover
		_ph_seen_frame = frame_now
		_ph_seen_pos = _pointer_pos
	elif (_press_bits & 0x200) != 0 and _ph_seen >= 0 and frame_now - _ph_seen_frame <= PHASE_PRESS_GRACE_FRAMES and _pointer_pos == _ph_seen_pos and game != "joey":
		phase_hover = _ph_seen
		hover = {}
		_ph_seen = -1
	# Hasta 6 pasos por fotograma tambien sin red: las cuentas atras del motor
	# (preparacion del ataque, relojes entre comandos) no esperan a la pantalla;
	# el bucle se corta en cuanto hay evento visual, ventana o turno del jugador.
	var max_loop_steps := maxi(steps, 6)
	for step_idx in range(max_loop_steps):
		if _lan:
			Lan._poll()
		if not _duel.ui_pending.is_empty():
			# No hay menus propios: una peticion asi seria un hueco del porte.
			if not _ui_reported:
				printerr("Peticion de interfaz sin ventana del original: ", _duel.ui_pending)
				_ui_reported = true
			break
		# 0x5407f0: los clics valen para un solo fotograma del motor.
		# THE PRESS IS DELIVERED AND KEPT UNTIL A STEP CONSUMES IT (2026-12-17), WITHOUT GIVING THE ONLINE PATH EXTRA
		# STEPS. It used to be cleared here before the step ran, so online - where :734-736 forces steps = 1 while
		# _press_bits != 0 - a press handed to a step that popped no command (net wait, presentation, mid-queue) was
		# spent on a step the engine never read: the reported "online selection dead". What is kept is a HELD COPY,
		# not the press itself: leaving _press_bits set would force one step per frame for the whole 1000 ms buffer
		# (:26) instead of one. The held copy is delivered on the next real step, dropped at delivery once it is older
		# than PRESS_BUFFER_MS (the same buffer :711 honours), and cleared when a step executes something - the offline
		# branch's own definition at :823-825.
		var deliver := _press_bits
		var deliver_msec := _press_last_msec
		if deliver == 0:
			deliver = _press_held
			deliver_msec = _press_held_msec
		if deliver != 0 and Time.get_ticks_msec() - deliver_msec > PRESS_BUFFER_MS:
			deliver = 0
			_press_held = 0
		_duel.set_frame_input(deliver, 0, hover, phase_hover)
		var confirm_mask := 0x201 if game == "joey" else 0x200
		var clicked := (deliver & confirm_mask) != 0
		if _press_bits != 0:
			_press_held = _press_bits
			_press_held_msec = _press_last_msec
			_press_bits = 0
		var exec_before_step := _duel.executed
		if not _perf_engine_step():
			_finished = true
		if _duel.executed != exec_before_step:
			_press_held = 0
		# FUN_004437b0: ayuda emergente con el indice que ha pedido el motor en este fotograma.
		if _help != null:
			var help_hover := {}
			var acknowledged := _duel is JoeyPresentationAdapter and (_duel as JoeyPresentationAdapter).cursor_acknowledged()
			if not acknowledged and not hover.is_empty():
				help_hover = hover.duplicate()
				help_hover["pos"] = _help_pos(hover)
			_help.step(_duel, help_hover, clicked)
		_duel.set_frame_input(0, 0, hover, phase_hover)
		if _collect_visual_events(): break
		if not _duel.unported_calls.is_empty():
			printerr("Rutinas pendientes: ", _duel.unported_calls.keys().map(func(a): return "0x%06x" % a))
			_text = "هذا الإجراء غير متاح بعد في هذه النسخة." if Assets.lang == "a" else ("Esta acción todavía no está disponible en esta versión. Puedes volver al título con Esc." if Assets.lang == "s" else "This action is not available yet in this version.")
			_finished = true
			break
		if not _duel.dialog_open.is_empty():
			_show_dialog()
			break
		if not _duel.list_open.is_empty():
			_show_list()
			break
		if _finished or _waiting_for_player() or (_duel.m.u8(0xa13408) & 3) != 0:
			break
		if _lan:
			if _duel.net_waiting() and Lan._incoming.is_empty():
				break
		elif _duel.executed != before:
			break
	_refresh_cursor(true)
	_collect_events()
	if _finished:
		_cached_resume_snapshot.clear()
		DuelResume.clear()
		if _duel.unported_calls.is_empty():
			if Assets.lang == "a":
				_text = "انتهت المبارزة: " + ("فزت!" if _duel.winner() == 1 else "فاز الكمبيوتر" if _duel.winner() == 2 else "تعادل")
			elif Assets.lang == "s":
				_text = "Fin del duelo: " + ("ganaste" if _duel.winner() == 1 else "ganó la CPU" if _duel.winner() == 2 else "empate")
			else:
				_text = "Duel ended: " + ("you won" if _duel.winner() == 1 else "CPU won" if _duel.winner() == 2 else "draw")
		_redraw()
		return
	if before != _duel.executed:
		_redraw()
	save_resume_state(false)


func save_resume_state(force := false) -> void:
	if _duel == null or _finished or _lan or Game.joey_demo:
		return
	if DuelResume.is_clean_state(self):
		if force or _duel.executed != _last_saved_executed:
			var snap: Dictionary = DuelResume.capture(self)
			if not snap.is_empty():
				_cached_resume_snapshot = snap
				_last_saved_executed = _duel.executed
				DuelResume.save_snapshot(snap)
	elif force and not _cached_resume_snapshot.is_empty():
		DuelResume.save_snapshot(_cached_resume_snapshot)


## 540af0/4600f0: un paso del objeto global por tick; el motor consulta el destino.
func _step_pointer() -> void:
	var at := PointerGlide.step(self, _pointer_pos)
	if at != _pointer_pos:
		_pointer_pos = at
		_hover_card = _hit_card(PointerGlide.hover(at))
		_refresh_cursor(true)

var _help: DuelHelp
var _result: DuelResult


## Repeticion de este duelo (lo que graba 0x436f60): mazos, opciones, semilla y los comandos
## emitidos (DuelBase.recorded). La version del duelo es (DAT_005aed1c + 1) * 100.
func make_replay() -> Ydr:
	var r := Ydr.new()
	r.version = 1
	r.deck_mark = int(Time.get_unix_time_from_system()) & 0xffffffff
	r.duel_version = _duel.native_version if game == "joey" else {"yugi": 100, "kaiba": 200}.get(game, 100)
	r.options = _replay_options
	r.seed = _replay_seed
	r.decks = _replay_decks.duplicate(true)
	r.commands = _duel.recorded.duplicate()
	return r


## 0x4379d0 -> escena de resultado (0x435410) cuando el duelo termina y acaba el cartel.
func _start_result() -> void:
	if _result != null or not _duel.unported_calls.is_empty() or _duel.winner() == 0:
		return
	_cached_resume_snapshot.clear()
	DuelResume.clear()
	var winner := _duel.winner()
	# 0x53d9d0 -> 0x437440: resultado del duelo y, en match, el global.
	Game.record_duel_result(winner)
	RankedDuel.begin_result(get_instance_id(), winner)
	# 0x435410: el cartel pasa a la escena de resultado (que lo encoge si gana; en match,
	# siempre, junto al tablero).
	if winner == 1 or Game.duel_mode == 1:
		_visual.end_banner = ""
		_visual._render()
	_result = DuelResult.new()
	var surrendered: bool = _duel is JoeyPresentationAdapter and (_duel.engine.m.u16(JoeyMem.MODE) & 0x40) != 0
	_result.setup(game, winner, _duel.m.u32(0xa114b4), surrendered)
	# Estado 7 de 0x435410: match sin decidir -> escena 10 y siguiente duelo; si no, la salida
	# de Yugi con el resultado global. La musica la gestiona Game: en Yugi sigue sonando.
	_result.finished.connect(func() -> void:
		if Game.duel_mode == 1 and Game.match_outcome == 0:
			Game.continue_match(game)
		else:
			Game.finish_normal_duel(game, Game.match_outcome if Game.duel_mode in [0, 1, 3] else winner))
	add_child(_result)


## Posicion actual del objeto de la carta (0x410020): la mano usa su posicion animada.
func _help_pos(h: Dictionary) -> Vector2:
	var p: int = h["p"]
	var loc: int = h["loc"]
	var i: int = h["i"]
	if loc == 11:
		var n := _duel.m.u8(DuelMem.pl(p) + 2)
		return _hand_positions.get(p * 256 + i, DuelGeometry.hand(p, i, n))
	return DuelGeometry.location(p, loc, i)


## Traza de latencia: un comando del motor sale de la cola (entrada del jugador o del rival).
func _exit_tree() -> void:
	# El duelo se acaba (resultado, salida o escena cambiada): la ultima instantanea y el emisor
	# se van con el. Sin esto, una fuente viva sobre un motor liberado es un fallo en el siguiente
	# duelo de la sesion.
	Lan.clear_public_view_source()


func _on_command_popping() -> void:
	NetLatencyTrace.mark("cmd")
	Lan.mark_public_view_dirty()


## Ultimo estado de presentacion y de la traza de latencia (solo red).
var _was_presenting := false
var _trace_open := false
var _trace_exec := -1


## Cartel de inicio o de resultado en pantalla.
func _banner_on_screen() -> bool:
	if _visual == null:
		return false
	return _visual._start_banner_shade or str(_visual.active.get("mode", "")) == "banner"


## Eventos que la presentacion tiene por delante (activo + cola + capas sueltas).
func _presentation_backlog() -> int:
	if _visual == null:
		return 0
	return _visual.pending.size() + _visual.overlays.size() + (0 if _visual.active.is_empty() else 1)


## Pasos del motor mientras la presentacion reproduce algo, acotados por NetResolveGate.
## No se entrega entrada: el motor avanza solo lo que ya estaba pedido (comandos y paquetes).
func _net_step_through(steps: int) -> void:
	# El cartel de inicio y el de resultado llevan su propio acuse: el motor no se les adelanta.
	if _start_banner_ack or _banner_on_screen():
		return
	var budget := NetResolveGate.step_budget(true, true, not _duel.dialog_open.is_empty(),
			not _duel.list_open.is_empty(), _waiting_for_player(), _presentation_backlog(), steps)
	if budget <= 0:
		return
	NetLatencyTrace.mark("engine_step")
	for _i in range(budget):
		if _finished or _duel == null:
			return
		Lan._poll()
		if not _duel.dialog_open.is_empty() or not _duel.list_open.is_empty():
			return
		if _waiting_for_player():
			return
		_duel.set_frame_input(0, 0, {}, -1)
		var alive := _perf_engine_step()
		_duel.set_frame_input(0, 0, {}, -1)
		_collect_visual_events()
		# Una rutina sin portar la trata el bucle normal (mensaje y fin), no este atajo.
		if not _duel.unported_calls.is_empty():
			return
		if not alive:
			_finished = true
			return
		if _presentation_backlog() > NetResolveGate.lookahead_events:
			return


## Pestillo de la entrada de Joey en red: true = entrada abierta para esta espera. Solo lo cierra
## que el motor deje de esperar al jugador (comando aceptado); el movimiento no lo re-arma.
var _joey_input_latch := false

const MOTION_MODES: Array[String] = ["move", "flip", "change_position"]

## Lo que la entrada espera en Joey: la carta viajando o girando en la mesa, el equivalente al
## buzon de Yugi. Objetos con `moving` o contador, sin pilas (card_objects_busy(false)), eventos
## de movimiento en curso o en cola, y la batalla. Fuera quedan invocar, especiales, efectos,
## `set` (dibujo de la colocacion: la carta ya esta en la zona) y las pilas.
func _card_motion_busy() -> bool:
	if _visual == null:
		return false
	if _visual.card_objects_busy(false):
		return true
	if String(_visual.active.get("mode", "")) in MOTION_MODES:
		return true
	for event: Dictionary in _visual.pending:
		if String(event.get("mode", event.get("kind", ""))) in MOTION_MODES:
			return true
	return int(_visual._battle.get("state", 0)) != 0


## El turno del humano espera su entrada: fase principal o de batalla sin comandos en curso.
func _waiting_for_player() -> bool:
	var local_turn := _hot_seat or (_duel.m.u16(0xa133f2) & 1) == 0
	return local_turn and not _duel.is_running() 			and _duel.m.u16(DuelMem.QUEUE_COUNT) == 0 and _duel.m.u8(0xa16180) >= 2 			and _duel.m.u8(0xa16180) < 8


## Objeto bajo el cursor tal como lo ve el original: jugador, ubicacion, posicion y la carta
## (indice) del objeto visual. El mazo tambien es un objeto (ubicacion 0xd).
func _hover_input() -> Dictionary:
	if _hover_card.is_empty():
		var selecting_zone := _duel != null and (
			_duel.ui_target_selection_mask != 0
			or _duel.m.u8(0xa15fe5) != 0
			or (_duel is JoeyPresentationAdapter and (_duel as JoeyPresentationAdapter).engine != null and (_duel as JoeyPresentationAdapter).engine.m.u8(0xa55c8e) != 0)
		)
		if selecting_zone:
			var z := _hit_zone(PointerGlide.hover(_pointer_pos))
			if not z.is_empty() and int(z.get("loc", -1)) == 0:
				return {"p": int(z["p"]), "loc": 0, "i": int(z["i"]), "card": 0}
		return {}
	var p: int = _hover_card["p"]
	var loc: int = _hover_card["loc"]
	var i: int = _hover_card["i"]
	var card := 0
	if loc != 13:
		card = _duel.m.u16(_duel.f5419b0(p, loc, i)) & 0xfff
	return {"p": p, "loc": loc, "i": i, "card": card}


## 0x460f80: ficha bajo el puntero o -1. No responde mientras el panel anima (vtable +4 =
## 0x460b80). x relativa a la columna (0 <= x < 40, mitad del ancho de la hoja); para cada
## ficha en orden, y relativa a su posicion < 90 (mitad del alto) y el pixel (x, y) de la
## hoja 0 (pha_s_dr) no transparente (vtable +0x6c). Las fichas se solapan 8 px: gana la
## primera con pixel opaco.
func _phase_hover() -> int:
	return _phase_hover_at(_pointer_pos)


## The plate's hit area, asked with a point instead of the pointer's own position. ONE body, so the
## pointer's gate and the plate's own reading cannot drift apart: two copies of this rectangle is how
## the plate stopped matching its own drawing once already (:1121-1126). The body is the old _phase_hover
## verbatim with its single _pointer_pos read replaced by pos_in.
func _phase_hover_at(pos_in: Vector2) -> int:
	# Probe hook (tests only, --probe-phase=N): headless cannot hit-test the phase sheet, so the
	# probe forces the hovered cell. Inert unless the flag is passed.
	if _probe_phase >= 0 and _duel != null and _duel.dialog_open.is_empty() and _duel.list_open.is_empty():
		return _probe_phase
	if _phase_busy() or _phase_mask == null or _finished or _result != null:
		return -1
	if _duel == null or not _duel.dialog_open.is_empty() or not _duel.list_open.is_empty():
		return -1
	if not _hover_card.is_empty():
		return -1
	if is_instance_valid(Game._mobile_pointer) and (Game._mobile_pointer._menu.visible or Game._mobile_pointer._preparing or Game._mobile_pointer._executing_card_action):
		return -1
	var pos := Vector2i(pos_in.floor())
	if game == "kaiba":
		return _phase_hover_kaiba(pos)
	if game == "joey":
		# Jo4812e0: rectangulo 29x54, y relativa en [3,57), sin mascara de pixeles.
		var x := pos.x - _ph_pos[0][0]
		if x < 0 or x >= 29: return -1
		for k in 6:
			var y := pos.y - _ph_pos[k][1]
			if y >= 3 and y < 57: return k
		return -1
	var x := pos.x - int(PHASE_ORIGIN.x)
	if x < 0 or x >= int(PHASE_CELL.x):
		return -1
	for k in 6:
		var y := pos.y - int(PHASE_ORIGIN.y) - PHASE_STEP * k
		if y < int(PHASE_CELL.y) and y >= 0 and _phase_mask.get_pixel(x, y).a > 0.5:
			return k
	return -1


## Kaiba 0x463100: x relativa a la ficha 0 dentro de la primera celda (ancho / 8) y el pixel
## (x, y - y de la ficha k) de ph_b_dr no transparente (vtable +0x6c); gana la primera ficha.
func _phase_hover_kaiba(pos: Vector2i) -> int:
	# The plate is DRAWN at PHASE_ORIGIN + (0, PHASE_STEP*k) in a PHASE_CELL-sized cell (:1257), but this test
	# used the pack's phase.txt coordinates through `_ph_pos` (220/69, step 80, mask cell 29x65). Two copies of
	# one geometry, and they had drifted: +13 px in x and +20 in y, so the drawn plate's left and top strips
	# returned -1 for a real pointer (measured 11 Dec: press at (214,292) on the plate -> -1). Test the rect the
	# plate is actually drawn in and sample the mask scaled into it, so the hit area cannot drift again.
	var cell_w := _phase_mask.get_width() / 8
	var x := pos.x - int(PHASE_ORIGIN.x)
	if x < 0 or x >= int(PHASE_CELL.x):
		return -1
	var mx := x * cell_w / int(PHASE_CELL.x)
	for k in 6:
		var y := pos.y - int(PHASE_ORIGIN.y) - PHASE_STEP * k
		if y >= 0 and y < int(PHASE_CELL.y):
			var my := y * _phase_mask.get_height() / int(PHASE_CELL.y)
			if _phase_mask.get_pixel(mx, my).a > 0.5:
				return k
	return -1


## 0x460b80: el panel esta animando (volteo de entrada o fundido de la fase actual).
## True while the phase plate is still drawing. `_phase_busy()` (the tap guard) releases at _ph_fade 0x80
## of 0x100, which is half the fade: measured online 2026-12-10, the draw's card move started at phfade 160
## with the plate still fading. This gate holds a queued card animation until the fade has actually ended.
func _phase_gate() -> bool:
	if _probe_phase >= 0:
		return false
	return _ph_intro < 0x200 or _ph_fade < 0x100


func _phase_busy() -> bool:
	if _probe_phase >= 0:
		return false
	return _ph_intro < 0x200 or _ph_fade < 0x80


func _collect_visual_events() -> bool:
	for n in range(_visual_event_pos, _duel.events.size()):
		var e: Dictionary = _duel.events[n]
		if e.get("kind", "") == "phase":
			_phase_panel_set(int(e.get("p", 0)) & 1, int(e.get("phase", 0)))
	return super._collect_visual_events()


## Ventana de la lista de seleccion del original (FUN_0042e820) mientras el motor la tiene
## abierta (Duel.list_open); se crea al aparecer y se libera sola al cerrarse.
func _show_list() -> void:
	# La ventana lee row, row_max, has_scroll y slot_exists UNA sola vez, en setup(). Si el
	# motor abre otra lista distinta mientras la ventana sigue viva, esos valores son los de
	# la lista anterior: la fila vieja se queda y la ranura 0 devuelve una entrada que el
	# jugador no ha visto nunca (medido: fila 6 sobrevive a una lista nueva y la ranura 0
	# devuelve la entrada 6 de la lista nueva). La ventana se reconstruye desde la fila 0.
	if _list_window != null and is_instance_valid(_list_window):
		if is_same(_list_window_src, _duel.list_open):
			return
		_list_window.set_process(false)
		_list_window.queue_free()
		_list_window = null
		_modal = null
	_list_window_src = _duel.list_open
	_list_window = preload("res://scenes/duel/duel_list_window.gd").new()
	_list_window.setup(self, _duel, game)
	add_child(_list_window)
	# mobile_pointer._modal_handles only opens for Game._screen._modal (:110-121). The list window is a
	# CanvasLayer inside this node, so it was invisible to that door: in a "mobile" duel the pointer
	# swallowed the press, re-fed it as a ScreenTouch, and the door answered false -> no window ever saw it.
	_modal = self


func _cursor_action() -> int:
	if _duel == null or not _duel.dialog_open.is_empty() or not _duel.list_open.is_empty():
		return -1
	return _duel.cursor_action if _duel.cursor_action > 0 else -1


func _input(event: InputEvent) -> void:
	if Game.has_active_root_dialog():
		return
	super._input(event)
	if event is InputEventMouseButton and event.pressed and _duel != null:
		if not _duel.dialog_open.is_empty() and int(_duel.dialog_open.get("type", 0)) not in [8, 9]:
			return  # la ventana del cuadro atiende sus propios clics
		if _chat_panel != null and is_instance_valid(_chat_panel) and _chat_panel.covers(event.position):
			return  # el boton y el panel de chat atienden sus propios clics
		if event.button_index == MOUSE_BUTTON_LEFT:
			_press_bits |= 0x200
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_press_bits |= 0x100
		if _press_bits != 0:
			_press_last_msec = Time.get_ticks_msec()


## Tactil movil: mobile_pointer consume los toques de pantalla antes de que la
## interfaz los vea; los que caen sobre el chat se reenvian aqui como clics
## sinteticos en coordenadas nativas del duelo (las mismas del panel).
func chat_mobile_touch(event: InputEventScreenTouch) -> bool:
	if _chat_panel == null or not is_instance_valid(_chat_panel):
		return false
	if _chat_panel.emote_mobile_touch(event, _window_point(event.position)):
		return true
	if event.pressed:
		var point := _window_point(event.position)
		if not _chat_panel.covers(point):
			return false
		_chat_touch_finger = event.index
		# El cuadro de escritura se queda con el foco y pide el teclado antes del clic: en Android el
		# teclado virtual no sale por dibujar el campo, y un segundo toque sobre un campo que ya tiene
		# el foco no lo vuelve a pedir por si solo (deck_code_dialog.gd:414).
		_chat_panel.handle_touch(point, true)
		# The two rail controls run their own action here. A synthesised click cannot press a Control
		# that lives inside the margins SubViewport (measured: a plain Button in that SubViewport fires
		# on a touch routed through the container and does not fire on a pushed click), so the press
		# was eaten and neither button ever opened. The panel decides which control the point is on and
		# runs the same function its pressed connection runs.
		_chat_tap_owned = _chat_panel.handle_tap(point)
		if _chat_tap_owned:
			return true
		_chat_forward_click(event.position, true)
		return true
	if event.index == _chat_touch_finger:
		_chat_touch_finger = -1
		_chat_panel.handle_touch(_window_point(event.position), false)
		if _chat_tap_owned:
			# The press never reached the GUI, so a forwarded release would be a click with no press.
			_chat_tap_owned = false
			return true
		_chat_forward_click(event.position, false)
		return true
	return false


func chat_mobile_drag(event: InputEventScreenDrag) -> bool:
	if _chat_panel == null or not is_instance_valid(_chat_panel):
		return false
	if _chat_panel.emote_mobile_drag(event, _window_point(event.position)):
		return true
	if event.index != _chat_touch_finger:
		return false
	var motion := InputEventMouseMotion.new()
	motion.position = _window_point(event.position)
	motion.global_position = motion.position
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	get_viewport().push_input(motion, true)
	return true


func _chat_forward_click(point: Vector2, pressed: bool) -> void:
	var click := InputEventMouseButton.new()
	click.position = _window_point(point)
	click.global_position = click.position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = pressed
	click.device = InputEvent.DEVICE_ID_EMULATION
	get_viewport().push_input(click, true)


## Punto tactil de la ventana -> coordenadas nativas del duelo (las del panel).
func _window_point(point: Vector2) -> Vector2:
	if is_instance_valid(Game._screen_host) and Game._screen_host.has_method("duel_transform"):
		return Game._screen_host.duel_transform().affine_inverse() * point
	return point


## Ventana del cuadro de dialogo del original (duel_dialog_window.gd; 431db0, 431ee0, 432050,
## 432240, 432400, 432570, 4326a0). El texto lo compone _dialog_text.
func _show_dialog() -> void:
	if _dialog_box != null and is_instance_valid(_dialog_box):
		return
	if _duel.dialog_open.has("declare_holder"):
		_show_declare_picker()
		return
	_dialog_box = null
	var window: Node2D = preload("res://scenes/duel/duel_dialog_window.gd").new()
	window.setup(self, _duel, game, _dialog_text(_duel.dialog_open))
	add_child(window)
	_dialog_box = window


## Pantalla de "declarar nombre / tipo de carta" (card_name_picker.gd). El motor espera con un
## dialogo Si/No propio: elegir = Si (el valor va en declare_holder), cerrar = No (eleccion automatica).
var _declare_picker: CanvasLayer = null
## The window the pointer must hand its touches to (mobile_pointer._modal_handles reads Game._screen._modal).
## Set to this screen while the declare picker is open, cleared when the picker answers or closes; without it
## the pointer swallows every touch inside a duel and the picker never sees a press or a release.
var _modal: Node = null


## THE PICKER IS NOT AN ONLINE MODAL, AND SAYING IT WAS SHUT THE ONLY DOOR THAT COULD REACH IT.
## This answered true whenever the declare picker was open, and Game.has_active_root_dialog() reads it
## (game.gd:350). That function is the first gate of mobile_pointer._modal_handles (:116), so while the
## picker was on screen the pointer's door was closed for the picker's own presses: measured on the rig,
## `--open_pick=ask --scheme=mobile`, root_dialog=true who=online_modal for the picker's whole life, no
## press ever reached the screen. The board is already protected from a picker tap by _input's own
## `dialog_open` check, not by this function.
func has_online_modal() -> bool:
	return false


## THE DECLARE PICKER IS A WINDOW THE PLAYER MUST TAP, AND THE POINTER DID NOT KNOW IT (2026-12-19).
## With `LauncherSettings.control_scheme == "mobile"` inside a duel, mobile_pointer._input swallows every LEFT
## mouse press (:442-453) and every touch (:519) before the interface sees it; its one door for a window,
## _modal_handles (:110-121), only opens for a root dialog or for Game._screen._modal, and this picker is
## neither. So the rows lit and never received their release - his «بيفضل منور» - and neither a row nor Cancel
## ever answered. Measured on the rig with his setting: default scheme GREEN (row picks, cancel closes),
## control_scheme "mobile" RED on both, mouse and touch alike.
## These two methods are the contract deck_code_dialog.gd and deck_import_picker.gd already implement: the
## pointer hands the event over and the screen delivers it to its own control. mobile_pointer.gd is untouched.
func handle_mobile_touch(event: InputEventScreenTouch, scene_pos: Vector2) -> bool:
	# THE PICKER FIRST: it is the window that is up, and it must win over anything the board still has.
	var picker: Variant = _declare_picker
	if picker != null and is_instance_valid(picker):
		var control := _picker_control_at(scene_pos)
		if control is LineEdit and not event.pressed:
			(control as LineEdit).grab_focus()
			return true
		if event.pressed or not (control is Button):
			# A RELEASE THAT ANSWERED NOTHING MUST NOT VANISH (2026-12-19). This branch took every touch inside
			# the window and returned true, so a tap on a heading, on the panel or on a label was swallowed with no
			# sign: the player pressed at a live window that ignored him, and in a network duel the other machine
			# waited with him until the connection gave up. The window now shows the refusal itself.
			if not event.pressed and picker.has_method("flash"):
				picker.call("flash")
			return true
		var button: Button = control
		if button.disabled:
			if picker.has_method("flash"):
				picker.call("flash")
			return true
		button.pressed.emit()
		return true
	# Then the two Node2D windows, whose own _input understands mouse events and keys and nothing else: the
	# touch is delivered as the press/release pair they already know. One route for every window, no new
	# input code inside any of them (main's decision, 19 Dec).
	if _list_window != null and is_instance_valid(_list_window):
		# LA VENTANA SOLO RETIENE EL TOQUE DONDE ESTA (2026-12-20). Antes de esto la ventana se llevaba
		# TODO toque del duelo y devolvia true aunque el punto cayera fuera de su marco. Con una lista
		# abierta que pide una carta de la mano, el toque sobre esa carta moria aqui: la ventana lo
		# ignoraba (su _input solo actua dentro de su propio marco) y el puntero no lo veia nunca, asi
		# que la peticion no se podia contestar y la ventana se quedaba arriba. La regla es la del
		# original y ya estaba escrita en la ventana de dialogo
		# (duel_dialog_window.captures_board_hover: "el cuadro abierto solo retiene el puntero dentro de
		# su marco o al arrastrar"). Fuera del marco el toque vuelve a su camino normal y el puntero
		# despacha el clic que el motor contesta desde la mano.
		if not Rect2i(_list_window._top_left(), _list_window.size).has_point(Vector2i(scene_pos.floor())):
			return false
		_list_window._input(_synthetic_mouse(scene_pos, event.pressed))
		return true
	if _dialog_box != null and is_instance_valid(_dialog_box) and _duel != null and not _duel.dialog_open.is_empty():
		# La misma regla para el cuadro de dialogo, con la funcion que ya la implementa.
		if not _dialog_box.captures_board_hover(scene_pos):
			return false
		_dialog_box._input(_synthetic_mouse(scene_pos, event.pressed))
		return true
	return false


## A finger that drags inside the picker scrolls its list; it is not a board drag and it must not reach the
## table. The ScrollContainer is handed the drag it would have received had the pointer not swallowed it.
func handle_mobile_drag(event: InputEventScreenDrag, scene_pos: Vector2) -> bool:
	var picker: Variant = _declare_picker
	if picker == null or not is_instance_valid(picker):
		return false
	var node := _picker_control_at(scene_pos)
	while node != null and not (node is ScrollContainer):
		node = node.get_parent() as Control
	if node is ScrollContainer:
		(node as ScrollContainer)._gui_input(event)
	return true


## The mouse event a window's own _input already understands, built from a touch at the same point.
func _synthetic_mouse(pos: Vector2, pressed: bool) -> InputEventMouseButton:
	var m := InputEventMouseButton.new()
	m.position = pos
	m.global_position = pos
	m.button_index = MOUSE_BUTTON_LEFT
	m.pressed = pressed
	m.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	return m


## Deepest visible control of the picker under a point, so a tap lands on the row it is drawn over.
func _picker_control_at(point: Vector2) -> Control:
	var found: Control = null
	var stack: Array = []
	for c in _declare_picker.get_children():
		stack.append(c)
	while not stack.is_empty():
		var n: Variant = stack.pop_back()
		if n is Control:
			var ctl: Control = n
			if ctl.is_visible_in_tree() and ctl.get_global_rect().has_point(point):
				found = ctl
		if n is Node:
			for c in (n as Node).get_children():
				stack.append(c)
	return found


func _show_declare_picker() -> void:
	if _declare_picker != null and is_instance_valid(_declare_picker):
		return
	var holder: Array = _duel.dialog_open["declare_holder"]
	var picker: CanvasLayer = preload("res://scenes/duel/card_name_picker.gd").new()
	var done := func(value: int) -> void:
		_declare_picker = null
		# A row (>= 0) is the only answer that picks anything. Every negative value is the window's own
		# "closed without choosing": Cancel, and the -2 the older two-button screen sent. -1 used to be answered
		# here as Yes with row 0, so the bottom button of a list picked the first card for the player (his report,
		# Telegram 109959167). An optional pick treats that No as the decline; a mandatory one re-opens the
		# question (CustomDuelOps.ask_pick's closed_without_pick) instead of choosing for him.
		holder[0] = value
		_modal = null
		_answer_dialog(1 if value >= 0 else 0)
	picker.call("setup", str(_duel.dialog_open.get("declare_mode", "name")), str(_duel.dialog_open.get("literal", "")), done, Array(_duel.dialog_open.get("declare_options", [])), bool(_duel.dialog_open.get("declare_cancel", false)), Array(_duel.dialog_open.get("declare_groups", [])))
	_declare_picker = picker
	_modal = self
	add_child(picker)


## Texto del cuadro con las sustituciones del motor (DuelBase._dialog_subs): el nombre de una
## carta o el texto de otro mensaje en el primer "%s" (0x53fac0), un numero en el primer "%d"
## (0x53fb40) y "<BR>" + otro mensaje al final (0x53f9f0).
func _dialog_text(d: Dictionary) -> String:
	var text: String = preload("res://scenes/duel/duel_dialog_text.gd").format(_dialogs, d, true)
	var base: int = int(d.get("list_base", 0))
	if base > 0:
		var names: Array = Assets.dialog_texts()
		for i in int(d.get("buttons", 0)):
			text += "\n" + (str(names[base + i]) if base + i < names.size() else str(i))
	return text


func _answer_dialog(value: int) -> void:
	if _dialog_box != null and is_instance_valid(_dialog_box):
		_dialog_box.begin_close()
		_duel.dialog_close(value)
	else:
		_dialog_box = null
		_duel.answer_dialog(value)
	_refresh_cursor(true)


func _dialog_gone(window: Node2D) -> void:
	if _dialog_box != window:
		return
	_dialog_box = null
	_duel.dialog_gone()
	_refresh_cursor(true)


func _collect_events() -> void:
	while _event_pos < _duel.events.size():
		var e: Dictionary = _duel.events[_event_pos]
		_event_pos += 1
		var data: Dictionary = e
		_detail_event(data)
		if data.get("kind", "") == "cursor" and _duel.ui_key_cursor:
			# FUN_0053f7e0 -> FUN_00540bd0/00540af0: el teclado desliza el puntero.
			var at = DuelGeometry.location(int(data["p"]) & 1, int(data["loc"]), int(data["i"]), _duel.m.u8(DuelMem.pl(int(data["p"]) & 1) + 2))
			if game == "joey" and int(data["loc"]) == DuelMem.LOC_BANISH:
				at = DuelGeometry.JOEY_EXCLUDED[int(data["p"]) & 1]
			if int(data["loc"]) == 11: at += DuelGeometry.hand_cursor_offset(int(data["p"]) & 1)
			PointerGlide.request(_pointer_pos, at, game)
			_hover_card = _hit_card(PointerGlide.hover(_pointer_pos))
			if not _hover_card.is_empty():
				_set_preview(_hover_card["id"] if _hover_card["known"] else -1, _is_rival_hand_card(_hover_card))
		var message: int = int(data.get("message", data.get("msg", -1)))
		if message >= 0:
			var pages := _dialog(message)
			if not pages.is_empty():
				_text = "\n".join(pages)

## Use the same full stamp sent to the relay. Matching just the numeric prefix hides
## differences between builds from the same release. An old peer's missing stamp stays hidden.
## The strip carries BOTH versions, because the question it answers is "is his code the same as
## mine", and one number alone cannot answer it: the reader would have to find his own elsewhere.
## Full stamps do not fit 340 px (they carry the channel suffix), so the visible text is the
## version core and the comparison stays on the whole stamp: two builds whose cores match but whose
## suffix differs are still different builds and still flag.
func _peer_version_core(stamp: String) -> String:
	var text := stamp.strip_edges()
	if text.begins_with("v"):
		text = text.substr(1)
	var dash := text.find("-")
	if dash > 0:
		text = text.substr(0, dash)
	return text


func _draw_peer_build(value: String) -> void:
	var peer := value.strip_edges()
	if _peer_build == null or peer == _peer_displayed_stamp:
		return
	_peer_displayed_stamp = peer
	_peer_build.visible = not peer.is_empty()
	_peer_pill.visible = _peer_build.visible
	if peer.is_empty():
		return
	var different := not _peer_local_stamp.is_empty() and peer != _peer_local_stamp
	# LTR isolate keeps the digits, punctuation and suffix in order inside Arabic copy.
	var mine := "\u2066%s\u2069" % _peer_version_core(_peer_local_stamp)
	var theirs := "\u2066%s\u2069" % _peer_version_core(peer)
	if Assets.lang == "a":
		_peer_build.text = "نسختك %s · الخصم %s" % [mine, theirs]
	elif Assets.lang == "s":
		_peer_build.text = "Tuya %s · Rival %s" % [mine, theirs]
	else:
		_peer_build.text = "Yours %s · Opponent %s" % [mine, theirs]
	_peer_build.add_theme_color_override("font_color", Color(1.0, 0.81, 0.30) if different else Color(0.93, 0.93, 0.90))
	_peer_pill.color = Color(0.19, 0.105, 0.025, 0.96) if different else Color(0.07, 0.08, 0.10, 0.86)


func _redraw(light := false) -> void:
	if _duel == null:
		return
	super._redraw(light)
	if _lan and Lan.is_online():
		# The relay client exposes an empty string when the ready message had no peer stamp.
		var peer: Variant = Lan.get("peer_build")
		_draw_peer_build(peer if peer is String else "")
	for p in 2:
		if _duel.m.u8(0xa11947 + p * DuelMem.PLAYER_SIZE) > 0:
			_register_card(DuelGeometry.DECK[p], CARD_SIZE, p, 13, 0, 0, false)
	_draw_phase_panel()
	var turn := _duel.m.u16(0xa133f2)
	var phase := (turn >> 1) & 7
	var phase_label: String = _localized_phases()[phase] if phase < 6 else "-"
	if _hot_seat:
		var active_side := "الجانب العلوي" if turn & 1 else "الجانب السفلي"
		if Assets.lang == "s":
			active_side = "lado superior" if turn & 1 else "lado inferior"
		elif Assets.lang != "a":
			active_side = "top side" if turn & 1 else "bottom side"
		if Assets.lang == "a":
			_info.text = "التحكم بالجانبين · الدور: %s · %s" % [active_side, phase_label]
		elif Assets.lang == "s":
			_info.text = "Ambos lados · Turno: %s · %s" % [active_side, phase_label]
		else:
			_info.text = "Both sides · Turn: %s · %s" % [active_side, phase_label]
		_info.visible = true
	elif Assets.lang == "a":
		_info.text = "الدور: %s · %s" % ["الكمبيوتر" if turn & 1 else "دورك", phase_label]
	elif Assets.lang == "s":
		_info.text = "Turno: %s · %s" % ["CPU" if turn & 1 else "tuyo", phase_label]
	else:
		_info.text = "Turn: %s · %s" % ["CPU" if turn & 1 else "you", phase_label]
	_refresh_cursor()

## 0x461350 (+0x16c): ficha que el motor ilumina al consultar el panel. Solo lo consulta en
## la espera de la fase principal o de batalla del humano cuando no hay ningun objeto bajo el
## cursor (0x571530 devuelve 0); entonces vale BP desde principal 1 si se puede atacar
## (0x571d30), principal 2 desde batalla y EP. 0x461080 la borra tras dibujarla.
func _phase_glow() -> int:
	if _duel == null or _finished or not _duel.dialog_open.is_empty() or not _hover_card.is_empty():
		return -1
	if (not _hot_seat and (_duel.m.u16(0xa133f2) & 1) != 0) or not _waiting_for_player() or (_visual != null and _visual.busy()):
		return -1
	if (_duel.m.u8(0xa13408) & 2) != 0:
		return -1
	var hover := _phase_hover()
	if _ph_phase == 2 and hover == 3 and _duel.f571d30((_duel.m.u16(0xa133f2) & 1) if _hot_seat else 0) != 0:
		return 3
	if _ph_phase == 3 and hover == 4:
		return 4
	if hover == 5:
		return 5
	return -1


## 0x461080. Tras el volteo (+0x168 >= 0x200) cada ficha es la celda (columna, fila) de su hoja
## pha_s_*: fila 1 si el jugador +0x15c no es 0; columna 1 para la fase actual, que aparece
## con un fundido sobre la columna 0 (alfa +0x164*2) hasta +0x164 = 0x80. La ficha iluminada
## repite la columna 0 sumada con 0x40 (vtable +0xb0). Durante el volteo la ficha k espera
## hasta +0x168 = 24k+64 con la celda de la fila del jugador anterior y despues muestra la
## columna 8 - min(t,64)/8 de su tira (pha_b_* para el jugador 0, pha_r_* para el 1), 3 px
## mas abajo.
func _draw_phase_panel() -> void:
	if game == "kaiba":
		_draw_phase_panel_kaiba(_phase_glow())
		return
	var glow := _phase_glow()
	var fade_alpha: float = _ph_blend.at(["fade", _ph_p, _ph_phase], (_ph_fade << 1) & 0xff) if _ph_fade < 0x80 else 0.0
	# Jo4817e2: pulsa desde256 hasta768, alfa255 hasta reiniciar1024.
	var pulse_alpha: float = 255.0
	if game == "joey" and _ph_fade >= 0x100 and _ph_fade < 0x300:
		pulse_alpha = _ph_blend.at(["pulse", _ph_p, _ph_phase], 127 + absi(DuelVisualMath.cos_fx((_ph_fade - 256) / 2) >> 9))
	var state := [_ph_p, _ph_phase, _ph_fade if game == "joey" or _ph_fade < 0x80 else 0x80, _ph_intro, glow, fade_alpha, pulse_alpha]
	if state == _ph_drawn:
		return
	_ph_drawn = state
	for c in _phase_layer.get_children():
		c.free()
	var row := 1 if _ph_p != 0 else 0
	for k in 6:
		var at := Vector2(_ph_pos[k][0], _ph_pos[k][1]) if game == "joey" else PHASE_ORIGIN + Vector2(0, PHASE_STEP * k)
		var sheet := "%s/duel/phase/pha_s_%s.png" % [game, PHASE_NAMES[k]]
		if _ph_intro < 0x200:
			var t := _ph_intro - k * 24 - 0x40
			if t < 0:
				_phase_cell(sheet, at, Vector2(0, 1 - row), 1.0)
			else:
				var strip := "%s/duel/phase/pha_%s_%s.png" % [game, "b" if _ph_p == 0 else "r", PHASE_NAMES[k]]
				_phase_cell(strip, at + Vector2(0, 3), Vector2(8 - (mini(t, 0x40) >> 3), 0), 1.0)
			continue
		if k == _ph_phase:
			if _ph_fade < 0x80:
				_phase_cell(sheet, at, Vector2(0, row), 1.0)
				_phase_cell(sheet, at, Vector2(1, row), fade_alpha / 255.0)
			elif game == "joey" and _ph_fade >= 0x100:
				_phase_cell(sheet, at, Vector2(0, row), 1.0)
				_phase_cell(sheet, at, Vector2(1, row), pulse_alpha / 255.0)
			else:
				_phase_cell(sheet, at, Vector2(1, row), 1.0)
			continue
		_phase_cell(sheet, at, Vector2(0, row), 1.0)
		if k == glow:
			_phase_cell(sheet, at, Vector2(0, row), 64.0 / 255.0, true)


func _phase_cell(path: String, at: Vector2, cell: Vector2, alpha: float, add := false) -> void:
	var tex := Assets.texture(path)
	if tex == null:
		return
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	var cell_size := Vector2(40, 75) if game == "joey" else PHASE_CELL
	s.region_rect = Rect2(cell * cell_size, cell_size)
	s.position = at
	s.modulate.a = alpha
	if add:
		if _phase_add_material == null:
			_phase_add_material = CanvasItemMaterial.new()
			_phase_add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = _phase_add_material
	_phase_layer.add_child(s)


func _unhandled_input(event: InputEvent) -> void:
	if Game.has_active_root_dialog():
		return
	if event.is_action_pressed("ui_cancel") and _duel == null:
		Audio.stop_music()
		Game.open_title(game, "duel")
	elif event is InputEventKey and event.pressed and not event.echo and _duel != null:
		var bit: int = preload("res://core/duel_input.gd").bits(event, game)
		if bit != 0:
			_press_bits |= bit
			_press_last_msec = Time.get_ticks_msec()
			if bit & 0xfff00f0:
				_duel.ui_key_cursor = true
	elif event is InputEventMouseMotion and _duel != null:
		if not PointerGlide.drove(event.position):
			PointerGlide.cancel()
			_duel.ui_key_cursor = false


func _setup_online_timer_hud() -> void:
	if _online_timer_panel != null and is_instance_valid(_online_timer_panel):
		_online_timer_panel.visible = _online_timer_enabled and not _finished and _result == null and not _forfeit_handled
		return
	# Top-right corner, immediately left of the version label (BuildInfo top-right label, right-aligned
	# at x=792, y=6). The box is sized to the "MM:SS" text, so nothing is under or over it.
	#
	# Two measurements on 1.3.10-... (2026-12-10, /tmp/hud_before):
	#   - The old code placed the panel from a re-measured string width of the version label
	#     (get_string_size at 12 = 160 px) and a 6 px gap, but the label's own plate is 178 px wide
	#     (the string lays out to 168 plus 5 px of content margin on each side). Panel right edge
	#     came out at 626 while the plate starts at 614: 12 px of the timer sat under the version
	#     text. The gap has to be taken from the label's real rect, never from a second measurement.
	#   - The LP display is not in this corner (native digits end at x=222 for Yugi, 143 for Kaiba),
	#     so the timer cannot reach it; LP_LEFT_LIMIT keeps that true by construction even if the
	#     version string were to grow, instead of relying on today's string.
	var font_size := 11
	var font: Font = Assets.ui_font(700)
	var tw := font.get_string_size("00:00", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pad := 3.0
	var box_w := ceilf(tw) + pad * 2.0 + 2.0
	var box_h := 16.0
	const VERSION_GAP := 6.0
	## Right edge of the widest LP display (Yugi 4 digits: x=222) plus 18 px of air. The timer panel
	## never crosses it, so it cannot cover an LP number at any LP value.
	const LP_LEFT_LIMIT := 240.0
	var right_edge := 792.0 - VERSION_GAP
	var ver := get_node_or_null("BuildVersionLabel") as Label
	if ver != null:
		var ver_left: float = ver.position.x
		if ver_left <= 0.0:
			ver_left = 792.0 - ver.size.x
		right_edge = minf(right_edge, ver_left - VERSION_GAP)
	var panel := Control.new()
	panel.position = Vector2(maxf(LP_LEFT_LIMIT, right_edge - box_w), 2)
	panel.size = Vector2(box_w, box_h)
	panel.z_as_relative = false
	panel.z_index = 4096
	panel.visible = true
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var border := ColorRect.new()
	border.size = Vector2(box_w, box_h)
	border.color = Color(0.85, 0.70, 0.28, 0.96)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(border)
	var bg := ColorRect.new()
	bg.position = Vector2(1, 1)
	bg.size = Vector2(box_w - 2.0, box_h - 2.0)
	bg.color = Color(0.04, 0.06, 0.12, 0.94)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(bg)
	var lbl := Label.new()
	lbl.position = Vector2(1, 0)
	lbl.size = Vector2(box_w - 2.0, box_h - 3.0)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(lbl)
	var bar := ColorRect.new()
	bar.position = Vector2(1, box_h - 2.0)
	bar.size = Vector2(box_w - 2.0, 1)
	bar.color = Color(0.85, 0.70, 0.28, 0.96)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(bar)
	add_child(panel)
	_online_timer_bar_w = box_w - 2.0
	_online_timer_panel = panel
	_online_timer_border = border
	_online_timer_label = lbl
	_online_timer_bar = bar
	if _online_turn_owner < 0 and _duel != null:
		_online_turn_owner = _duel.m.u16(0xa133f2) & 1
	_refresh_online_timer_hud()


func _refresh_online_timer_hud() -> void:
	if _online_rtt_label != null and is_instance_valid(_online_rtt_label):
		var rtt: int = Lan.rtt_msec
		_online_rtt_label.text = ("%d ms" % rtt) if rtt >= 0 else ""
		if rtt >= 0:
			_online_rtt_label.add_theme_color_override("font_color", _online_rtt_color(rtt))
		_online_rtt_label.visible = rtt >= 0 and _online_timer_enabled and not _finished and _result == null and not _forfeit_handled
	if _online_timer_panel == null or not is_instance_valid(_online_timer_panel):
		return
	_online_timer_panel.visible = _online_timer_enabled and not _finished and _result == null and not _forfeit_handled
	if not _online_timer_panel.visible:
		return
	var shown := _online_opp_left if _online_turn_owner == 1 else _online_turn_left
	var secs := ceili(maxf(0.0, shown))
	var mm := secs / 60
	var ss := secs % 60
	var time_str := "%02d:%02d" % [mm, ss]
	var who := ""
	var is_paused_wait := _online_turn_owner == 0 and _online_timer_paused and not _online_auto_ending
	if _online_turn_owner == 1:
		who = "⏱ دور الخصم" if Assets.lang == "a" else ("⏱ Rival" if Assets.lang == "s" else "⏱ Opponent")
	elif is_paused_wait:
		who = "⏸ رد الخصم" if Assets.lang == "a" else ("⏸ Espera" if Assets.lang == "s" else "⏸ Waiting")
	else:
		who = "⏱ دورك" if Assets.lang == "a" else ("⏱ Tu turno" if Assets.lang == "s" else "⏱ Your Turn")
	if _online_timer_who_label != null and is_instance_valid(_online_timer_who_label):
		_online_timer_who_label.text = who
	_online_timer_label.text = time_str
	var ratio := clampf(shown / ONLINE_TURN_LIMIT_SEC, 0.0, 1.0)
	_online_timer_bar.size.x = _online_timer_bar_w * ratio
	var accent := Color(0.28, 0.82, 0.98, 0.96) if _online_turn_owner == 0 else Color(0.90, 0.74, 0.28, 0.94)
	if is_paused_wait:
		accent = Color(0.54, 0.90, 0.62, 0.96)
	elif secs <= 10:
		accent = Color(0.98, 0.24, 0.24, 1.0)
	elif secs <= 25:
		accent = Color(0.98, 0.68, 0.16, 0.96)
	_online_timer_border.color = accent
	_online_timer_bar.color = accent
	if _online_timer_who_label != null and is_instance_valid(_online_timer_who_label):
		_online_timer_who_label.add_theme_color_override("font_color", accent)
	_online_timer_label.add_theme_color_override("font_color", Color(1.0, 0.42, 0.42) if (secs <= 10 and not is_paused_wait) else Color(1.0, 0.97, 0.88))


func _online_rtt_color(rtt: int) -> Color:
	if rtt <= 80:
		return Color(0.30, 0.95, 0.36, 1.0)
	if rtt <= 160:
		return Color(1.0, 0.82, 0.18, 1.0)
	return Color(1.0, 0.24, 0.20, 1.0)


func _is_local_prompt_open(turn_owner: int) -> bool:
	if not _duel.dialog_open.is_empty() or not _duel.list_open.is_empty():
		return true
	if _duel is JoeyPresentationAdapter:
		var adapter := _duel as JoeyPresentationAdapter
		var req: int = adapter.engine.m.u32(0xa57810)
		var local_p: int = adapter.local_native_player
		if (req & 2) != 0 and ((req >> 2) & 1) == local_p:
			return true
	elif (_duel.m.u8(0xa13413) & 2) != 0 and (_duel.m.u8(0xa13413) & 4) == 0:
		return true
	if turn_owner == 1 and _duel.ui_target_selection_mask != 0:
		return true
	return false


## La ventana abierta es una DECISION PROPIA (descartar cartas, materiales de ritual), no el aviso
## de respuesta que pide el rival. Se lee con la misma taxonomia que ya usa _online_step_auto_end:
## los selectores de descarte y estrellas (tipos 8 y 9) y cualquier lista son decisiones; el resto
## de ventanas y la peticion de respuesta del motor son el aviso. El rechazo automatico de mi turno
## es solo para el aviso: una decision propia conserva su tiempo entero (OnlineTurnTimer.step,
## `prompt_is_own_decision`).
func _is_own_decision_open() -> bool:
	if not _duel.list_open.is_empty():
		return true
	if _duel.dialog_open.is_empty():
		return false
	var dtype: int = int(_duel.dialog_open.get("type", 0))
	return dtype == 8 or dtype == 9


func _is_action_menu_open() -> bool:
	if _duel is JoeyPresentationAdapter:
		var adapter := _duel as JoeyPresentationAdapter
		return (adapter.engine.m.u16(0xa57804) & 3) != 0
	return (_duel.m.u8(0xa13408) & 3) != 0


func _safe_slot_card(p: int, loc: int, idx: int) -> int:
	if idx < 0:
		return 0
	if loc == 11:
		var hand_n := _duel.m.u8(DuelMem.pl(p) + 2)
		if idx >= hand_n:
			return 0
	var ptr := _duel.f5419b0(p, loc, idx)
	if ptr <= 0:
		return 0
	return _duel.m.u16(ptr) & 0xfff


## Toggle: create an empty file named net_decouple.flag in the game's user:// folder, or set the
## environment variable YOGIU7_NET_DECOUPLE=1. Remove it to go back to the default. Default off.
func _net_decouple_enabled() -> bool:
	return FileAccess.file_exists("user://net_decouple.flag") or OS.get_environment("YOGIU7_NET_DECOUPLE") == "1"


func _step_online_timer(delta: float, presenting: bool) -> void:
	if _online_timer_panel == null or not is_instance_valid(_online_timer_panel):
		_setup_online_timer_hud()
	var turn_owner := _duel.m.u16(0xa133f2) & 1
	var start_shaded: bool = _visual != null and _visual._start_banner_shade
	var net_waiting: bool = _duel.net_waiting()
	# Progreso del rival: llego un paquete suyo o el motor avanzo desde el ultimo paso.
	var progressed := Lan.received_packets != _online_rx_seen or _duel.executed != _online_exec_seen
	_online_rx_seen = Lan.received_packets
	_online_exec_seen = _duel.executed
	var was_auto_ending := _online_auto_ending
	_online_timer.step(delta, turn_owner, _is_local_prompt_open(turn_owner), net_waiting,
			presenting, start_shaded, progressed, _is_own_decision_open())
	_online_turn_owner = _online_timer.turn_owner
	_online_turn_left = _online_timer.turn_left
	_online_opp_left = _online_timer.opponent_turn_left
	_online_timer_paused = _online_timer.paused
	_online_resp_auto_decline = _online_timer.auto_decline
	_online_auto_ending = _online_timer.auto_ending
	if _online_auto_ending and not was_auto_ending:
		_online_auto_tick = 0
	_refresh_online_timer_hud()
	# El reloj del rival se cuenta tambien aqui: si su turno pasa del limite con su gracia, o si
	# mi reloj lleva demasiado tiempo pausado esperandole sin que llegue nada, no se le espera mas.
	if _online_timer.must_concede() and not _forfeit_handled:
		# Mi reloj llego a cero y mi cierre automatico no consigue cerrar el turno (un cuadro que no
		# se puede contestar solo). La partida esta perdida por tiempo: se concede AQUI, antes de que
		# la sesion se caiga, para que el jugador vea el motivo en vez de una desconexion sin cartel.
		Lan.send_timeout_concede()
		_finish_online_forfeit_win("timeout", true)
		return
	# Una ventana abierta en el turno del rival que el cierre automatico no consigue contestar: es
	# el unico cuadro sin reloj, y sin esto el duelo lo decidia el rival reclamando a los 130 s.
	if _online_timer.prompt_expired and not _forfeit_handled:
		Lan.send_timeout_concede()
		_finish_online_forfeit_win("timeout", true)
		return
	if _online_timer.opponent_stalled:
		# The one drop with no socket event on this side: the relay never told us the rival's link died
		# (measured: a frozen peer produces no peer_left at all, and the relay's own heartbeat is
		# answered by the edge in front of it). The stall clock is then the only thing that notices, so
		# it is the only place that can write the row. Reason says what it is: 130 s of nothing.
		Lan.report_drop("opponent_silent")
		_finish_online_forfeit_win("timeout")


func _online_step_auto_end(steps: int, decline_only: bool) -> void:
	_online_auto_tick += 1
	if is_instance_valid(Game._mobile_pointer):
		Game._mobile_pointer.cancel()
	if not _duel.dialog_open.is_empty():
		if bool(_duel.dialog_open.get("closing", false)):
			if _dialog_box == null or not is_instance_valid(_dialog_box):
				_dialog_box = null
				_duel.dialog_gone()
			return
		var dtype := int(_duel.dialog_open.get("type", 0))
		if dtype in [8, 9]:
			# Tipos 8 y 9 no tienen botones: la unica salida legitima es consumir los descartes
			# (0xa16101) o las estrellas (0xa15fe1). Con la ventana abierta el motor esta parado en
			# f540db0, asi que set_frame_input no llega a nadie: hay que llamar a la misma rutina
			# que la ventana real llama desde su clic (duel_dialog_window.gd:413), f578be0 para el 8
			# y f56b290 para el 9, con el cursor escrito en 0xa161a4/a8/ac.
			var who := int(_duel.m.u32(0xa161b0)) & 1
			var hand_n := _duel.m.u8(DuelMem.pl(who) + 2)
			var hover := {}
			if dtype == 8 and hand_n > 0:
				var slot := (_online_auto_tick >> 1) % hand_n
				hover = {"p": who, "loc": 11, "i": slot, "card": _safe_slot_card(who, 11, slot)}
			var done := false
			for _k in range(40):
				_duel.set_frame_input(0x200, 0, hover, -1)
				var complete: int = _duel.f578be0() if dtype == 8 else _duel.f56b290()
				_duel.set_frame_input(0, 0, hover, -1)
				if complete != 0:
					done = true
					break
			if done:
				_answer_dialog(0)
			_collect_events()
			_redraw()
			return
		var msg := int(_duel.dialog_open.get("msg", _duel.dialog_open.get("message", -1)))
		var ans := 0
		if dtype == 1:
			# 0xe6 asks "End your turn?" (1 = Yes / end turn, 0 = No / stay in Main Phase).
			ans = 1 if (not decline_only and msg == 0xe6) else 0
		elif dtype == 2:
			ans = 1
		elif dtype == 3:
			# 0xe5 / 0xdc / 0xdd are the 3-choice phase menus (1 = End Turn, 2 = Cancel).
			if not decline_only and msg in [0xe5, 0xdc, 0xdd]:
				ans = 1
			else:
				var def_val := int(_duel.dialog_open.get("default", -1))
				ans = def_val if def_val >= 0 else 1
		elif dtype in [4, 5, 6, 7]:
			ans = 0
		_answer_dialog(ans)
		return
	if not _duel.list_open.is_empty():
		if bool(_duel.list_open.get("closing", false)):
			if _list_window == null or not is_instance_valid(_list_window):
				_list_window = null
				_duel.list_gone()
			return
		var mode := int(_duel.list_open.get("mode", 0))
		var close_val := 0
		if mode == 1:
			if _duel.list_open.has("custom_pick"):
				# Closed without a click: no row is chosen (the pick reads this flag, not row 0).
				(_duel.list_open["custom_pick"] as Dictionary)["no_click"] = true
			elif _duel.f4073e0() > 0:
				_duel.f4073a0(0)
			close_val = 0
		elif mode in [2, 3]:
			var total: int = _duel.f4073e0()
			var limit := int(_duel.list_open.get("selection_limit", 1))
			var need := mini(total, maxi(1, limit))
			var order := 0
			for k in need:
				if _duel.f407570(k) == 0:
					order += 1
					_duel.f407540(k, order)
				else:
					order = maxi(order, _duel.f407570(k))
			close_val = order if bool(_duel.list_open.get("native_selection", false)) else 1
		if _list_window != null and is_instance_valid(_list_window):
			_list_window._close(close_val)
		else:
			_list_window = null
			_duel.list_close(close_val)
			_duel.list_gone()
		return
	if _duel is JoeyPresentationAdapter:
		var adapter := _duel as JoeyPresentationAdapter
		var req_t: int = adapter.engine.m.u32(0xa57810)
		var local_p_t: int = adapter.local_native_player
		if (req_t & 2) != 0 and ((req_t >> 2) & 1) == local_p_t:
			var req_kind := (req_t >> 3) & 0x3f
			var tp := 0
			var tloc := 0
			var tidx := 0
			var tcard := 0
			var force_cancel := false
			if req_kind == 5:
				var opp_hand_n := _duel.m.u8(DuelMem.pl(1) + 2)
				if opp_hand_n > 0:
					tp = 1
					tloc = 11
					tidx = (_online_auto_tick >> 1) % opp_hand_n
					tcard = _safe_slot_card(tp, tloc, tidx)
				else:
					force_cancel = true
			elif req_kind == 6:
				var own_hand_n := _duel.m.u8(DuelMem.pl(0) + 2)
				if own_hand_n > 0:
					tp = 0
					tloc = 11
					tidx = (_online_auto_tick >> 1) % own_hand_n
					tcard = _safe_slot_card(tp, tloc, tidx)
				else:
					force_cancel = true
			else:
				var base_slot := (_online_auto_tick >> 1) % 20
				for off in 20:
					var t_slot := (base_slot + off) % 20
					var cand_p := 0 if t_slot < 10 else 1
					var tz := t_slot % 10
					var cand_loc := 0 if tz < 5 else 5
					var cand_idx := tz if tz < 5 else tz - 5
					var cand_card := _safe_slot_card(cand_p, cand_loc, cand_idx)
					if cand_card != 0 or off == 19:
						tp = cand_p
						tloc = cand_loc
						tidx = cand_idx
						tcard = cand_card
						if cand_card != 0:
							break
			var thover := {} if force_cancel else {"p": tp, "loc": tloc, "i": tidx, "card": tcard}
			var tpress := (0x100 if (force_cancel or (_online_auto_tick % 6) == 1) else 0x200) if (_online_auto_tick & 1) == 1 else 0
			for _i in range(steps):
				if _lan:
					Lan._poll()
				_duel.set_frame_input(tpress, 0, thover, -1)
				tpress = 0
				if not _perf_engine_step():
					_finished = true
					break
				_duel.set_frame_input(0, 0, thover, -1)
				if _collect_visual_events() or _finished or (_duel.m.u16(0xa133f2) & 1) != 0:
					break
			_collect_events()
			_redraw()
			return
	if _duel.ui_target_selection_mask != 0:
		# Right-click (0x100) cancels attack target selection (0xf00000) and cancelable effect targets cleanly
		# without triggering an attack; only fall back to clicking an occupied slot for mandatory targets.
		var try_cancel := decline_only or (_online_auto_tick % 8) < 6
		var tpress2 := (0x100 if try_cancel else 0x200) if (_online_auto_tick & 1) == 1 else 0
		var thover2 := {}
		if not try_cancel and tpress2 != 0:
			var base_slot2 := (_online_auto_tick >> 1) % 20
			for off2 in 20:
				var t_slot2 := (base_slot2 + off2) % 20
				var cp := 0 if t_slot2 < 10 else 1
				var tz2 := t_slot2 % 10
				var cloc := 0 if tz2 < 5 else 5
				var cidx := tz2 if tz2 < 5 else tz2 - 5
				var ccard := _safe_slot_card(cp, cloc, cidx)
				if ccard != 0:
					thover2 = {"p": cp, "loc": cloc, "i": cidx, "card": ccard}
					break
		for _i in range(steps):
			if _lan:
				Lan._poll()
			_duel.set_frame_input(tpress2, 0, thover2, -1)
			tpress2 = 0
			if not _perf_engine_step():
				_finished = true
				break
			_duel.set_frame_input(0, 0, thover2, -1)
			if _collect_visual_events() or _finished or (_duel.m.u16(0xa133f2) & 1) != 0:
				break
			if _duel.ui_target_selection_mask == 0 or not _duel.dialog_open.is_empty() or not _duel.list_open.is_empty():
				break
		_collect_events()
		_redraw()
		return
	if decline_only:
		return
	var before := _duel.executed
	var net_waiting: bool = _duel.net_waiting()
	var action_menu_open := _is_action_menu_open()
	var can_end_phase := (not net_waiting) and (not action_menu_open) and _waiting_for_player()
	var press_bit := 0
	var ph := -1
	if not net_waiting:
		if action_menu_open:
			press_bit = 0x100 if (_online_auto_tick & 1) == 1 else 0
			ph = -1
		elif can_end_phase:
			press_bit = 0x200 if (_online_auto_tick & 1) == 1 else 0
			ph = 5
	for _i in range(steps):
		if _lan:
			Lan._poll()
		_duel.set_frame_input(press_bit, 0, {}, ph)
		press_bit = 0
		if not _perf_engine_step():
			_finished = true
			break
		_duel.set_frame_input(0, 0, {}, ph)
		if _collect_visual_events():
			break
		if _finished or (_duel.m.u16(0xa133f2) & 1) != 0:
			break
		if not _duel.dialog_open.is_empty() or not _duel.list_open.is_empty():
			break
		if _duel.ui_target_selection_mask != 0:
			break
		if not can_end_phase and not _duel.net_waiting() and not _is_action_menu_open() and _waiting_for_player():
			break
	_refresh_cursor(true)
	_collect_events()
	if _finished or before != _duel.executed:
		_redraw()


## Un duelo en red cuyo mazo no se pudo cargar no empieza: el motor no arranco (f5418a0 no se
## llamo). Se cierra la sesion - el rival no puede quedarse esperando una partida que este lado no
## va a jugar - y se dice QUE mazo fallo y por que, en vez de dejar un tablero mudo con un motor a
## cero. El aviso vuelve al titulo; el editor solo se ofrece si el mazo que falla es el mio.
func _online_deck_refusal(marker: String, player: int) -> void:
	Lan.close()
	var mine := player != 1
	_show_deck_error_text(_deck_refusal_phrase(marker, not mine), mine)


## Resuelve un aviso de abandono del rival: concesion suya (yo gano), reclamacion que no cuadra con
## mi estado (empate, ver _forfeit_claim_mismatch) o cliente anterior sin cuenta (derrota de siempre).
## Se llama al RECIBIR el aviso, con el socket abierto, y tambien desde el camino de desconexion.
func _resolve_forfeit_notice() -> void:
	if _forfeit_handled or not _online_timer_enabled or not Lan.peer_forfeited:
		return
	# Concesion suya (esta al umbral y yo no): gano yo.
	if Lan.peer_auto_ends >= 0 and _online_timer.claim_is_concession(Lan.peer_auto_ends):
		_finish_online_forfeit_win("timeout")
		return
	# Los DOS al umbral: ni el ni yo hemos jugado y ninguno puede llevarse el duelo. Sin la condicion
	# `draw` esta rama se comia el caso NORMAL, donde el que reclama esta bien (su cuenta es 0).
	if Lan.peer_auto_ends >= 0 and _online_timer.draw:
		_forfeit_claim_mismatch()
		return
	# Reclamacion legitima: el que lleva sin jugar soy yo, y el resultado es la derrota de siempre.
	_finish_online_forfeit_win("timeout", true)


func _handle_online_disconnect() -> void:
	if _forfeit_handled:
		return
	# My own transport died (relay restart, dead socket): say it on the screen and give the way out. This used to fall
	# through to the silent exit below, so the player who was cut saw the duel stop and then the title with no word at all.
	if _transport_lost_is_mine():
		_show_transport_lost()
		return
	if _online_timer_enabled and not _grace_active and not Lan.peer_forfeited and Lan.grace_eligible():
		_begin_grace()
		return
	if _online_timer_enabled and Lan.peer_forfeited:
		_resolve_forfeit_notice()
		return
	if _online_timer_enabled and Lan.peer_left_reason != "" and not Lan.peer_left_reason.begins_with("local_"):
		_finish_online_forfeit_win(Lan.peer_left_reason)
		return
	_forfeit_handled = true
	if _online_timer_panel != null and is_instance_valid(_online_timer_panel):
		_online_timer_panel.visible = false
	set_process(false)
	Game.lan_lost(game)


## True when the link that died is MINE and the duel has no result yet. Relay reasons that mean "my link": local_timeout
## and local_disconnect (lan.gd:1013, :1023). An empty reason is the LAN transport, where neither side can tell whose link
## died: the notice then says the same true thing to both instead of saying nothing to both.
func _transport_lost_is_mine() -> bool:
	if not _lan or _result != null or _grace_active or _lost_notice != null:
		return false
	if not Lan.terminated or _duel == null or _duel.winner() != 0:
		return false
	if Lan.peer_surrendered or Lan.peer_forfeited or Lan.peer_timed_out:
		return false
	var reason: String = Lan.peer_left_reason
	return reason.begins_with("local_") or reason == ""


## One notice over the frozen board: what happened, that there is no rejoin for either side, and the way out. Same shape as
## _show_deck_error_text, and the same exit the silent path took (Game.lan_lost: close, stop the music, back to the title, or
## back to an offline duel that was paused behind this one).
func _show_transport_lost() -> void:
	if _lost_notice != null:
		return
	set_process(false)
	if _wait_label != null:
		_wait_label.waiting = false
		_wait_label.visible = false
	if _online_timer_panel != null and is_instance_valid(_online_timer_panel):
		_online_timer_panel.visible = false
	if is_instance_valid(Game._mobile_pointer):
		Game._mobile_pointer.cancel()
	# DRAFT: the Arabic a player reads is the owner's to write. This line is a draft for him to replace, not final wording.
	var head := ""
	var sub := ""
	var out_text := ""
	if Assets.lang == "a":
		head = "انقطع اتصال المبارزة — المبارزة مش هتكمل."
		sub = "مش هينفع ترجع لنفس المبارزة، ولا الخصم كذلك."
		out_text = "اخرج للقائمة"
	elif Assets.lang == "s":
		head = "Se perdió la conexión del duelo: el duelo no puede continuar."
		sub = "No puedes volver a este duelo, y el rival tampoco."
		out_text = "Salir al menú"
	else:
		head = "The duel connection was lost: this duel cannot continue."
		sub = "You cannot return to this duel, and neither can your opponent."
		out_text = "Leave to menu"
	var layer := CanvasLayer.new()
	layer.name = "LostNotice"
	layer.layer = 200
	add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	margin.add_child(box)
	var head_lbl := Label.new()
	head_lbl.name = "LostHead"
	head_lbl.text = head
	head_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head_lbl.custom_minimum_size = Vector2(520, 0)
	head_lbl.add_theme_font_size_override("font_size", 17)
	head_lbl.add_theme_color_override("font_color", Color(0.93, 0.95, 1.0))
	head_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if Assets.lang == "a" else HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(head_lbl)
	var sub_lbl := Label.new()
	sub_lbl.name = "LostSub"
	sub_lbl.text = sub
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.custom_minimum_size = Vector2(520, 0)
	sub_lbl.add_theme_font_size_override("font_size", 14)
	sub_lbl.add_theme_color_override("font_color", Color(0.78, 0.81, 0.88))
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if Assets.lang == "a" else HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(sub_lbl)
	var btn := Button.new()
	btn.name = "LostOut"
	btn.text = out_text
	btn.custom_minimum_size = Vector2(180, 44)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(btn)
	btn.pressed.connect(_leave_after_transport_loss)
	_lost_notice = layer


## The way out. The same exit the silent path took, kept in one place so the two cannot drift: Game.lan_lost closes the
## session, stops the music and returns to the title, or gives back an offline duel that was waiting behind this one.
func _leave_after_transport_loss() -> void:
	if _forfeit_handled:
		return
	_forfeit_handled = true
	if is_instance_valid(Audio):
		Audio.play_sfx("%s/voice/internal/decide.wav" % game)
	Game.lan_lost(game)


func _begin_grace() -> void:
	_grace_active = true
	Lan.grace_until_msec = Lan.grace_start_msec() + Lan.PEER_GRACE_MSEC
	# The duel, the turn timer, the response timer and the stall clock all stop here (no engine step in _process).
	if _wait_label != null:
		_wait_label.waiting = false
		_wait_label.visible = false
	if _online_timer_panel != null and is_instance_valid(_online_timer_panel):
		_online_timer_panel.visible = false
	# _label() already parents the node; adding it again crashed with "already has a parent"
	# the moment a peer dropped. Reuse the label if it is still alive, otherwise make one.
	if _grace_label != null and is_instance_valid(_grace_label):
		_grace_label.queue_free()
	_grace_label = _label(Vector2(80, 64), Vector2(640, 32), 16)
	_grace_label.z_index = 95
	_grace_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grace_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grace_bg := StyleBoxFlat.new()
	grace_bg.bg_color = Color(0, 0, 0, 0.82)
	grace_bg.set_corner_radius_all(4)
	_grace_label.add_theme_stylebox_override("normal", grace_bg)
	_grace_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_grace_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	_grace_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_grace_label.add_theme_constant_override("shadow_offset_x", 1)
	_grace_label.add_theme_constant_override("shadow_offset_y", 1)
	_grace_shown = -1
	_tick_grace()


func _tick_grace() -> void:
	var left_ms: int = Lan.grace_until_msec - Time.get_ticks_msec()
	if left_ms <= 0:
		var reason: String = Lan.peer_left_reason
		_grace_active = false
		Lan.grace_until_msec = 0
		if _grace_label != null and is_instance_valid(_grace_label):
			_grace_label.queue_free()
		_grace_label = null
		_finish_online_forfeit_win(reason)
		return
	var secs := ceili(float(left_ms) / 1000.0)
	if secs == _grace_shown or _grace_label == null:
		return
	_grace_shown = secs
	# Honest and short: there is no rejoin, so nothing here may promise one. It says what is happening and
	# what happens next, and the number is the real remaining time, which can be under ten seconds when the
	# relay was slow to notice - the owner's rule counts those ten from the rival's last living moment.
	if Assets.lang == "a":
		_grace_label.text = "الخصم انقطع — لو ما رجعش في %d ث تكسب" % secs
	elif Assets.lang == "s":
		_grace_label.text = "Rival desconectado: si no vuelve en %d s, ganas" % secs
	else:
		_grace_label.text = "Opponent disconnected: win in %d s if they do not return" % secs


## Lo que se decide cuando la reclamacion del rival NO cuadra con mi estado (el dice que me quede
## sin tiempo y mi cuenta de cierres automaticos dice que el que lleva sin jugar es el).
## UN SOLO SITIO: el resultado de este caso se cambia aqui y en ningun otro sitio.
##   0 = empate (lo que se envia hoy) | 1 = gano yo (pierde el que reclama) | 2 = pierdo yo (lo de antes)
func _forfeit_claim_mismatch_outcome() -> int:
	return 0


func _forfeit_claim_mismatch() -> void:
	# La reclamacion no cuadra: el duelo se cierra por decision local, sin mandar nada al rival. Lo
	# que se mande aqui llegaria a un cliente que no conoce el paquete y lo meteria en la cola del
	# motor (lan.gd:961-965), asi que este lado decide y el otro se queda con lo de siempre.
	var outcome := _forfeit_claim_mismatch_outcome()
	_finish_online_forfeit_win("forfeit_mismatch", outcome == 2, outcome == 0, false)


func _finish_online_forfeit_win(reason: String, lost := false, draw := false, announce := true) -> void:
	if _forfeit_handled or _result != null:
		return
	# Instrumento, no comportamiento: el motivo queda escrito en el log para que un run no tenga
	# que deducir el final del texto del cartel. Un "Opponent timed out" puede venir de mi propia
	# reclamacion (timeout) o del aviso del rival (timeout_peer) y solo esta linea los separa.
	print("FORFEIT reason=%s lost=%s draw=%s auto_ends=%d" % [reason, str(lost), str(draw), _online_timer.auto_ends if _online_timer != null else -1])
	if announce and not draw and reason == "timeout":
		if not _online_timer.may_claim():
			# Este lado lleva cerrandose solo hasta el umbral: en vez de reclamar, CONCEDE. Reclamar
			# aqui es lo que hacia ganar al que no juega (defecto reportado, telegram 78234011).
			Lan.send_timeout_concede()
			lost = true
		else:
			# La reclamacion lleva mi cuenta de cierres automaticos: es la unica evidencia de quien
			# lleva sin jugar, porque los paquetes de cierre automatico son indistinguibles de actividad.
			# La reclamacion de ranked sale AQUI, junto a la del abandono y antes de cualquier cierre:
			# asi el receptor la tiene en la bandeja cuando decide, y su empate contra mi victoria da
			# NO_POINTS en las dos maquinas. Mandarla al terminar era demasiado tarde.
			RankedDuel.announce_claim(RankedPoints.WIN)
			Lan.send_forfeit_claim(_online_timer.auto_ends)
	if announce and lost and reason == "surrender":
		Lan.send_surrender()
	if draw:
		RankedDuel.announce_claim(RankedPoints.DRAW)
	var peer_claim := RankedDuel.take_peer_claim()
	# Si el rival reclama EMPATE y yo reclamo victoria, las dos maquinas tienen que decir lo mismo:
	# no gana nadie. Sin esto el que reclama pinta "Opponent timed out - you win!" mientras el otro
	# pinta empate, que es el mismo defecto con el signo cambiado.
	var agree_draw := not draw and not lost and peer_claim == RankedPoints.DRAW
	if agree_draw:
		print("FORFEIT agree_draw: su reclamacion contradice la mia, no gana nadie")
	_forfeit_handled = true
	_finished = true
	_online_auto_ending = false
	if is_instance_valid(Game._mobile_pointer):
		Game._mobile_pointer.cancel()
	if _wait_label != null:
		_wait_label.waiting = false
		_wait_label.visible = false
	if _online_timer_panel != null and is_instance_valid(_online_timer_panel):
		_online_timer_panel.visible = false
	if _dialog_box != null and is_instance_valid(_dialog_box):
		_dialog_box.queue_free()
		_dialog_box = null
	if _list_window != null and is_instance_valid(_list_window):
		_list_window.queue_free()
		_list_window = null
	Lan.close()
	_cached_resume_snapshot.clear()
	DuelResume.clear()
	if draw or agree_draw:
		_text = "انتهت المبارزة بالتعادل — لا فائز." if Assets.lang == "a" else ("La partida terminó en empate." if Assets.lang == "s" else "The duel ended in a draw.")
	elif reason == "surrender":
		if lost:
			_text = "انسحبت من المبارزة — خسرت." if Assets.lang == "a" else ("Te rendiste — perdiste." if Assets.lang == "s" else "You surrendered — you lose.")
		else:
			_text = "انسحب الخصم — فزت بالمبارزة!" if Assets.lang == "a" else ("El rival se rindió — ¡ganaste!" if Assets.lang == "s" else "Opponent surrendered — you win!")
	elif lost:
		_text = "انتهى وقتك — خسرت المبارزة!" if Assets.lang == "a" else ("Se agotó tu tiempo — perdiste." if Assets.lang == "s" else "You timed out — you lose.")
	elif Assets.lang == "a":
		_text = "انتهى وقت الخصم — فزت بالمبارزة!" if reason in ["timeout", "timeout_peer"] else "انقطع اتصال الخصم — فزت بالمبارزة!"
	elif Assets.lang == "s":
		_text = "Se agotó el tiempo del rival — ¡ganaste!" if reason in ["timeout", "timeout_peer"] else "El rival se desconectó — ¡ganaste!"
	else:
		_text = "Opponent timed out — you win!" if reason in ["timeout", "timeout_peer"] else "Opponent disconnected — you win!"
	var banner := _label(Vector2(240, 28), Vector2(540, 32), 16)
	banner.z_index = 95
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	banner.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	banner.add_theme_constant_override("shadow_offset_x", 1)
	banner.add_theme_constant_override("shadow_offset_y", 1)
	banner.text = _text
	var winner := 0 if (draw or agree_draw) else (2 if lost else 1)
	Game.record_duel_result(winner)
	if draw:
		RankedDuel.settle_claim(get_instance_id(), RankedPoints.DRAW, peer_claim)
	elif agree_draw:
		RankedDuel.settle_claim(get_instance_id(), RankedPoints.WIN, peer_claim)
	elif not lost and reason == "timeout":
		RankedDuel.settle_claim(get_instance_id(), RankedPoints.WIN, peer_claim)
	else:
		RankedDuel.settle_forfeit(get_instance_id(), lost)
	# El aviso de puntos del modo ranked se pinta en una capa por encima de la escena y tapaba el
	# motivo del final durante sus 5 s. Se coloca el cartel DEBAJO del aviso, y despues de crearlo:
	# el aviso nace en settle_forfeit, asi que antes de esa llamada todavia no tiene tamaño.
	if is_instance_valid(Online):
		var notice_rect: Rect2 = Online.top_notice_rect()
		if notice_rect.size.y > 0.0:
			# El aviso se pinta mas alto que el rectangulo que declara, y esa altura cambia entre
			# partidas: colgar el cartel de su borde inferior lo dejaba medio tapado. Va a la banda
			# libre de abajo, debajo del cuadro de repeticion, que es sitio fijo y no depende del aviso.
			banner.position.y = 474.0
	# El cartel cae sobre el tablero, y el tablero no es un fondo liso: una banda oscura detras lo
	# mantiene legible sobre el arte y sobre el borde del cuadro de repeticion.
	var backing := ColorRect.new()
	backing.position = Vector2(banner.position.x, banner.position.y - 2.0)
	backing.size = Vector2(banner.size.x, banner.size.y)
	backing.color = Color(0.0, 0.0, 0.0, 0.78)
	backing.z_index = 94
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backing)
	if _visual != null:
		_visual.end_banner = ""
		_visual._shade_on = true
		_visual._shade_c = 0x100
		_visual._shade_draw_c = 0x100
		_visual._render()
	_result = DuelResult.new()
	_result.setup(game, winner, _duel.m.u32(0xa114b4) & ~0x100, false)
	_result.finished.connect(func() -> void:
		Game.finish_normal_duel(game, Game.match_outcome if Game.duel_mode in [0, 1, 3] else winner))
	add_child(_result)

## FIRST-DRAW HITCH. A card whose art has never been decoded costs ~3,688 usec to load (worst 13,495
## over ten cards, measured on the shipped pack) against ~14 usec once it is in memory, so the first
## hand draw pays twenty to forty milliseconds in one frame in front of the player. Both decks are
## known here, so their art is decoded over the following frames, two cards a frame, while the intro
## is on screen - a slow moment there costs nothing. Nothing is drawn differently: this only fills the
## texture cache CardDB already keeps.
var _warm_queue: Array[int] = []


func _warm_deck_art(decks: Array) -> void:
	for d: Dictionary in decks:
		for key in ["main", "fusion"]:
			for raw in d.get(key, []):
				var id := int(raw)
				if id > 0 and not _warm_queue.has(id):
					_warm_queue.append(id)
	if not _warm_queue.is_empty():
		_warm_loop()


func _warm_loop() -> void:
	while not _warm_queue.is_empty():
		for i in 2:
			if _warm_queue.is_empty():
				break
			CardDB.card_texture(_warm_queue.pop_front())
		await get_tree().process_frame
