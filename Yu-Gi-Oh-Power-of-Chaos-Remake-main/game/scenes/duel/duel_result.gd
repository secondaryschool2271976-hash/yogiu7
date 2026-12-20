class_name DuelResult
extends Node2D
## Escena de resultado tras el duelo (indice 4, 0x4633f0; maquina de estados 0x435410). Se
## dibuja sobre el campo congelado y oscurecido por el sombreado (0x464490). Detalle en
## docs/duel/POST_DUELO.md.
## - Estado 1 (0x433e50): victorias/derrotas/empates y racha del juego en el guardado.
## - Estado 6, solo si gana: cartel de resultado que se encoge (0x463160/0x463210) y YOU GET
##   (0x434cc0 elige la carta, 0x433cb0/0x433260/0x433520 la animacion); al acabar, clic o
##   decidir.
## - Estado 5, solo en match: el cartel se encoge a la vez que sale el tablero (0x434810,
##   match_board.gd); se sigue cuando no queda nada activo (0x432c00).
## - Estado 6: YOU GET solo con el resultado global DAT_005af764 == 1 (en match, 3 cartas).
## - Estado 7: fundido (0x532390) y cambio de escena.

signal finished

const CARD_W := 200
const CARD_H := 290
const RewardInput = preload("res://core/duel_input.gd")

var game := "yugi"
var result := 0
var _state := 0
var _banner := 0
var _t := 0
var _cards: Array = []  # [{id, new}]
var _sparks: Array = []
var _fade := 0
var _clock := 0.0
## Contadores de cartel, rotulo, cartas, chispas y fundido mezclados entre ticks.
var _blend := NativeBlend.new()
var _clicked := false
var _lang := "s"
var _names: Array[Label] = []
var _match := false
var _outcome := 0
var _owns_banner := true
var _board: Node2D = null
var _replay_question: PocDialog
static var _mask_shaders := {}
var _joey_reward_ready := false
var _joey_retry := false
var _joey_wait := 0
var _joey_counter := 0
var _joey_saved := false
var _joey_keys := 0
var _joey_pressed := false
var _joey_released := false
var _joey_left_down := false
var _joey_previous_down := false
var _joey_pointer := Vector2.ZERO
## Joey a54e5c & 0x40 (comando 0x28, 408410): rendición; 446df0 no cuenta el resultado.
var _surrendered := false
## The record is written once per duel, and only for a real duel.
var _recorded := false
var _online_reward := false
## Which page of the payout is on screen. A payout bigger than one row is shown in pages
## (core/card_reward.gd explains why a match's 6 is 3+3 and an online 8 is 4+4). The cards are
## granted in full when the result is set up, so paging is the reveal and never the grant.
var _page := 0


## `winner`: 1 gana el jugador, 2 la CPU, 3 empate (0x53d650).
func setup(game_id: String, winner: int, duel_flags: int = 0, surrendered := false) -> void:
	game = game_id
	result = winner
	_surrendered = surrendered
	_online_reward = Game.duel_mode == 3 and Lan.is_online()
	z_index = 70
	_lang = Assets.lang if Assets.exists("%s/duel/get/you_get_%s1.png" % [game, Assets.lang]) else "e"
	_record(duel_flags)
	_state = 2
	_match = Game.duel_mode == 1
	_owns_banner = winner == 1 or _match
	_outcome = Game.match_outcome if Game.duel_mode in [0, 1, 3] else winner
	if _outcome == 1 and game != "joey":
		_cards = _choose_cards(_reward_total())   # 0x434ba0 en match
		_save_cards()
	# 435410 estado1, DAT_a114b4 bit8. Joey 447000 estado1: tras rendirse (a54e5c & 0x40)
	# tampoco pregunta por la repetición.
	if (duel_flags & 0x100) != 0 or (_surrendered and game == "joey"): _after_replay()


## 0x433e50: estadisticas comunes y racha (DAT_00a11218, DAT_00a11215/16).
func _record(duel_flags := 0) -> void:
	if _recorded or not Game.recording_enabled():
		return
	_recorded = true
	# 446df0 con a54e5c & 0x40 (Joey) y 433e50 con DAT_a114b4 bit8 (Yugi/Kaiba, comando0x40):
	if (_surrendered and game == "joey") or (game != "joey" and (duel_flags & 0x100) != 0):
		var surrendered_stats: Dictionary = SaveData.record_result(game, 2)
		if int(surrendered_stats.get("streak_last", 0)) == 1:
			surrendered_stats["streak"] = 0
		surrendered_stats["streak_last"] = 2
		SaveData.data["stats"][game] = surrendered_stats
		SaveData.save()
		return
	var stats: Dictionary = SaveData.record_result(game, result)
	var last_win := int(stats.get("streak_last", 0)) == 1
	if last_win == (result == 1):
		stats["streak"] = mini(0xff, int(stats.get("streak", 0)) + 1)
	else:
		stats["streak"] = 1
	stats["streak_last"] = 1 if result == 1 else 2
	if game == "joey":
		var adjusted = RivalDeckChoice.joey_after_result(int(stats.get("level", 1)),
			Game.joey_full_cards(), int(stats["streak_last"]), int(stats["streak"]), Game.match_outcome != 0)
		stats["level"] = adjusted.x
		stats["streak"] = adjusted.y
	SaveData.data["stats"][game] = stats
	# Nivel por grupos: cada grupo del nivel actual cuenta una vez, y el nivel solo sube
	# cuando estan todos ganados (core/duel_level.gd).
	# Joey too on the NEW ladder: that ladder is data the duel hands out like the other two, so a
	# win must mark its group or his eight levels can never be beaten. The ORIGINAL ladder stays
	# yugi/kaiba only: DuelLevel.apply_result returns false for Joey on purpose, because his level
	# is his own native rule (RivalDeckChoice.joey_after_result above), not the groups table.
	if game in ["yugi", "kaiba", "joey"]:
		if NewLadder.is_new_path(Game.rival_deck):
			NewLadder.apply_result(game, result, Game.rival_deck)
		elif game in ["yugi", "kaiba"]:
			DuelLevel.apply_result(game, result, Game.rival_deck)
		stats = SaveData.data["stats"][game]
	if game in ["yugi", "kaiba"]:
		var other := "kaiba" if game == "yugi" else "yugi"
		SaveData.data["stats"][other]["streak"] = stats["streak"]
		SaveData.data["stats"][other]["streak_last"] = stats["streak_last"]
	SaveData.save()
	# One row in the online match log, written where the record is written and only when the opponent
	# is a real account: the relay named them when the match was made.
	if _online_reward and is_instance_valid(Online) and Online.is_logged_in():
		Online.record_online_match(result, game, Lan.online_pool if is_instance_valid(Lan) else "")


## How many cards this win pays. The count and the new-only rule live in core/card_reward.gd so the
## offline duel, the match and the online duel cannot drift apart, and so a cell can measure them
## without a duel. 0x434ba0 decided this inline before, at this call site and again in the Joey offer.
func _reward_total() -> int:
	return CardReward.total(_online_reward, _match)


## 0x434cc0: n cartas al azar entre las que se ganan en este juego (CARD_Pack.bin, orden de
## indice); 1-3 tiradas segun el % de coleccion (>= 80 %, >= 90 %) hasta que salga una nueva.
func _choose_cards(n: int) -> Array:
	var pool := CardReward.released_only(CardDB.obtainable_in(game), CardDB.is_released)
	pool.sort_custom(func(a, b): return int(a["index"]) < int(b["index"]))
	return CardReward.choose(pool, n, SaveData.card_count, UiRandom.draw_mod,
			LauncherSettings.new_cards_only)   # 0x434d5d draws


## The cards on the current page. Everything that draws, labels, sparks or counts the offer reads
## this, so a payout of 6 or 8 can never be laid out as one row of more than four.
func _shown() -> Array:
	var size := CardReward.page_size(_online_reward)
	var from := _page * size
	if from >= _cards.size():
		return []
	return _cards.slice(from, mini(from + size, _cards.size()))


func _has_next_page() -> bool:
	return (_page + 1) * CardReward.page_size(_online_reward) < _cards.size()


## Turn the page of the reveal: the next cards fly in from zero, with the same timing the first page
## used, and the labels of the page that just left are freed instead of stacking on the next one.
func _next_page() -> void:
	_page += 1
	_t = 0
	for label in _names:
		label.free()
	_names.clear()
	_sparks.clear()


func _save_cards() -> void:
	for c in _cards:
		if SaveData.card_count(c["id"]) < 255:
			SaveData.add_card(c["id"])
	SaveData.save()
	if _online_reward and is_instance_valid(Online) and Online.is_logged_in():
		Online.sync_collection_now()


func _input(event: InputEvent) -> void:
	if game == "joey" and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_joey_left_down = event.pressed
	if _state == 5 and _board != null:
		if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) 				or (event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]):
			_board.click()
			get_viewport().set_input_as_handled()
		return
	if _state != 6:
		return  # el cuadro de repeticion recibe su propia entrada
	if game == "joey":
		if event is InputEventMouse:
			_joey_pointer = get_global_transform_with_canvas().affine_inverse() * event.position
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_joey_left_down = event.pressed
			get_viewport().set_input_as_handled()
		elif event is InputEventKey and event.pressed and not event.echo:
			_joey_keys |= RewardInput.slots(event, game)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_clicked = true
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		_clicked = true
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_clock += NativeClock.ticks(delta)
	while _clock >= 1.0:
		_clock -= 1.0
		_blend.tick()
		_step()
	_blend.fraction = _clock
	if _board != null: _board.show_between(_clock)
	_build_sprites()
	queue_redraw()


## 0x435410 estado 2: 0x456660(1, 400, 428) = deck_c/replay_quest.txt (w_replay_q con
## q_y/q_n). +0x2b4 == 0 (Si) -> estado 3 (guardar la repeticion), si no -> 5.
func _ask_replay() -> void:
	var dir := "%s/deck_c/" % game
	var bg := Assets.texture(dir + Assets.layout(dir + "replay_quest.txt").resource(0))
	if bg == null:
		_after_replay()
		return
	var center := Vector2(400, 460 if game == "joey" else 428)
	var half := bg.get_size() / 2.0
	var d := PocDialog.new(bg, center - (half.floor() if game in ["kaiba", "joey"] else half.ceil()))
	for pair in [["yes", "dlg_replayq_yes"], ["no", "dlg_replayq_no"]]:
		var l := Assets.layout(dir + pair[1] + ".txt")
		d.add_button(pair[0], Vector2(l.position(0)), Assets.texture(dir + l.resource(0)), Assets.texture(dir + l.resource(1)))
	d.cancel_id = "no"
	if game in ["kaiba", "joey"]:
		# Ka44f660/44f800 y Jo4739a0/461ab0 esperan el cierre tras confirmar.
		d.enable_native_editor()
		d.closing.connect(func(_id: String) -> void:
			var sound := "return" if game == "joey" and d.native_phase == 5 else "decide"
			Audio.play_sfx("%s/voice/internal/%s.wav" % [game, sound]))
		_replay_question = d
	d.closed.connect(func(id: String) -> void:
		_replay_question = null
		d.queue_free()
		if id == "yes":
			_save_replay()
		else:
			_after_replay())
	add_child(d)


## Carpeta de repeticiones guardadas (el original usa CommonDir; aqui, junto a la partida).
static func replays_dir(game_id: String) -> String:
	return Paths.save_dir.path_join("replays").path_join(game_id)


static func replay_files(game_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	var dir := replays_dir(game_id)
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			if f.get_extension().to_lower() == "ydr":
				out.append(f.get_basename())
	out.sort()
	return out


## Estado 3: lista de guardado 0x4587d0(4). Al cerrarla se pasa a 5; con Aceptar se escribe
## (0x4370b0 -> 0x436f60) y, si falla, el estado 4 avisa (0x459550) y vuelve a la lista.
## Si el nombre ya existe se confirma con el modo 2 del mismo cuadro (deck_c/overwrite.txt).
func _save_replay() -> void:
	var d: PocDialog = load("res://scenes/deck_editor/deck_file_dialog.gd").for_replay(game, 4, replay_files(game))
	d.closed.connect(func(id: String) -> void:
		if id == "ok":
			_write_replay(str(d.get("chosen_name")))
		else:
			Audio.play_sfx("%s/voice/internal/return.wav" % game)
			_after_replay())
	if game != "kaiba": Audio.play_sfx("%s/voice/internal/decide.wav" % game)
	add_child(d)


func _write_replay(name: String, confirmed := false) -> void:
	var path := replays_dir(game).path_join(name + ".ydr")
	if FileAccess.file_exists(path) and not confirmed:
		var dir := "%s/deck_c/" % game
		var d := PocDialog.new(Assets.texture(dir + Assets.layout(dir + "overwrite.txt").resource(0)))
		for pair in [["ok", "dlg_ow_ok"], ["cancel", "dlg_ow_cancel"]]:
			var l := Assets.layout(dir + pair[1] + ".txt")
			d.add_button(pair[0], Vector2(l.position(0)), Assets.texture(dir + l.resource(0)), Assets.texture(dir + l.resource(1)))
		d.closed.connect(func(id: String) -> void:
			if id == "ok":
				_write_replay(name, true)
			else:
				_save_replay())
		add_child(d)
		return
	var duel := get_parent()
	if duel != null and duel.has_method("make_replay") and duel.make_replay().save(path):
		_after_replay()
	else:
		Audio.play_sfx("%s/voice/internal/unable.wav" % game)
		_replay_save_error()

## ASM4356d7..435703: centro400,300; texto102c y clase459550 (warning/dlg_text_ok).
func _replay_save_error() -> void:
	_state = 41
	var dir := "%s/deck_c/" % game
	var layout := Assets.layout(dir + "warning.txt")
	var dialog := PocDialog.new(Assets.texture(dir + layout.resource(0)))
	var button := Assets.layout(dir + "dlg_text_ok.txt")
	dialog.add_button("ok", Vector2(button.position(0)), Assets.texture(dir + button.resource(0)), Assets.texture(dir + button.resource(1)))
	var texts: Variant = Assets.dialog_texts()
	dialog.lines = PackedStringArray([String(texts[0x102c])])
	dialog.text_rect = Rect2(54, 44, 223, 102) # 454b60: ancho df, area visible66.
	dialog.closed.connect(func(_id: String) -> void: _save_replay())
	add_child(dialog)


## Estado 5: en match, tablero y cartel; sin match pasa a 6 si gana el jugador, si no a 7.
func _after_replay() -> void:
	if _match:
		_state = 5
		_board = preload("res://scenes/duel/match_board.gd").new()
		_board.setup(game, Game.match_results, Game.match_duel, _outcome)
		add_child(_board)
		return
	_state = 6 if _offers_cards() else 7


## Joey 447000 estado 6: sin oferta de cartas en LAN local, pero en Online todo ganador recibe 4 cartas.
func _offers_cards() -> bool:
	return _outcome == 1 and (Game.duel_mode != 3 or _online_reward) and not (game == "joey" and _surrendered)


func replay_result_phase() -> String:
	if _state == 6 and _t > 0: return "premio"
	return {2: "repetición", 21: "repetición", 5: "tablero"}.get(_state, "")


func _step() -> void:
	if game == "joey": _joey_sample_input()
	match _state:
		2:
			_state = 21
			_ask_replay()
		21:
			if _replay_question != null: _replay_question.native_tick()
		5:
			if _banner < 0x100:
				_banner += 0x10
			if _board != null:
				_board.step()
				if not _board.active and _banner >= 0x100:
					_board.queue_free()
					_board = null
					if game == "kaiba" and _outcome == 0:
						# 4359d0: si el match sigue, abre el Side al terminar el tablero.
						_state = 8
						finished.emit()
					else:
						_state = 6 if _offers_cards() else 7
		6:
			if _banner < 0x100:
				# 0x463210: +0x10 por paso; el cartel se dibuja a escala 0x100 - contador.
				_banner += 0x10
			else:
				if game == "joey":
					_joey_reward_step()
					return
				if _t == 0:
					_build_names()
				_t += 8
				if game == "joey":
					# 0x445a10: el premio común retiene T en (n+4)*256 hasta decidir.
					_t = mini(_t, (_cards.size() + 4) * 0x100)
				if _t == 8:
					Audio.play_music("%s/voice/stream/%s.wav" % [game, "j_get" if game == "yugi" else "m_get"], false)
				for s in _sparks:
					s["f"] += 0x10
				_sparks = _sparks.filter(func(s): return s["f"] < 0x100)
				_spawn_sparks()
				if _t >= (_shown().size() + 4) * 0x100 and _clicked:
					# A payout bigger than one row turns the page here instead of leaving the screen.
					if _has_next_page():
						_next_page()
					else:
						_state = 7
		7:
			for label in _names:
				label.visible = false
			# 4359d0/447000: Game.goto usa el último fotograma para el barrido 2a.
			var uses_scene_wipe := game in ["kaiba", "joey"]
			if not uses_scene_wipe:
				_fade += 0x10
			if uses_scene_wipe or _fade >= 0x100:
				_state = 8
				finished.emit()
	_clicked = false
	_joey_keys = 0

func _joey_sample_input() -> void:
	_joey_pressed = _joey_left_down and not _joey_previous_down
	_joey_released = not _joey_left_down and _joey_previous_down
	_joey_previous_down = _joey_left_down

## Jo444eb0/445640: una oferta completa; el MT extra depende del estado persistente.
func _joey_choose_reward() -> void:
	_cards = _choose_cards(_reward_total())
	_joey_counter = SaveData.native_option_byte(0x10ed)
	if _online_reward:
		_joey_retry = false
	elif _joey_retry:
		_joey_counter = 0
		_joey_retry = false
	else:
		var r := UiRandom.draw()
		_joey_counter += (r & 7) + 3 if _match else r % 10 + 1
		if _joey_counter >= 20:
			if _cards.any(func(c): return c["new"]): _joey_counter = 17
			else:
				_joey_counter = 0
				_joey_retry = true
	for label in _names: label.free()
	_names.clear()
	_sparks.clear()
	_build_names()
	_t = 0 #4453d0 reconstruye el premio; 445a4a apaga retry después de repetir.
	_joey_reward_ready = true

func _joey_dialog_factor() -> int:
	return mini(256, _joey_wait * 4) if _joey_wait > 0 else clampi((_t - (_shown().size() + 4) * 256) * 4, 0, 256)

func _joey_button_rect(index: int) -> Rect2:
	var texture := _tex("retry_%s1_%s" % ["y" if index == 0 else "n", _lang])
	var y := 600 - (600 - 450) * _joey_dialog_factor() / 256
	return Rect2(Vector2(176 + (116 if index == 0 else 234), y + 80), texture.get_size() if texture != null else Vector2.ZERO)

func _joey_focus(index: int) -> void:
	_joey_pointer = _joey_button_rect(index).get_center().floor()
	if is_inside_tree() and PointerGlide.may_warp():
		get_viewport().warp_mouse(get_global_transform_with_canvas() * _joey_pointer)

func _joey_accept() -> void:
	if not _joey_saved and _has_next_page():
		# The offer is bigger than one row: the first accept turns the page, the last one takes it.
		# _cards is not empty, so the next step rebuilds the labels of the new page instead of
		# rolling a fresh offer (_joey_reward_step's explicit-offer branch).
		_next_page()
		_joey_reward_ready = false
		return
	if not _joey_saved:
		SaveData.set_native_option_byte(0x10ed, _joey_counter)
		_save_cards()
		_joey_saved = true
	_state = 7

func _joey_reward_step() -> void:
	if not _joey_reward_ready:
		if _cards.is_empty(): _joey_choose_reward()
		else:
			_joey_reward_ready = true # fixtures con oferta explícita.
			_build_names()
	var limit := (_shown().size() + 4) * 256
	if _joey_wait > 0:
		_joey_wait -= 8
		if _joey_wait == 0:
			_joey_choose_reward()
			_joey_retry = false
	elif _t != limit:
		_t += 8
	if _t == 8: Audio.play_music("joey/voice/stream/m_get.wav", false)
	for s in _sparks: s["f"] += 16
	_sparks = _sparks.filter(func(s): return s["f"] < 256)
	_spawn_sparks()
	_joey_decide(limit)
	_joey_keys = 0
	_joey_pressed = false
	_joey_released = false
	_clicked = false

## Jo446a59..446dd4: soltar al límite; pulsar/Enter en los botones de repetir.
func _joey_decide(limit: int) -> void:
	if _t == limit and (_joey_released or _joey_keys & (1 << 6)):
		if not _joey_retry:
			_joey_accept()
			return
		Audio.play_sfx("joey/voice/internal/decide.wav")
		_t += 8
	if not _joey_retry or _t <= limit: return
	if _joey_wait == 0 and _t == limit + 64: _joey_focus(0)
	if _joey_dialog_factor() != 256: return
	var choice := -1
	if _joey_pressed or _joey_keys & (1 << 6):
		for index in 2:
			if _joey_button_rect(index).grow(14.0).has_point(_joey_pointer): choice = index
	if _joey_keys & (1 << 3): _joey_focus(0)
	elif _joey_keys & (1 << 4): _joey_focus(1)
	if _joey_keys & (1 << 20): choice = 1
	if choice == 0:
		_joey_wait = 64
		Audio.fade_native(8)
	elif choice == 1: _joey_accept()


func _card_w() -> int:
	return 160 if _shown().size() >= 4 else CARD_W


func _card_h() -> int:
	return 232 if _shown().size() >= 4 else CARD_H


func _card_x(k: int) -> int:
	var n := _shown().size()
	if n <= 1:
		return 400
	if n == 2:
		return [270, 530][k]
	if n == 3:
		return [160, 400, 640][k]
	return [124, 308, 492, 676][clampi(k, 0, 3)]


## Centros de la carta y del rótulo en duel/get/youget.txt.
func _card_y() -> int:
	return 380 if game == "joey" else 400


func _title_y() -> int:
	return 125 if game == "joey" else 175


func _title_rect(size: Vector2) -> Rect2:
	var half := size / 2.0
	if game in ["kaiba", "joey"]:
		half = half.floor()
	return Rect2(Vector2(400, _title_y()) - half, size)


func _build_names() -> void:
	# 434270 y 4453d0 fijan los nombres amarillos sobre el borde de la carta.
	var classic := game in ["kaiba", "joey"]
	# 4337f0/445a10 omiten el nombre para la instalación inglesa (selector 1).
	if classic and Assets.lang == "e":
		return
	var ch := _card_h()
	var compact := _shown().size() >= 4
	var label_w := 172 if compact else 0x10a
	var name_center = _card_y() - ch / 2 - int({"joey": 17, "kaiba": 11}.get(game, 16))
	var shown := _shown()
	for k in shown.size():
		var label := Label.new()
		label.text = CardDB.name_of(shown[k]["id"])
		label.add_theme_font_size_override("font_size", 12 if compact else (14 if game == "joey" else 13))
		label.add_theme_color_override("font_color", Color.YELLOW if classic else Color.WHITE)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if classic:
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.clip_text = compact
		label.size = Vector2(label_w, 18)
		label.position = Vector2(_card_x(k) - label_w / 2, name_center - 9)
		label.visible = false
		add_child(label)
		if classic:
			label.position.y = name_center - label.size.y / 2.0
		_names.append(label)


## 0x433b4a: con 0x280 <= tC < 0x300, una chispa cada 0x10 de T en un punto de la carta nueva.
func _spawn_sparks() -> void:
	var cw := _card_w()
	var ch := _card_h()
	var shown := _shown()
	for k in shown.size():
		if not shown[k]["new"]:
			continue
		var tc := _t - 0x100 * k
		if tc >= 0x280 and tc < 0x300 and (tc - 0x280) % 16 == 0:
			# 0x433b63 (x) y 0x433b8e (y), en ese orden.
			var x := _card_x(k) + UiRandom.draw_mod(cw) - cw / 2
			_sparks.append({"pos": Vector2(x, _card_y() + UiRandom.draw_mod(ch) - ch / 2), "f": 0})


func _tex(name: String) -> Texture2D:
	var path := "%s/duel/get/%s.png" % [game, name]
	return Assets.texture(path) if Assets.exists(path) else null


func _banner_visible() -> bool:
	return _owns_banner and _banner < 0x100 and _state in [2, 21, 3, 4, 5, 6]


func _draw() -> void:
	# El cartel transferido desde el duelo sigue visible durante la pregunta
	# de repeticion; despues se encoge desde esa misma imagen sin reaparecer.
	if _banner_visible():
		_draw_banner()
	if _state == 6:
		if _banner >= 0x100 and _t > 0:
			_draw_title()
			for k in _shown().size():
				_draw_card(k)
			for s in _sparks:
				_draw_spark(s)
			if game == "joey" and _joey_retry and _t > (_shown().size() + 4) * 256:
				_draw_joey_retry()
	if _fade > 0:
		draw_rect(Rect2(0, 0, 800, 600), Color(0, 0, 0, minf(1.0, _blend.at("fade", _fade) / 256.0)))

func _draw_joey_retry() -> void:
	var factor := _joey_dialog_factor()
	var bg := _tex("retry_w_%s" % _lang)
	if bg != null: draw_texture(bg, Vector2(176, 600 - 150 * factor / 256))
	for index in 2:
		var rect := _joey_button_rect(index)
		var pressed := rect.has_point(_joey_pointer) and PlatformInput.mouse_pressed(MOUSE_BUTTON_LEFT)
		var texture := _tex("retry_%s%d_%s" % ["y" if index == 0 else "n", 2 if pressed else 1, _lang])
		if texture != null: draw_texture(texture, rect.position)


## 0x463210: duel_win/lose/draw centrado en (400, 300) a escala 0x100 - contador.
func _draw_banner() -> void:
	var name: String = ["duel_win_%s", "duel_lose_%s", "duel_draw_%s"][clampi(result - 1, 0, 2)]
	var path := "%s/duel/effect/%s.png" % [game, name % _lang]
	if not Assets.exists(path):
		path = "%s/duel/effect/%s.png" % [game, name % "e"]
	var tex := Assets.texture(path)
	if tex == null:
		return
	var s: float = _blend.at("banner", float(0x100 - _banner) / 256.0)
	var size := tex.get_size() * s
	draw_texture_rect(tex, Rect2(Vector2(400, 300) - size / 2, size), false)


func _masked(src: Texture2D, mask: Texture2D, size: Vector2, shift: float, repeat: bool, additive: bool) -> ShaderMaterial:
	var key := 1 if additive else 0
	if not _mask_shaders.has(key):
		var sh := Shader.new()
		sh.code = "shader_type canvas_item;
" + ("render_mode blend_add;
" if additive else "") + """
uniform sampler2D src : repeat_enable;
uniform sampler2D mask_tex;
uniform vec2 dst_size;
uniform vec2 src_size;
uniform float shift;
uniform bool wrap;
void fragment() {
	vec2 p = UV * dst_size - vec2(shift, 0.0);
	vec4 c = vec4(0.0);
	if (wrap || (p.x >= 0.0 && p.x < src_size.x && p.y >= 0.0 && p.y < src_size.y))
		c = texture(src, p / src_size);
	c.a *= texture(mask_tex, UV).b * COLOR.a;
	COLOR = c;
}"""
		_mask_shaders[key] = sh
	var mat := ShaderMaterial.new()
	mat.shader = _mask_shaders[key]
	mat.set_shader_parameter("src", src)
	mat.set_shader_parameter("mask_tex", mask)
	mat.set_shader_parameter("dst_size", size)
	mat.set_shader_parameter("src_size", src.get_size())
	mat.set_shader_parameter("shift", shift)
	mat.set_shader_parameter("wrap", repeat)
	return mat


## Capas con mascara (vtable+0x94): brillo del rotulo (aditivo, +0xa0) y arcoiris de NEW.
func _build_sprites() -> void:
	for c in get_children():
		if c is Sprite2D:
			c.free()
	if _state != 6 or _banner < 0x100 or _t <= 0:
		return
	var stem := "you_get_%s" % _lang if _shown().size() == 1 else "you_gets_%s" % _lang
	var normal := _tex(stem + "2")
	var mask := _tex(stem + "_mask")
	var ref := _tex("you_get_ref1")
	if normal != null and mask != null and ref != null and _t >= 0x100 and _t < 0x200:
		var size := normal.get_size()
		var shift: float = _blend.at("shine", ((ref.get_width() + size.x) * (_t - 0x100) / 256) - ref.get_width())
		_sprite(normal, _title_rect(size), 1.0, _masked(ref, mask, size, shift, false, true))
	# 0x4337a8: reflejo ref2 sobre la carta, aditivo (+0xa0) y recortado a la carta.
	var ref2 := _tex("you_get_ref2")
	var cw := _card_w()
	var ch := _card_h()
	var shown := _shown()
	for k in shown.size():
		var tb := _t - 0x100 * k
		if ref2 == null or tb <= 0x200 or tb > 0x300:
			continue
		var x: float = _blend.at(["ref2", k], ((ref2.get_width() + cw) * (tb - 0x200) / 256) - ref2.get_width())
		var left := maxf(0, x)
		var src_x := maxf(0, -x)
		var w := minf(ref2.get_width() - src_x, cw - left)
		if w <= 0:
			continue
		var s := Sprite2D.new()
		s.texture = ref2
		s.centered = false
		s.region_enabled = true
		s.region_rect = Rect2(src_x, 0, w, mini(ch, ref2.get_height()))
		s.position = Vector2(_card_x(k) - cw / 2 + left, _card_y() - ch / 2)
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = add
		add_child(s)
	for k in shown.size():
		var tc := _t - 0x100 * k
		if not shown[k]["new"] or tc <= 0x300 or tc > 0x500:
			continue
		var label := _tex("card_new_%s" % _lang)
		var nmask := _tex("card_new_%s_mask" % _lang)
		var rain := _tex("card_new_rain")
		if label == null or nmask == null or rain == null:
			continue
		var u := tc & 0xff
		# El arcoiris se repite: se mezcla el desplazamiento sin envolver, para que al volver a
		# empezar no recorra todo su ancho en un tick.
		var shift2: float = _blend.at(["rain", k], -(((0x100 - u) * rain.get_width()) >> 8) + (tc >> 8) * rain.get_width())
		_sprite(label, _blend.at(["new", k], _new_rect(k, tc, label)), _blend.at(["new_alpha", k], _new_alpha(tc)) / 255.0, _masked(rain, nmask, label.get_size(), shift2, true, false))


func _sprite(tex: Texture2D, rect: Rect2, alpha: float, mat: Material) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = rect.position
	s.scale = rect.size / tex.get_size()
	s.modulate.a = alpha
	s.material = mat
	add_child(s)


## 0x433260: rotulo YOU GET (base 0 con 1 carta, 3 con tres).
func _draw_title() -> void:
	var stem := "you_get_%s" % _lang if _shown().size() == 1 else "you_gets_%s" % _lang
	var white := _tex(stem + "1")
	var normal := _tex(stem + "2")
	if white == null or normal == null:
		return
	var rect := _title_rect(normal.get_size())
	if _t <= 0x80:
		_draw_scattered(white, rect.position, _blend.at("scatter", _t * 2))
	elif _t < 0x100:
		draw_texture_rect(normal, rect, false)
		draw_texture_rect(white, rect, false, Color(1, 1, 1, _blend.at("white", (0x100 - _t) * 2) / 256.0))
	else:
		draw_texture_rect(normal, rect, false)


## Tabla de 0x52daa0/0x52d6f0: 256 bytes de rand() de MSVC tras srand(0).
static var _scatter_table := PackedByteArray()

static func _scatter_bytes() -> PackedByteArray:
	if _scatter_table.is_empty():
		var hold := 0
		_scatter_table.resize(256)
		for i in 256:
			hold = (hold * 214013 + 2531011) & 0xffffffff
			_scatter_table[i] = ((hold >> 16) & 0x7fff) & 0xff
	return _scatter_table


## 0x52deb0 (modo 3, vtable+0x4c): la imagen en bloques de 4x2 desplazados hacia fuera del
## centro; el desplazamiento es tabla * direccion * k >> 16, con la direccion normalizada a 256
## (raiz truncada, 0x585f5c) y k = (w + h) - ((w + h) * p >> 8). Con p > 0xff, entera.
## `p` llega mezclado entre ticks: los desplazamientos se calculan en coma flotante y se
## redondean hacia abajo como el >> 16 del original, iguales en los ticks enteros.
func _draw_scattered(tex: Texture2D, origin: Vector2, p: float) -> void:
	if p <= 0:
		return
	var w := tex.get_width()
	var h := tex.get_height()
	if p > 0xff:
		draw_texture(tex, origin)
		return
	var table := _scatter_bytes()
	var k := (w + h) - floorf((w + h) * p / 256.0)
	var seed_x := 0
	var seed_y := 1
	var y := 0
	while y < h:
		var x := 0
		while x < w:
			var dx := x - w / 2
			var dy := y - h / 2
			var length := int(sqrt(float(dx * dx + dy * dy)))
			if length != 0:
				dx = int(float(dx * 0x100) / length)
				dy = int(float(dy * 0x100) / length)
			var bw := mini(4, w - x)
			var bh := mini(2, h - y)
			var ox := floorf(table[(seed_x + x) & 0xff] * dx * k / 65536.0)
			var oy := floorf(table[(seed_y + x) & 0xff] * dy * k / 65536.0)
			draw_texture_rect_region(tex, Rect2(origin + Vector2(x + ox, y + oy), Vector2(bw, bh)), Rect2(x, y, bw, bh))
			x += 4
		y += 2
		seed_y += 0x26
		seed_x += 0x1a


## 0x433520: aparicion del reverso, giro, reflejo y nombre de la carta k.
func _draw_card(k: int) -> void:
	var shown := _shown()
	var ta := _t - 0x40 * k
	var tb := _t - 0x100 * k
	var cx := _card_x(k)
	var cw := _card_w()
	var ch := _card_h()
	var back := Assets.texture("common/card/card_ura.png")
	var face := CardDB.card_texture(shown[k]["id"])
	var rect := Rect2(cx - cw / 2, _card_y() - ch / 2, cw, ch)
	if ta <= 0x80:
		return
	if ta < 0x100:
		draw_texture_rect(back, rect, false, Color(1, 1, 1, _blend.at(["back", k], 2 * ta - 0x100) / 256.0))
		return
	if tb <= 0x180:
		draw_texture_rect(back, rect, false)
		return
	if tb <= 0x200:
		var a := 2 * tb - 0x300
		var w: float = _blend.at(["flip", k], absi((DuelVisualMath.cos_fx(a & 0x1ff) * cw) >> 16))
		draw_texture_rect(back if a < 0x80 else face, Rect2(cx - w / 2, rect.position.y, w, ch), false)
		return
	draw_texture_rect(face, rect, false)
	if tb <= 0x300:
		pass  # reflejo aditivo en _build_sprites
	elif k < _names.size():
		_names[k].visible = true
	if shown[k]["new"]:
		_draw_new(k, tb)


## 0x433a86: etiqueta NEW: aparece, se queda y se amplia (el arcoiris va en _build_sprites).
func _new_alpha(tc: int) -> int:
	if tc <= 0x380 or tc >= 0x480:
		return clampi(DuelVisualMath.cos_fx(((tc & 0xff) - 0x80) & 0x1ff) >> 8, 0, 255)
	return 255


func _new_rect(k: int, tc: int, label: Texture2D) -> Rect2:
	var size := label.get_size()
	if tc > 0x480:
		# (u - 0x40) / 0x40: de 1x (u = 0x80) a casi 3x, sin salto.
		size *= float((tc & 0xff) - 0x40) / 0x40
	return Rect2(Vector2(_card_x(k), _card_y()) - size / 2, size)


func _draw_new(k: int, tc: int) -> void:
	if tc <= 0x300 or tc > 0x500:
		return
	var label := _tex("card_new_%s" % _lang)
	if label != null:
		draw_texture_rect(label, _blend.at(["new", k], _new_rect(k, tc, label)), false, Color(1, 1, 1, _blend.at(["new_alpha", k], _new_alpha(tc)) / 255.0))


## 0x432810: chispa que crece y se apaga en 16 pasos.
func _draw_spark(s: Dictionary) -> void:
	var tex := _tex("card_new_hikari")
	if tex == null:
		return
	var f: int = s["f"]
	var sz: float = _blend.at(["spark", s["pos"]], mini(0xff, 2 * (0x80 - absi(f - 0x80))))
	var size := tex.get_size() * sz / 256.0
	draw_texture_rect(tex, Rect2(s["pos"] - size / 2, size), false, Color(1, 1, 1, sz / 255.0))
