extends Node2D
## Selector de juego Android: une los tres juegos en uno con el estilo propio del proyecto.

const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")
const RewardModals := preload("res://scenes/launcher/reward_modals.gd")
const RewardedAdOffer := preload("res://scenes/launcher/rewarded_ad_offer.gd")
const CardBackModal := preload("res://scenes/launcher/card_back_modal.gd")
const ReportsPanel := preload("res://scenes/launcher/reports_panel.gd")
const ProfileAvatar := preload("res://scenes/launcher/profile_avatar.gd")
const ProfilePanel := preload("res://scenes/launcher/profile_panel.gd")
const NotificationBell := preload("res://scenes/launcher/notification_bell.gd")
const NotificationsModal := preload("res://scenes/launcher/notifications_modal.gd")
const DESIGN := Vector2(800, 600)
const SLOT := Vector2(225, 150)          # caja en la que se encaja cada logo
const SLOT_GAP := 25.0
const LOGO_Y := 312.0                    # centro vertical de la fila de logos (en DESIGN)
const TITLE_Y := 146.0
const TITLE_SIZE := 50
## Tamanos que puede tomar el subtitulo dibujado, del mas grande al mas pequeno: se usa el
## primero con el que la frase entra entera a lo ancho.
const SUB_SIZES := [16, 15, 14, 13, 12, 11]
const SELECTED_SCALE := 1.15
const IDLE_SCALE := 0.9
const DIM := Color(0.45, 0.48, 0.56)
const GOLD := DialogTheme.GOLD
const GOLD_LIGHT := DialogTheme.GOLD_LIGHT
const OUTLINE := DialogTheme.OUTLINE
const CYAN := DialogTheme.CYAN
const CYAN_SOFT := DialogTheme.CYAN_SOFT
const VIOLET := DialogTheme.VIOLET
const BG_TOP := DialogTheme.BG_VOID
const BG_BOTTOM := DialogTheme.BG_ABYSS
const CLASSIC_BG_TOP := Color(0.085, 0.045, 0.095)
const CLASSIC_BG_BOTTOM := Color(0.022, 0.014, 0.030)
const EDITION_ACCENTS := [VIOLET, CYAN, GOLD]

## Avatar in the top bar. The touch box is 44px, finger sized, and the disc inside it is drawn at
## 32px (hit_pad) so it matches the desktop launcher's avatar instead of filling the whole box.
const AVATAR_BOX := 44.0
const AVATAR_DISC_INSET := 6.0
const AVATAR_X := 2.0
const AVATAR_Y := 9.0
## The wordmark stays where it was: the avatar's box ends two pixels short of it and the crest it
## used to sit behind is not drawn while the avatar is (the same choice launcher.gd ships), so no
## other control in the bar moves and the online chip at x=142 keeps its clearance.
const WORDMARK_X := 48.0

const MUSIC_PATH := "res://assets/music/launcher_theme.mp3"
const MUSIC_DB := 0.0
const SILENT_DB := -60.0
const LOOP_FADE := 2.5
const EXIT_FADE := 0.4

var _selected := 0
## The launch question. This scene extends Node2D and inherits nothing from launcher.gd, so the dialog is
## DUPLICATED here on purpose - sharing it would mean moving it out of a shipped screen at midnight.
var _online_launch_prompt: CanvasLayer = null
var _music := AudioStreamPlayer.new()
var _music_stream: AudioStream = null
var _controls: Node2D = preload("res://scenes/launcher/launcher_controls.gd").new()
var _leaving := false
## THE EDITION CARDS WAIT FOR THE LAUNCH QUESTION. While the question is up its backdrop is a full-rect
## Control with mouse_filter STOP (_show_online_launch_prompt), so a tap on a card lands on the backdrop
## and the card cannot answer - measured 2026-12-15: with the question up, _hit() at the card's drawn
## centre still returns 0 and a click there opens nothing. A card that is visible and cannot be pressed
## is the defect; a card that has not been dealt yet cannot be mis-tapped. ONE SWITCH: set it false and
## the screen behaves exactly as it did before. The backdrop is not touched, so that change and this one
## revert independently.
var _cards_wait_for_prompt := true
var _cards_hidden := false
var _started := false
var _looped := false
var _logos: Array[Sprite2D] = []
var _fit: Array[float] = []
var _emphasis: Array[float] = []
var _halo: Sprite2D
var _classic_glow: Texture2D = null
var _time := 0.0
var _wheel_tick_accum := 0.0
var _font: Font = Assets.ui_font(700)
var _screen := DESIGN
const Tips = preload("res://scenes/launcher/tooltip_texts.gd")
var _language := Button.new()
var _lang_modal: CanvasLayer = null
var _lang_row_buttons: Dictionary = {}
var _lang_row_radios: Dictionary = {}
var _online_button := Button.new()
## The answer to "do you play online" as a control in the top bar, next to the account name. He asked
## for it on 2026-12-14 because a player who said No on first launch had no way back to the question.
## It is a second door onto Online.set_online_available(), the same setter the launch prompt, the
## online section's settings row and the profile panel's row use, so all four cannot disagree.
var _play_online_button := Button.new()
## The word under the bell. A drawn glyph with no label reads as decoration; he asked for the label
## on 2026-12-14.
var _bell_label: Label = null
var _online_mode_button := Button.new()
var _wheel_button := Button.new()
var _special_wheel_button := Button.new()
## The rewarded-ad door, right after the packs wheel it pays for. Android only: this launcher also
## runs the desktop layout in tests, and on PC there is no ad SDK to open.
var _ads_button := Button.new()
var _ads_offer: CanvasLayer = null
var _code_button := Button.new()
var _admin_code_button := Button.new()
var _card_back_button := Button.new()
## El panel de reportes. La misma pantalla que la del escritorio (launcher.gd): el boton se
## anadio aqui el 2026-12-15 porque este archivo es el que corre en un telefono (game.gd:786,
## Paths.android_platform) y sin el la funcion llegaba a Android por dentro y sin puerta.
var _reports_button := Button.new()
var _reports_panel: CanvasLayer = null
var _ydc_button := Button.new()
var _ydc_export_button := Button.new()
var _card_test_button := Button.new()
var _online_hub: CanvasLayer = null
var _avatar: Button = null
var _bell: NotificationBell = null
var _notifications: NotificationsModal = null
var _profile_panel: CanvasLayer = null
var _reward_modals: CanvasLayer = null
var _card_back_modal: CanvasLayer = null
var _resume_button := Button.new()
var _resume_summary: Dictionary = {}
var _release_footer: Node = preload("res://scenes/launcher/release_footer.gd").new()
var _origin := Vector2.ZERO
var lower_dock_top := 0.0   # borde superior de la pila de abajo, lo pone la pasada
var _resume_fits := true    # si el boton de reanudar cabe en la barra a este ancho
var _bg_tex_cache: Dictionary = {}


func _enter_tree() -> void:
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND


func _exit_tree() -> void:
	_music.stop()
	_music.stream = null
	if is_instance_valid(Online) and Online.session_changed.is_connected(_refresh_online_controls):
		Online.session_changed.disconnect(_refresh_online_controls)
	if _online_hub != null and is_instance_valid(_online_hub):
		_online_hub.queue_free()
		_online_hub = null
	if _reward_modals != null and is_instance_valid(_reward_modals):
		_reward_modals.queue_free()
		_reward_modals = null
	if _lang_modal != null and is_instance_valid(_lang_modal):
		_lang_modal.queue_free()
		_lang_modal = null
	if _card_back_modal != null and is_instance_valid(_card_back_modal):
		_card_back_modal.queue_free()
		_card_back_modal = null
	if _notifications != null and is_instance_valid(_notifications):
		_notifications.queue_free()
		_notifications = null


func _ready() -> void:
	_halo = Sprite2D.new()
	_halo.texture = _halo_texture()
	add_child(_halo)
	for game in Game.GAMES:
		var logo := Sprite2D.new()
		if _available(_logos.size()):
			logo.texture = TitleArt.logo_texture(game)
		var size := logo.texture.get_size() if logo.texture != null else SLOT
		_fit.append(minf(SLOT.x / size.x, SLOT.y / size.y))
		_emphasis.append(0.0)
		add_child(logo)
		_logos.append(logo)
		logo.visible = _available(_logos.size() - 1)
	for i in Game.GAMES.size():
		if _available(i):
			_selected = i
			break
	_emphasis[_selected] = 1.0
	_layout()
	get_viewport().size_changed.connect(_layout)
	_halo.position = _logos[_selected].position
	_apply()
	add_child(_controls)
	_controls.exit_requested.connect(func() -> void:
		Game._save_pending_changes()
		get_tree().quit())
	_controls.update_requested.connect(func() -> void: _release_footer.open_update())
	_release_footer.bottom_offset = 32.0
	_controls.footer_reserve = _release_footer.bottom_offset
	add_child(_release_footer)
	UpdateFeed.changed.connect(func() -> void: _controls.update_available = UpdateFeed.state == "available")
	_controls.update_available = UpdateFeed.state == "available"
	_language.focus_mode = Control.FOCUS_NONE
	_language.pressed.connect(_open_language_modal)
	_style_control(_language)
	add_child(_language)
	_refresh_language_button()
	_setup_resume_button()
	_setup_online_controls()
	_setup_profile_avatar()
	_setup_notification_bell()
	_setup_reward_controls()
	CloudSync.save_replaced.connect(_refresh_resume_button)
	_layout()

	Audio.stop_music()
	_music.bus = Audio.LAUNCHER_MUSIC_BUS
	_controls.changed.connect(_update_music_mute)
	_update_music_mute()
	_music.finished.connect(_start_music)
	add_child(_music)
	if DisplayServer.get_name() != "headless":
		_start_deferred_boot_tasks.call_deferred()
	else:
		_load_and_start_music()


func _start_deferred_boot_tasks() -> void:
	if not is_inside_tree() or _leaving:
		return
	# Let the launcher paint its first frame immediately before loading 4.2 MB music or network sync.
	await get_tree().process_frame
	if not is_inside_tree() or _leaving:
		return
	_load_and_start_music()
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree() or _leaving:
		return
	# The QUESTION, not the login panel: he asked to be asked on every launch, and the login only
	# follows an explicit Yes (the same order the desktop launcher ships).
	_show_online_launch_prompt()
	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree() or _leaving:
		return
	CloudSync.sync_now(true)


func _load_and_start_music() -> void:
	if _leaving or _music_stream != null or Audio.AUDIO_DISABLED or not Audio.MENU_SOUND:
		return
	var loaded: Variant = load(MUSIC_PATH)
	if loaded is AudioStream:
		_music_stream = loaded
		_music.stream = _music_stream
		_start_music()


func _style_control(control: Control) -> void:
	control.add_theme_font_override("font", Assets.ui_font(700))
	if control is OptionButton:
		DialogTheme.style_popup((control as OptionButton).get_popup())
	control.add_theme_color_override("font_color", GOLD_LIGHT)
	control.add_theme_font_size_override("font_size", 15)
	control.add_theme_color_override("font_hover_color", Color.WHITE)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = DialogTheme.SURFACE_HOVER if state in ["hover", "pressed"] else DialogTheme.SURFACE
		style.border_color = Color(CYAN, 0.55) if state == "normal" else GOLD
		style.draw_center = state != "focus"
		style.set_border_width_all(1)
		style.set_corner_radius_all(8)
		style.anti_aliasing = true
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 7
		style.content_margin_bottom = 7
		control.add_theme_stylebox_override(state, style)


## Recoloca los logos y controles al cambiar el tamano visible.
func _layout() -> void:
	_screen = get_viewport_rect().size
	_origin = ((_screen - DESIGN) / 2.0).floor()
	# The avatar opens the bar; it is a Control, so it needs its rect set here like the rest.
	if _avatar != null:
		_avatar.visible = DisplayServer.get_name() != "headless"
		_avatar.size = Vector2(AVATAR_BOX, AVATAR_BOX)
		_avatar.position = Vector2(AVATAR_X, AVATAR_Y)
	if _bell != null:
		# Same row as the update pill, opposite end; and off entirely on the short screens where
		# that row does not exist (the pill hides there for the same reason).
		_bell.visible = DisplayServer.get_name() != "headless" and _screen.y >= CHECK_MIN_H
		_bell.size = BELL_SIZE
		_bell.position = Vector2(BELL_X, CHECK_TOP)
	if _bell_label != null:
		# The word goes under the bell, in the bell's own column, so it reads as the bell's name
		# instead of floating in the middle of the band.
		_bell_label.visible = _bell != null and _bell.visible
		_bell_label.position = Vector2(BELL_X - BELL_LABEL_PAD, CHECK_TOP + BELL_SIZE.y + BELL_LABEL_GAP)
		_bell_label.size = Vector2(BELL_SIZE.x + BELL_LABEL_PAD * 2.0, BELL_LABEL_FONT + 6.0)
	var x := _screen.x / 2.0 - (SLOT.x + SLOT_GAP)
	for logo in _logos:
		logo.position = Vector2(x, _origin.y + LOGO_Y)
		x += SLOT.x + SLOT_GAP
	if not _logos.is_empty() and _halo != null:
		_halo.position = _logos[_selected].position
	# Barra de mando (y = 0..62). Se coloca de derecha a izquierda desde el ancho REAL de cada
	# boton y lo que no cabe se aprieta hasta su minimo o se aparta. Antes los tres iban con
	# anchos fijos (148 el selector, 230 el de reanudar) y a 360 px se dibujaban uno encima de
	# otro: el de reanudar empezaba en x -44 y el selector se salia 42 px por la derecha.
	var bar_left := 142.0                       # el avatar y la marca ocupan hasta aqui
	var avail: float = (_screen.x - 16.0) - bar_left
	var lang_min: float = maxf(_language.get_combined_minimum_size().x, 90.0)
	var online_min: float = clampf(_online_button.get_combined_minimum_size().x, 120.0, ONLINE_CHIP_MAX)
	# El selector conserva su ancho de siempre mientras quepa; si no, se aprieta hasta su minimo
	# antes de tocar el boton principal, que es el que lleva la accion.
	var lang_w: float = clampf(maxf(lang_min, 148.0), 90.0, 210.0)
	var online_w: float = online_min
	if online_w + 10.0 + lang_w > avail:
		lang_w = clampf(avail - online_w - 10.0, lang_min, lang_w)
	if online_w + 10.0 + lang_w > avail:
		online_w = maxf(avail - 10.0 - lang_w, 48.0)
	_language.clip_text = lang_w < _language.get_combined_minimum_size().x - 0.5
	_language.size = Vector2(lang_w, 36)
	_language.position = Vector2(_screen.x - lang_w - 16.0, 13)
	var right_limit: float = _language.position.x - 10.0
	# The chip goes first, and the toggle follows its REAL right edge, 10 px after it, so the toggle
	# moves with the name instead of standing at the 12-letter slot (his call, 2026-12-14: he would
	# rather it track the name than keep a fixed place with a gap). The bar is laid out left to right
	# in every language - the avatar and the wordmark hold the left end, the language selector the
	# right end - and the chip's text is right aligned inside it, so "after the name" is the same
	# side on screen in Arabic and in Spanish/English/German/Japanese.
	_online_button.clip_text = online_w < online_min - 0.5
	_online_button.size = Vector2(online_w, 36)
	_online_button.position = Vector2(bar_left, 13)
	var toggle_w: float = clampf(_play_online_button.get_combined_minimum_size().x, 96.0, 260.0)
	var toggle_x: float = _online_button.position.x + _online_button.size.x + 10.0
	if toggle_x + toggle_w > right_limit:
		# The chip keeps its own clamp (ONLINE_CHIP_MAX) and the TOGGLE is what gives way: it
		# shrinks to the room left before the language selector, and if even its minimum does not
		# fit it moves back, so it never runs under the selector.
		toggle_w = maxf(right_limit - toggle_x, 72.0)
	if toggle_x + toggle_w > right_limit:
		toggle_x = maxf(right_limit - toggle_w, bar_left)
	var room: float = maxf(right_limit - (toggle_x + toggle_w) - 10.0, 40.0)
	var resume_min: float = clampf(_resume_button.get_combined_minimum_size().x, 110.0, 230.0)
	var resume_w := 230.0
	if resume_w > room:
		# Primero se aprieta el de reanudar hasta su minimo...
		resume_w = clampf(room, resume_min, 230.0)
	if resume_w > room:
		# ...y si aun asi no cabe, se aparta: la barra no se pisa a si misma y el boton que
		# cuenta (Online / Sign In) se queda.
		resume_w = 0.0
	_play_online_button.clip_text = toggle_w < _play_online_button.get_combined_minimum_size().x - 0.5
	_play_online_button.size = Vector2(toggle_w, 36)
	_play_online_button.position = Vector2(toggle_x, 13)
	_resume_fits = resume_w > 0.0
	if _resume_fits:
		_resume_button.size = Vector2(resume_w, 36)
		_resume_button.position = Vector2(right_limit - resume_w, 13)
	_resume_button.visible = _resume_fits and not _resume_summary.is_empty()

	# El boton de actualizaciones va en su propia fila, arriba a la derecha bajo la barra; con
	# menos de 480 px de alto no hay fila libre y se apaga.
	_controls.check_top = CHECK_TOP
	_controls.check_hidden = _screen.y < CHECK_MIN_H
	_layout_lower_stack(_origin.y + LOGO_Y + 108.0)
	queue_redraw()


## Boton Online grande y bien visible, con la palabra escrita (no va dentro del dock de botones pequenos).
func _style_online_hero() -> void:
	_online_mode_button.add_theme_font_override("font", Assets.ui_font(700))
	_online_mode_button.add_theme_font_size_override("font_size", 24)
	_online_mode_button.add_theme_color_override("font_color", Color.WHITE)
	_online_mode_button.add_theme_color_override("font_hover_color", Color.WHITE)
	_online_mode_button.add_theme_color_override("font_pressed_color", Color.WHITE)
	for state: String in ["normal", "hover", "pressed"]:
		var hbox := StyleBoxFlat.new()
		hbox.bg_color = Color(0.06, 0.56, 0.36, 1.0) if state == "normal" else (Color(0.10, 0.68, 0.44, 1.0) if state == "hover" else Color(0.04, 0.40, 0.26, 1.0))
		hbox.border_color = GOLD
		hbox.set_border_width_all(3)
		hbox.set_corner_radius_all(12)
		hbox.shadow_color = Color(0, 0, 0, 0.6)
		hbox.shadow_size = 7
		hbox.content_margin_left = 18
		hbox.content_margin_right = 18
		hbox.content_margin_top = 8
		hbox.content_margin_bottom = 8
		_online_mode_button.add_theme_stylebox_override(state, hbox)


## El reparto horizontal es lo unico que sigue siendo de esta pantalla; los altos y las
## separaciones los pone LowerStack. El abanico de tamanos de letra es para que una pantalla
## estrecha gane FILAS en vez de botones mas estrechos que su texto: antes se encogia cada caja
## con scale_x y la etiqueta se salia de ella (a 412 px los botones se pisaban entre si).
const DOCK_FONT_SIZES := [14, 13, 12]
const DOCK_SPACING := 12.0     # espacio horizontal entre botones del dock
const DOCK_PAD := 20.0         # relleno a cada lado del texto
const DOCK_PAD_MIN := 10.0     # lo minimo que se aprieta el relleno cuando la fila no cabe
const DOCK_MIN_W := 124.0
## Fila del boton de actualizaciones: arriba a la derecha, bajo la barra de mando. En la banda de
## abajo no cabe (entre la fila de logos y el pie quedan 98 px y la pila pide 130), y es una accion
## secundaria: su sitio es el cromo, no la banda de juego.
const CHECK_TOP := 58.0
## Por debajo de este alto no hay fila libre para el boton (barra 62, titulo dibujado hasta 96,
## subtitulo hasta 100, primera fila del dock en 128) y se apaga en vez de tapar el titulo.
const CHECK_MIN_H := 480.0
## The account chip never gets wider than this (it clips instead), so this is also the room the bar
## reserves for a full 12-letter name: reserving more would leave a hole between a short name and
## the online toggle, and reserving less would let a long name run under it.
const ONLINE_CHIP_MAX := 240.0
## The bell takes the left end of that same row - the only empty band under the bar - at the pill's
## own height, and 44 wide so the touch box is finger sized on the phone.
const BELL_X := 16.0
const BELL_SIZE := Vector2(44.0, 34.0)
## The label under the bell: the bell's own column, widened enough for the word, one line, under the
## 34 px touch box. It sits in the empty band between the bar and the title, and the title is drawn
## centred, so nothing else in the bar shares this column.
const BELL_LABEL_GAP := 1.0
const BELL_LABEL_FONT := 11
const BELL_LABEL_PAD := 8.0


## Boton ONLINE grande: el tamano va en custom_minimum_size para que reset_size() (al cambiar
## el texto o el idioma) no lo encoja otra vez.
func _layout_online_hero_at(top_y: float, h: float) -> void:
	if not _online_mode_button.visible:
		return
	var w: float = clampf(_screen.x - 60.0, 240.0, 360.0)
	_online_mode_button.clip_text = false
	_online_mode_button.custom_minimum_size = Vector2(w, h)
	_online_mode_button.size = Vector2(w, h)
	_online_mode_button.position = Vector2(floorf((_screen.x - w) * 0.5), top_y)


## Compatibilidad: el heroe justo debajo de `below_y` con su alto de siempre.
func _layout_online_hero(below_y: float) -> void:
	_layout_online_hero_at(below_y, maxf(_online_mode_button.size.y, 1.0))


## Botones del dock que se ven ahora mismo, en el orden en que se colocan.
func _dock_visible() -> Array[Button]:
	var out: Array[Button] = []
	for btn: Button in [_wheel_button, _special_wheel_button, _ads_button, _code_button, _card_back_button, _admin_code_button, _reports_button, _card_test_button]:
		if btn.visible:
			out.append(btn)
	return out


## Ancho que necesita un boton del dock con ese tamano de letra.
func _dock_button_width(btn: Button, font_size: int) -> float:
	var font: Font = btn.get_theme_font("font")
	var tw := 0.0
	if font != null:
		tw = ceilf(font.get_string_size(btn.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return maxf(tw + DOCK_PAD * 2.0, DOCK_MIN_W)


## Reparte los botones en `count` filas lo mas parejas posible.
func _dock_rows(btns: Array[Button], count: int) -> Array[Array]:
	var rows: Array[Array] = []
	for r: Array in LowerStack.splits(btns.size(), count):
		rows.append(btns.slice(int(r[0]), int(r[1])))
	return rows


## Ancho de la fila mas ancha de ese plan con ese tamano de letra.
func _rows_widest(rows: Array[Array], font_size: int) -> float:
	var widest := 0.0
	for row_btns: Array in rows:
		var row_w := DOCK_SPACING * float(row_btns.size() - 1)
		for btn: Button in row_btns:
			row_w += _dock_button_width(btn, font_size)
		widest = maxf(widest, row_w)
	return widest


## Plan del dock: las MENOS filas posibles y, dentro de ellas, el mayor tamano de letra con el que
## cada fila cabe a lo ancho. Si ni el plan mas ancho cabe, se devuelve ese y el relleno se aprieta
## en _layout_dock_at: el texto no se recorta nunca.
func _dock_plan(btns: Array[Button], max_total: float) -> Dictionary:
	var base: int = 2 if btns.size() > 4 else 1
	for count in range(base, 5):
		if count > btns.size():
			break
		var rows := _dock_rows(btns, count)
		for fs: int in DOCK_FONT_SIZES:
			if _rows_widest(rows, fs) <= max_total:
				return {"rows": rows, "font": fs}
	return {"rows": _dock_rows(btns, mini(4, maxi(1, btns.size()))), "font": int(DOCK_FONT_SIZES[DOCK_FONT_SIZES.size() - 1])}


## Coloca las filas del dock desde `top_y` hacia abajo, centradas y sin encoger el texto.
func _layout_dock_at(rows: Array[Array], top_y: float, row_h: float, row_gap: float, font_size: int, max_total: float) -> void:
	var y_cursor := top_y
	for row_btns: Array in rows:
		if row_btns.is_empty():
			continue
		var text_w: Array[float] = []
		var sum_w := 0.0
		for btn: Button in row_btns:
			var tw := _dock_button_width(btn, font_size) - DOCK_PAD * 2.0
			text_w.append(tw)
			sum_w += maxf(tw + DOCK_PAD * 2.0, DOCK_MIN_W)
		var avail: float = max_total - DOCK_SPACING * float(row_btns.size() - 1)
		var pad := DOCK_PAD
		if sum_w > avail:
			var text_total := 0.0
			for t: float in text_w:
				text_total += t
			pad = clampf((avail - text_total) / float(row_btns.size() * 2.0), DOCK_PAD_MIN, DOCK_PAD)
		var widths: Array[float] = []
		var total_w := DOCK_SPACING * float(row_btns.size() - 1)
		for i in row_btns.size():
			var bw: float = maxf(text_w[i] + pad * 2.0, DOCK_MIN_W)
			widths.append(bw)
			total_w += bw
		var bx := (_screen.x - total_w) * 0.5
		for i in row_btns.size():
			var btn: Button = row_btns[i]
			btn.clip_text = false
			btn.add_theme_font_size_override("font_size", font_size)
			btn.custom_minimum_size = Vector2(widths[i], 0.0)
			btn.size = Vector2(widths[i], row_h)
			btn.position = Vector2(floorf(bx), y_cursor)
			bx += widths[i] + DOCK_SPACING
		y_cursor += row_h + row_gap


## La pila de abajo en UNA pasada, igual que en el escritorio: las filas del dock desde
## `top_limit` hacia abajo, luego el heroe ONLINE, y la banda del pie como limite duro. Si no cabe
## se aprieta por escalones (LowerStack.STEPS) y si ni el mas apretado cabe sube entera; lo que
## nunca hace es meterse en la banda del pie.
func _layout_lower_stack(top_limit: float) -> void:
	var btns := _dock_visible()
	var max_total: float = maxf(320.0, _screen.x - 28.0)
	var plan := _dock_plan(btns, max_total)
	var rows: Array = plan["rows"]
	var dock_font: int = int(plan["font"])
	# El alto de una fila no baja del minimo REAL del boton (fuente + relleno + borde): pedirle
	# 26 px a una fila de 36 no la encoge, la deja crecer fuera de su hueco.
	var row_min := 0.0
	for btn: Button in btns:
		btn.add_theme_font_size_override("font_size", dock_font)
		btn.custom_minimum_size = Vector2(_dock_button_width(btn, dock_font), 0.0)
		row_min = maxf(row_min, btn.get_combined_minimum_size().y)
	var footer_band := 50.0
	if _release_footer != null and _release_footer.has_method("band_height"):
		footer_band = float(_release_footer.band_height(float(_screen.x)))
	var foot_top: float = _screen.y - float(_release_footer.bottom_offset) - footer_band
	var hero_on: bool = _online_mode_button.visible
	var hero_min := 0.0
	if hero_on:
		hero_min = maxf(52.0, _online_mode_button.get_combined_minimum_size().y)
	var pick: Dictionary = LowerStack.pick(rows.size(), hero_on, hero_min, 0.0, foot_top - top_limit, row_min)
	var row_h: float = maxf(float(pick["row"]), row_min)
	var row_gap: float = float(pick["row_gap"])
	var gap: float = float(pick["gap"])
	var hero_h: float = maxf(float(pick["hero"]), hero_min) if hero_on else 0.0
	var dock_h: float = LowerStack.block_height(rows.size(), row_h, row_gap)
	var total: float = dock_h
	if hero_on:
		total += gap + hero_h + gap
	var stack_top: float = maxf(minf(top_limit, foot_top - total), 0.0)
	_layout_dock_at(rows, stack_top, row_h, row_gap, dock_font, max_total)
	if hero_on:
		_layout_online_hero_at(stack_top + dock_h + gap, hero_h)
	lower_dock_top = stack_top


func _setup_resume_button() -> void:
	_resume_button.focus_mode = Control.FOCUS_NONE
	_resume_button.add_theme_font_override("font", Assets.ui_font(700))
	_resume_button.add_theme_font_size_override("font_size", 15)
	_resume_button.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
	_resume_button.add_theme_color_override("font_hover_color", Color.WHITE)
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.08, 0.34, 0.36, 0.96) if state == "normal" else (Color(0.12, 0.46, 0.48, 0.98) if state == "hover" else Color(0.06, 0.25, 0.28, 0.98))
		box.border_color = GOLD
		box.set_border_width_all(2)
		box.set_corner_radius_all(8)
		_resume_button.add_theme_stylebox_override(state, box)
	_resume_button.pressed.connect(_resume_duel)
	add_child(_resume_button)
	_refresh_resume_button()


func _refresh_resume_button() -> void:
	_resume_summary = DuelResume.summary()
	if _resume_summary.is_empty():
		_resume_button.visible = false
		return
	var g: String = str(_resume_summary.get("game", ""))
	var game_label: String = ""
	if Assets.lang == "a":
		game_label = "يوغي" if g == "yugi" else ("كايبا" if g == "kaiba" else "جوي")
		_resume_button.text = "▶ إكمال المباراة · \u200e%s\u200e" % game_label
	elif Assets.lang == "s":
		game_label = "Yugi" if g == "yugi" else ("Kaiba" if g == "kaiba" else "Joey")
		_resume_button.text = "▶ Continuar duelo · %s" % game_label
	else:
		game_label = "Yugi" if g == "yugi" else ("Kaiba" if g == "kaiba" else "Joey")
		_resume_button.text = "▶ Resume Duel · %s" % game_label
	_resume_button.visible = _resume_fits


func _resume_duel() -> void:
	_close_hub_for_bar()
	if _leaving or _resume_summary.is_empty():
		return
	_leaving = true
	var cover := CanvasLayer.new()
	cover.layer = 100
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.modulate.a = 0.0
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(black)
	get_tree().root.add_child(cover)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_music, "volume_db", SILENT_DB, EXIT_FADE)
	tween.tween_property(black, "modulate:a", 1.0, EXIT_FADE)
	tween.chain().tween_callback(Game.resume_saved_duel.bind(cover))


func _setup_online_controls() -> void:
	var show_ui: bool = DisplayServer.get_name() != "headless"
	_online_button.focus_mode = Control.FOCUS_NONE
	_online_button.visible = show_ui
	_style_control(_online_button)
	_online_button.pressed.connect(_open_online_account)
	add_child(_online_button)

	_play_online_button.focus_mode = Control.FOCUS_NONE
	_play_online_button.visible = show_ui
	_play_online_button.add_theme_font_override("font", Assets.ui_font(700))
	_play_online_button.add_theme_font_size_override("font_size", 15)
	_play_online_button.pressed.connect(_on_play_online_pressed)
	add_child(_play_online_button)

	_online_mode_button.focus_mode = Control.FOCUS_NONE
	_online_mode_button.visible = show_ui
	_style_online_hero()
	_online_mode_button.pressed.connect(_open_online_mode)
	add_child(_online_mode_button)

	if is_instance_valid(Online) and not Online.session_changed.is_connected(_refresh_online_controls):
		Online.session_changed.connect(_refresh_online_controls)
	_refresh_online_controls()


## Green when he said yes, red when he said no. The word on the button is the state, so a colour
## alone never has to be read.
func _style_play_online(on: bool) -> void:
	var fill := Color(0.06, 0.56, 0.36) if on else Color(0.52, 0.10, 0.13)
	var hover := Color(0.10, 0.68, 0.44) if on else Color(0.64, 0.14, 0.17)
	var down := Color(0.04, 0.40, 0.26) if on else Color(0.40, 0.07, 0.10)
	_play_online_button.add_theme_color_override("font_color", Color.WHITE)
	_play_online_button.add_theme_color_override("font_hover_color", Color.WHITE)
	_play_online_button.add_theme_color_override("font_pressed_color", Color.WHITE)
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = fill if state == "normal" else (hover if state == "hover" else down)
		box.border_color = GOLD
		box.set_border_width_all(2)
		box.set_corner_radius_all(8)
		box.content_margin_left = 10
		box.content_margin_right = 10
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		_play_online_button.add_theme_stylebox_override(state, box)


func _play_online_label(on: bool) -> String:
	if Assets.lang == "a":
		return "هتلعب أونلاين: %s" % ("نعم" if on else "لا")
	if Assets.lang == "s":
		return "¿Juegas online?: %s" % ("Sí" if on else "No")
	if Assets.lang == "g":
		return "Online spielen: %s" % ("Ja" if on else "Nein")
	if Assets.lang == "j":
		return "オンラインでプレイ: %s" % ("はい" if on else "いいえ")
	return "Play online: %s" % ("Yes" if on else "No")


## The same setter the launch prompt uses, so the two can never disagree. Turning it on is the
## first-launch "Yes" path: the answer is saved, and a player who is not signed in is offered the
## sign-in, because "yes" with no account is a promise the game cannot keep.
func _on_play_online_pressed() -> void:
	if _leaving or not is_instance_valid(Online):
		return
	var on: bool = not Online.play_online_this_session
	Online.set_online_available(on)
	Online.startup_prompt_dismissed = true
	if is_instance_valid(LauncherSettings):
		LauncherSettings.save_preferences()
	_refresh_online_controls()
	if on and not Online.is_logged_in():
		_open_startup_login.call_deferred()


func _ensure_online_hub() -> CanvasLayer:
	if _online_hub != null and is_instance_valid(_online_hub):
		return _online_hub
	if DisplayServer.get_name() == "headless":
		return null
	var scr: Script = load("res://scenes/launcher/online_hub.gd")
	if scr == null:
		return null
	_online_hub = scr.new()
	_online_hub.launch_online_duel.connect(_launch_online_duel)
	_online_hub.open_online_deck_editor_requested.connect(_open_online_deck_editor)
	_online_hub.open_cloud_sync_requested.connect(_open_cloud_sync)
	_online_hub.open_classic_lan_requested.connect(_open_online_classic_lan)
	add_child(_online_hub)
	return _online_hub


func _open_cloud_sync() -> void:
	if is_instance_valid(_controls):
		_controls.open_cloud()


func _setup_reward_controls() -> void:
	var show_ui: bool = DisplayServer.get_name() != "headless"
	_wheel_button.focus_mode = Control.FOCUS_NONE
	_wheel_button.visible = show_ui
	_wheel_button.pressed.connect(_open_lucky_wheel)
	_style_feature_button(_wheel_button, Color(0.24, 0.14, 0.46, 0.96), Color(0.32, 0.20, 0.58, 0.98), CYAN)
	add_child(_wheel_button)

	_special_wheel_button.focus_mode = Control.FOCUS_NONE
	_special_wheel_button.visible = show_ui
	_special_wheel_button.pressed.connect(_open_special_wheel)
	_style_feature_button(_special_wheel_button, Color(0.30, 0.12, 0.40, 0.96), Color(0.40, 0.18, 0.52, 0.98), GOLD)
	add_child(_special_wheel_button)

	# The same button as launcher.gd, in the same place in the row, so a phone and a PC show the same
	# menu. Hidden anywhere the ad plugin does not exist, which is every platform but Android.
	_ads_button.focus_mode = Control.FOCUS_NONE
	_ads_button.visible = show_ui and OS.get_name() == "Android"
	_ads_button.pressed.connect(_open_rewarded_ad)
	_style_feature_button(_ads_button, Color(0.06, 0.24, 0.22, 0.96), Color(0.10, 0.34, 0.30, 0.98), CYAN_SOFT)
	add_child(_ads_button)

	_code_button.focus_mode = Control.FOCUS_NONE
	_code_button.visible = show_ui
	_code_button.pressed.connect(_open_card_code)
	_style_feature_button(_code_button, Color(0.08, 0.14, 0.30, 0.96), Color(0.12, 0.22, 0.42, 0.98), CYAN_SOFT)
	add_child(_code_button)

	_card_back_button.focus_mode = Control.FOCUS_NONE
	_card_back_button.visible = show_ui
	_card_back_button.pressed.connect(_open_card_back)
	_style_feature_button(_card_back_button, Color(0.10, 0.22, 0.36, 0.96), Color(0.16, 0.32, 0.50, 0.98), GOLD)
	add_child(_card_back_button)

	_admin_code_button.focus_mode = Control.FOCUS_NONE
	_admin_code_button.visible = show_ui
	_admin_code_button.pressed.connect(_open_gift_admin)
	_style_feature_button(_admin_code_button, Color(0.28, 0.18, 0.06, 0.96), Color(0.40, 0.26, 0.10, 0.98), GOLD)
	add_child(_admin_code_button)

	# El mismo boton, los mismos colores y el mismo sitio en la fila que en launcher.gd:534, para que
	# un telefono y un PC muestren el mismo menu y no dos menus parecidos.
	_reports_button.focus_mode = Control.FOCUS_NONE
	_reports_button.visible = show_ui
	_reports_button.pressed.connect(_open_reports)
	_style_feature_button(_reports_button, Color(0.30, 0.08, 0.10, 0.96), Color(0.44, 0.14, 0.16, 0.98), GOLD)
	add_child(_reports_button)

	# Import .ydc / Export .ydc left the main menu on 2026-12-14 by his order: the deck editor inside
	# the game already imports and exports .ydc, and the two buttons here were a second door to it.
	# The nodes stay in the tree, hidden, so nothing that looks them up by name changes shape; they are
	# simply never laid out (_dock_visible below) and never shown.
	_ydc_button.focus_mode = Control.FOCUS_NONE
	_ydc_button.visible = false
	_ydc_button.pressed.connect(func() -> void:
		if not _leaving and is_instance_valid(_controls):
			_controls.open_ydc_import())
	_style_feature_button(_ydc_button, Color(0.08, 0.24, 0.34, 0.96), Color(0.14, 0.34, 0.48, 0.98), CYAN)
	add_child(_ydc_button)

	_ydc_export_button.focus_mode = Control.FOCUS_NONE
	_ydc_export_button.visible = false
	_ydc_export_button.pressed.connect(func() -> void:
		if not _leaving and is_instance_valid(_controls):
			_controls.open_ydc_export())
	_style_feature_button(_ydc_export_button, Color(0.08, 0.28, 0.24, 0.96), Color(0.14, 0.38, 0.32, 0.98), GOLD)
	add_child(_ydc_export_button)

	_card_test_button.focus_mode = Control.FOCUS_NONE
	_card_test_button.visible = show_ui
	_card_test_button.pressed.connect(func() -> void:
		if not _leaving:
			Game.goto(load("res://scenes/card_effect_test/card_effect_test.tscn").instantiate()))
	_style_feature_button(_card_test_button, Color(0.16, 0.12, 0.30, 0.96), Color(0.24, 0.18, 0.42, 0.98), GOLD)
	add_child(_card_test_button)

	_refresh_reward_buttons()


func _ensure_card_back_modal() -> CanvasLayer:
	if _card_back_modal != null and is_instance_valid(_card_back_modal):
		return _card_back_modal
	if DisplayServer.get_name() == "headless":
		return null
	_card_back_modal = CardBackModal.new()
	_card_back_modal.changed.connect(func() -> void: queue_redraw())
	add_child(_card_back_modal)
	return _card_back_modal


func _ensure_reward_modals() -> CanvasLayer:
	if _reward_modals != null and is_instance_valid(_reward_modals):
		return _reward_modals
	if DisplayServer.get_name() == "headless":
		return null
	_reward_modals = RewardModals.new()
	_reward_modals.card_unlocked.connect(func(_cid: int) -> void: _refresh_wheel_label())
	_reward_modals.closed.connect(_refresh_wheel_label)
	add_child(_reward_modals)
	return _reward_modals


func _style_feature_button(btn: Button, bg: Color, bg_hover: Color, accent: Color) -> void:
	btn.add_theme_font_override("font", Assets.ui_font(700))
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	for state: String in ["normal", "hover", "pressed"]:
		var mbox := StyleBoxFlat.new()
		mbox.bg_color = bg if state == "normal" else bg_hover
		mbox.border_color = GOLD if state != "normal" else Color(accent, 0.90)
		mbox.set_border_width_all(2)
		mbox.set_corner_radius_all(10)
		mbox.shadow_color = Color(0, 0, 0, 0.5)
		mbox.shadow_size = 5
		mbox.content_margin_left = 10
		mbox.content_margin_right = 10
		mbox.content_margin_top = 8
		mbox.content_margin_bottom = 8
		btn.add_theme_stylebox_override(state, mbox)


## The bottom edge of the control bar (y = 0..62 in _layout), measured from the controls that are
## actually drawn so a taller button moves the edge with it.
func _bar_bottom() -> float:
	var bottom := 62.0
	if _online_button != null and _online_button.visible:
		bottom = maxf(bottom, _online_button.position.y + _online_button.size.y + 4.0)
	if _language != null and _language.visible:
		bottom = maxf(bottom, _language.position.y + _language.size.y + 4.0)
	if _avatar != null and _avatar.visible:
		bottom = maxf(bottom, _avatar.position.y + _avatar.size.y + 4.0)
	return bottom


## A press on the control bar closes an open hub panel first and then does what the press meant, in
## the same press. Closing and acting are one step on purpose: a live bar over an open panel that only
## closes, or only acts, leaves the panel floating over whatever the press opened.
func _close_hub_for_bar() -> void:
	if _online_hub != null and is_instance_valid(_online_hub) and _online_hub.has_method("close_all"):
		if bool(_online_hub.call("is_open")):
			_online_hub.call("close_all")


func _open_startup_login() -> void:
	if _leaving:
		return
	if is_instance_valid(Online) and not Online.is_logged_in() and not Online.startup_prompt_dismissed:
		var hub := _ensure_online_hub()
		if hub != null:
			hub.call("set_backdrop_top", _bar_bottom())
			hub.call("open_login", "")


func _open_online_account() -> void:
	if _leaving:
		return
	_close_hub_for_bar()
	var hub := _ensure_online_hub()
	if hub == null:
		return
	hub.call("set_backdrop_top", _bar_bottom())
	if is_instance_valid(Online) and Online.is_logged_in():
		hub.call("open_hub", "profile")
	else:
		hub.call("open_login", "")


## Avatar in the top bar and the profile menu it opens. Same widget and same panel as the desktop
## launcher (launcher.gd): the bar only shows the active profile's avatar and the panel edits it.
func _setup_profile_avatar() -> void:
	var show_ui: bool = DisplayServer.get_name() != "headless"
	_avatar = ProfileAvatar.new()
	_avatar.hit_pad = AVATAR_DISC_INSET
	_avatar.size = Vector2(AVATAR_BOX, AVATAR_BOX)
	_avatar.visible = show_ui
	_avatar.pressed.connect(_open_profile)
	add_child(_avatar)
	if show_ui:
		_profile_panel = ProfilePanel.new()
		_profile_panel.avatar_changed.connect(_refresh_avatar)
		_profile_panel.account_switched.connect(func(_id: String) -> void: _refresh_online_controls())
		_profile_panel.logout_requested.connect(_refresh_online_controls)
		_profile_panel.login_requested.connect(_open_account_login)
		add_child(_profile_panel)
	_refresh_avatar()


func _refresh_avatar() -> void:
	if _avatar == null:
		return
	var pid: String = Online.player_id if is_instance_valid(Online) and Online.is_logged_in() else ""
	_avatar.load_profile(pid)
	_avatar.tooltip_text = {"a": "الملف الشخصي", "s": "Perfil"}.get(Assets.lang, "Profile")


## The bell in the second row and the panel behind it. Same shape as the avatar's profile panel: a
## Control in the bar, a CanvasLayer built on the first press, and one signal that keeps the dot true.
func _setup_notification_bell() -> void:
	_bell = NotificationBell.new()
	_bell.visible = DisplayServer.get_name() != "headless"
	_bell.tooltip_text = {"a": "الإشعارات", "s": "Notificaciones"}.get(Assets.lang, "Notifications")
	_bell.pressed.connect(_open_notifications)
	add_child(_bell)
	# The word under the glyph. He asked for it on 2026-12-14: a bell drawn in gold with no label
	# reads as decoration, and the word is what tells a player who has never seen it what the bell
	# is for. It never takes the touch - the bell's own 44 px box does.
	_bell_label = Label.new()
	_bell_label.text = {"a": "الإشعارات", "s": "Notificaciones"}.get(Assets.lang, "Notifications")
	_bell_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bell_label.add_theme_font_override("font", Assets.ui_font(700))
	_bell_label.add_theme_font_size_override("font_size", BELL_LABEL_FONT)
	_bell_label.add_theme_color_override("font_color", GOLD_LIGHT)
	_bell_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bell_label)
	Notifications.changed.connect(_refresh_bell)
	_refresh_bell()


func _refresh_bell() -> void:
	if _bell_label != null and is_instance_valid(_bell_label):
		# Re-read here so a language change that refreshes the bell also renames it.
		_bell_label.text = {"a": "الإشعارات", "s": "Notificaciones"}.get(Assets.lang, "Notifications")
	if _bell == null or not is_instance_valid(_bell):
		return
	_bell.set_unseen(Notifications.unseen_count())


func _open_notifications() -> void:
	if _leaving:
		return
	var modal := _ensure_notifications()
	if modal != null:
		modal.open_modal()


func _ensure_notifications() -> NotificationsModal:
	if _notifications != null and is_instance_valid(_notifications):
		return _notifications
	if DisplayServer.get_name() == "headless":
		return null
	_notifications = NotificationsModal.new()
	_notifications.closed.connect(_refresh_bell)
	add_child(_notifications)
	return _notifications


func _open_profile() -> void:
	_close_hub_for_bar()
	if _leaving or _profile_panel == null or not is_instance_valid(_profile_panel):
		return
	_profile_panel.call("open_panel")


## Whether the online section is on screen with nothing in the way. That is what "idle in the online
## lobby" means to the challenge counter: the challenge toast is drawn over the hub, and a decline made
## there is the player's own answer. It never creates the hub to answer: a hub that is not there is not
## on screen.
func is_online_lobby_open() -> bool:
	if _online_hub == null or not is_instance_valid(_online_hub):
		return false
	return bool(_online_hub.call("is_open"))


## "Sign in with another account" from the profile menu lands on the same form the chip opens.
func _open_account_login() -> void:
	if _leaving:
		return
	var hub := _ensure_online_hub()
	if hub != null:
		hub.call("open_login", "")


func _open_online_mode() -> void:
	_close_hub_for_bar()
	if _leaving:
		return
	var hub := _ensure_online_hub()
	if hub == null:
		return
	if is_instance_valid(Online) and Online.is_logged_in():
		hub.call("open_game_picker")
	else:
		hub.call("open_login", "pick_game")


func _open_card_code() -> void:
	if _leaving:
		return
	var modals := _ensure_reward_modals()
	if modals != null:
		modals.call("open_card_code")


func _open_lucky_wheel() -> void:
	if _leaving:
		return
	var modals := _ensure_reward_modals()
	if modals != null:
		modals.call("open_lucky_wheel")


## Opens the rewarded-ad offer. Nothing is granted here: a paid-out ad lands in
## autoload/rewarded_ads.gd and goes to core/rewarded_ad_reward.gd, which is one extra spin.
func _open_rewarded_ad() -> void:
	if _leaving:
		return
	if _ads_offer == null or not is_instance_valid(_ads_offer):
		_ads_offer = RewardedAdOffer.new()
		_ads_offer.wheel_requested.connect(_open_special_wheel)
		add_child(_ads_offer)
	_ads_offer.call("open")


func _open_special_wheel() -> void:
	if _leaving:
		return
	var modals := _ensure_reward_modals()
	if modals != null:
		modals.call("open_special_wheel")


func _open_gift_admin() -> void:
	if _leaving:
		return
	var modals := _ensure_reward_modals()
	if modals != null:
		modals.call("open_gift_admin")


func _open_reports() -> void:
	if _leaving:
		return
	if _reports_panel == null or not is_instance_valid(_reports_panel):
		_reports_panel = ReportsPanel.new()
		add_child(_reports_panel)
	_reports_panel.call("open_panel")


func _open_card_back() -> void:
	if _leaving:
		return
	var modal := _ensure_card_back_modal()
	if modal != null:
		modal.call("open_modal")


func _refresh_online_controls() -> void:
	_refresh_avatar()
	if is_instance_valid(_online_button):
		if is_instance_valid(Online) and Online.is_logged_in():
			var badge: String = " (%d)" % Online.incoming_request_count if Online.incoming_request_count > 0 else ""
			var dot: String = "● " if Online.presence_connected else "○ "
			var pname: String = Online.display_name if Online.display_name != "" else "Duelist"
			_online_button.text = "%s%s · #%s%s" % [dot, pname, Online.player_id, badge]
		else:
			if Assets.lang == "a":
				_online_button.text = "تسجيل الدخول"
			elif Assets.lang == "s":
				_online_button.text = "Iniciar sesión"
			else:
				_online_button.text = "Sign In"
		_online_button.reset_size()
	if is_instance_valid(_online_mode_button):
		if Assets.lang == "a":
			_online_mode_button.text = "أونلاين"
		elif Assets.lang == "s":
			_online_mode_button.text = "ONLINE"
		else:
			_online_mode_button.text = "ONLINE"
		_online_mode_button.reset_size()
		_layout.call_deferred()
	if is_instance_valid(_play_online_button):
		var on: bool = is_instance_valid(Online) and Online.play_online_this_session
		_play_online_button.text = _play_online_label(on)
		_style_play_online(on)
		_play_online_button.reset_size()


func _refresh_reward_buttons() -> void:
	if is_instance_valid(_special_wheel_button):
		if Assets.lang == "a":
			_special_wheel_button.text = "المجموعات الجاهزة"
		elif Assets.lang == "s":
			_special_wheel_button.text = "Mazos Listos"
		else:
			_special_wheel_button.text = "Ready Decks"
		_special_wheel_button.tooltip_text = Tips.text("special_wheel", Assets.lang)
		_special_wheel_button.reset_size()
	if is_instance_valid(_ads_button):
		if Assets.lang == "a":
			_ads_button.text = "شاهد إعلاناً"
		elif Assets.lang == "s":
			_ads_button.text = "Ver anuncio"
		else:
			_ads_button.text = "Watch Ad"
		_ads_button.reset_size()
	if is_instance_valid(_code_button):
		if Assets.lang == "a":
			_code_button.text = "كود البطاقة"
		elif Assets.lang == "s":
			_code_button.text = "Código de carta"
		else:
			_code_button.text = "Card Code"
		_code_button.tooltip_text = Tips.text("card_code", Assets.lang)
		_code_button.reset_size()
	if is_instance_valid(_card_back_button):
		if Assets.lang == "a":
			_card_back_button.text = " البطاقات والخلفية"
		elif Assets.lang == "s":
			_card_back_button.text = " Cartas y Fondo"
		else:
			_card_back_button.text = " Cards & BG"
		_card_back_button.tooltip_text = Tips.text("card_back", Assets.lang)
		_card_back_button.reset_size()
	if is_instance_valid(_reports_button):
		if Assets.lang == "a":
			_reports_button.text = "البلاغات"
		elif Assets.lang == "s":
			_reports_button.text = "Reportes"
		else:
			_reports_button.text = "Reports"
		_reports_button.reset_size()
	if is_instance_valid(_admin_code_button):
		if Assets.lang == "a":
			_admin_code_button.text = "إنشاء كود"
		elif Assets.lang == "s":
			_admin_code_button.text = "Crear código"
		else:
			_admin_code_button.text = "Create Code"
		_admin_code_button.tooltip_text = Tips.text("admin_code", Assets.lang)
		_admin_code_button.reset_size()
	if is_instance_valid(_ydc_button):
		if Assets.lang == "a":
			_ydc_button.text = "استيراد YDC"
		elif Assets.lang == "s":
			_ydc_button.text = "Importar .YDC"
		else:
			_ydc_button.text = "Import .YDC"
		_ydc_button.reset_size()
	if is_instance_valid(_ydc_export_button):
		if Assets.lang == "a":
			_ydc_export_button.text = "تصدير YDC"
		elif Assets.lang == "s":
			_ydc_export_button.text = "Exportar .YDC"
		else:
			_ydc_export_button.text = "Export .YDC"
		_ydc_export_button.reset_size()
	if is_instance_valid(_card_test_button):
		if Assets.lang == "a":
			_card_test_button.text = "اختبار تأثير البطاقة"
		elif Assets.lang == "s":
			_card_test_button.text = "Prueba de efecto"
		else:
			_card_test_button.text = "Card Effect Test"
		_card_test_button.reset_size()
	_refresh_wheel_label()


func _refresh_wheel_label() -> void:
	if not is_instance_valid(_wheel_button):
		return
	var rem := RewardModals.remaining_cooldown_sec()
	var new_text := ""
	if rem <= 0:
		if Assets.lang == "a":
			new_text = " عجلة الحظ · جاهزة!"
		elif Assets.lang == "s":
			new_text = " Ruleta · ¡Lista!"
		else:
			new_text = " Lucky Wheel · Ready!"
	else:
		var t_str := RewardModals.format_duration(rem)
		if Assets.lang == "a":
			new_text = " عجلة الحظ · \u200e%s\u200e" % t_str
		elif Assets.lang == "s":
			new_text = " Ruleta · %s" % t_str
		else:
			new_text = " Wheel · %s" % t_str
	if _wheel_button.text != new_text:
		_wheel_button.text = new_text


func _refresh_language_button() -> void:
	var lang_name: String = Assets.language_name(Assets.lang)
	_language.text = "%s ▾" % lang_name
	_language.tooltip_text = Tips.text("language", Assets.lang)


func _select_language_code(code: String) -> void:
	if code == "" or not Assets.LANGUAGES.has(code):
		return
	Assets.remember_language(code)
	_refresh_language_button()
	_refresh_resume_button()
	_refresh_online_controls()
	_refresh_reward_buttons()
	_release_footer.refresh()
	_close_language_modal()
	_layout()
	queue_redraw()


func _open_language_modal() -> void:
	_close_hub_for_bar()
	if _leaving:
		return
	if _lang_modal == null or not is_instance_valid(_lang_modal):
		_build_language_modal()
	_refresh_language_modal_state()
	_lang_modal.visible = true


func _close_language_modal() -> void:
	if _lang_modal != null and is_instance_valid(_lang_modal):
		_lang_modal.visible = false


func _build_language_modal() -> void:
	_lang_modal = CanvasLayer.new()
	_lang_modal.layer = 96
	_lang_modal.visible = false

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.015, 0.04, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_close_language_modal())
	_lang_modal.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lang_modal.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = DialogTheme.BACKGROUND
	pstyle.border_color = GOLD
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(14)
	pstyle.set_content_margin_all(18)
	pstyle.shadow_color = Color(0, 0, 0, 0.7)
	pstyle.shadow_size = 18
	panel.add_theme_stylebox_override("panel", pstyle)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	vbox.add_child(header)

	var title := Label.new()
	title.name = "LangTitle"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_override("font", Assets.ui_font(700))
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", GOLD)
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(40, 38)
	close_btn.focus_mode = Control.FOCUS_NONE
	_style_control(close_btn)
	close_btn.pressed.connect(_close_language_modal)
	header.add_child(close_btn)

	_lang_row_buttons.clear()
	_lang_row_radios.clear()
	for code: String in Assets.LANGUAGES.keys():
		var row_btn := Button.new()
		row_btn.custom_minimum_size = Vector2(320, 50)
		row_btn.focus_mode = Control.FOCUS_NONE
		row_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row_btn.add_theme_font_override("font", Assets.ui_font(700))
		row_btn.add_theme_font_size_override("font_size", 18)
		row_btn.add_theme_color_override("font_color", GOLD_LIGHT)
		row_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		row_btn.add_theme_constant_override("h_separation", 14)
		row_btn.text = Assets.language_name(code)
		row_btn.icon = DialogTheme.radio_icon(code == Assets.lang)
		row_btn.pressed.connect(_select_language_code.bind(code))
		vbox.add_child(row_btn)
		_lang_row_buttons[code] = row_btn

	add_child(_lang_modal)


func _refresh_language_modal_state() -> void:
	if _lang_modal == null or not is_instance_valid(_lang_modal):
		return
	var title_node := _lang_modal.find_child("LangTitle", true, false) as Label
	if title_node != null:
		if Assets.lang == "a":
			title_node.text = "اختر اللغة"
		elif Assets.lang == "s":
			title_node.text = "Seleccionar idioma"
		else:
			title_node.text = "Select Language"
	for code: String in _lang_row_buttons.keys():
		var btn: Button = _lang_row_buttons[code]
		if not is_instance_valid(btn):
			continue
		var is_selected: bool = code == Assets.lang
		btn.icon = DialogTheme.radio_icon(is_selected)
		for state: String in ["normal", "hover", "pressed", "focus"]:
			var box := StyleBoxFlat.new()
			box.bg_color = Color(0.12, 0.24, 0.42, 0.98) if is_selected else (DialogTheme.SURFACE_HOVER if state != "normal" else DialogTheme.SURFACE)
			box.border_color = GOLD if is_selected else (CYAN if state != "normal" else Color(CYAN, 0.38))
			box.set_border_width_all(2 if is_selected else 1)
			box.set_corner_radius_all(10)
			box.content_margin_left = 14
			box.content_margin_right = 14
			box.content_margin_top = 8
			box.content_margin_bottom = 8
			btn.add_theme_stylebox_override(state, box)


func has_online_modal() -> bool:
	var hub_open := _online_hub != null and is_instance_valid(_online_hub) and bool(_online_hub.call("is_open"))
	var mod_open := _reward_modals != null and is_instance_valid(_reward_modals) and bool(_reward_modals.call("is_open"))
	var lang_open := _lang_modal != null and is_instance_valid(_lang_modal) and _lang_modal.visible
	var back_open := _card_back_modal != null and is_instance_valid(_card_back_modal) and bool(_card_back_modal.call("is_open"))
	return hub_open or mod_open or lang_open or back_open


func close_online_modal_if_open() -> bool:
	var closed_any := false
	if _lang_modal != null and is_instance_valid(_lang_modal) and _lang_modal.visible:
		_close_language_modal()
		closed_any = true
	if _card_back_modal != null and is_instance_valid(_card_back_modal) and bool(_card_back_modal.call("is_open")):
		_card_back_modal.call("close_modal")
		closed_any = true
	if _online_hub != null and is_instance_valid(_online_hub) and bool(_online_hub.call("is_open")):
		_online_hub.call("close_all")
		closed_any = true
	if _reward_modals != null and is_instance_valid(_reward_modals) and bool(_reward_modals.call("is_open")):
		_reward_modals.call("close_all")
		closed_any = true
	return closed_any


func _launch_online_duel(game_id: String) -> void:
	if _leaving or not Paths.has_game(game_id):
		return
	_leaving = true
	if _online_hub != null and is_instance_valid(_online_hub):
		_online_hub.queue_free()
		_online_hub = null
	Audio.stop_music()
	Game.open_lan_online(game_id)


func _open_online_deck_editor(game_id: String) -> void:
	if _leaving or not Paths.has_game(game_id):
		return
	_leaving = true
	if _online_hub != null and is_instance_valid(_online_hub):
		_online_hub.queue_free()
		_online_hub = null
	Audio.stop_music()
	# El dike online, no el activo de la edicion: un dike, dos puertas.
	Game.open_online_deck_editor(game_id)


func _open_online_classic_lan(game_id: String) -> void:
	if _leaving or not Paths.has_game(game_id):
		return
	_leaving = true
	if _online_hub != null and is_instance_valid(_online_hub):
		_online_hub.queue_free()
		_online_hub = null
	Audio.stop_music()
	Game.open_lan(game_id)


func _start_music() -> void:
	if _leaving or _music_stream == null:
		return
	_looped = _started
	_started = true
	_music.volume_db = SILENT_DB if _looped else _volume_db(1.0)
	_music.play()


func _volume_db(fade: float) -> float:
	# Solo el fundido: el volumen del deslizador lo aplica el bus Duel Music (Launcher Music
	# cuelga de el). Multiplicarlo aqui tambien lo aplicaba dos veces (50% = -24 dB, no -12 dB).
	var linear: float = fade
	return maxf(linear_to_db(maxf(linear, 0.00001)), SILENT_DB) + MUSIC_DB


func _update_music() -> void:
	if _leaving or not _music.playing or _music_stream == null:
		return
	var pos := _music.get_playback_position()
	var length := _music_stream.get_length()
	var fade_in := LOOP_FADE if _looped else 0.0
	var level := clampf((length - pos) / LOOP_FADE, 0.0, 1.0)
	if fade_in > 0.0:
		level = minf(level, pos / fade_in)
	_music.volume_db = _volume_db(level)


func _update_music_mute() -> void:
	Audio.set_launcher_music_muted(_controls.level() == 0.0)


func _available(index: int) -> bool:
	return Paths.has_game(Game.GAMES[index])


func _choose(index: int) -> void:
	if _leaving or not _available(index):
		return
	_leaving = true
	var cover := CanvasLayer.new()
	cover.layer = 100
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.modulate.a = 0.0
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(black)
	get_tree().root.add_child(cover)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_music, "volume_db", SILENT_DB, EXIT_FADE)
	tween.tween_property(black, "modulate:a", 1.0, EXIT_FADE)
	tween.chain().tween_callback(Game.open_title.bind(Game.GAMES[index], "", cover))


func _process(delta: float) -> void:
	_time += delta
	_wheel_tick_accum += delta
	if _wheel_tick_accum >= 0.5:
		_wheel_tick_accum = 0.0
		_refresh_wheel_label()
	_update_music()
	var k := 1.0 - exp(-delta * 12.0)
	for i in _logos.size():
		_emphasis[i] = lerpf(_emphasis[i], 1.0 if i == _selected else 0.0, k)
	_halo.position = _halo.position.lerp(_logos[_selected].position, k)
	_apply()
	queue_redraw()


func _apply() -> void:
	var pulse := 1.0 + 0.03 * sin(_time * 3.0)
	for i in _logos.size():
		var e := _emphasis[i]
		var s := lerpf(IDLE_SCALE, SELECTED_SCALE * pulse, e)
		_logos[i].scale = Vector2.ONE * _fit[i] * s
		_logos[i].modulate = DIM.lerp(Color.WHITE, e)
	var is_classic := LauncherSettings.bg_style == "classic"
	var halo_rgb := Color(1.0, 0.80, 0.34) if is_classic else Color.WHITE
	_halo.modulate = Color(halo_rgb.r, halo_rgb.g, halo_rgb.b, 0.72 + 0.25 * sin(_time * 3.0))


func _get_bg_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if _bg_tex_cache.has(path):
		return _bg_tex_cache[path]
	if ResourceLoader.exists(path):
		var t: Texture2D = load(path)
		_bg_tex_cache[path] = t
		return t
	return null


func _draw() -> void:
	var is_classic := LauncherSettings.bg_style == "classic"
	var bg_top := CLASSIC_BG_TOP if is_classic else BG_TOP
	var bg_bottom := CLASSIC_BG_BOTTOM if is_classic else BG_BOTTOM
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(_screen.x, 0), _screen, Vector2(0, _screen.y)]),
			PackedColorArray([bg_top, bg_top, bg_bottom, bg_bottom]))
	var custom_bg_path := LauncherSettings.bg_texture_path() if is_instance_valid(LauncherSettings) else ""
	var custom_bg_tex := _get_bg_texture(custom_bg_path)
	if custom_bg_tex != null:
		draw_texture_rect(custom_bg_tex, Rect2(Vector2.ZERO, _screen), false, Color(1, 1, 1, 0.58))
		draw_rect(Rect2(Vector2.ZERO, _screen), Color(0.015, 0.02, 0.055, 0.45))
	if is_classic:
		if _classic_glow == null:
			_classic_glow = _classic_glow_texture()
		var glow_size := Vector2(maxf(_screen.x * 1.1, 900.0), 540.0)
		draw_texture_rect(_classic_glow, Rect2(Vector2(_screen.x / 2.0, _origin.y + LOGO_Y) - glow_size / 2.0, glow_size), false)
	else:
		_draw_top_bar()
	_draw_title()
	if not is_classic:
		_draw_edition_pedestals()
	# El subtitulo se dibuja, no es un Control, asi que su tamano hay que elegirlo aqui: a 360 px
	# el texto de 16 no cabia y quedaba cortado por los DOS lados (una palabra cortada se lee
	# como recorte; una frase sin su primera letra ni su ultima palabra se lee como roto). Se baja
	# de tamano hasta que entra entero, y si ni el mas pequeno entra, se parte en dos lineas.
	var sub := _subtitle_text()
	var sub_col := Color(GOLD_LIGHT, 0.90) if is_classic else CYAN_SOFT
	var sub_w_max: float = _screen.x - 24.0
	var sub_y: float = _origin.y + TITLE_Y + 48.0
	var sub_size: int = int(SUB_SIZES[SUB_SIZES.size() - 1])
	for cand: int in SUB_SIZES:
		sub_size = cand
		if _font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, cand).x <= sub_w_max:
			break
	var sw := _font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size).x
	if sw <= sub_w_max:
		draw_string(_font, Vector2((_screen.x - sw) * 0.5, sub_y),
				sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size, sub_col)
	else:
		# Dos lineas, partidas por el espacio mas cercano a la mitad del texto.
		var half := sub.length() / 2
		var cut := sub.find(" ", half)
		if cut <= 0:
			cut = sub.find(" ")
		if cut <= 0:
			draw_string(_font, Vector2((_screen.x - sw) * 0.5, sub_y),
					sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size, sub_col)
		else:
			var line1 := sub.substr(0, cut).strip_edges()
			var line2 := sub.substr(cut + 1).strip_edges()
			var size2: int = int(SUB_SIZES[SUB_SIZES.size() - 1])
			for cand2: int in SUB_SIZES:
				size2 = cand2
				if _font.get_string_size(line1, HORIZONTAL_ALIGNMENT_LEFT, -1, cand2).x <= sub_w_max and _font.get_string_size(line2, HORIZONTAL_ALIGNMENT_LEFT, -1, cand2).x <= sub_w_max:
					break
			var w1 := _font.get_string_size(line1, HORIZONTAL_ALIGNMENT_LEFT, -1, size2).x
			var w2 := _font.get_string_size(line2, HORIZONTAL_ALIGNMENT_LEFT, -1, size2).x
			draw_string(_font, Vector2((_screen.x - w1) * 0.5, sub_y - 9.0), line1, HORIZONTAL_ALIGNMENT_LEFT, -1, size2, sub_col)
			draw_string(_font, Vector2((_screen.x - w2) * 0.5, sub_y + 11.0), line2, HORIZONTAL_ALIGNMENT_LEFT, -1, size2, sub_col)


func _subtitle_text() -> String:
	if Assets.lang == "a":
		return "اختر نسختك أو ادخل إلى الوضع الأونلاين"
	if Assets.lang == "s":
		return "Elige tu juego o entra al modo online"
	return "Choose your edition or enter Online Mode"


func _draw_top_bar() -> void:
	var bar_h := 62.0
	draw_rect(Rect2(0.0, 0.0, _screen.x, bar_h), Color(0.02, 0.024, 0.065, 0.94))
	draw_line(Vector2(0.0, bar_h), Vector2(_screen.x, bar_h), Color(CYAN, 0.45), 1.5, true)
	draw_line(Vector2(0.0, bar_h + 1.5), Vector2(_screen.x, bar_h + 1.5), Color(GOLD, 0.20), 1.0, true)
	var cy := bar_h * 0.5
	# The avatar takes the crest's place: while it is drawn the crest is not, which is the choice
	# launcher.gd ships on the desktop, so the wordmark and every control right of it stay put.
	if _avatar == null or not _avatar.visible:
		var cx := 30.0
		var r := 11.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - r, cy - r * 0.65), Vector2(cx + r, cy - r * 0.65), Vector2(cx, cy + r * 0.95)
		]), Color(GOLD, 0.25))
		draw_polyline(PackedVector2Array([
			Vector2(cx - r, cy - r * 0.65), Vector2(cx + r, cy - r * 0.65), Vector2(cx, cy + r * 0.95), Vector2(cx - r, cy - r * 0.65)
		]), GOLD, 1.8, true)
		draw_circle(Vector2(cx, cy - 1.5), 3.2, CYAN)
	draw_string(_font, Vector2(WORDMARK_X, cy + 5.5), "Yu-Gi-Oh!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)


## Shows or hides the three edition cards AND their hit rects together, so the drawn state and the
## pressable state cannot disagree: _hit() answers -1 while they are hidden.
func _set_cards_hidden(hidden: bool) -> void:
	if not _cards_wait_for_prompt:
		return
	_cards_hidden = hidden
	for i in _logos.size():
		_logos[i].visible = (not hidden) and _available(i)
	if _halo != null:
		_halo.visible = not hidden
	queue_redraw()


func _draw_edition_pedestals() -> void:
	if _cards_hidden:
		return
	var labels: Array[String] = ["YUGI", "KAIBA", "JOEY"]
	for i in _logos.size():
		if not _available(i):
			continue
		var e := _emphasis[i]
		var accent: Color = EDITION_ACCENTS[i]
		var box_rect := Rect2(_logos[i].position - Vector2(SLOT.x * 0.5 + 7.0, SLOT.y * 0.5 + 8.0), Vector2(SLOT.x + 14.0, SLOT.y + 18.0))
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.045, 0.055, 0.135, 0.72 + 0.18 * e)
		style.border_color = accent.lerp(GOLD, 0.45 * e) if e > 0.3 else Color(accent, 0.35)
		style.set_border_width_all(2 if e > 0.5 else 1)
		style.set_corner_radius_all(12)
		style.shadow_color = Color(accent, 0.26 * e)
		style.shadow_size = int(12.0 * e)
		draw_style_box(style, box_rect)
		var top_bar := Rect2(box_rect.position + Vector2(18.0, 2.0), Vector2(box_rect.size.x - 36.0, 2.5))
		draw_rect(top_bar, Color(accent, 0.35 + 0.60 * e))
		var tag: String = labels[i]
		var tw := _font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(_font, Vector2(box_rect.get_center().x - tw * 0.5, box_rect.end.y - 6.0),
				tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GOLD_LIGHT if e > 0.5 else Color(CYAN_SOFT, 0.65))


## Titulo dorado con contorno, sombra, brillo que recorre las letras y filete decorativo.
func _draw_title() -> void:
	var title := "Yu-Gi-Oh!"
	var width := _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x
	var x := (_screen.x - width) / 2.0
	var title_y := _origin.y + TITLE_Y
	var base := Vector2(x, title_y)
	var is_classic := LauncherSettings.bg_style == "classic"
	draw_string_outline(_font, base + Vector2(4, 5), title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE,
			10, Color(0, 0, 0, 0.65))
	draw_string_outline(_font, base, title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, 10, OUTLINE)
	draw_string_outline(_font, base, title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, 4, Color(GOLD if is_classic else CYAN, 0.35))
	var shine := fmod(_time * 0.6, 1.6) - 0.3
	var cx := x
	for ch in title:
		var w := _font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x
		var t := (cx + w / 2.0 - x) / maxf(width, 1.0)
		var glow := clampf(1.0 - absf(t - shine) * 5.0, 0.0, 1.0)
		var ch_col := GOLD.lerp(GOLD_LIGHT, glow) if is_classic else GOLD.lerp(CYAN_SOFT, glow * 0.65).lerp(GOLD_LIGHT, glow * 0.35)
		draw_string(_font, Vector2(cx, title_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE, ch_col)
		cx += w
	var y := title_y + 18.0
	var half := width / 2.0 + 78.0
	var mid := _screen.x / 2.0
	var rule_col := GOLD if is_classic else CYAN
	for dir in [-1.0, 1.0]:
		var pts := PackedVector2Array([Vector2(mid + dir * 12.0, y), Vector2(mid + dir * half, y)])
		draw_polyline_colors(pts, PackedColorArray([rule_col, Color(rule_col, 0.0)]), 2.0, true)
	var d := 5.5
	draw_colored_polygon(PackedVector2Array([Vector2(mid, y - d), Vector2(mid + d, y),
			Vector2(mid, y + d), Vector2(mid - d, y)]), GOLD_LIGHT)


## A finger tap opens the card the same way a click does. This hit test used to live only in
## _unhandled_input, which never sees a touch on the phone: project.godot turns
## input_devices/pointing/emulate_mouse_from_touch off, so a finger produces InputEventScreenTouch and
## no mouse button at all, and the phone's pointer layer (core/mobile_pointer.gd) swallows every touch
## before the unhandled stage and re-sends it as a synthetic click. That click is not reliable - measured
## 2026-12-15 on this tree, the synthetic PRESS never reached the selector while its release did, so a
## tap on any of the three cards did nothing at all while every real Button on the same screen worked.
## _input runs before that layer, so the tap is taken here, on the same _hit() rects the mouse uses.
func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch):
		return
	if not event.pressed or event.canceled:
		return
	# THE AD OFFER OWNS THE SCREEN WHILE IT IS OPEN. This handler runs before any Control sees the
	# touch, so the offer's backdrop cannot swallow it for us: without this line a tap over a game
	# logo, behind the offer panel, would start that game and throw the ad flow away.
	if _ads_offer != null and is_instance_valid(_ads_offer) and bool(_ads_offer.call("is_open")):
		return
	# DOUBLE-OPEN GUARD. With input_devices/pointing/emulate_mouse_from_touch ON, Godot turns one touch into
	# a separate emulated mouse event as well, and set_input_as_handled() below cancels only the touch - the
	# emulated click would still reach _unhandled_input and open the card a second time. project.godot:78 has
	# the setting false, so this branch is the only handler today and the guard costs nothing; if anyone
	# flips that setting for an unrelated reason, the emulated click is the handler and this one steps aside
	# instead of firing twice. The guard belongs in the code, not in a setting nobody remembers.
	if bool(ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", false)):
		return
	if _leaving or Game.has_active_root_dialog():
		return
	var hit := _hit(event.position)
	if hit != -1:
		get_viewport().set_input_as_handled()
		_choose(hit)


func _unhandled_input(event: InputEvent) -> void:
	if Game.has_active_root_dialog():
		return
	if event.is_action_pressed("ui_left"):
		_move(-1)
	elif event.is_action_pressed("ui_right"):
		_move(1)
	elif event.is_action_pressed("ui_accept"):
		_choose(_selected)
	elif event is InputEventMouseMotion:
		var hit := _hit(event.position)
		if hit != -1:
			_selected = hit
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := _hit(event.position)
		if hit != -1:
			_choose(hit)


func _move(step: int) -> void:
	for unused in _logos.size():
		_selected = wrapi(_selected + step, 0, _logos.size())
		if _available(_selected):
			break


## Cada juego responde en toda su ranura, no solo sobre los pixeles del logo.
func _hit(screen_pos: Vector2) -> int:
	if _cards_hidden:
		return -1
	var local := get_global_transform_with_canvas().affine_inverse() * screen_pos
	for i in _logos.size():
		if _available(i) and Rect2(_logos[i].position - SLOT / 2.0, SLOT).has_point(local):
			return i
	return -1


func _halo_texture() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.22, 0.82, 1.0, 0.45))
	gradient.set_color(1, Color(0.54, 0.31, 0.98, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 360
	tex.height = 240
	return tex


func _classic_glow_texture() -> Texture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.88, 0.62, 0.18, 0.28))
	gradient.set_color(1, Color(0.24, 0.12, 0.28, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 360
	tex.height = 200
	return tex


## The launch question, written for THIS scene. See the note on _online_launch_prompt: launcher_android.gd
## extends Node2D and inherits nothing from launcher.gd, so this is a deliberate duplicate of the desktop
## dialog rather than a shared one. The answer is what sticks for the session; the question is asked again
## on the next launch because online_service.gd no longer adopts the persisted latch at boot.
func _show_online_launch_prompt() -> void:
	if DisplayServer.get_name() == "headless" and not Online.force_launch_prompt:
		return
	# Mirrors the desktop dialog exactly: the question is gated on the latch and on nothing else. It
	# is deliberately NOT gated on being logged in - that is what the desktop ships, and two surfaces
	# that ask under different conditions is how "asked once" and "never asked" both got shipped.
	if not is_instance_valid(Online):
		return
	if Online.startup_prompt_dismissed:
		return
	_online_launch_prompt = CanvasLayer.new()
	_online_launch_prompt.layer = 110
	# The cards go away with the question, not behind it.
	_set_cards_hidden(true)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.012, 0.015, 0.045, 0.78)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_online_launch_prompt.add_child(backdrop)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(center)
	var panel := PanelContainer.new()
	panel.theme = DialogTheme.theme()
	panel.add_theme_stylebox_override("panel", _online_prompt_panel_style())
	panel.custom_minimum_size = Vector2(420, 0)
	center.add_child(panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 22)
	panel.add_child(content)
	var question := Label.new()
	question.text = _online_prompt_question()
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question.add_theme_font_override("font", Assets.ui_font(700))
	question.add_theme_font_size_override("font_size", 24)
	question.add_theme_color_override("font_color", DialogTheme.GOLD_LIGHT)
	content.add_child(question)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	content.add_child(buttons)
	for choice in [
		{"label": _online_prompt_yes_label(), "value": true},
		{"label": _online_prompt_no_label(), "value": false}
	]:
		var button := Button.new()
		button.text = choice["label"]
		button.custom_minimum_size = Vector2(128, 44)
		button.theme = DialogTheme.theme()
		button.add_theme_font_override("font", Assets.ui_font(700))
		button.pressed.connect(_on_online_launch_choice.bind(bool(choice["value"])))
		buttons.add_child(button)
	add_child(_online_launch_prompt)


func _online_prompt_question() -> String:
	if Assets.lang == "a": return "هل ستلعب أونلاين؟"
	if Assets.lang == "s": return "¿Vas a jugar online?"
	if Assets.lang == "g": return "Möchtest du online spielen?"
	if Assets.lang == "j": return "オンラインでプレイしますか？"
	return "Will you play online?"


func _online_prompt_yes_label() -> String:
	if Assets.lang == "a": return "نعم"
	if Assets.lang == "s": return "Sí"
	if Assets.lang == "g": return "Ja"
	if Assets.lang == "j": return "はい"
	return "Yes"


func _online_prompt_no_label() -> String:
	if Assets.lang == "a": return "لا"
	if Assets.lang == "s": return "No"
	if Assets.lang == "g": return "Nein"
	if Assets.lang == "j": return "いいえ"
	return "No"


func _online_prompt_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = DialogTheme.BACKGROUND
	style.border_color = DialogTheme.CYAN.lerp(DialogTheme.GOLD, 0.55)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(24)
	style.anti_aliasing = true
	return style


func _on_online_launch_choice(will_play_online: bool) -> void:
	Online.set_online_available(will_play_online)
	# The answer holds for this session: it is what stops the question re-opening while the game is open.
	Online.startup_prompt_dismissed = true
	if is_instance_valid(LauncherSettings):
		LauncherSettings.save_preferences()
	# Answered: the cards are dealt. Before the free is queued, so the two never overlap.
	_set_cards_hidden(false)
	if _online_launch_prompt != null and is_instance_valid(_online_launch_prompt):
		# HIDDEN BEFORE the free is queued and before the deferred login: queue_free marks the node for deletion at the
		# END of the frame, so without this the question (CanvasLayer 110) can still draw over the sign-in screen inside
		# the hub (CanvasLayer 92) for one frame on the tap. Read from the layer numbers, not seen in a frame.
		_online_launch_prompt.hide()
		_online_launch_prompt.queue_free()
		_online_launch_prompt = null
	# Sign-in is the next step only after an explicit Yes; never stack it over the question.
	if will_play_online:
		_open_startup_login.call_deferred()
