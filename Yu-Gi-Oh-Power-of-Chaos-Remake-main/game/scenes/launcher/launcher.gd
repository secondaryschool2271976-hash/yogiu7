extends Node2D
## Selector de juego: lo unico que no existe en el original. Une los tres juegos en uno
## mostrando el logo de cada uno; el resto del juego es el original.

## Composicion pensada en 800x600; se centra en la pantalla visible, que en el selector se
## estira al formato del monitor (aspecto EXPAND). El resto del juego sigue en 4:3 (KEEP).
const DialogTheme := preload("res://scenes/launcher/dialog_theme.gd")
const RewardModals := preload("res://scenes/launcher/reward_modals.gd")
const RewardedAdOffer := preload("res://scenes/launcher/rewarded_ad_offer.gd")
const CardBackModal := preload("res://scenes/launcher/card_back_modal.gd")
const ProfileAvatar := preload("res://scenes/launcher/profile_avatar.gd")
## ProfileStore is a preload const, not an autoload - the avatar push at :426 reads the preset index
## through it, and without this line launcher.gd does not parse (the 50b build failed on exactly that).
const ProfileStore := preload("res://core/profile_store.gd")
const ProfilePanel := preload("res://scenes/launcher/profile_panel.gd")
const ReportsPanel := preload("res://scenes/launcher/reports_panel.gd")
## The bell and its panel. The phone launcher has had both since 2026-12-14; the PC launcher never
## had either, and on 2026-12-18 he named that gap himself ("البتاع بتاع الاشعارات مش موجودة في
## البيسي"). Same two scripts on both platforms: the bell is drawn with primitives and the panel
## reads the Notifications autoload, so nothing here is phone-only.
const NotificationBell := preload("res://scenes/launcher/notification_bell.gd")
const NotificationsModal := preload("res://scenes/launcher/notifications_modal.gd")
## Avatar in the top bar: 32px inside the 56px bar, at its left end.
const AVATAR_SIZE := 32.0
const AVATAR_X := 10.0
const AVATAR_GAP := 6.0
## Placement. true: the avatar takes the bar's left end and the crest, wordmark and name chip move
## right by AVATAR_SHIFT, so nothing overlaps and nothing else in the bar changes (shipped default).
## false: the avatar takes the crest's place, the crest is not drawn, and nothing else moves.
const AVATAR_SHIFTS_BAR := false
const AVATAR_SHIFT := AVATAR_X + AVATAR_SIZE + AVATAR_GAP - 18.0
## The bell, at the left end of the row the check-updates pill sits at the right end of (that pill's
## top is CHECK_TOP = 58 in launcher_controls.gd, the same band the phone puts both in). The word
## under it is the phone's own choice, for the same reason he gave there: a bare glyph reads as
## decoration. The bell's own box takes the press; the word never does.
const BELL_TOP := 58.0
const BELL_X := 16.0
const BELL_SIZE := Vector2(44.0, 34.0)
const BELL_LABEL_FONT := 11
const BELL_LABEL_GAP := 1.0
const BELL_LABEL_PAD := 8.0
const DESIGN := Vector2(800, 600)
const SLOT := Vector2(204, 132)          # caja en la que se encaja cada logo
const SLOT_GAP := 26.0
## Botones del dock: la caja sale del texto medido, nunca de un ancho fijo.
const DOCK_PAD := 11.0
const DOCK_PAD_MIN := 4.0
const DOCK_MIN_W := 92.0
const DOCK_FONT_SIZES := [12, 11, 10, 9]
const LOGO_Y := 262.0                    # centro vertical de la fila de logos (en DESIGN)
const TITLE_Y := 118.0
const TITLE_SIZE := 44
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

## Musica propia del selector (no es del original): arranca de golpe al abrir y despues sale y
## vuelve a entrar con fundido en cada vuelta.
var MUSIC: AudioStream
const MUSIC_PATH := "res://assets/music/launcher_theme.mp3"
const MUSIC_DB := 0.0
const SILENT_DB := -60.0
const LOOP_FADE := 2.5                    # segundos de fundido al empezar y al acabar la vuelta
const EXIT_FADE := 0.4                    # fundido de salida al elegir juego

var _selected_index := 0
## The duelist the player last entered, so coming back from his title screen lands on the same page
## instead of wherever the pointer happens to sit. Kept on Game (the autoload singleton) because that
## survives the screen change; unset until a duelist has been chosen.
var _music := AudioStreamPlayer.new()
var _controls: Node2D = preload("res://scenes/launcher/launcher_controls.gd").new()
var _leaving := false
var _started := false                     # ya sono la primera vuelta
var _looped := false                      # vuelta actual es una repeticion (entra con fundido)
var _logos: Array[Sprite2D] = []
var _fit: Array[float] = []              # escala que encaja cada logo en SLOT
var _emphasis: Array[float] = []         # 0..1, animado hacia 1 en el seleccionado
var _halo: Sprite2D
var _glow := _radial(Color(0.16, 0.40, 0.72), 0.24, Vector2i(512, 256))
var _classic_glow := _radial(Color(0.88, 0.62, 0.18), 0.26, Vector2i(512, 256))
var _time := 0.0
var _wheel_tick_accum := 0.0
var _font: Font = Assets.ui_font(700)
var _screen := DESIGN                    # pantalla visible
var _origin := Vector2.ZERO              # esquina de la composicion DESIGN centrada en ella
var import_mode := false
var logo_y := LOGO_Y
var heading_y := TITLE_Y
var _language := OptionButton.new()
const Tips = preload("res://scenes/launcher/tooltip_texts.gd")
var _setup_button := Button.new()
var _online_button := Button.new()
var _online_availability_button := Button.new()
var _online_mode_button := Button.new()
var _wheel_button := Button.new()
var _special_wheel_button := Button.new()
## The rewarded-ad door: it opens the offer screen that asks the player to watch a short video for
## one extra spin of the packs wheel. Hidden on PC, where there is no ad SDK at all.
var _ads_button := Button.new()
var _ads_offer: CanvasLayer = null
var _code_button := Button.new()
var _admin_code_button := Button.new()
## The moderation panel's entry point. Behind its own passcode, checked by the relay.
var _reports_button := Button.new()
var _reports_panel: CanvasLayer = null
var _card_back_button := Button.new()
var _ydc_button := Button.new()
var _ydc_export_button := Button.new()
var _card_test_button := Button.new()
var _online_hub: CanvasLayer = null
var _online_launch_prompt: CanvasLayer = null
var _reward_modals: CanvasLayer = null
var _card_back_modal: CanvasLayer = null
var _resume_button := Button.new()
var _resume_summary: Dictionary = {}
var _avatar: Button = null
var _online_state_dot: Panel = null
var _profile_panel: CanvasLayer = null
var _bell: NotificationBell = null
var _bell_label: Label = null
var _notifications: CanvasLayer = null
## How far the bar's left cluster (crest, wordmark, name chip) moves right to make room for the avatar.
var _bar_shift := 0.0
var _release_footer: Node = preload("res://scenes/launcher/release_footer.gd").new()
## Borde superior del dock tras la ultima pasada: lo leen las pantallas derivadas para colocar lo
## que cuelga de la pila (la linea de estado, la reserva del boton de actualizaciones).
var lower_dock_top := 0.0
var _bg_tex_cache: Dictionary = {}


func _enter_tree() -> void:
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND


func _exit_tree() -> void:
	_music.stop()
	_music.stream = null
	if _online_launch_prompt != null and is_instance_valid(_online_launch_prompt):
		_online_launch_prompt.queue_free()
		_online_launch_prompt = null
	if is_instance_valid(Online) and Online.session_changed.is_connected(_refresh_online_button):
		Online.session_changed.disconnect(_refresh_online_button)
	if _online_hub != null and is_instance_valid(_online_hub):
		_online_hub.queue_free()
		_online_hub = null
	if _reward_modals != null and is_instance_valid(_reward_modals):
		_reward_modals.queue_free()
		_reward_modals = null
	if _card_back_modal != null and is_instance_valid(_card_back_modal):
		_card_back_modal.queue_free()
		_card_back_modal = null
	if _notifications != null and is_instance_valid(_notifications):
		_notifications.queue_free()
		_notifications = null


func _ready() -> void:
	# Recurso propio del remake, incluido expresamente en la copia publica. The 4 MB track is loaded
	# in _start_deferred_boot_tasks, not here: it used to sit at the top of this function, so the first
	# frame waited on the mp3 as well as on the cloud round trip below.
	_halo = Sprite2D.new()
	# Halo a doble resolucion, dibujado a la mitad: caida suave sin escalones.
	_halo.texture = _radial(Color(0.22, 0.82, 1.0), 0.52, Vector2i(720, 480))
	_halo.scale = Vector2.ONE * 0.5
	add_child(_halo)
	for game in Game.GAMES:
		var logo := Sprite2D.new()
		logo.texture = _smooth(TitleArt.logo_texture(game)) if Paths.has_game(game) else null
		logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if logo.texture != null:
			var outline := ShaderMaterial.new()
			outline.shader = load("res://scenes/launcher/logo_outline.gdshader")
			logo.material = outline
		var size := logo.texture.get_size() if logo.texture != null else SLOT
		_fit.append(minf(SLOT.x / size.x, SLOT.y / size.y))
		_emphasis.append(0.0)
		add_child(logo)
		_logos.append(logo)
	var remembered: int = int(Game.get_meta("last_duelist_index", -1))
	if remembered >= 0 and remembered < Game.GAMES.size():
		_selected_index = remembered
	_emphasis[_selected_index] = 1.0
	_layout()
	get_viewport().size_changed.connect(_layout)
	_halo.position = _logos[_selected_index].position
	_apply()
	add_child(_controls)
	_controls.exit_requested.connect(_request_exit)
	_controls.update_requested.connect(_request_update)
	_release_footer.bottom_offset = 32.0
	_controls.footer_reserve = _release_footer.bottom_offset
	add_child(_release_footer)
	UpdateFeed.changed.connect(_update_badge)
	_update_badge()
	# En el selector ninguna escena usa la partida: momento seguro para traer cambios de la nube.
	CloudSync.save_replaced.connect(_refresh_resume_button)
	Audio.stop_music()
	_music.bus = Audio.LAUNCHER_MUSIC_BUS
	_controls.changed.connect(_update_music_mute)
	_update_music_mute()
	_music.finished.connect(_start_music)
	add_child(_music)
	# The three slow steps - the music, the launch question and the cloud sync - run after the first
	# frame, in the phone's order (launcher_android.gd:203-227).
	if DisplayServer.get_name() != "headless":
		_start_deferred_boot_tasks.call_deferred()
	else:
		_load_and_start_music()
	_setup_button.text = "ISO / " + _folder_label()
	_setup_button.position = Vector2(24, 14)
	_setup_button.visible = not import_mode
	_setup_button.pressed.connect(func() -> void: Game.goto(load("res://scenes/launcher/content_setup.gd").new()))
	_style_control(_setup_button)
	add_child(_setup_button)
	_setup_online_controls()
	_setup_profile_avatar()
	_setup_notification_bell()
	_setup_reward_controls()
	for key: String in Assets.LANGUAGES:
		_language.add_item(Assets.language_name(key))
	_language.item_selected.connect(_select_language)
	_style_control(_language)
	add_child(_language)
	_setup_resume_button()
	_controls.changed.connect(_language_updated)
	_language_updated()
	_layout()


## Everything that must not hold up the first frame: the music, the launch question and the cloud
## sync, in the phone's order and with the phone's waits (launcher_android.gd:209-227).
func _start_deferred_boot_tasks() -> void:
	if not is_inside_tree() or _leaving:
		return
	# Let the launcher paint its first frame before loading the 4 MB track or a network round trip.
	await get_tree().process_frame
	if not is_inside_tree() or _leaving:
		return
	_load_and_start_music()
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree() or _leaving:
		return
	_show_online_launch_prompt()
	await get_tree().create_timer(1.2).timeout
	if not is_inside_tree() or _leaving:
		return
	CloudSync.sync_now(true)


func _load_and_start_music() -> void:
	if _leaving or MUSIC != null or Audio.AUDIO_DISABLED or not Audio.MENU_SOUND:
		return
	if not ResourceLoader.exists(MUSIC_PATH):
		return
	var loaded: Variant = load(MUSIC_PATH)
	if loaded is AudioStream:
		MUSIC = loaded
		_music.stream = MUSIC
		_start_music()


func _show_online_launch_prompt() -> void:
	if DisplayServer.get_name() == "headless" and not Online.force_launch_prompt:
		return
	# A first-run question, not a launch ritual. The decision has one home -
	# Online.startup_prompt_dismissed, which the hub already sets when the player skips sign-in -
	# and LauncherSettings only mirrors it on save (launcher_settings.gd:137 copies Online into the
	# settings), so writing the settings copy here was erased by the next save. Asking again after
	# the answer exists is what made "No" feel like it did nothing.
	if is_instance_valid(Online) and Online.startup_prompt_dismissed:
		return
	_online_launch_prompt = CanvasLayer.new()
	_online_launch_prompt.layer = 110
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
	# The answer is also the record that the question was asked: nothing counts, and no launch
	# asks again once this is set.
	if is_instance_valid(Online):
		Online.startup_prompt_dismissed = true
	if is_instance_valid(LauncherSettings):
		LauncherSettings.save_preferences()
	_refresh_online_button()
	if _online_launch_prompt != null and is_instance_valid(_online_launch_prompt):
		# HIDDEN BEFORE the free is queued and before the deferred login: queue_free marks the node for deletion at the
		# END of the frame, so without this the question (CanvasLayer 110) can still draw over the sign-in screen inside
		# the hub (CanvasLayer 92) for one frame on the tap. Read from the layer numbers, not seen in a frame.
		_online_launch_prompt.hide()
		_online_launch_prompt.queue_free()
		_online_launch_prompt = null
	# Online sign-in is the next step only after an explicit Yes; never stack it over this prompt.
	if will_play_online:
		_open_startup_login.call_deferred()


## Copia con mipmaps: los logos se dibujan reducidos y sin ellos se ven dentados.
func _smooth(texture: Texture2D) -> Texture2D:
	if texture == null:
		return null
	var image := texture.get_image()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _folder_label() -> String:
	return {"a": "مجلد", "s": "Carpeta", "e": "Folder", "g": "Ordner", "f": "Dossier", "i": "Cartella", "j": "フォルダー"}.get(Assets.lang, "Folder")


func _request_exit() -> void:
	Game._save_pending_changes()
	get_tree().quit()


func _request_update() -> void:
	if not _leaving:
		_release_footer.open_update()


func _update_badge() -> void:
	_controls.update_available = UpdateFeed.state == "available"


func _style_control(control: Control) -> void:
	control.add_theme_font_override("font", Assets.ui_font(700))
	if control is OptionButton:
		DialogTheme.style_popup((control as OptionButton).get_popup())
	control.add_theme_color_override("font_color", GOLD_LIGHT)
	control.add_theme_font_size_override("font_size", 14)
	control.add_theme_color_override("font_hover_color", Color.WHITE)
	control.add_theme_color_override("font_disabled_color", Color(GOLD_LIGHT, 0.35))
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = DialogTheme.SURFACE_HOVER if state in ["hover", "pressed"] else DialogTheme.SURFACE
		style.border_color = Color(CYAN, 0.25) if state == "disabled" else (Color(CYAN, 0.55) if state == "normal" else GOLD)
		style.draw_center = state != "focus"
		style.set_border_width_all(1)
		style.set_corner_radius_all(8)
		style.anti_aliasing = true
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 6
		style.content_margin_bottom = 6
		control.add_theme_stylebox_override(state, style)


func _select_language(index: int) -> void:
	Assets.remember_language(Assets.LANGUAGES.keys()[index])
	_language_updated()


func _language_updated() -> void:
	_language.select(Assets.LANGUAGES.keys().find(Assets.lang))
	_language.tooltip_text = Tips.text("language", Assets.lang)
	_setup_button.tooltip_text = Tips.text("import", Assets.lang)
	_setup_button.text = "ISO / " + _folder_label()
	_refresh_online_button()
	_refresh_bell()
	_refresh_reward_buttons()
	_refresh_resume_button()
	if _release_footer.is_node_ready():
		_release_footer.refresh()
	queue_redraw()


func _setup_online_controls() -> void:
	var show_ui: bool = DisplayServer.get_name() != "headless"
	_online_button.focus_mode = Control.FOCUS_NONE
	_online_button.visible = show_ui
	_online_button.pressed.connect(_open_online_account)
	_style_control(_online_button)
	add_child(_online_button)

	_online_availability_button.focus_mode = Control.FOCUS_NONE
	_online_availability_button.visible = show_ui
	_online_availability_button.pressed.connect(_toggle_online_availability)
	_style_control(_online_availability_button)
	add_child(_online_availability_button)

	_online_mode_button.focus_mode = Control.FOCUS_NONE
	_online_mode_button.visible = show_ui
	_online_mode_button.pressed.connect(_open_online_mode)
	_style_online_hero()
	add_child(_online_mode_button)

	if is_instance_valid(Online) and not Online.session_changed.is_connected(_refresh_online_button):
		Online.session_changed.connect(_refresh_online_button)
	_refresh_online_button()
	if show_ui:
		_online_hub = preload("res://scenes/launcher/online_hub.gd").new()
		_online_hub.launch_online_duel.connect(_launch_online_duel)
		_online_hub.open_online_deck_editor_requested.connect(_open_online_deck_editor)
		_online_hub.open_cloud_sync_requested.connect(_open_cloud_sync)
		_online_hub.open_classic_lan_requested.connect(_open_online_classic_lan)
		add_child(_online_hub)


## Avatar in the top bar, and the profile menu it opens. It shows whatever avatar is saved for the
## active profile (the account, or the device while signed out) and is a sibling of the name chip:
## its own press never reaches the online button's handler.
func _setup_profile_avatar() -> void:
	var show_ui: bool = DisplayServer.get_name() != "headless"
	_avatar = ProfileAvatar.new()
	_avatar.size = Vector2(AVATAR_SIZE, AVATAR_SIZE)
	# The answer to "do you play online" in one glance: a dot on the avatar, green when other players
	# may send challenges and red when they may not. It is the same flag the chip and the prompt
	# write, so the three surfaces cannot disagree.
	_online_state_dot = Panel.new()
	_online_state_dot.custom_minimum_size = Vector2(13, 13)
	_online_state_dot.size = Vector2(13, 13)
	_online_state_dot.position = Vector2(-2, -2)
	_online_state_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot_style := StyleBoxFlat.new()
	dot_style.bg_color = Color(0.45, 1.0, 0.60) if (is_instance_valid(Online) and Online.play_online_this_session) else Color(1.0, 0.34, 0.34)
	dot_style.border_color = Color(0.03, 0.04, 0.09)
	dot_style.set_border_width_all(2)
	dot_style.set_corner_radius_all(7)
	_online_state_dot.add_theme_stylebox_override("panel", dot_style)
	_avatar.add_child(_online_state_dot)
	_avatar.visible = show_ui
	_avatar.pressed.connect(_open_profile)
	add_child(_avatar)
	if show_ui:
		_profile_panel = ProfilePanel.new()
		_profile_panel.avatar_changed.connect(_refresh_avatar)
		# The icon belongs to the account, not only to this device: the relay carries it so other
		# players see it beside the name.
		_profile_panel.avatar_changed.connect(func() -> void:
			if is_instance_valid(Online) and Online.is_logged_in():
				Online.push_avatar_icon(ProfileStore.preset(Online.player_id)))
		_profile_panel.account_switched.connect(func(_id: String) -> void: _refresh_online_button())
		_profile_panel.logout_requested.connect(_refresh_online_button)
		_profile_panel.login_requested.connect(_open_account_login)
		add_child(_profile_panel)
	_refresh_avatar()


func _refresh_avatar() -> void:
	if _avatar == null:
		return
	var pid: String = Online.player_id if is_instance_valid(Online) and Online.is_logged_in() else ""
	_avatar.load_profile(pid)
	var lang: String = Assets.lang
	_avatar.tooltip_text = {"a": "الملف الشخصي", "s": "Perfil"}.get(lang, "Profile")


func _open_profile() -> void:
	# The same first step the phone takes (launcher_android.gd:949-950): a press on the bar closes an
	# open hub panel and then does what the press meant, in the same press.
	_close_hub_for_bar()
	if _leaving or _profile_panel == null or not is_instance_valid(_profile_panel):
		return
	_profile_panel.call("open_panel")


## The bell and the panel behind it, written here exactly as the phone launcher has it: a Control in
## the second band, a CanvasLayer built on the first press, and one signal that keeps the dot true.
## Both screens of this scene (the library and the first-run import page) go through this one call,
## because on PC this scene IS the launcher in both states - which is also why the avatar below is no
## longer hidden here.
func _setup_notification_bell() -> void:
	_bell = NotificationBell.new()
	_bell.visible = DisplayServer.get_name() != "headless"
	_bell.tooltip_text = {"a": "الإشعارات", "s": "Notificaciones"}.get(Assets.lang, "Notifications")
	_bell.pressed.connect(_open_notifications)
	add_child(_bell)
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
	_bell.tooltip_text = {"a": "الإشعارات", "s": "Notificaciones"}.get(Assets.lang, "Notifications")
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


## Whether the online section is on screen with nothing in the way. That is what "idle in the online
## lobby" means to the challenge counter: the challenge toast is drawn over the hub, and a decline made
## there is the player's own answer.
func is_online_lobby_open() -> bool:
	if _online_hub == null or not is_instance_valid(_online_hub):
		return false
	return bool(_online_hub.call("is_open"))


## The bottom edge of the top bar, measured from the controls that are actually drawn so a taller
## button moves the edge with it. The hub dims the screen from here down, which is what keeps the
## bar, the avatar and the language selector live while a hub panel is open. Same shape as the
## phone's own _bar_bottom() (launcher_android.gd:826-838); the PC simply never called it, so the
## hub backdrop kept its default top of 0 (online_hub.gd:36) and dimmed the whole bar.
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
## the same press (the phone's _close_hub_for_bar(), launcher_android.gd:840-845). Closing and acting
## are one step on purpose: a bar that only closes, or only acts, leaves the panel floating over
## whatever the press opened.
func _close_hub_for_bar() -> void:
	if _online_hub != null and is_instance_valid(_online_hub) and _online_hub.has_method("close_all"):
		if bool(_online_hub.call("is_open")):
			_online_hub.call("close_all")


## "Sign in with another account" from the profile menu lands on the same form the name chip uses.
func _open_account_login() -> void:
	if _leaving or _online_hub == null or not is_instance_valid(_online_hub):
		return
	_online_hub.call("open_login", "")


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

	# The rewarded-ad button sits right after the packs wheel, because that is what an ad pays for.
	# Only on Android: OS.get_name() is the honest test, not "is this a mobile build", and on PC the
	# button is never created visible so the dock does not reserve a row for it.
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

	# The reports panel. Its passcode is NOT the gift-code one: it is REPORTS_PASSCODE, a separate value
	# on the relay that buys a token scoped to reports and bans, so this screen cannot touch gift codes.
	_reports_button.focus_mode = Control.FOCUS_NONE
	_reports_button.visible = show_ui
	_reports_button.pressed.connect(_open_reports)
	_style_feature_button(_reports_button, Color(0.30, 0.08, 0.10, 0.96), Color(0.44, 0.14, 0.16, 0.98), GOLD)
	add_child(_reports_button)

	# Import .ydc / Export .ydc left the main menu on 2026-12-14 by his order: the deck editor inside
	# the game already imports and exports .ydc. Hidden and left out of _dock_visible below, so the
	# dock never reserves a row for them.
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

	if show_ui:
		_reward_modals = RewardModals.new()
		_reward_modals.card_unlocked.connect(func(_cid: int) -> void: _refresh_wheel_label())
		_reward_modals.closed.connect(_refresh_wheel_label)
		add_child(_reward_modals)
		_card_back_modal = CardBackModal.new()
		_card_back_modal.changed.connect(func() -> void: queue_redraw())
		add_child(_card_back_modal)
	_refresh_reward_buttons()


func _style_feature_button(btn: Button, bg: Color, bg_hover: Color, accent: Color) -> void:
	btn.add_theme_font_override("font", Assets.ui_font(700))
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = bg if state == "normal" else (bg_hover if state in ["hover", "pressed"] else bg.darkened(0.25))
		box.border_color = GOLD if state in ["hover", "pressed"] else Color(accent, 0.85)
		box.draw_center = state != "focus"
		box.set_border_width_all(2)
		box.set_corner_radius_all(8)
		box.anti_aliasing = true
		box.shadow_color = Color(0, 0, 0, 0.36)
		box.shadow_size = 3
		box.content_margin_left = 8
		box.content_margin_right = 8
		box.content_margin_top = 5
		box.content_margin_bottom = 5
		btn.add_theme_stylebox_override(state, box)


func _open_startup_login() -> void:
	if _leaving or _online_hub == null or not is_instance_valid(_online_hub):
		return
	if is_instance_valid(Online) and not Online.is_logged_in() and not Online.startup_prompt_dismissed:
		_online_hub.call("set_backdrop_top", _bar_bottom())
		_online_hub.call("open_login", "")


func _open_online_account() -> void:
	if _leaving or _online_hub == null or not is_instance_valid(_online_hub):
		return
	_online_hub.call("set_backdrop_top", _bar_bottom())
	if is_instance_valid(Online) and Online.is_logged_in():
		_online_hub.call("open_hub", "profile")
	else:
		_online_hub.call("open_login", "")


func _open_online_mode() -> void:
	if _leaving or _online_hub == null or not is_instance_valid(_online_hub):
		return
	_online_hub.call("set_backdrop_top", _bar_bottom())
	if is_instance_valid(Online) and Online.is_logged_in():
		_online_hub.call("open_game_picker")
	else:
		_online_hub.call("open_login", "pick_game")


func _open_card_code() -> void:
	if _leaving or _reward_modals == null or not is_instance_valid(_reward_modals):
		return
	_reward_modals.call("open_card_code")


func _open_lucky_wheel() -> void:
	if _leaving or _reward_modals == null or not is_instance_valid(_reward_modals):
		return
	_reward_modals.call("open_lucky_wheel")


## Opens the rewarded-ad offer. The offer grants nothing itself: a paid-out ad lands in
## autoload/rewarded_ads.gd, which hands it to core/rewarded_ad_reward.gd (one extra spin).
func _open_rewarded_ad() -> void:
	if _leaving:
		return
	if _ads_offer == null or not is_instance_valid(_ads_offer):
		_ads_offer = RewardedAdOffer.new()
		_ads_offer.wheel_requested.connect(_open_special_wheel)
		add_child(_ads_offer)
	_ads_offer.call("open")


func _open_special_wheel() -> void:
	if _leaving or _reward_modals == null or not is_instance_valid(_reward_modals):
		return
	_reward_modals.call("open_special_wheel")


func _open_gift_admin() -> void:
	if _leaving or _reward_modals == null or not is_instance_valid(_reward_modals):
		return
	_reward_modals.call("open_gift_admin")


## The moderation screen. Built on first use so the launcher's layout never carries a node it may
## never open, and so the panel's own widgets are not built in a headless run.
func _open_reports() -> void:
	if _leaving:
		return
	if _reports_panel == null or not is_instance_valid(_reports_panel):
		_reports_panel = ReportsPanel.new()
		add_child(_reports_panel)
	_reports_panel.call("open_panel")


func _open_card_back() -> void:
	if _leaving or _card_back_modal == null or not is_instance_valid(_card_back_modal):
		return
	_card_back_modal.call("open_modal")


func _availability_label() -> String:
	if Assets.lang == "a":
		return "هتلعب أونلاين: نعم" if Online.play_online_this_session else "هتلعب أونلاين: لا"
	if Assets.lang == "s":
		return "¿Juegas online?: Sí" if Online.play_online_this_session else "¿Juegas online?: No"
	if Assets.lang == "g":
		return "Online spielen: Ja" if Online.play_online_this_session else "Online spielen: Nein"
	if Assets.lang == "j":
		return "オンラインでプレイ: はい" if Online.play_online_this_session else "オンラインでプレイ: いいえ"
	return "Play online: Yes" if Online.play_online_this_session else "Play online: No"


## Same look as the phone's toggle: a filled green box when he said yes, a filled red one when he
## said no, white bold word on it. It replaces the green/red TEXT this button used to wear - the
## owner asked for the phone's change on the PC as well (2026-12-14).
func _style_availability(on: bool) -> void:
	var fill := Color(0.06, 0.56, 0.36) if on else Color(0.52, 0.10, 0.13)
	var hover := Color(0.10, 0.68, 0.44) if on else Color(0.64, 0.14, 0.17)
	var down := Color(0.04, 0.40, 0.26) if on else Color(0.40, 0.07, 0.10)
	for state: String in ["normal", "hover", "pressed"]:
		var box := StyleBoxFlat.new()
		box.bg_color = fill if state == "normal" else (hover if state == "hover" else down)
		box.border_color = Color(0.85, 0.72, 0.38)
		box.set_border_width_all(2)
		box.set_corner_radius_all(8)
		box.content_margin_left = 10
		box.content_margin_right = 10
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		_online_availability_button.add_theme_stylebox_override(state, box)
	for ink: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		_online_availability_button.add_theme_color_override(ink, Color.WHITE)


func _toggle_online_availability() -> void:
	Online.set_online_available(not Online.play_online_this_session)
	_refresh_online_button()


func _refresh_online_button() -> void:
	_refresh_avatar()
	if is_instance_valid(_online_availability_button):
		_online_availability_button.text = _availability_label()
		var available: bool = Online.play_online_this_session
		_style_availability(available)
		if is_instance_valid(_online_state_dot):
			var dot_style_now := StyleBoxFlat.new()
			dot_style_now.bg_color = Color(0.45, 1.0, 0.60) if available else Color(1.0, 0.34, 0.34)
			dot_style_now.border_color = Color(0.03, 0.04, 0.09)
			dot_style_now.set_border_width_all(2)
			dot_style_now.set_corner_radius_all(7)
			_online_state_dot.add_theme_stylebox_override("panel", dot_style_now)
		if is_inside_tree() and _screen != Vector2.ZERO:
			_layout()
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
		# reset_size() encogia el boton a su minimo (24 px) y lo dejaba vacio: se recoloca.
		if is_inside_tree() and _screen != Vector2.ZERO:
			_layout()
	if is_instance_valid(_online_mode_button):
		if Assets.lang == "a":
			_online_mode_button.text = "أونلاين"
		elif Assets.lang == "s":
			_online_mode_button.text = "ONLINE"
		else:
			_online_mode_button.text = "ONLINE"
		_online_mode_button.reset_size()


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
	if is_instance_valid(_reports_button):
		if Assets.lang == "a":
			_reports_button.text = "البلاغات"
		elif Assets.lang == "s":
			_reports_button.text = "Reportes"
		else:
			_reports_button.text = "Reports"
		_reports_button.reset_size()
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


func has_online_modal() -> bool:
	var hub_open := _online_hub != null and is_instance_valid(_online_hub) and bool(_online_hub.call("is_open"))
	var mod_open := _reward_modals != null and is_instance_valid(_reward_modals) and bool(_reward_modals.call("is_open"))
	var back_open := _card_back_modal != null and is_instance_valid(_card_back_modal) and bool(_card_back_modal.call("is_open"))
	return hub_open or mod_open or back_open


func close_online_modal_if_open() -> bool:
	var closed_any := false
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


func _setup_resume_button() -> void:
	_resume_button.focus_mode = Control.FOCUS_NONE
	_resume_button.add_theme_font_override("font", Assets.ui_font(700))
	_resume_button.add_theme_font_size_override("font_size", 14)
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
	# The save alone decides. import_mode used to hide it as well, and on PC this scene IS the launcher
	# in both states - content_setup.gd sets import_mode = true for the whole life of the screen
	# (content_setup.gd:89) - so no PC build ever drew the button and a player with an unfinished
	# offline duel had no way back in from the launcher. The phone never gated it
	# (launcher_android.gd:572-576). With no data pack summary() is empty anyway, so the import page
	# still draws no button.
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
	_resume_button.visible = true


func _resume_duel() -> void:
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
	if _music.playing:
		tween.tween_property(_music, "volume_db", SILENT_DB, EXIT_FADE)
	tween.tween_property(black, "modulate:a", 1.0, EXIT_FADE)
	tween.chain().tween_callback(Game.resume_saved_duel.bind(cover))


func _heading() -> String:
	return "Yu-Gi-Oh!"


## Recoloca los logos y los controles al cambiar el tamano visible.
func _layout() -> void:
	_screen = get_viewport_rect().size
	_origin = ((_screen - DESIGN) / 2.0).floor()
	# El avatar abre la barra superior; el resto de la barra se corre a su derecha.
	if _avatar != null:
		# NOT gated on import_mode any more. On PC this scene is the launcher in BOTH states -
		# content_setup.gd sets import_mode = true for the whole life of the screen, so the avatar
		# was drawn on no PC build at all, which is the missing profile icon he reported on
		# 2026-12-18. The phone never gated it, and the profile is not a feature of an installed
		# game: signing in is how the avatar, the online chip and the friends list get a name.
		_avatar.visible = DisplayServer.get_name() != "headless"
		_avatar.size = Vector2(AVATAR_SIZE, AVATAR_SIZE)
		_avatar.position = Vector2(AVATAR_X, 12)
	if _bell != null:
		# Same band as the check-updates pill, opposite end: the only row this screen leaves empty
		# at the left, and the row the phone puts both in.
		_bell.visible = DisplayServer.get_name() != "headless"
		_bell.size = BELL_SIZE
		_bell.position = Vector2(BELL_X, BELL_TOP)
	if _bell_label != null:
		_bell_label.visible = _bell != null and _bell.visible
		_bell_label.position = Vector2(BELL_X - BELL_LABEL_PAD, BELL_TOP + BELL_SIZE.y + BELL_LABEL_GAP)
		_bell_label.size = Vector2(BELL_SIZE.x + BELL_LABEL_PAD * 2.0, BELL_LABEL_FONT + 6.0)
	_bar_shift = AVATAR_SHIFT if (AVATAR_SHIFTS_BAR and _avatar != null and _avatar.visible) else 0.0
	var x := _screen.x / 2.0 - (SLOT.x + SLOT_GAP)
	for logo in _logos:
		logo.position = Vector2(x, _origin.y + logo_y)
		x += SLOT.x + SLOT_GAP
	if not _logos.is_empty() and _halo != null:
		_halo.position = _logos[_selected_index].position
	# Top Command Bar (y = 0..56) with guaranteed non-overlapping spacing
	# El selector se coloca desde su ancho real: medía 153 px en una caja de 128, se salía
	# 11 px del borde derecho y la etiqueta en ingles quedaba fuera de pantalla (caja vacia).
	var lang_w: float = clampf(_language.get_combined_minimum_size().x, 128.0, 210.0)
	_language.clip_text = false
	_language.size = Vector2(lang_w, 32)
	_language.position = Vector2(_screen.x - lang_w - 12.0, 12)
	var right_limit := _language.position.x - 10.0
	if _resume_button.visible:
		var resume_w := clampf(_resume_button.get_combined_minimum_size().x + 8.0, 150.0, 204.0)
		_resume_button.size = Vector2(resume_w, 32)
		_resume_button.position = Vector2(right_limit - resume_w, 12)
		right_limit = _resume_button.position.x - 10.0
	var left_x := 142.0 + _bar_shift
	if _setup_button.visible:
		var setup_w: float = clampf(_setup_button.get_combined_minimum_size().x, 96.0, 134.0)
		_setup_button.size = Vector2(setup_w, 32)
		_setup_button.position = Vector2(left_x, 12)
		left_x += setup_w + 10.0
	var max_online_w: float = maxf(120.0, right_limit - left_x)
	# El ancho del boton sale del texto medido: con clip_text la caja se encogia a 24 px
	# y quedaba como un hueco vacio al lado de "ISO / ...".
	var online_text_w := _text_width(_online_button.text, _online_button.get_theme_font_size("font_size"))
	var availability_w: float = clampf(_text_width(_online_availability_button.text, _online_availability_button.get_theme_font_size("font_size")) + 22.0, 120.0, 180.0)
	var online_w: float = clampf(online_text_w + 22.0, 120.0, minf(224.0, maxf(120.0, max_online_w - availability_w - 8.0)))
	_online_button.clip_text = false
	_online_button.size = Vector2(online_w, 32)
	_online_button.position = Vector2(left_x, 12)
	# The toggle follows the chip's REAL right edge (his call, 2026-12-14: it may move with the name),
	# 8 px after it, which is this bar's own spacing. Measuring the real edge matters here: the chip's
	# minimum width can exceed the width computed above by a few px, and a toggle placed from the
	# computed number then touched the chip's border instead of clearing it.
	var chip_end: float = _online_button.position.x + _online_button.size.x
	_online_availability_button.clip_text = false
	_online_availability_button.size = Vector2(availability_w, 32)
	_online_availability_button.position = Vector2(chip_end + 8.0, 12)
	if _online_availability_button.position.x + availability_w > right_limit:
		# Clamped before the language selector, never under it.
		availability_w = maxf(right_limit - _online_availability_button.position.x, 96.0)
		_online_availability_button.size = Vector2(availability_w, 32)

	if not import_mode:
		_layout_lower_stack(_origin.y + logo_y + 106.0)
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


## Escalones de la pila inferior, del mas holgado al mas apretado. Se usa el primero en el que la
## pila entera cabe por encima del pie. Cada control toma su sitio del alto REAL de la fila que
## tiene encima mas la separacion: ninguna posicion sale de una constante que haya que cuadrar a
## mano con el alto de otro control (antes el heroe iba en screen.y - 104 y el pie en screen.y - 82,
## y en cuanto la pantalla bajaba de 600 el boton tapaba la version y el canal de Telegram).
## Los escalones y las cuentas de la pila viven en lower_stack.gd, que comparten esta pantalla y
## la del telefono: aqui solo queda medir textos y anchos, que es lo unico distinto entre las dos.


## Botones del dock que se ven ahora mismo, en el orden en que se colocan.
func _dock_visible() -> Array[Button]:
	var out: Array[Button] = []
	for btn: Button in [_wheel_button, _special_wheel_button, _ads_button, _code_button, _card_back_button, _admin_code_button, _reports_button, _card_test_button]:
		if btn.visible:
			out.append(btn)
	return out


## Reparte los botones en `count` filas lo mas parejas posible.
func _dock_rows(btns: Array[Button], count: int) -> Array[Array]:
	var rows: Array[Array] = []
	for r: Array in LowerStack.splits(btns.size(), count):
		rows.append(btns.slice(int(r[0]), int(r[1])))
	return rows


## Filas del dock: las de siempre (dos cuando hay mas de cuatro botones) y mas solo si a lo ancho
## no caben. Con 360 px de ancho el ancho util son 336 y antes el dock se dibujaba a 560 fijos, o
## sea 100 px fuera de la pantalla por cada lado.
func _dock_plan(btns: Array[Button], max_total: float) -> Array[Array]:
	var smallest: int = DOCK_FONT_SIZES[DOCK_FONT_SIZES.size() - 1]
	var base: int = 2 if btns.size() > 4 else 1
	for count in range(base, 5):
		if count > btns.size():
			break
		var rows := _dock_rows(btns, count)
		var widest := 0.0
		for row_btns: Array in rows:
			var row_w := 12.0 * float(row_btns.size() - 1)
			for btn: Button in row_btns:
				row_w += maxf(_text_width(btn.text, smallest) + DOCK_PAD_MIN * 2.0, DOCK_MIN_W)
			widest = maxf(widest, row_w)
		if widest <= max_total:
			return rows
	return _dock_rows(btns, mini(4, maxi(1, btns.size())))


## Alto real del bloque del dock: las filas por su alto mas la separacion entre ellas.
func _dock_block_height(rows: Array[Array], row_h: float, row_gap: float) -> float:
	return LowerStack.block_height(rows.size(), row_h, row_gap)


## Coloca las filas del dock desde `top_y` hacia abajo, con los anchos medidos del texto.
func _layout_dock_at(rows: Array[Array], top_y: float, row_h: float, row_gap: float) -> void:
	if rows.is_empty():
		return
	var gap := 12.0
	var max_total: float = clampf(_screen.x - 24.0, 200.0, 820.0)
	var dock_font := _dock_font_size(rows, max_total, gap)
	var y_cursor := top_y
	for row_btns: Array in rows:
		var widths: Array[float] = []
		var sum_w := 0.0
		for btn: Button in row_btns:
			var text_w := _text_width(btn.text, dock_font)
			var bw := maxf(text_w + DOCK_PAD * 2.0, DOCK_MIN_W)
			widths.append(bw)
			sum_w += bw
		var avail_buttons := max_total - gap * float(row_btns.size() - 1)
		if sum_w > avail_buttons and sum_w > 0.0:
			# Se aprieta el relleno, nunca el texto: cada caja conserva su etiqueta entera.
			var text_total := 0.0
			for btn: Button in row_btns:
				text_total += _text_width(btn.text, dock_font)
			var pad := clampf((avail_buttons - text_total) / float(row_btns.size() * 2), DOCK_PAD_MIN, DOCK_PAD)
			sum_w = 0.0
			for i in widths.size():
				widths[i] = _text_width(row_btns[i].text, dock_font) + pad * 2.0
				sum_w += widths[i]
		var total_w := sum_w + gap * float(row_btns.size() - 1)
		var bx := (_screen.x - total_w) * 0.5
		for i in row_btns.size():
			var btn: Button = row_btns[i]
			btn.clip_text = false
			btn.add_theme_font_size_override("font_size", dock_font)
			btn.size = Vector2(widths[i], row_h)
			btn.position = Vector2(bx, y_cursor)
			bx += widths[i] + gap
		y_cursor += row_h + row_gap


## El heroe ONLINE: el alto lo fija la pila y el ancho sale del texto medido.
func _layout_online_hero_at(top_y: float, h: float) -> void:
	if not _online_mode_button.visible:
		return
	var max_w: float = clampf(_screen.x - 60.0, 240.0, 340.0)
	# Con el dock de primera ejecucion el boton de actualizaciones sube a esta banda: el heroe se
	# queda a su izquierda en vez de pasarle por debajo.
	if _controls != null and _controls.is_inside_tree() and _controls.dock_reserve_top > 0.0:
		max_w = clampf(_controls._check_rect().position.x - 8.0 - _screen.x * 0.5, 240.0, max_w)
	var w: float = max_w
	_online_mode_button.clip_text = false
	_online_mode_button.size = Vector2(w, h)
	_online_mode_button.position = Vector2((_screen.x - w) * 0.5, top_y)


## Compatibilidad: el heroe justo debajo de `below_y` con su alto de siempre.
func _layout_online_hero(below_y: float) -> void:
	_layout_online_hero_at(below_y, maxf(_online_mode_button.size.y, 1.0))


## Compatibilidad: la pantalla de importacion (content_setup.gd) y la de Android siguen pidiendo el
## dock por su borde superior. Se coloca la pila entera en la misma pasada, no solo el dock.
func _layout_feature_dock(dock_y: float) -> void:
	_layout_lower_stack(dock_y)


## Alto que necesita la pila con ese plan de filas y ese escalon.
func _stack_need(rows: Array[Array], step: Dictionary, hero_on: bool, hero_min: float) -> float:
	return LowerStack.need(rows.size(), step, hero_on, hero_min)


## Alto real de una fila extra. Se usa el tamano que ya tiene si lo tiene: en una etiqueta con
## ajuste de linea, el minimo combinado medido con ancho 0 es un alto de muchas lineas, y eso metia
## una fila de estado de 360 px en una pila de 3 filas.
func _row_height(c: Control) -> float:
	return LowerStack.row_height(c)


## Filas que una pantalla derivada mete en la MISMA pila, en el orden en que se apilan (de la
## banda del pie hacia arriba). content_setup devuelve aqui la fila del archivo de datos. La pasada
## las mide como cualquier otra fila: ninguna se coloca a mano en la pantalla que la declara.
func _extra_stack_rows() -> Array[Control]:
	return []


## La pila de abajo en UNA pasada: filas del dock, heroe ONLINE y pie. Cada fila arranca donde
## acaba la anterior por su alto real mas la separacion, y la pila no puede meterse en la banda del
## pie: si no cabe se aprieta por escalones (LOWER_STEPS), y si ni el mas apretado cabe sube entera
## hasta el borde de arriba. `top_limit` es donde acaba el contenido de arriba (logos y subtitulo).
func _layout_lower_stack(top_limit: float) -> void:
	var btns := _dock_visible()
	var max_total: float = clampf(_screen.x - 24.0, 200.0, 820.0)
	var rows := _dock_plan(btns, max_total)
	var footer_band := 50.0
	if _release_footer != null and _release_footer.has_method("band_height"):
		footer_band = float(_release_footer.band_height(float(_screen.x)))
	var foot_top: float = _screen.y - float(_release_footer.bottom_offset) - footer_band
	var extras := _extra_stack_rows()
	var extra_gap := 8.0
	var extra_h := 0.0
	for c: Control in extras:
		extra_h += _row_height(c) + extra_gap
	var hero_on: bool = _online_mode_button.visible
	# El boton no baja de su propio minimo (fuente 24 + relleno + borde): pedirle 32 px no lo
	# encoge, y la pila saldria mas alta de lo calculado. Se mide y se usa el real.
	var hero_min: float = 0.0
	if hero_on:
		hero_min = maxf(50.0, _online_mode_button.get_combined_minimum_size().y)
	# Planes del dock: el de siempre y, si no cabe, una sola fila (solo cuando a lo ancho entra).
	var plans: Array[Array] = [rows]
	if rows.size() > 1:
		var one := _dock_rows(btns, 1)
		var widest := 0.0
		for row_btns: Array in one:
			var row_w := 0.0
			for btn: Button in row_btns:
				row_w += _text_width(btn.text, DOCK_FONT_SIZES[DOCK_FONT_SIZES.size() - 1]) + DOCK_PAD_MIN * 2.0
			widest = maxf(widest, row_w + 12.0 * float(row_btns.size() - 1))
		if widest <= max_total:
			plans.append(one)
	var pick: Dictionary = LowerStack.STEPS[LowerStack.STEPS.size() - 1]
	var picked_rows: Array[Array] = rows
	for plan: Array in plans:
		for step: Dictionary in LowerStack.STEPS:
			var need: float = _dock_block_height(plan, float(step["row"]), float(step["row_gap"])) + float(step["gap"])
			if hero_on:
				need += maxf(float(step["hero"]), hero_min) + float(step["gap"])
			if top_limit + need + extra_h <= foot_top:
				pick = step
				picked_rows = plan
				break
		if top_limit + _stack_need(picked_rows, pick, hero_on, hero_min) + extra_h <= foot_top:
			break
	rows = picked_rows
	var gap: float = float(pick["gap"])
	var hero_h: float = maxf(float(pick["hero"]), hero_min) if hero_on else 0.0
	var row_h: float = float(pick["row"])
	var row_gap: float = float(pick["row_gap"])
	var dock_h: float = _dock_block_height(rows, row_h, row_gap)
	var total: float = dock_h
	if hero_on:
		total += gap + hero_h + gap
	total += extra_h
	var stack_top: float = minf(top_limit, foot_top - total)
	stack_top = maxf(stack_top, 0.0)
	_layout_dock_at(rows, stack_top, row_h, row_gap)
	if hero_on:
		_layout_online_hero_at(stack_top + dock_h + gap, hero_h)
	# Las filas extra se apilan JUSTO DEBAJO del heroe, en el orden declarado, y el hueco que sobre
	# queda cae entre la ultima y la banda del pie. Anclarlas al pie las hacia bajar al crecer la
	# pantalla: a 800x800 la fila del archivo de datos quedaba 125 px por debajo del heroe.
	var y := stack_top + dock_h
	if hero_on:
		y += gap + hero_h + gap
	for c: Control in extras:
		var h := _row_height(c)
		c.size = Vector2(c.size.x, h)
		c.position = Vector2(c.position.x, y)
		y += h + extra_gap
	lower_dock_top = stack_top


## Ancho real de una etiqueta con la fuente de los botones del dock.
func _text_width(text: String, font_size: int) -> float:
	return _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## El tamano de letra mas grande con el que las filas del dock caben sin recortar nada.
func _dock_font_size(rows: Array[Array], max_total: float, gap: float) -> int:
	for size: int in DOCK_FONT_SIZES:
		var widest := 0.0
		for row_btns: Array in rows:
			var row_w := gap * float(row_btns.size() - 1)
			for btn: Button in row_btns:
				row_w += _text_width(btn.text, size) + DOCK_PAD * 2.0
			widest = maxf(widest, row_w)
		if widest <= max_total:
			return size
	return DOCK_FONT_SIZES[DOCK_FONT_SIZES.size() - 1]


func _start_music() -> void:
	if _leaving or MUSIC == null:
		return
	_looped = _started
	_started = true
	_music.volume_db = SILENT_DB if _looped else _volume_db(1.0)
	_music.play()


## Nivel del fundido (0..1) por el volumen y el silencio elegidos en los botones.
func _volume_db(fade: float) -> float:
	# Solo el fundido: el volumen del deslizador lo aplica el bus Duel Music (Launcher Music
	# cuelga de el). Multiplicarlo aqui tambien lo aplicaba dos veces (50% = -24 dB, no -12 dB).
	var linear: float = fade
	return maxf(linear_to_db(maxf(linear, 0.00001)), SILENT_DB) + MUSIC_DB


## Volumen segun la posicion en la vuelta: sube al empezar y baja antes del final. Se
## interpola en lineal (no en dB) para que el fundido se oiga uniforme.
func _update_music() -> void:
	if _leaving or not _music.playing:
		return
	var pos := _music.get_playback_position()
	var length := MUSIC.get_length()
	# La primera vuelta entra de golpe al abrir el launcher; las siguientes, con fundido.
	var fade_in := LOOP_FADE if _looped else 0.0
	var level := clampf((length - pos) / LOOP_FADE, 0.0, 1.0)
	if fade_in > 0.0:
		level = minf(level, pos / fade_in)
	_music.volume_db = _volume_db(level)


func _update_music_mute() -> void:
	Audio.set_launcher_music_muted(_controls.level() == 0.0)


func _choose(index: int) -> void:
	if not Paths.has_game(Game.GAMES[index]):
		Game.open_launcher()
		return
	if _leaving:
		return
	Game.set_meta("last_duelist_index", index)
	_leaving = true
	var cover := CanvasLayer.new()
	cover.layer = 100
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.modulate.a = 0.0
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(black)
	# Sobrevive al launcher: el cambio de formato ocurre completamente bajo negro.
	get_tree().root.add_child(cover)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(_music, "volume_db", SILENT_DB, EXIT_FADE)
	tween.tween_property(black, "modulate:a", 1.0, EXIT_FADE)
	tween.chain().tween_callback(Game.open_title.bind(Game.GAMES[index], "", cover))


## Sliced prewarm of the Arabic dialog table: the launcher is the one screen where the cost is
## invisible, and doing it here keeps the 245 ms off the frame that opens a duel.
var _dlg_prewarm_started := false


func _process(delta: float) -> void:
	_time += delta
	if not _dlg_prewarm_started:
		_dlg_prewarm_started = true
		Assets.dialog_prewarm_start()
	elif not Assets.dialog_prewarm_step():
		pass
	_wheel_tick_accum += delta
	if _wheel_tick_accum >= 0.5:
		_wheel_tick_accum = 0.0
		_refresh_wheel_label()
	_update_music()
	var k := 1.0 - exp(-delta * 12.0)
	for i in _logos.size():
		_emphasis[i] = lerpf(_emphasis[i], 1.0 if i == _selected_index else 0.0, k)
	_halo.position = _halo.position.lerp(_logos[_selected_index].position, k)
	_apply()
	queue_redraw()


func _apply() -> void:
	var pulse := 1.0 + 0.03 * sin(_time * 3.0)
	for i in _logos.size():
		var e := _emphasis[i]
		var s := lerpf(IDLE_SCALE, SELECTED_SCALE * pulse, e)
		_logos[i].scale = Vector2.ONE * _fit[i] * s
		_logos[i].modulate = DIM.lerp(Color.WHITE, e)
		if _logos[i].material != null:
			_logos[i].material.set_shader_parameter("emphasis", e)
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
	# Luz tenue detras de la fila de logos para que no floten sobre un fondo plano.
	var glow_size := Vector2(maxf(_screen.x * 1.1, 900.0), 540.0)
	draw_texture_rect(_classic_glow if is_classic else _glow, Rect2(Vector2(_screen.x / 2.0, _origin.y + logo_y) - glow_size / 2.0, glow_size), false)
	if not is_classic:
		_draw_top_bar()
	_draw_title()
	if not is_classic:
		_draw_edition_pedestals()
	for i in _logos.size():
		if _logos[i].texture == null:
			_draw_game_card(i)
	if not import_mode:
		var sub := _standalone_subtitle()
		var sw := _font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(_font, Vector2((_screen.x - sw) * 0.5, _origin.y + heading_y + 40.0),
				sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(GOLD_LIGHT, 0.90) if is_classic else CYAN_SOFT)
	var voice_language := Assets.voice_language(Game.GAMES[_selected_index])
	if voice_language != "" and not import_mode:
		var voices_prefix := "الأصوات: " if Assets.lang == "a" else ("Voices: " if Assets.lang == "e" else "Voces: ")
		var vtext = voices_prefix + str(Assets.LANGUAGES.get(voice_language, voice_language))
		var vw := _font.get_string_size(vtext, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		# Encima del dock: en 478 caia sobre el boton ONLINE.
		draw_string(_font, Vector2((_screen.x - vw) * 0.5, _origin.y + logo_y + 96.0),
				vtext, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(GOLD_LIGHT, 0.88))


func _standalone_subtitle() -> String:
	if Assets.lang == "a":
		return "اختر نسختك أو ادخل إلى الوضع الأونلاين"
	if Assets.lang == "s":
		return "Elige tu juego o entra al modo online"
	return "Choose your edition or enter Online Mode"


func _draw_top_bar() -> void:
	var bar_h := 56.0
	draw_rect(Rect2(0.0, 0.0, _screen.x, bar_h), Color(0.02, 0.024, 0.065, 0.94))
	draw_line(Vector2(0.0, bar_h), Vector2(_screen.x, bar_h), Color(CYAN, 0.45), 1.5, true)
	draw_line(Vector2(0.0, bar_h + 1.5), Vector2(_screen.x, bar_h + 1.5), Color(GOLD, 0.20), 1.0, true)
	# Mini Millennium crest + Yu-Gi-Oh! brand badge on left, shifted right when the avatar sits
	# at the bar's left end (AVATAR_SHIFTS_BAR).
	var cx := 30.0 + _bar_shift
	var cy := bar_h * 0.5
	var r := 11.0
	if AVATAR_SHIFTS_BAR:
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx - r, cy - r * 0.65), Vector2(cx + r, cy - r * 0.65), Vector2(cx, cy + r * 0.95)
		]), Color(GOLD, 0.25))
		draw_polyline(PackedVector2Array([
			Vector2(cx - r, cy - r * 0.65), Vector2(cx + r, cy - r * 0.65), Vector2(cx, cy + r * 0.95), Vector2(cx - r, cy - r * 0.65)
		]), GOLD, 1.8, true)
		draw_circle(Vector2(cx, cy - 1.5), 3.2, CYAN)
	draw_string(_font, Vector2(48.0 + _bar_shift, cy + 5.5), "Yu-Gi-Oh!", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)


func _draw_edition_pedestals() -> void:
	var labels: Array[String] = ["YUGI", "KAIBA", "JOEY"]
	for i in _logos.size():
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
		# Top luminous accent bar
		var top_bar := Rect2(box_rect.position + Vector2(18.0, 2.0), Vector2(box_rect.size.x - 36.0, 2.5))
		draw_rect(top_bar, Color(accent, 0.35 + 0.60 * e))
		if _logos[i].texture != null:
			var tag: String = labels[i]
			var tw := _font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			draw_string(_font, Vector2(box_rect.get_center().x - tw * 0.5, box_rect.end.y - 6.0),
					tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, GOLD_LIGHT if e > 0.5 else Color(CYAN_SOFT, 0.65))


func _draw_game_card(index: int) -> void:
	var rect := Rect2(_logos[index].position - SLOT / 2.0, SLOT)
	var color: Color = EDITION_ACCENTS[index]
	for outline: PackedVector2Array in _logo_contours(index):
		draw_colored_polygon(outline, color.darkened(0.84))
		var closed := outline.duplicate()
		closed.append(outline[0])
		draw_polyline(closed, GOLD if index == _selected_index else Color(CYAN_SOFT, 0.55), 1.6, true)
	var title: String = ["YUGI", "KAIBA", "JOEY"][index]
	var subtitle: String = ["THE DESTINY", "THE REVENGE", "THE PASSION"][index]
	var reveal := _card_revealed(index)
	var lines := [[title, 27, -27]] if reveal else [[title, 34, -5], [subtitle, 14, 22]]
	for pair in lines:
		var width := _font.get_string_size(pair[0], HORIZONTAL_ALIGNMENT_LEFT, -1, pair[1]).x
		draw_string(_font, Vector2(rect.get_center().x - width / 2, rect.get_center().y + pair[2]), pair[0], HORIZONTAL_ALIGNMENT_LEFT, -1, pair[1], GOLD_LIGHT)


func _logo_contours(index: int) -> Array[PackedVector2Array]:
	var shape: Dictionary = LogoContours.DATA[Game.GAMES[index]]
	var dimensions: Vector2 = shape["size"]
	var fit := minf(SLOT.x / dimensions.x, SLOT.y / dimensions.y)
	var pulse := 1.0 + 0.03 * sin(_time * 3.0)
	fit *= lerpf(IDLE_SCALE, SELECTED_SCALE * pulse, _emphasis[index])
	var contours: Array[PackedVector2Array] = []
	for points: Array in shape["loops"]:
		var outline := PackedVector2Array()
		for point: Vector2 in points:
			outline.append(_logos[index].position + (point - dimensions / 2.0) * fit)
		contours.append(outline)
	return contours


func _import_center(index: int) -> Vector2:
	var largest := 0.0
	var center := _logos[index].position
	for contour: PackedVector2Array in _logo_contours(index):
		var cross_sum := 0.0
		var weighted := Vector2.ZERO
		for i in contour.size():
			var a := contour[i] - _logos[index].position
			var b := contour[(i + 1) % contour.size()] - _logos[index].position
			var cross := a.cross(b)
			cross_sum += cross
			weighted += (a + b) * cross
		if absf(cross_sum) > largest:
			largest = absf(cross_sum)
			center = _logos[index].position + weighted / (3.0 * cross_sum)
	return center


func _card_revealed(_index: int) -> bool:
	return false


## Titulo dorado con contorno, sombra, brillo que recorre las letras y filete decorativo.
func _draw_title() -> void:
	var title := _heading()
	var natural_width := _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, TITLE_SIZE).x
	var title_size := mini(TITLE_SIZE, int(700.0 * TITLE_SIZE / maxf(natural_width, 1.0)))
	var width := _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
	var x := (_screen.x - width) / 2.0
	var title_y := _origin.y + heading_y
	var base := Vector2(x, title_y)
	var is_classic := LauncherSettings.bg_style == "classic"
	draw_string_outline(_font, base + Vector2(4, 5), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size,
			10, Color(0, 0, 0, 0.65))
	draw_string_outline(_font, base, title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, 10, OUTLINE)
	draw_string_outline(_font, base, title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, 4, Color(GOLD if is_classic else CYAN, 0.35))
	var shine := fmod(_time * 0.6, 1.6) - 0.3
	var has_rtl := false
	for ch in title:
		if ch.unicode_at(0) >= 0x0590:
			has_rtl = true
			break
	if has_rtl:
		var glow := clampf(1.0 - absf(0.5 - shine) * 3.0, 0.0, 1.0)
		draw_string(_font, Vector2(x, title_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size,
				GOLD.lerp(GOLD_LIGHT, glow))
	else:
		var cx := x
		for ch in title:
			var w := _font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x
			var t := (cx + w / 2.0 - x) / maxf(width, 1.0)
			var glow := clampf(1.0 - absf(t - shine) * 5.0, 0.0, 1.0)
			var ch_col := GOLD.lerp(GOLD_LIGHT, glow) if is_classic else GOLD.lerp(CYAN_SOFT, glow * 0.65).lerp(GOLD_LIGHT, glow * 0.35)
			draw_string(_font, Vector2(cx, title_y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, ch_col)
			cx += w
	# Filete: dos lineas que se desvanecen hacia fuera y un rombo en el centro.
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


func _unhandled_input(event: InputEvent) -> void:
	if Game.has_active_root_dialog():
		return
	if event.is_action_pressed("ui_left"):
		_move(-1)
	elif event.is_action_pressed("ui_right"):
		_move(1)
	elif event.is_action_pressed("ui_accept"):
		_choose(_selected_index)
	elif event is InputEventMouseMotion:
		var hit := _hit(event.position)
		if hit != -1:
			_selected_index = hit
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit := _hit(event.position)
		if hit != -1:
			_choose(hit)


func _move(step: int) -> void:
	_selected_index = wrapi(_selected_index + step, 0, _logos.size())


## Cada juego responde en toda su ranura, no solo sobre los pixeles del logo.
func _hit(screen_pos: Vector2) -> int:
	var local := get_global_transform_with_canvas().affine_inverse() * screen_pos
	for i in _logos.size():
		for contour: PackedVector2Array in _logo_contours(i):
			if Geometry2D.is_point_in_polygon(local, contour):
				return i
	return -1


## Degradado radial con caida suave hasta cero (varias paradas) para evitar bandas visibles al escalar.
static func _radial(color: Color, alpha: float, size: Vector2i) -> GradientTexture2D:
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in 9:
		var t := i / 8.0
		offsets.append(t)
		colors.append(Color(color, alpha * pow(1.0 - t, 1.6)))
	gradient.offsets = offsets
	gradient.colors = colors
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = size.x
	tex.height = size.y
	return tex
