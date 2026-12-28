extends CanvasLayer
## Manejo exclusivo de movil: menu de opciones al primer toque, sin pulsacion larga ni arrastre en duelos.
var _menu := Panel.new()
var _left := Button.new()
var _right := Button.new()
var _target := Vector2.ZERO
var _finger := -1
var _previous_emulation := true
var _pressed_button := MOUSE_BUTTON_NONE
## A duel drag is in flight: the finger left the tap slop on his own card and a press is held for it.
var _duel_drag := false
var _dispatching := false
var _start := Vector2.ZERO
var _generation := 0
var _pile_request := 0
var _action_label := Label.new()
var _actions: Array[int] = []
var _choices: Array[Button] = []
var _right_available := false
var _preparing := false
var _executing_card_action := false
var _card_prepared := false
var _pending_release := false
var _tribute_hint := Label.new()
var _cancel_btn := Button.new()
var _cancel_finger := -1
var _surrender_finger := -1
var _online_finger := -1
var _menu_cancel := Button.new()
var _deck_touch := false
var _drag_starting := false
var _pending_drop := false
var _touch_active := false
var _selected_card := ""
var _touch_card := ""
var _scroll_axis := ""
var _scroll_kind := ""
var _scroll_node: Node
var _scrolling := false
var _scroll_last := Vector2.ZERO
var _scroll_amount := 0.0
var _scroll_value_f := 0.0
var _scroll_armed := false
var _busy_lock_elapsed := 0.0
var _finger_idle_elapsed := 0.0
const JOEY_VIEW_PILE_ACTION := 1 << 12
## Scroll slop in scene pixels. One number for every list that scrolls by touch: a press that stays inside it is a
## tap on the card that was PRESSED, a press that leaves it is a scroll (or a card drag) and selects nothing.
const TAP_SLOP := 16.0
## Umbral del ARRASTRE, separado del de toque a proposito. Compartir un solo numero hacia que la
## misma distancia decidiera dos preguntas distintas: un temblor de dedo de 16 px abria el arrastre
## (que empieza con _begin_drag y su espera de 2 ticks) y la suelta que llegaba dentro de esa espera
## se comia el toque. Medido 14 Dec: 0/4/8/12 px disparan el toque, 16 y 24 tambien, 20 NO - la misma
## distancia con distinto resultado segun cuando caia la suelta respecto a esos ~33 ms. El arrastre
## de carta necesita ahora mas recorrido que un toque, y una suelta dentro de TAP_SLOP siempre toca.
const DRAG_SLOP := 24.0
const JOEY_PILE_TIMEOUT_MS := 2500

static func _action_name(action: int) -> String:
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	if lang == "a":
		match action:
			1: return "استدعاء"
			2: return "قلب"
			3: return "هجوم"
			4: return "تفعيل"
			5: return "وضع مقلوب"
			6: return "وضع دفاع"
			7: return "وضع هجوم"
			8: return "سحب"
			9: return "استسلام"
			10: return "دمج"
			11: return "استدعاء خاص (هجوم)"
			12: return "استدعاء خاص (دفاع)"
		return "اختيار"
	if lang == "s":
		match action:
			1: return "Invocar"
			2: return "Voltear"
			3: return "Atacar"
			4: return "Activar"
			5: return "Colocar"
			6: return "Posición defensa"
			7: return "Posición ataque"
			8: return "Robar"
			9: return "Rendirse"
			10: return "Fusión"
			11: return "Esp. ataque"
			12: return "Esp. defensa"
		return "Elegir"
	match action:
		1: return "Summon"
		2: return "Flip"
		3: return "Attack"
		4: return "Activate"
		5: return "Set"
		6: return "Defense Pos"
		7: return "Attack Pos"
		8: return "Draw"
		9: return "Surrender"
		10: return "Fusion"
		11: return "Special Attack"
		12: return "Special Defense"
	return "Choose"

## Los cuadros modales hechos con Control (p. ej. el selector de mazos de Importar) no reciben
## el raton sintetico: sus Control viven en pixeles del viewport y nosotros enviamos coordenadas
## de escena. Si el cuadro abierto sabe leer el toque, se le pasa tal cual, en coordenadas de
## escena, y el decide.
func _modal_handles(method: String, event: InputEvent) -> bool:
	if not is_instance_valid(Game._screen):
		return false
	# Un dialogo de raiz tapa la pantalla (el aviso del parche, el aviso de reto, una ventana
	# incrustada): lo de debajo no esta para el jugador, asi que tampoco recibe entrada. Sin esta
	# puerta el modal de la pantalla seguia corriendo aunque el aviso lo tapara, y una pulsacion
	# dirigida al aviso pulsaba el dialogo de debajo. Medido en tests/touch_code_dialog_cell.gd:
	# casilla C1 (pantalla colgada de la raiz, aviso encima) - ROJO con el aviso tomando la
	# pulsacion y VERDE con esta linea, con la misma pulsacion sobre el mismo boton; casilla C0
	# hace lo mismo con la pantalla dentro del SubViewport del duelo.
	if Game.has_active_root_dialog():
		return false
	var modal: Variant = Game._screen.get("_modal")
	if modal == null or not is_instance_valid(modal):
		return false
	if not modal.has_method(method):
		return false
	return bool(modal.call(method, event, _scene_point(event.position)))


func _target_viewport() -> Viewport:
	if Game.has_active_root_dialog():
		return get_tree().root
	if is_instance_valid(Game._screen) and Game._screen.is_inside_tree():
		return Game._screen.get_viewport()
	return get_tree().root

func _scene_point(point: Vector2) -> Vector2:
	if Game.has_active_root_dialog():
		return point
	if is_instance_valid(Game._screen_host) and Game._screen_host.has_method("duel_transform"):
		return Game._screen_host.duel_transform().affine_inverse() * point
	# Android stretch scales the root canvas to physical pixels. Convert the raw touch
	# back to the active scene's 800x600 coordinates before testing its native rects.
	if is_instance_valid(Game._screen) and Game._screen.is_inside_tree():
		return Game._screen.get_global_transform_with_canvas().affine_inverse() * point
	return point

func _screen_script_path() -> String:
	if not is_instance_valid(Game._screen):
		return ""
	var scr: Script = Game._screen.get_script()
	return str(scr.resource_path) if scr != null else ""

func _duel_result_active(scene: Node) -> bool:
	return is_instance_valid(scene) and (bool(scene.get("_finished")) or scene.get("_result") != null)

func _can_surrender_deck(scene: Node) -> bool:
	if not is_instance_valid(scene) or _duel_result_active(scene) or scene.get("_duel") == null:
		return false
	var d = scene._duel
	if not d.dialog_open.is_empty() or not d.list_open.is_empty():
		return false
	if (d.m.u16(0xa133f2) & 1) != 0:
		return false
	if scene.get("_visual") != null and scene._visual.busy():
		return false
	if not scene._waiting_for_player() or _target_selection(scene):
		return false
	return true

func _has_right_action(point: Vector2) -> bool:
	if Game.has_active_root_dialog():
		return false
	var scene: Node = Game._screen
	if not is_instance_valid(scene): return false
	var script_path: String = _screen_script_path()
	var local := _scene_point(point)
	if PlatformInput._normal_duel_active():
		if _duel_result_active(scene): return false
		if scene._duel == null or _target_selection(scene) or not (scene._waiting_for_player() or _response_selection(scene)) or scene._visual.busy(): return false
		if not scene._duel.dialog_open.is_empty() or not scene._duel.list_open.is_empty(): return false
		var hit: Dictionary = scene._hit_card(local)
		if hit.is_empty(): return false
		var hit_p: int = int(hit.get("p", -1))
		var hit_loc: int = int(hit.get("loc", -1))
		if hit_p == 0:
			return hit_loc in [0, 5, 10, 11, 13]
		return hit_p == 1 and hit_loc in [0, 5, 10] and bool(hit.get("known", false))
	if script_path.ends_with("deck_editor.gd"):
		return false
	return false


## True when the gesture this tap belongs to went down on a CARD THE PLAYER OWNS: his hand, or a card
## in his own monster / Spell-Trap / field zone. _touch_card is "duel:<p>:<loc>:<i>:<id>" (see
## _card_identity); id "0" is an empty zone, not a card, and is left alone. The rival's cards, the
## deck pile and the graveyard keep whatever they do today.
##
## WHY IT IS NOT THE HAND ALONE. It was, and he found the rest of it the next morning: a tap on a
## monster on his own field flipped its battle position with no menu and no choice («اتقلبت لوضع
## الدفاع من غير ما تخير»). Same branch, same click: the engine's own answer to a left click on a
## face-up monster in his Main Phase is the position change, which is why the field symptom is a flip
## where the hand symptom was a summon.
const OWN_CARD_LOCS := [DuelMem.LOC_HAND, CustomDuelOps.LOC_FIELD_MONSTER, CustomDuelOps.LOC_FIELD_ST, CustomDuelOps.LOC_FIELD_SPELL]

func _own_hand_card() -> bool:
	var parts := _touch_card.split(":")
	if parts.size() != 5 or parts[1] != "0" or parts[4] == "0":
		return false
	return parts[2].to_int() in OWN_CARD_LOCS

## True only for a card in the player's OWN HAND. _own_hand_card() answers for the hand AND his own
## field zones; the owner's instruction of 20 Dec is about the hand alone - a still press does not
## play the card, dragging it does, and the drag is of no use to him - so the drag door stops opening
## on a hand card while a drag that starts on his field keeps working exactly as it did.
func _own_hand_zone() -> bool:
	var parts := _touch_card.split(":")
	if parts.size() != 5 or parts[1] != "0" or parts[4] == "0":
		return false
	return parts[2].to_int() == DuelMem.LOC_HAND


## «لمسة الكارت تفعّله», the owner's switch. Off unless he turned it on; the flag is on disk in
## LauncherSettings so the default survives a restart and is the same on every screen.
## True when the point is over a card in the player's OWN HAND. Used where there is no _touch_card to
## read: _card_identity answers "" while a selection window is open, and that is exactly the tap that
## used to reach the engine as a click.
## True when the engine has NOT put up a window of its own. A dialog or a list is the engine asking a
## question, and a tap is the answer to it: swallowing those would take away discarding a card from
## his hand, which is a cost he pays on purpose. The guard at the release handler therefore only
## applies when no such window is up, where the click was the engine acting on the card by itself.
func _no_engine_window() -> bool:
	if not is_instance_valid(Game._screen) or Game._screen.get("_duel") == null:
		return true
	var d = Game._screen._duel
	# THE ENGINE'S OWN SELECTION ASK (2026-12-18, the hand-discard stall). dialog_open and list_open are NOT the
	# whole story: the engine asks for a card from the hand through the selection mask, and while it does, both of
	# those dictionaries are empty. Measured on 1023 Tribute to The Doomed waiting for its discard:
	# dlg=- list=- ui=0 sel=0xf000f0. With only the two dictionaries tested this returned TRUE, the tap on the
	# player's own hand card returned before anything was dispatched, and the prompt could never be answered -
	# the duel he filmed stalling. The mask is the engine saying what it wants, so it is asked here.
	# The other arm this must keep: with nothing pending the mask is 0 (measured 0x0 on the same board after the
	# effect resolved), so browsing the hand still selects and shows and does not play.
	if int(d.ui_target_selection_mask) != 0:
		return false
	return d.dialog_open.is_empty() and d.list_open.is_empty()


func _own_hand_under(point: Vector2) -> bool:
	if not is_instance_valid(Game._screen) or Game._screen.get("_duel") == null:
		return false
	if not Game._screen.has_method("_hit_card"):
		return false
	var hit: Dictionary = Game._screen._hit_card(_scene_point(point))
	if hit.is_empty():
		return false
	return int(hit.get("p", -1)) == 0 and int(hit.get("loc", -1)) == DuelMem.LOC_HAND


## A tap on the duel board in a state where the engine is not asking anything: no dialog, no list, no
## result window, and no card under the point. That is the combination that used to dispatch a click
## into nothing and let a held press land later on a card with an action.
func _quiet_board_no_card(point: Vector2) -> bool:
	var scene: Node = Game._screen
	if not is_instance_valid(scene) or not PlatformInput._normal_duel_active() or scene.get("_duel") == null:
		return false
	if Game.has_active_root_dialog() or _duel_result_active(scene) or not _no_engine_window():
		return false
	# THE PHASE PLATE has neither a card identity nor a Control - the scene reads it out of _press_bits
	# plus the cursor position - so a gate that only asked about cards would swallow every phase tap, the
	# most tapped control in a duel. Asked through the scene's own body so the rectangle cannot drift
	# from the drawing, and defaulting TRUE (the plate is there) when the scene cannot answer: a missing
	# method must leave the plate working and only make this gate dark, never swallow the plate.
	if not scene.has_method("_phase_hover_at") or int(scene._phase_hover_at(_scene_point(point))) >= 0:
		return false
	return scene._hit_card(_scene_point(point)).is_empty()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		cancel()

func _process(delta: float) -> void:
	if _dispatching or _preparing or _drag_starting:
		_busy_lock_elapsed += delta
		if _busy_lock_elapsed >= 3.0:
			cancel()
	else:
		_busy_lock_elapsed = 0.0
	if _finger != -1 and not _touch_active and not _scrolling and not _preparing and not _drag_starting:
		_finger_idle_elapsed += delta
		if _finger_idle_elapsed >= 1.5:
			_finger = -1
			_finger_idle_elapsed = 0.0
	else:
		_finger_idle_elapsed = 0.0
	_update_tribute_hint()
	_update_cancel_button()

func _style_box(bg: Color, border: Color, radius := 8, bw := 2) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(bw)
	box.set_corner_radius_all(radius)
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	box.content_margin_left = 8
	box.content_margin_right = 8
	return box

func _style_button(button: Button, font_size := 15) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_theme_font_override("font", Assets.ui_font(700))
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(0.97, 0.94, 0.86))
	button.add_theme_stylebox_override("normal", _style_box(Color(0.11, 0.14, 0.24, 0.96), Color(0.84, 0.68, 0.34, 0.95), 8, 2))
	button.add_theme_stylebox_override("hover", _style_box(Color(0.18, 0.23, 0.38, 0.98), Color(1.0, 0.84, 0.44), 8, 2))
	button.add_theme_stylebox_override("pressed", _style_box(Color(0.24, 0.29, 0.45), Color(1.0, 0.88, 0.52), 8, 2))

func _style_set_button(button: Button, font_size := 15) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_theme_font_override("font", Assets.ui_font(700))
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(0.90, 0.88, 0.98))
	button.add_theme_stylebox_override("normal", _style_box(Color(0.18, 0.14, 0.27, 0.96), Color(0.64, 0.58, 0.82, 0.92), 8, 2))
	button.add_theme_stylebox_override("hover", _style_box(Color(0.25, 0.20, 0.37, 0.98), Color(0.80, 0.74, 0.96), 8, 2))
	button.add_theme_stylebox_override("pressed", _style_box(Color(0.30, 0.24, 0.44), Color(0.86, 0.80, 1.0), 8, 2))

static func _order_actions(actions: Array[int]) -> Array[int]:
	var primary: Array[int] = []
	var secondary: Array[int] = []
	for act: int in actions:
		if act == 5:
			secondary.append(act)
		else:
			primary.append(act)
	primary.append_array(secondary)
	return primary

func _ready() -> void:
	layer = 100
	_tribute_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tribute_hint.add_theme_font_override("font", Assets.ui_font(700))
	_tribute_hint.add_theme_color_override("font_color", Color.YELLOW)
	_tribute_hint.add_theme_color_override("font_shadow_color", Color.BLACK)
	_tribute_hint.add_theme_constant_override("shadow_offset_x", 2)
	_tribute_hint.add_theme_constant_override("shadow_offset_y", 2)
	_tribute_hint.add_theme_font_size_override("font_size", 20)
	_tribute_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tribute_hint.hide()
	add_child(_tribute_hint)
	_previous_emulation = Input.emulate_mouse_from_touch
	Input.emulate_mouse_from_touch = false
	var panel_style := _style_box(Color(0.06, 0.08, 0.14, 0.96), Color(0.90, 0.72, 0.34, 0.98), 12, 2)
	panel_style.shadow_color = Color(0, 0, 0, 0.65)
	panel_style.shadow_size = 8
	_menu.add_theme_stylebox_override("panel", panel_style)
	_menu.size = Vector2(376, 132)
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.visible = false
	add_child(_menu)
	_action_label.position = Vector2(8, 6)
	_action_label.size = Vector2(360, 24)
	_action_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_action_label.add_theme_font_override("font", Assets.ui_font(700))
	_action_label.add_theme_font_size_override("font_size", 15)
	_action_label.add_theme_color_override("font_color", Color(0.98, 0.84, 0.44))
	_action_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(_action_label)
	_choices.assign([_left, _right])
	for button in _choices:
		_style_button(button, 15)
		_menu.add_child(button)
	_menu_cancel.focus_mode = Control.FOCUS_NONE
	_menu_cancel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_cancel.add_theme_font_override("font", Assets.ui_font(700))
	_menu_cancel.add_theme_font_size_override("font_size", 15)
	_menu_cancel.add_theme_color_override("font_color", Color.WHITE)
	_menu_cancel.add_theme_stylebox_override("normal", _style_box(Color(0.55, 0.12, 0.15, 0.96), Color(0.95, 0.72, 0.38, 0.9), 8, 2))
	_menu_cancel.add_theme_stylebox_override("hover", _style_box(Color(0.68, 0.16, 0.20), Color(1.0, 0.82, 0.45), 8, 2))
	_menu_cancel.add_theme_stylebox_override("pressed", _style_box(Color(0.45, 0.09, 0.12), Color(1.0, 0.82, 0.45), 8, 2))
	_menu.add_child(_menu_cancel)
	_setup_cancel_button()

func _setup_cancel_button() -> void:
	_cancel_btn.focus_mode = Control.FOCUS_NONE
	_cancel_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cancel_btn.size = Vector2(142, 48)
	_cancel_btn.add_theme_font_override("font", Assets.ui_font(700))
	_cancel_btn.add_theme_font_size_override("font_size", 18)
	_cancel_btn.add_theme_color_override("font_color", Color.WHITE)
	var style := _style_box(Color(0.62, 0.11, 0.14, 0.94), Color(1.0, 0.82, 0.42, 0.95), 10, 2)
	style.shadow_color = Color(0, 0, 0, 0.55)
	style.shadow_size = 4
	_cancel_btn.add_theme_stylebox_override("normal", style)
	_cancel_btn.add_theme_stylebox_override("hover", style)
	_cancel_btn.add_theme_stylebox_override("pressed", style)
	_cancel_btn.hide()
	add_child(_cancel_btn)

func _exit_tree() -> void:
	Input.emulate_mouse_from_touch = _previous_emulation
	_release()

func cancel() -> void:
	if _duel_drag:
		_duel_drag = false
		_release(_target)
	_menu.hide()
	_tribute_hint.hide()
	_cancel_btn.hide()
	_cancel_finger = -1
	_surrender_finger = -1
	_online_finger = -1
	_selected_card = ""
	_touch_card = ""
	_scroll_kind = ""
	_scroll_axis = ""
	_scroll_node = null
	_scroll_amount = 0.0
	_scrolling = false
	_finger = -1
	_touch_active = false
	_preparing = false
	_executing_card_action = false
	_dispatching = false
	_drag_starting = false
	_card_prepared = false
	_pending_release = false
	_pending_drop = false
	_actions.clear()
	_busy_lock_elapsed = 0.0
	_finger_idle_elapsed = 0.0
	_generation += 1
	_release()

## EL ESQUEMA DE CONTROL, EN TODO EL JUEGO (19 Dec). Con «طريقة التحكم» en «اللمس» el raton se
## entrega como un TOQUE en cualquier pantalla - lanzador, editor de mazos, duelo - porque eso es lo
## que pidio el dueno: «خليه في كل حاجة، في كل مكان». Una pulsacion se convierte en
## InputEventScreenTouch, un movimiento CON EL BOTON PULSADO en InputEventScreenDrag (el arrastre de
## un dedo, que es lo que leen el arrastre de cartas del editor y el scroll de las listas) y un
## movimiento sin boton se queda en movimiento, asi que el cursor sigue moviendose y el hover sigue
## funcionando: el lo quiere ver para saber donde va a pulsar («خليه ظاهر عشان اشوف انا هدوس فين»).
## Con el esquema en «الحاسوب» no se convierte nada y el PC corre el camino de escritorio intacto.
## Devuelve true cuando el evento ya se entrego como toque y el llamante debe darlo por consumido.
var _mouse_touch_down := false

func _mouse_as_touch(event: InputEvent) -> bool:
	# Los eventos que esta misma capa sintetiza vuelven a pasar por aqui (push_input al viewport
	# raiz recorre tambien este nodo). Ya son raton de mentira: convertirlos otra vez es una
	# recursion infinita. Solo el hardware se convierte.
	if bool(event.get_meta("platform_touch", false)) or event.device == InputEvent.DEVICE_ID_EMULATION:
		return false
	if LauncherSettings.control_scheme != "mobile":
		_mouse_touch_down = false
		return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_touch_down = event.pressed
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.pressed = event.pressed
		touch.position = event.position
		touch.double_tap = event.double_click
		_input(touch)
		return true
	if event is InputEventMouseMotion and _mouse_touch_down:
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = event.position
		drag.relative = event.relative
		_input(drag)
		return true
	return false


func _input(event: InputEvent) -> void:
	# Un clic en «اللمس» es un toque, en cualquier pantalla (ver _mouse_as_touch).
	if _mouse_as_touch(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
		if _modal_handles("handle_mobile_drag", event):
			return
		# El chat del duelo en red atiende sus propios arrastres (scroll de la lista).
		if is_instance_valid(Game._screen) and Game._screen.has_method("chat_mobile_drag"):
			if Game._screen.chat_mobile_drag(event):
				return
		if is_instance_valid(Game._screen) and Game._screen.has_method("handle_mobile_search_drag"):
			if Game._screen.handle_mobile_search_drag(event, _scene_point(event.position)):
				return
		if event.index == _finger and _touch_active:
			if _touch_card == "pile": return
			if _touch_card.begins_with("duel:") and not _scrolling and event.position.distance_to(_start) < 32.0:
				return
			_target = event.position
			if _scroll_drag(_target): return
			if _drag_starting: return
			if _pressed_button == MOUSE_BUTTON_NONE and not PlatformInput._normal_duel_active() and _deck_touch \
					and not _within_drag_slop(_target) and not _still_on_pressed_card(_target):
				_begin_drag(_start)
				return
			# A FINGER CAN DRAG IN A DUEL (18 Dec). Until now this branch only hovered: the drag entry
			# below is gated on `not PlatformInput._normal_duel_active()`, so in a duel no press was
			# ever dispatched, every finger movement ended as a tap on release, and a tap was the
			# only thing the pointer could produce - which is why a card played by itself when he
			# touched it. This is the deck editor's shape, with the port's own drop doing the commit
			# exactly as the mouse does: press on the card once the finger has left the tap slop,
			# follow the finger, release at the drop. A finger that never leaves the slop stays a tap,
			# so a shaky hand holding the phone does not summon by accident.
			# A DRAG THAT STARTS ON A CARD IN HIS HAND NO LONGER PRESSES IT (20 Dec). The press this
			# door dispatches is what the port's own drop commits, so a finger that slid past the slop
			# while tapping summoned the card with no menu and no confirmation - the owner confirmed
			# exactly that: a still press does not play it, dragging it does, and the drag is of no use
			# to him. The door stays for every other card he owns (his field zones), and for a drag that
			# is already running.
			if _duel_drag or (_touch_card.begins_with("duel:") and _own_hand_card() and not _own_hand_zone()
					and _no_engine_window() and not _within_slop(_target)):
				if _pressed_button == MOUSE_BUTTON_NONE:
					_press(MOUSE_BUTTON_LEFT, _start)
					_duel_drag = true
				_move_mouse(_target)
				return
			if not PlatformInput._normal_duel_active() or Game.has_active_root_dialog():
				_move_mouse(_target)
			elif is_instance_valid(Game._screen) and _target_selection(Game._screen):
				_move_mouse(_target)
				_preview_duel_card(_target)
		return
	if event is InputEventScreenTouch:
		# A challenge reaches a player who is inside an offline duel, and this pointer takes every touch
		# before the interface sees one: a toast it cannot name would be on screen and dead. Same
		# carve-out, in the same place, as the duel chat panel a few lines below.
		if is_instance_valid(Online) and Online.invite_toast_touch(event.position, event.pressed):
			get_viewport().set_input_as_handled()
			return
		if is_instance_valid(Game._screen) and Game._screen.get("_duel") != null:
			var dbg_open: Dictionary = Game._screen._duel.dialog_open
			if int(dbg_open.get("type", -1)) == 4:
				DnaDebugLog.add("MP touch p=%s pos=%d,%d disp=%s prep=%s fin=%d idx=%d root=%s" % [event.pressed, int(event.position.x), int(event.position.y), _dispatching, _preparing, _finger, event.index, Game.has_active_root_dialog()])
		if _modal_handles("handle_mobile_touch", event):
			get_viewport().set_input_as_handled()
			return
		# El chat del duelo en red atiende sus propios toques: sin este desvio el
		# toque se tomaba como toque de carta aunque el panel este por encima.
		if is_instance_valid(Game._screen) and Game._screen.has_method("chat_mobile_touch"):
			if Game._screen.chat_mobile_touch(event):
				get_viewport().set_input_as_handled()
				return
		if is_instance_valid(Game._screen) and Game._screen.has_method("handle_mobile_search_touch"):
			if Game._screen.handle_mobile_search_touch(event, _scene_point(event.position)):
				get_viewport().set_input_as_handled()
				return
		get_viewport().set_input_as_handled()
		if event.canceled:
			cancel()
			return
		if not event.pressed:
			if event.index == _cancel_finger:
				_cancel_finger = -1
				return
			if event.index == _surrender_finger:
				_surrender_finger = -1
				return
			if event.index == _online_finger:
				_online_finger = -1
				return
			if event.index == _finger:
				_finger = -1
				# Where the finger is now, which is where the lift lands. A gesture that already
				# dispatched a press and then left the slop is a drag, not a tap: the release has to
				# land under the finger. _tap_point() answers the PRESS point, and with it the deck
				# editor read the release back in the zone the drag started in - the card that was
				# dragged to the collection never left the deck (a drop in its own zone is no drop),
				# and the selection rectangle collapsed to zero width at the press point, erasing
				# every mark the drag had just made.
				_target = event.position
				if _scrolling:
					_scrolling = false
					_scroll_kind = ""
					_touch_active = false
					_selected_card = ""
					return
				_scroll_kind = ""
				# Una suelta que sigue dentro del umbral de toque ES un toque, aunque el arrastre se haya
				# abierto: si no, la espera de _begin_drag se come la pulsacion. Fuera del umbral sigue
				# siendo la suelta de un arrastre.
				if _drag_starting and not _within_slop(_target):
					_pending_drop = true
					return
				if _preparing:
					_pending_release = true
					return
				if _duel_drag:
					_duel_drag = false
					_touch_active = false
					_release(_target)
					return
				if _touch_active:
					_touch_active = false
					if _pressed_button == MOUSE_BUTTON_NONE:
						if _touch_card == "pile": _dispatch_click.call_deferred(MOUSE_BUTTON_LEFT, _start, _pile_request)
						elif _touch_card != "": _finish_card_tap(_tap_point())
						elif _deck_touch:
							if is_instance_valid(Game._screen) and Game._screen.has_method("handle_mobile_card_tap"):
								Game._screen.handle_mobile_card_tap(_scene_point(_tap_point()))
						elif _own_hand_under(_tap_point()) and _no_engine_window():
							# THE SECOND DOOR, the other half. _card_identity answers "" while
							# _target_selection() is true, so this branch is where a tap on a hand card
							# went while a window was open - a raw click at the card, which the engine
							# answered by playing it. Off, it stops here. The card is read from the hit
							# test because there is no identity string to read.
							pass
						elif _quiet_board_no_card(_tap_point()):
							# THE THIRD DOOR (ship's reading, 18 Dec). A tap that identified NO card fell
							# straight through to a click with no condition at all, and since patch 17 the
							# press is held until a later step reads it - so it landed where a card had an
							# action and played it. That is his report: the switch off, and the card plays
							# anyway. The identity is empty exactly where the presentation hides a slot, so
							# the point can show a card the hit list does not hold. On a quiet board a tap
							# that names nothing and hits nothing does nothing.
							pass
						else: _dispatch_click.call_deferred(MOUSE_BUTTON_LEFT, _tap_point())
					else: _release(_tap_point() if _within_slop(_target) else _target)
			return
		if _cancel_btn.visible and _cancel_btn.get_global_rect().grow(6.0).has_point(event.position):
			_cancel_finger = event.index
			_trigger_cancel()
			return
		if Game.is_match_surrender_button_visible() and Game.match_surrender_button_rect().grow(6.0).has_point(event.position):
			_surrender_finger = event.index
			Game.confirm_surrender_match()
			return
		if Game.is_online_button_visible() and Game.online_button_rect().grow(6.0).has_point(event.position):
			_online_finger = event.index
			Game.open_online_modal()
			return
		if Game.is_unlock_button_visible() and Game.unlock_button_rect().grow(6.0).has_point(event.position):
			_online_finger = event.index
			Game.press_unlock_button()
			return
		if _finger != -1 and _finger != event.index and not _touch_active and not _scrolling and not _preparing and not _drag_starting:
			_finger = -1
		if _dispatching or _preparing or (_finger != -1 and _finger != event.index): return
		_pile_request += 1
		_finger = event.index
		_finger_idle_elapsed = 0.0
		if _menu.visible:
			if _menu.get_global_rect().grow(6.0).has_point(event.position):
				_choose(event.position)
				return
			_menu.hide()
			_selected_card = ""
			if not _card_identity(event.position).begins_with("duel:"):
				return
		_actions.clear()
		_card_prepared = false
		var root_dialog: bool = Game.has_active_root_dialog()
		_touch_card = "" if root_dialog else _card_identity(event.position)
		if _touch_card in ["", "pile"]: _selected_card = ""
		_deck_touch = not root_dialog and _screen_script_path().ends_with("deck_editor.gd") and is_instance_valid(Game._screen) and Game._screen._modal == null and not Game._screen._hit_at(_scene_point(event.position)).is_empty()
		_right_available = false if (root_dialog or (_screen_script_path().ends_with("deck_editor.gd") and not _deck_touch)) else _has_right_action(event.position)
		_target = event.position
		_start = _target
		_pending_release = false
		_pending_drop = false
		_scroll_candidate(_target)
		_move_mouse(_target)
		if _touch_card.begins_with("duel:"):
			_preview_duel_card(_target)
		if _touch_card == "pile":
			_touch_active = true
			return
		if _scroll_kind != "":
			_touch_active = true
			return
		if _right_available and PlatformInput._normal_duel_active():
			_prepare_card(_target)
			return
		_begin_touch(_target)
	elif event is InputEventMouseButton and _cancel_btn.visible and not bool(event.get_meta("platform_touch", false)) and _cancel_btn.get_global_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_trigger_cancel()
	elif event is InputEventMouseButton and Game.is_match_surrender_button_visible() and not bool(event.get_meta("platform_touch", false)) and Game.match_surrender_button_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			Game.confirm_surrender_match()
	elif event is InputEventMouseButton and Game.is_online_button_visible() and not bool(event.get_meta("platform_touch", false)) and Game.online_button_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			Game.open_online_modal()
	elif event is InputEventMouseButton and _menu.visible:
		get_viewport().set_input_as_handled()
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT: _choose(event.position)

func _preview_duel_card(point: Vector2) -> int:
	var scene: Node = Game._screen
	if not is_instance_valid(scene) or not PlatformInput._normal_duel_active() or scene._duel == null:
		return -1
	var local: Vector2 = _scene_point(point)
	var hit: Dictionary = scene._hit_card(local)
	if hit.is_empty() or int(hit.get("loc", -1)) >= 12:
		return -1
	var known: bool = bool(hit.get("known", false))
	var card_id: int = int(hit.get("id", -1)) if known else -1
	if scene.has_method("_set_preview"):
		scene._set_preview(card_id, scene._is_rival_hand_card(hit))
		if "_preview_hover_point" in scene:
			scene._preview_hover_point = local
		if "_preview_hover_ticks" in scene:
			scene._preview_hover_ticks = 4
	return card_id

func _extract_actions(d) -> Array[int]:
	var out: Array[int] = []
	if d == null:
		return out
	var mask: int = d.m.u16(0xa1340a)
	if mask == 0:
		if int(d.cursor_action) > 0:
			out.append(int(d.cursor_action))
		return out
	var ordered: Array[int] = []
	var is_joey: bool = d.get("engine") != null and d.engine.get("m") != null
	var table_len: int = 13 if is_joey else 12
	for i in table_len:
		var action: int = d.engine.m.u8(0x5dd980 + i * 4) if is_joey else d.m.u8(0x59df1c + i * 4)
		if (mask & (1 << action)) != 0 and not ((action + 1) in ordered):
			ordered.append(action + 1)
	for bit in 12:
		if (mask & (1 << bit)) != 0 and not ((bit + 1) in ordered):
			ordered.append(bit + 1)
	var first := ordered.find(int(d.cursor_action))
	for i in ordered.size():
		out.append(ordered[(maxi(0, first) + i) % ordered.size()])
	return out

func _prepare_card(point: Vector2) -> void:
	if not is_instance_valid(Game._screen) or Game._screen.get("_duel") == null or get_tree() == null:
		_preparing = false
		return
	_preparing = true
	var generation := _generation
	var d = Game._screen._duel
	d.m.set_u16(0xa13408, d.m.u16(0xa13408) & 0xfffe)
	d.m.set_u16(0xa1340a, 0)
	d.m.set_u8(0xa1340c, 0)
	if d.get("engine") != null and d.engine.get("m") != null:
		d.engine.m.set_u16(0xa57804, d.engine.m.u16(0xa57804) & 0xfffe)
		d.engine.m.set_u16(0xa57806, 0)
		d.engine.m.set_u8(0xa57808, 0)
	_move_mouse(point)
	var started_ms: int = Time.get_ticks_msec()
	var deadline_ms: int = started_ms + 280
	var idle_ticks: int = 0
	await get_tree().create_timer(1.0 / NativeClock.HZ).timeout
	while Time.get_ticks_msec() < deadline_ms:
		if generation != _generation:
			_preparing = false
			return
		if not is_instance_valid(Game._screen) or Game._screen.get("_duel") == null or _duel_result_active(Game._screen):
			_preparing = false
			return
		var mask_now: int = d.m.u16(0xa1340a)
		if mask_now != 0 and (_is_cursor_action_ready(d) or Time.get_ticks_msec() - started_ms >= 80):
			break
		if mask_now == 0 and int(d.cursor_action) > 0 and _is_cursor_action_ready(d):
			break
		var scene: Node = Game._screen
		if scene._visual != null and not scene._visual.busy() and (scene._waiting_for_player() or _response_selection(scene)):
			idle_ticks += 1
			if idle_ticks >= 3 and Time.get_ticks_msec() - started_ms >= 90:
				break
		_move_mouse(point)
		await get_tree().process_frame
	if generation != _generation:
		_preparing = false
		return
	_preparing = false
	_card_prepared = true
	var extracted: Array[int] = _extract_actions(d)
	if extracted.is_empty() and _touch_card == "duel:0:13:0:0" and _can_surrender_deck(Game._screen):
		extracted = [9]
	_right_available = _has_right_action(point) and not extracted.is_empty()
	_actions.clear()
	if _right_available:
		_actions = extracted
	_begin_touch(point)

func _begin_touch(point: Vector2) -> void:
	var scene: Node = Game._screen
	var duel_board: bool = not Game.has_active_root_dialog() and is_instance_valid(scene) and PlatformInput._normal_duel_active() and not _duel_result_active(scene) and scene._duel != null and scene._duel.dialog_open.is_empty() and scene._duel.list_open.is_empty()
	if _touch_card != "":
		_touch_active = true
		if _pending_release:
			_touch_active = false
			_finish_card_tap(point)
	elif _deck_touch:
		_touch_active = true
		if _pending_release:
			_touch_active = false
			if is_instance_valid(scene) and scene.has_method("handle_mobile_card_tap"):
				scene.handle_mobile_card_tap(_scene_point(point))
	elif duel_board and not _right_available:
		_touch_active = true
		if _pending_release:
			_touch_active = false
			# A HIT IS A HIT (18 Dec, his method: make ours look like the build that works). The identity
			# is thrown away while the engine is in a target selection - _card_identity answers "" there -
			# and the point can still be on one of his cards. Recovering it from the hit test is the whole
			# fix: the tap then takes the normal card path, so the card under his finger gets the menu
			# instead of a raw click that plays it.
			var hit: Dictionary = {}
			if is_instance_valid(Game._screen) and Game._screen.has_method("_hit_card"):
				hit = Game._screen._hit_card(_scene_point(_tap_point()))
			if not hit.is_empty() and int(hit.get("id", -1)) > 0:
				_touch_card = "duel:%d:%d:%d:%d" % [int(hit.get("p", -1)), int(hit.get("loc", -1)), int(hit.get("i", -1)), int(hit.get("id", -1))]
				_finish_card_tap(_tap_point())
				return
			_dispatch_click.call_deferred(MOUSE_BUTTON_LEFT, _target)
	elif not _right_available:
		_touch_active = true
		_press(MOUSE_BUTTON_LEFT, _target)
		if _pending_release:
			_touch_active = false
			_release(_target)
	else:
		_show_at(point)

func _begin_drag(start: Vector2) -> void:
	if get_tree() == null:
		_drag_starting = false
		return
	var generation := _generation
	_drag_starting = true
	_menu.hide()
	_press(MOUSE_BUTTON_LEFT, start)
	await get_tree().create_timer(2.0 / NativeClock.HZ).timeout
	if generation != _generation:
		_drag_starting = false
		return
	_drag_starting = false
	_move_mouse(_target)
	if _pending_drop:
		_touch_active = false
		_release(_target)

## EL TEXTO MIDE, Y EL PANEL LE HACE CASO (19 Dec). El ancho del panel era una constante (264/388/248/384)
## y el titulo es un Label de 15 px que dibuja FUERA de su rect cuando la cadena es mas ancha: el nombre de
## carta mas largo del juego mide 550 px con esta fuente y el panel 248, asi que el texto salia del panel
## («الكلام طلع من الصندوق بتاع القايمة»). Estas dos funciones miden antes de colocar: el ancho que el
## titulo necesita, con tope en el viewport, y el titulo mismo.
func _menu_width_for(base_w: float, title_text: String) -> float:
	var f: Font = Assets.ui_font(700)
	var tw: float = f.get_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var ww: float = maxf(base_w, tw + 24.0)
	var cap: float = maxf(220.0, get_viewport().get_visible_rect().size.x - 24.0)
	return minf(ww, cap)

func _menu_title_for(point: Vector2) -> String:
	var card_id: int = _preview_duel_card(point) if _touch_card.begins_with("duel:") else -1
	# card_id es -1 cuando no hay carta, asi que >= 0: con `> 0` un Blue-Eyes bajo el dedo no tenia
	# titulo y el menu caia en el texto generico en vez de nombrar la carta.
	var card_title: String = CardDB.name_of(card_id) if card_id >= 0 else ""
	return card_title if card_title != "" and card_title != "?" else _ui_label("choose_action")

func _show_at(point: Vector2) -> void:
	_target = point
	if _actions.size() > 1:
		_actions = _order_actions(_actions)
	var is_deck_editor: bool = _screen_script_path().ends_with("deck_editor.gd")
	var count := _actions.size() if not _actions.is_empty() else (2 if is_deck_editor else 1)
	while _choices.size() < count:
		var extra := Button.new()
		_style_button(extra, 15)
		_menu.add_child(extra)
		_choices.append(extra)
	var has_set_split: bool = not _actions.is_empty() and _actions.size() >= 2 and (5 in _actions)
	var w: float = 264.0
	var y_cursor: float = 36.0
	var title_text: String = _menu_title_for(point)
	var title_w: float = Assets.ui_font(700).get_string_size(title_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var widest_row_w: float = 0.0
	for act_m: int in _actions:
		widest_row_w = maxf(widest_row_w, Assets.ui_font(700).get_string_size(_action_name(act_m), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x)
	if has_set_split:
		var primary_count: int = 0
		for act: int in _actions:
			if act != 5:
				primary_count += 1
		var p_cols: int = 1 if primary_count <= 1 else 2
		w = 264.0 if p_cols == 1 else 388.0
		w = maxf(_menu_width_for(w, title_text), widest_row_w + 30.0)
		var p_btn_w: float = w - 20.0 if p_cols == 1 else (w - 34.0) * 0.5
		var p_idx: int = 0
		var p_rows: int = int(ceil(primary_count / float(p_cols))) if primary_count > 0 else 0
		# LA FILA MIDE LO QUE MIDE SU TEXTO, NO UN PITCH FIJO (19 Dec). El 50/56 fijo es lo unico que
		# esta rama tenia y la rama de abajo no: ahi btn_h y row_step ya salen de
		# get_combined_minimum_size(). Con el pitch fijo, una fila dibujada y el rect contra el que se
		# prueba la pulsacion podian separarse en un aparato con otras metricas, y una pulsacion sobre
		# una fila que se ve caia fuera del menu. Misma fuente de verdad que la otra rama.
		var p_h: float = 50.0
		var p_step: float = 56.0
		for i in _choices.size():
			var b: Button = _choices[i]
			b.visible = i < count
			if i >= count:
				continue
			var act: int = _actions[i]
			b.text = _action_name(act)
			if act == 5:
				_style_set_button(b, 15)
			else:
				_style_button(b, 15)
			p_h = maxf(p_h, ceilf(b.get_combined_minimum_size().y) + 4.0)
			p_step = maxf(p_step, p_h + 6.0)
		var set_y: float = y_cursor + (p_rows * p_step + 8.0 if p_rows > 0 else 0.0)
		var set_idx: int = 0
		for i in _choices.size():
			var button: Button = _choices[i]
			if i >= count:
				continue
			if _actions[i] == 5:
				button.position = Vector2(10.0, set_y + set_idx * p_step)
				button.size = Vector2(w - 20.0, p_h)
				set_idx += 1
			else:
				var col: int = p_idx % p_cols
				var row: int = int(p_idx / float(p_cols))
				button.position = Vector2(10.0 + col * (p_btn_w + 14.0), y_cursor + row * p_step)
				button.size = Vector2(p_btn_w, p_h)
				p_idx += 1
		y_cursor = set_y + set_idx * p_step + 8.0
	else:
		var deck_card_menu := is_deck_editor and _actions.is_empty()
		var is_filter_menu: bool = deck_card_menu and str(Game._screen._button_at(_scene_point(point))) == "filter_label"
		var cols := 1 if (count == 1 or deck_card_menu) else 2
		var rows := int(ceil(count / float(cols)))
		if deck_card_menu:
			w = 248.0 if is_filter_menu else 216.0
			y_cursor = 32.0
		else:
			w = 248.0 if cols == 1 else 384.0
		w = maxf(_menu_width_for(w, title_text), widest_row_w + 30.0)
		var btn_w := w - 20.0 if cols == 1 else (w - 32.0) * 0.5
		var row_step := 50.0 if deck_card_menu else 56.0
		for i in _choices.size():
			var button := _choices[i]
			button.visible = i < count
			if i >= count:
				continue
			if i < _actions.size() and _actions[i] == 5:
				_style_set_button(button, 15)
			else:
				_style_button(button, 15)
			button.text = _action_name(_actions[i]) if i < _actions.size() else _ui_label("choose_action")
			if deck_card_menu:
				if is_filter_menu:
					button.text = _ui_label("next_filter") if i == 0 else _ui_label("prev_filter")
				elif i == 0:
					button.text = _ui_label("select")
				else:
					button.text = _ui_label("drop") if Game._screen._held != 0 else _ui_label("sort")
			var btn_h := maxf(44.0 if deck_card_menu else 48.0, ceilf(button.get_combined_minimum_size().y) + 4.0)
			row_step = maxf(row_step, btn_h + 6.0)
			var col := i % cols
			var row := int(i / float(cols))
			button.position = Vector2(10.0 + col * (btn_w + 12.0), y_cursor + row_step * row)
			button.size = Vector2(btn_w, btn_h)
		y_cursor += row_step * rows + 4.0
	_action_label.size = Vector2(w - 16.0, 24.0)
	_action_label.text = title_text
	# Si el nombre no cabe ni con el panel al ancho del viewport, parte en dos lineas en vez de salirse, y
	# las filas bajan lo que la segunda linea ocupa.
	if title_w > w - 16.0:
		_action_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_action_label.size = Vector2(w - 16.0, 40.0)
		y_cursor += 18.0
	else:
		_action_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		_action_label.size = Vector2(w - 16.0, 24.0)
	_menu_cancel.text = _ui_label("cancel")
	var cancel_h := maxf(38.0 if is_deck_editor else 42.0, ceilf(_menu_cancel.get_combined_minimum_size().y) + 4.0)
	_menu_cancel.position = Vector2(10.0, y_cursor)
	_menu_cancel.size = Vector2(w - 20.0, cancel_h)
	_menu_cancel.visible = true
	_menu.size = Vector2(w, y_cursor + cancel_h + 10.0)
	var bounds := get_viewport().get_visible_rect()
	var x := point.x - _menu.size.x * 0.5
	var y := point.y - _menu.size.y - 16.0
	if is_deck_editor and _actions.is_empty():
		if point.x > 520.0:
			x = point.x - _menu.size.x - 20.0
			y = point.y - _menu.size.y * 0.5
		else:
			x = point.x + 18.0 if point.x < 300.0 else point.x - _menu.size.x * 0.5
			y = point.y - _menu.size.y * 0.5
	elif y < bounds.position.y + 6.0:
		y = point.y + 18.0
	x = clampf(x, bounds.position.x + 6.0, bounds.end.x - _menu.size.x - 6.0)
	y = clampf(y, bounds.position.y + 6.0, bounds.end.y - _menu.size.y - 6.0)
	_menu.position = Vector2(x, y)
	_menu.show()
	_move_mouse(point)

func _choose(point: Vector2) -> void:
	_finger = -1
	_touch_active = false
	if _menu_cancel.visible and _menu_cancel.get_global_rect().grow(4.0).has_point(point):
		_menu.hide()
		_selected_card = ""
		return
	var chosen := -1
	var best_dist := INF
	for i in _choices.size():
		if _choices[i].visible:
			var r: Rect2 = _choices[i].get_global_rect().grow(5.0)
			if r.has_point(point):
				var dist: float = point.distance_squared_to(r.get_center())
				if dist < best_dist:
					best_dist = dist
					chosen = i
	_menu.hide()
	if chosen < 0:
		_selected_card = ""
		return
	if chosen < _actions.size(): _execute_action.call_deferred(_actions[chosen], _target)
	else: _dispatch_click.call_deferred(MOUSE_BUTTON_LEFT if chosen == 0 else MOUSE_BUTTON_RIGHT, _target)

func _is_cursor_action_ready(d) -> bool:
	if d == null:
		return false
	if d.get("engine") != null and d.engine.get("m") != null:
		return d.engine.m.u8(0xa57808) == 1
	return d.m.u8(0xa1340c) == 1

## TRES RESPUESTAS, NO DOS (19 Dec). Esta funcion contestaba TRUE para un dialogo abierto, un visual
## ocupado, un turno que no es del jugador y una mascara a cero: estados en los que el motor NO ha
## aceptado nada. El bucle lo leia como "aceptada" y se iba creyendo que el commit habia ocurrido,
## que es justo lo que deja un fallo sin rastro. 1 = el motor acepto (solo estados que no pueden
## ocurrir si no acepto), -1 = no puede aceptar, 0 = no se puede saber todavia.
func _action_outcome(scene: Node, d, expected_action: int) -> int:
	if not is_instance_valid(scene) or d == null:
		return 0
	if _duel_result_active(scene):
		return 1
	if _target_selection(scene):
		return 1
	if not d.dialog_open.is_empty() or not d.list_open.is_empty():
		return 1
	if expected_action != 9 and d.m.u16(0xa1340a) == 0 and int(d.cursor_action) == 0:
		return -1
	return 0

func _action_consumed(scene: Node, d, expected_action: int) -> bool:
	return _action_outcome(scene, d, expected_action) == 1

## PRESUPUESTO EN IMAGENES, NO EN MILISEGUNDOS (19 Dec). Los topes de 360/420/260/180/240 ms
## castigan al aparato lento: a 3 fps 360 ms es UNA imagen, y un commit que necesita dos imagenes
## para que el motor acepte se rendia en silencio sin que nada estuviera mal. Una imagen es lo que
## este camino consume de verdad, y el tope sigue siendo un tope: no espera para siempre.
const _EXEC_ARM_FRAMES := 60
const _EXEC_READY_FRAMES := 90
const _EXEC_BUSY_FRAMES := 30
const _EXEC_ACK_FRAMES := 45
const _EXEC_RIGHT_FRAMES := 40

## NINGUNA SALIDA ES MUDA (19 Dec). El camino se rendia en seis sitios con un break o un return sin
## decir cual, y desde fuera eso es indistinguible de "el juego no acepto la accion". Cada salida
## dice su nombre y el estado con el que salio.
func _exec_log(exit_name: String, action: int, attempt: int, d) -> void:
	var cursor := -1
	var mask := 0
	if d != null:
		cursor = int(d.cursor_action)
		mask = int(d.m.u16(0xa1340a))
	print("[mobile] execute exit=", exit_name, " action=", action, " attempt=", attempt,
		" cursor_action=", cursor, " mask=", "%04x" % mask)

func _execute_action(action: int, point: Vector2) -> void:
	_selected_card = ""
	if not is_instance_valid(Game._screen) or Game._screen.get("_duel") == null or _duel_result_active(Game._screen) or get_tree() == null:
		_exec_log("no_scene", action, 0, null)
		_dispatching = false
		_executing_card_action = false
		return
	var generation := _generation
	_dispatching = true
	_executing_card_action = true
	_move_mouse(point)
	var d = Game._screen._duel
	# Activate (4): keep the picked card marked while the engine catches up. Presentation only.
	if action == 4 and Game._screen.get("_visual") != null:
		Game._screen._visual.pick_mark(point)
	if action == 9 and (d.m.u16(0xa1340a) & (1 << 8)) == 0 and int(d.cursor_action) != 9:
		await get_tree().create_timer(1.5 / NativeClock.HZ).timeout
		if generation != _generation or not is_instance_valid(Game._screen) or Game._screen.get("_duel") == null:
			_exec_log("scene_lost_in_arm", action, 0, d)
			_dispatching = false
			_executing_card_action = false
			return
		_press(MOUSE_BUTTON_LEFT, point)
		await get_tree().create_timer(2.0 / NativeClock.HZ).timeout
		_release(point)
		var arm_frames := 0
		while generation == _generation and is_instance_valid(Game._screen) and Game._screen.get("_duel") != null and arm_frames < _EXEC_ARM_FRAMES:
			if not d.dialog_open.is_empty():
				_exec_log("dialog_in_arm", action, 0, d)
				_dispatching = false
				_executing_card_action = false
				return
			if int(d.cursor_action) == 9 or (d.m.u16(0xa1340a) & (1 << 8)) != 0:
				break
			_move_mouse(point)
			arm_frames += 1
			await get_tree().process_frame
		if arm_frames >= _EXEC_ARM_FRAMES:
			_exec_log("arm_timeout", action, 0, d)
	var ready_frames := 0
	while generation == _generation and is_instance_valid(Game._screen) and Game._screen.get("_duel") != null and ready_frames < _EXEC_READY_FRAMES:
		var scene: Node = Game._screen
		if not d.dialog_open.is_empty():
			_exec_log("dialog_in_ready", action, 0, d)
			_dispatching = false
			_executing_card_action = false
			return
		var vis_busy: bool = scene.get("_visual") != null and scene._visual.busy()
		if not vis_busy and _is_cursor_action_ready(d) and int(d.cursor_action) > 0:
			break
		_move_mouse(point)
		ready_frames += 1
		await get_tree().process_frame
	if ready_frames >= _EXEC_READY_FRAMES:
		_exec_log("ready_timeout", action, 0, d)
	var stalled_retries := 0
	var left_confirm_tries := 0
	var attempts_used := 0
	for _attempt in 18:
		attempts_used += 1
		if generation != _generation or not is_instance_valid(Game._screen) or Game._screen.get("_duel") == null or _duel_result_active(Game._screen):
			_exec_log("scene_lost", action, _attempt, d)
			break
		var scene: Node = Game._screen
		if not d.dialog_open.is_empty() or not d.list_open.is_empty():
			_exec_log("dialog_or_list", action, _attempt, d)
			break
		var busy_frames := 0
		while generation == _generation and is_instance_valid(Game._screen) and scene.get("_visual") != null and scene._visual.busy() and busy_frames < _EXEC_BUSY_FRAMES:
			busy_frames += 1
			await get_tree().process_frame
		if generation != _generation or not is_instance_valid(Game._screen) or Game._screen.get("_duel") == null:
			_exec_log("scene_lost_in_busy", action, _attempt, d)
			break
		if busy_frames >= _EXEC_BUSY_FRAMES:
			_exec_log("busy_timeout", action, _attempt, d)
		_move_mouse(point)
		if int(d.cursor_action) == action:
			_press(MOUSE_BUTTON_LEFT, point)
			await get_tree().create_timer(1.2 / NativeClock.HZ).timeout
			_release(point)
			left_confirm_tries += 1
			# LA MANO ES LA PRUEBA (19 Dec): si la carta salio de la mano, el motor acepto, y eso no
			# hay que adivinarlo mirando dialogos. Cubre invocar, poner y activar desde la mano, que es
			# justo lo que el dedo pide; los cambios de posicion no mueven la mano y siguen en "no se".
			var hand_before := CustomDuelOps.pile_count(d, 0, 11)
			var ack := 0
			var ack_frames := 0
			var accepted := false
			while generation == _generation and is_instance_valid(Game._screen) and Game._screen.get("_duel") != null and ack_frames < _EXEC_ACK_FRAMES:
				ack = _action_outcome(Game._screen, d, action)
				if ack == 0 and CustomDuelOps.pile_count(d, 0, 11) < hand_before:
					ack = 1
				if ack != 0:
					break
				ack_frames += 1
				await get_tree().process_frame
			if ack > 0:
				accepted = true
				_exec_log("accepted", action, _attempt, d)
			elif ack < 0:
				_exec_log("refused", action, _attempt, d)
			else:
				_exec_log("ack_unknown", action, _attempt, d)
			if accepted or ack < 0 or left_confirm_tries >= 3 or int(d.cursor_action) <= 0:
				break
			_move_mouse(point)
			await get_tree().create_timer(1.0 / NativeClock.HZ).timeout
			continue
		if left_confirm_tries > 0:
			_exec_log("left_already_sent", action, _attempt, d)
			break
		var previous: int = int(d.cursor_action)
		if previous <= 0:
			stalled_retries += 1
			if stalled_retries >= 3:
				_exec_log("stalled_no_cursor", action, _attempt, d)
				break
			_move_mouse(point)
			await get_tree().create_timer(1.0 / NativeClock.HZ).timeout
			continue
		_press(MOUSE_BUTTON_RIGHT, point)
		await get_tree().create_timer(1.0 / NativeClock.HZ).timeout
		_release(point)
		var right_frames := 0
		while generation == _generation and is_instance_valid(Game._screen) and Game._screen.get("_duel") != null and int(d.cursor_action) == previous and right_frames < _EXEC_RIGHT_FRAMES:
			right_frames += 1
			await get_tree().process_frame
		if int(d.cursor_action) == previous:
			stalled_retries += 1
			if stalled_retries >= 3:
				_exec_log("stalled_after_right", action, _attempt, d)
				if action == 9 and d.dialog_open.is_empty():
					_press(MOUSE_BUTTON_LEFT, point)
					await get_tree().create_timer(2.0 / NativeClock.HZ).timeout
					_release(point)
				break
			_move_mouse(point)
			await get_tree().create_timer(1.0 / NativeClock.HZ).timeout
		else:
			stalled_retries = 0
	if attempts_used >= 18:
		_exec_log("attempts_exhausted", action, 18, d)
	_dispatching = false
	_executing_card_action = false

func _top_embedded_subwindow() -> Window:
	if get_tree() == null or get_tree().root == null:
		return null
	var wins := get_tree().root.get_embedded_subwindows()
	for i in range(wins.size() - 1, -1, -1):
		var w: Window = wins[i]
		if is_instance_valid(w) and w.visible:
			return w
	return null

func _scene_to_viewport(point: Vector2) -> Vector2:
	if Game.has_active_root_dialog():
		return point
	if is_instance_valid(Game._screen_host) and Game._screen_host.has_method("duel_transform"):
		return Game._screen_host.duel_transform() * point
	if is_instance_valid(Game._screen) and Game._screen.is_inside_tree():
		return Game._screen.get_global_transform_with_canvas() * point
	return point


func _dispatch_mouse(ev: InputEventMouse) -> void:
	if get_tree() == null:
		return
	ev.device = InputEvent.DEVICE_ID_EMULATION
	ev.set_meta("platform_touch", true)
	if is_instance_valid(Game._screen) and Game._screen.get("_duel") != null:
		PointerGlide.cancel()
		Game._screen._duel.ui_key_cursor = false
	var vp := _target_viewport()
	if vp == null:
		return
	if vp == get_tree().root:
		var subwin := _top_embedded_subwindow()
		if subwin != null and subwin is Popup:
			var rect := Rect2(Vector2(subwin.position), Vector2(subwin.size))
			if rect.has_point(ev.position):
				var local_ev: InputEventMouse = ev.duplicate()
				local_ev.position = ev.position - Vector2(subwin.position)
				local_ev.global_position = local_ev.position
				subwin.push_input(local_ev, true)
			elif ev is InputEventMouseButton and ev.pressed:
				subwin.hide()
			return
	if vp != get_tree().root:
		Game._input(ev)
	# push_input(..., true) toma el punto en coordenadas del viewport de destino. En la ventana raiz
	# eso es espacio de ventana, y ahi el consumidor (editor de mazos, 70b1ba8e) lo vuelve a pasar a
	# lienzo con su propio get_global_transform_with_canvas(). En un SubViewport el mismo argumento
	# es el lienzo del juego (800x600): convertir ahi sumaba el desplazamiento del contenedor de
	# duel_margins y escalaba 1.33x, y el tablero, la pantalla de modo y el titulo probaban el punto
	# de ventana contra rects de escena (celdas device_path_test 18F/12P, mode_rows_test 4F/12P).
	var out: InputEventMouse = ev.duplicate()
	out.position = _scene_to_viewport(ev.position) if vp == get_tree().root else ev.position
	out.global_position = out.position
	vp.push_input(out, true)

func _move_mouse(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = _scene_point(point)
	motion.global_position = motion.position
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT if _pressed_button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT if _pressed_button == MOUSE_BUTTON_RIGHT else 0
	_dispatch_mouse(motion)

func _dispatch_click(button: MouseButton, point: Vector2, pile_request := -1) -> void:
	if get_tree() == null:
		_dispatching = false
		return
	var generation := _generation
	var joey_pile := pile_request >= 0 and Game.current_game == "joey"
	if joey_pile and pile_request != _pile_request: return
	_dispatching = not joey_pile
	_move_mouse(point)
	if pile_request >= 0:
		await get_tree().create_timer(1.5 / NativeClock.HZ).timeout
		if joey_pile:
			var deadline := Time.get_ticks_msec() + JOEY_PILE_TIMEOUT_MS
			while generation == _generation and pile_request == _pile_request:
				var scene: Node = Game._screen
				if not is_instance_valid(scene) or scene.get("_duel") == null or scene.get("_visual") == null:
					_dispatching = false
					return
				if not scene._visual.busy() and scene._waiting_for_player() \
						and (scene._duel.m.u16(0xa1340a) & JOEY_VIEW_PILE_ACTION) != 0:
					break
				if Time.get_ticks_msec() >= deadline:
					_dispatching = false
					return
				await get_tree().process_frame
			if generation != _generation or pile_request != _pile_request:
				_dispatching = false
				return
	else:
		await get_tree().process_frame
		await get_tree().create_timer(1.5 / NativeClock.HZ).timeout
	if generation != _generation:
		_dispatching = false
		return
	if button == MOUSE_BUTTON_LEFT and pile_request < 0 and PlatformInput._normal_duel_active() and is_instance_valid(Game._screen) and not _duel_result_active(Game._screen) and Game._screen.get("_duel") != null and not _target_selection(Game._screen):
		var hit_id: String = _card_identity(point)
		if hit_id.begins_with("duel:") and _has_right_action(point):
			var live_actions: Array[int] = _extract_actions(Game._screen._duel)
			if live_actions.is_empty() and hit_id == "duel:0:13:0:0" and _can_surrender_deck(Game._screen):
				live_actions = [9]
			if not live_actions.is_empty():
				_dispatching = false
				_touch_card = hit_id
				_selected_card = hit_id
				_actions = live_actions
				_show_at(point)
				return
	_dispatching = true
	_press(button, point)
	await get_tree().process_frame
	await get_tree().create_timer(1.5 / NativeClock.HZ).timeout
	_release(point)
	_dispatching = false

func _dispatch_help_click(point: Vector2) -> void:
	if get_tree() == null:
		_dispatching = false
		return
	var generation := _generation
	_dispatching = true
	_move_mouse(point)
	await get_tree().create_timer(1.5 / NativeClock.HZ).timeout
	if generation != _generation or not is_instance_valid(Game._screen) or Game._screen.get("_duel") == null:
		_dispatching = false
		return
	var scene: Node = Game._screen
	var d = scene._duel
	var live_actions: Array[int] = _extract_actions(d)
	if not live_actions.is_empty() and _has_right_action(point):
		_dispatching = false
		_actions = live_actions
		_selected_card = _card_identity(point)
		_show_at(point)
		return
	if _has_right_action(point) and d.m.u16(0xa1340a) == 0 and int(d.cursor_action) == 0:
		_press(MOUSE_BUTTON_LEFT, point)
		await get_tree().create_timer(1.5 / NativeClock.HZ).timeout
		_release(point)
	_dispatching = false

func _press(button: MouseButton, point: Vector2) -> void:
	_pressed_button = button
	var press := InputEventMouseButton.new()
	press.position = _scene_point(point)
	press.global_position = press.position
	press.button_index = button
	press.button_mask = MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	press.pressed = true
	_dispatch_mouse(press)

func _release(point: Vector2 = _target) -> void:
	if _pressed_button == MOUSE_BUTTON_NONE: return
	var release := InputEventMouseButton.new()
	release.position = _scene_point(point)
	release.global_position = release.position
	release.button_index = _pressed_button
	release.pressed = false
	_dispatch_mouse(release)
	_pressed_button = MOUSE_BUTTON_NONE

func _scroll_candidate(point: Vector2) -> void:
	_scroll_kind = ""
	_scroll_node = null
	_scrolling = false
	_scroll_amount = 0.0
	_scroll_value_f = 0.0
	_scroll_axis = ""
	_scroll_armed = false
	if Game.has_active_root_dialog():
		_scroll_last = point
		_scroll_node = _scroll_control(get_tree().root, point)
		if _scroll_node != null:
			_scroll_kind = "control"
		return
	_scroll_last = _scene_point(point)
	var scene: Node = Game._screen
	if not is_instance_valid(scene):
		return
	var path: String = _screen_script_path()
	var local := _scroll_last
	if path.ends_with("deck_editor.gd"):
		if is_instance_valid(scene._modal):
			var modal_scr: Script = scene._modal.get_script()
			var modal_path: String = str(modal_scr.resource_path) if modal_scr != null else ""
			if modal_path.ends_with("deck_warning_dialog.gd"):
				var body: Control = scene._modal._body.get_parent()
				if body.get_global_rect().has_point(local):
					_scroll_kind = "bar"
					_scroll_node = scene._modal._scroll
			elif modal_path.ends_with("deck_file_dialog.gd") and scene._modal._list_rect.has_point(local - scene._modal.position):
				_scroll_kind = "files"
				_scroll_node = scene._modal
			return
		# La barra de la bolsa va ANTES que la bolsa porque esta dentro de su zona (x 777 sobre
		# ZONE_BAG_X 680): sin esta rama el dedo sobre la barra se tomaba por un arrastre de la
		# lista, que anda a 32 px por fila, y el boton no se movia nunca - que es exactamente lo
		# que se ve como "la barra no responde al arrastre". El rectangulo crece 10 px porque el
		# nativo mide 13-16 px de ancho y eso no se acierta con un dedo.
		if is_instance_valid(scene._trunk_bar) and scene._trunk_bar.hit_rect().grow(10.0).has_point(local - scene._trunk_bar.position):
			_scroll_kind = "trunkbar"
			_scroll_node = scene._trunk_bar
		elif local.x < 224 and local.y >= 370 and is_instance_valid(scene._detail_scroll):
			_scroll_kind = "bar"
			_scroll_node = scene._detail_scroll
		elif not scene._swap and scene._zone_at(local) == scene.BAG and scene._button_at(local) == "":
			_scroll_kind = "bag"
			_scroll_node = scene
	elif path.ends_with("card_list.gd"):
		if scene._text_clip.get_rect().has_point(local):
			if scene.has_method("_scroll_text"):
				_scroll_kind = "text"
				_scroll_node = scene
			else:
				_scroll_kind = "bar"
				_scroll_node = scene._scroll
		elif scene.has_method("_hit_slot"):
			if scene._hit_slot(local) != -1:
				_scroll_kind = "pages"
				_scroll_node = scene
		elif scene._hit(Vector2i(local)) >= 0 and scene._hit(Vector2i(local)) < scene.PER_PAGE:
			_scroll_kind = "pages"
			_scroll_node = scene
	elif PlatformInput._normal_duel_active():
		var list: Node = scene._list_window
		if is_instance_valid(list) and list.has_scroll and Rect2(Vector2(list.center) - Vector2(list.size) / 2, Vector2(list.size)).has_point(local):
			_scroll_kind = "list"
			_scroll_node = list
	if _scroll_kind == "":
		_scroll_node = _scroll_control(scene, local)
		if _scroll_node != null: _scroll_kind = "control"

func _scroll_control(node: Node, point: Vector2) -> Node:
	for child in node.get_children():
		var found := _scroll_control(child, point)
		if found != null: return found
	if node is ScrollContainer and node.is_visible_in_tree() and node.get_global_rect().has_point(point): return node
	return null

## True while the finger has not left the slop around where it went down.
func _within_slop(point: Vector2) -> bool:
	return (_scene_point(point) - _scene_point(_start)).length() < TAP_SLOP


## Igual que _within_slop() con el umbral del arrastre, que es mayor: entre los dos numeros el gesto
## sigue siendo un toque y ya no abre un arrastre.
func _within_drag_slop(point: Vector2) -> bool:
	return (_scene_point(point) - _scene_point(_start)).length() < DRAG_SLOP

## True while the finger is still over the card it went down on. The deck editor's cards are
## 50x72, so a thumb that drifts past TAP_SLOP is usually still on the same card and has nothing
## to drag: the drag it used to start picked the card up and dropped it back where it started, so
## the gesture selected nothing and showed nothing (measured 13 Dec 13:52 - a 20 px drift left the
## detail panel on the previous card, no selection, and no list movement at all). A finger that
## really leaves the card still starts the drag, and a scroll is decided before this is asked.
func _still_on_pressed_card(point: Vector2) -> bool:
	if not _deck_touch or not is_instance_valid(Game._screen) or not Game._screen.has_method("_hit_at"):
		return false
	var pressed: Dictionary = Game._screen._hit_at(_scene_point(_start))
	var now: Dictionary = Game._screen._hit_at(_scene_point(point))
	return not pressed.is_empty() and not now.is_empty() and int(pressed.get("key", 0)) == int(now.get("key", 0))

## Where a tap lands: the PRESS point, unless the gesture became a scroll. TAP_SLOP is not the test,
## because it is not the threshold that decides the gesture: a card in a duel ignores every move under
## 32 px (see the move handler), so a thumb that drifts between 16 and 32 px is still making a tap -
## and aiming it at the lift point put the tap on the neighbouring card. A real drag never reaches
## here: the release branch takes `_drag_starting` first and drops at `_target`.
func _tap_point() -> Vector2:
	return _target if _scrolling else _start

## True when this drag moved the list. A drag is a scroll only once the list has actually moved:
## latching on distance alone declared a scroll at TAP_SLOP while the list only moves in 32 px
## steps, so a finger that drifted between 16 and 31 px scrolled nothing AND had its tap thrown
## away by the release (`if _scrolling: return`) - the gesture did nothing at all, which is what a
## tap on a card looked like on a phone (measured 13 Dec 13:44: a 20 px drift left the detail panel
## on the previous card, no selection, and the list unmoved).
func _scroll_drag(point: Vector2) -> bool:
	if _scroll_kind == "" or not is_instance_valid(_scroll_node): return false
	var local := _scene_point(point)
	var distance := local - _scene_point(_start)
	var horizontal := _scroll_kind in ["pages", "list"]
	if not _scrolling:
		if distance.length() < TAP_SLOP: return true
		if _scroll_kind == "bag" and absf(distance.x) > absf(distance.y):
			_scroll_kind = ""
			return false
		_scroll_axis = "x" if horizontal and absf(distance.x) > absf(distance.y) else "y"
	var delta := _scroll_last - local
	_scroll_last = local
	var moved := false
	match _scroll_kind:
		"trunkbar":
			# El pulgar sigue al dedo: un pixel de dedo, un pixel de boton, y el valor recorre lo
			# mismo que el boton. El primer evento solo arma el arrastre: entre la pulsacion y el
			# primer movimiento fuera del umbral hay TAP_SLOP pixeles que no son intencion de mover
			# nada, y sumarlos daba un salto de decenas de filas al empezar.
			if not _scroll_armed:
				_scroll_armed = true
				_scroll_last = local
				return true
			_scroll_amount += delta.y
			var bar_px := int(_scroll_amount)
			_scroll_amount -= bar_px
			if bar_px != 0:
				var span := float(_scroll_node.thumb_span())
				_scroll_value_f += -float(bar_px) * float(_scroll_node.maximum) / span
				var wanted := int(round(_scroll_value_f))
				var before: int = _scroll_node.value
				_scroll_node.set_value(wanted)
				_scroll_value_f += float(_scroll_node.value - wanted)
				moved = _scroll_node.value != before
		"bar", "control":
			_scroll_amount += delta.y
			var pixels := int(_scroll_amount)
			_scroll_amount -= pixels
			if _scroll_kind == "bar":
				var was: float = _scroll_node.value
				_scroll_node.set_value(_scroll_node.value + pixels)
				moved = _scroll_node.value != was
			else:
				var was_row: int = _scroll_node.scroll_vertical
				_scroll_node.scroll_vertical += pixels
				moved = _scroll_node.scroll_vertical != was_row
		"text":
			_scroll_node._scroll_text(delta.y)
			moved = true
		_:
			_scroll_amount += delta.x if _scroll_axis == "x" else delta.y
			var pitch := 80.0 if _scroll_kind == "pages" else 32.0
			while absf(_scroll_amount) >= pitch:
				var step := 1 if _scroll_amount > 0 else -1
				_scroll_amount -= step * pitch
				if _scroll_kind == "pages":
					if _scroll_node.has_method("_turn_page"): _scroll_node._turn_page(step)
					else:
						var page := clampi(_scroll_node._page + step, 0, maxi(0, _scroll_node._pages - 1))
						if page != _scroll_node._page: _scroll_node._set_page(page, step > 0)
				elif _scroll_kind == "bag": _scroll_node._trunk_scroll = clampi(_scroll_node._trunk_scroll + step, 0, maxi(0, _scroll_node._view.size() - _scroll_node.TRUNK_ROWS))
				elif _scroll_kind == "files":
					_scroll_node._scroll = clampi(_scroll_node._scroll + step, 0, maxi(0, _scroll_node._files.size() - _scroll_node._visible_rows()))
					_scroll_node.queue_redraw()
				else:
					_scroll_node.row = clampi(_scroll_node.row + step, _scroll_node.row_min, _scroll_node.row_max)
					_scroll_node.queue_redraw()
				moved = true
	if moved and not _scrolling:
		_scrolling = true
		_selected_card = ""
		_menu.hide()
		_release()
	return true

## LA MANO ES LA RESPUESTA CON UNA LISTA ABIERTA (2026-12-20). El motor abre la lista de seleccion
## pidiendo una carta de la mano (list_open.loc = 11) y dibuja la ventana encima. Hasta hoy la identidad
## de carta exigia las dos ventanas cerradas, asi que con la ventana arriba el toque sobre la mano no era
## ni una carta, y la peticion no se podia contestar: el duelo se quedaba ahi. Se abre SOLO para la fila
## de la mano del jugador y SOLO cuando la lista abierta pide la mano; cualquier otra ventana, cualquier
## otro loc, sigue como estaba.
func _hand_list_open(scene: Node) -> bool:
	if not is_instance_valid(scene) or scene.get("_duel") == null:
		return false
	var d = scene._duel
	if d.list_open.is_empty():
		return false
	return int(d.list_open.get("loc", -1)) == 11


func _card_identity(point: Vector2) -> String:
	if Game.has_active_root_dialog():
		return ""
	var scene: Node = Game._screen
	if not is_instance_valid(scene):
		return ""
	var path: String = _screen_script_path()
	var at := _scene_point(point)
	if path.ends_with("deck_editor.gd") and scene._modal == null:
		var hit: Dictionary = scene._hit_at(at)
		if not hit.is_empty(): return "deck:%s" % hit["key"]
	var hand_list := _hand_list_open(scene)
	if PlatformInput._normal_duel_active() and not _duel_result_active(scene) and scene._duel != null \
			and (hand_list or (scene._duel.dialog_open.is_empty() and scene._duel.list_open.is_empty() and not _target_selection(scene))):
		var hit: Dictionary = scene._hit_card(at)
		if not hit.is_empty():
			if hand_list:
				# Con la lista pidiendo la mano, solo la mano del jugador es una respuesta: una carta del
				# tablero, una ficha o la propia ventana siguen sin identificarse.
				if int(hit.get("p", -1)) == 0 and int(hit["loc"]) == 11:
					return "duel:0:11:%s:%s" % [hit["i"], hit["id"]]
				return ""
			if int(hit["loc"]) == 13 and int(hit.get("p", -1)) == 0:
				return "duel:0:13:0:0"
			if int(hit["loc"]) >= 12: return "pile"
			return "duel:%s:%s:%s:%s" % [hit["p"], hit["loc"], hit["i"], hit["id"]]
	return ""

func _finish_card_tap(point: Vector2) -> void:
	if _touch_card.begins_with("duel:"):
		var scene: Node = Game._screen
		if _hand_list_open(scene):
			# La lista pide una carta de la mano y el jugador ha tocado una: el toque ES la respuesta. Ni
			# vista previa ni menu de acciones, que es lo que convertia la respuesta en otro callejon.
			_dispatch_click.call_deferred(MOUSE_BUTTON_LEFT, point)
			return
		_preview_duel_card(point)
		# THE DEFAULT IS THE REFERENCE BUILD, and it was observed rather than assumed: on the build the
		# player calls good, a tap on one of his own cards SELECTS it and opens its detail and stops
		# there - a second tap leaves it selected and in hand, an empty zone does nothing, and a field
		# card shows that its position is already set. Across eight runs no single tap committed
		# anything; a DRAG out of the hand is what commits (a monster summons face up, a spell or trap
		# is set face down, and the drop need not land on the exact zone). So this returns here.
		# With the switch ON nothing below changes: the menu, the help click and the engine's own
		# windows are exactly what they were. _no_engine_window() keeps the engine's questions: a
		# discard or a selection still takes the tap.
		if _own_hand_card():
			# THE REFERENCE ENDS AT _show_at, and so does this now. Its tap path is _begin_touch ->
			# _finish_card_tap -> _show_at and it has none of our doors: no help click, no window test,
			# no switch deciding whether a menu exists. A tap on a card in his own hand raises the menu,
			# full stop - that is what he means by "there are no menus to summon, to activate". The
			# window test and the mask are not consulted here because they were the reason the menu
			# went missing in states nobody enumerated.
			_selected_card = _touch_card
			_show_at(point)
			return
		if _duel_result_active(scene) or (is_instance_valid(scene) and _target_selection(scene)):
			# THE SECOND DOOR (18 Dec, after he confirmed the switch is OFF and it still played, and
			# then narrowed it: «مش دايماً، أحياناً»). While _target_selection() answers true the tap
			# never reaches the guard below - THIS branch is the one that fires, and it sent a raw
			# click at the card, which the engine answered by playing it. That is also why the report
			# is intermittent and why a quiet seeded Main Phase never reproduced it. Off, a tap on a
			# card in his OWN HAND stops here too: whatever the engine thinks is open, one touch does
			# not play it.
			if _own_hand_card():
				_selected_card = _touch_card
				_show_at(point)
				return
			_dispatch_click.call_deferred(MOUSE_BUTTON_LEFT, point)
			return
		if _actions.is_empty() and is_instance_valid(scene) and scene._duel != null and _has_right_action(point):
			var live_actions: Array[int] = _extract_actions(scene._duel)
			if live_actions.is_empty() and _touch_card == "duel:0:13:0:0" and _can_surrender_deck(scene):
				live_actions = [9]
			if not live_actions.is_empty():
				_actions = live_actions
			elif not _card_prepared:
				_pending_release = true
				_prepare_card(point)
				return
		if not _actions.is_empty():
			_selected_card = _touch_card
			_show_at(point)
			return
		_selected_card = _touch_card
		if is_instance_valid(scene) and not _response_selection(scene) and _touch_card.begins_with("duel:0:"):
			# A tap on a card the player OWNS stops here unless he has switched the engine
			# click back on. What this branch sends is a real click at the card, and until 17 Dec it was
			# spent on the step that saw it: a step that popped nothing dropped it, so a tap on a card
			# whose action the probe had not seen yet did nothing. A press is now held until a step
			# reads it (dbcd2218, patch 17), so the same click lands on a LATER step - by then the card
			# has an action the tap never saw, and one touch plays it. His report, 18 Dec:
			# «الكرت بيتفعل اول ما يتلمس». Off is the default and the old behaviour: preview and menu,
			# never a click.
			if _own_hand_card():
				# The reference has no help click at all, so nothing depends on this one playing a card
				# without a menu. With the switch off it raises the menu instead - the same end the
				# reference reaches, on the door that used to press and release the button on the card.
				_selected_card = _touch_card
				_show_at(point)
				return
			_dispatch_help_click.call_deferred(point)
		return
	if _deck_touch:
		var scene: Node = Game._screen
		if is_instance_valid(scene) and scene.has_method("handle_mobile_card_tap"):
			scene.handle_mobile_card_tap(_scene_point(point))
		return
	_dispatch_click.call_deferred(MOUSE_BUTTON_LEFT, point)

func _material_selection(scene: Node) -> bool:
	if scene._duel == null: return false
	var action: int = scene._duel.m.u32(0xa13408)
	return (action & 2) != 0

func _response_selection(scene: Node) -> bool:
	if scene._duel == null: return false
	var d = scene._duel
	if not d.dialog_open.is_empty() or not d.list_open.is_empty(): return false
	if d.get("engine") != null and d.engine.get("m") != null:
		var jm = d.engine.m
		var flags: int = jm.u32(0xa58260)
		var state: int = jm.u32(0xa55ce8)
		var sp_priority: bool = (jm.u32(0xa55c84) & 0x10000) == 0 and (jm.u8(0xa55c88) & 1) == 0 and jm.u16(0xa55c84) == 0 and (state & 0x2000) != 0
		if (sp_priority or (flags & 0x20000) != 0) and ((state >> 5) & 63) == 10: return true
		var sp_chain: bool = (jm.u32(0xa55c84) & 0x10000) != 0 and ((jm.u16(0xa55c86) & 0xfe) >> 1) in [12, 14]
		if (sp_chain or (flags & 0x8000) != 0) and (state & 31) == 10: return true
		if (flags & 0x200) != 0 and (jm.u8(0xa55cea) & 127) == 2: return true
		return false
	var m = d.m
	if (m.u8(0xa16092) & 0x40) != 0 and m.u8(0xa16091) == 10: return true
	if (m.u8(0xa15fce) & 1) != 0 and (m.u8(0xa15fce) >> 1) in [12, 14] and m.u8(0xa16090) == 10: return true
	if (m.u16(0xa16092) >> 9) == 2 and (m.u32(0xa15a44) & 0x8000) != 0: return true
	return false

func _target_selection(scene: Node) -> bool:
	if scene._duel == null: return false
	var d = scene._duel
	if not d.dialog_open.is_empty() or not d.list_open.is_empty():
		return false
	if int(d.get("ui_target_selection_mask")) != 0 and not _response_selection(scene):
		return true
	var m = d.m
	if _material_selection(scene):
		return true
	if (m.u8(0xa15fce) & 1) != 0 and m.u8(0xa15fe0) in [0x78, 0x7d, 0x7e, 0x7f, 0x80]:
		return true
	if (m.u16(0xa13412) & 0x200) != 0:
		var act: int = m.u16(0xa13414) & 0x3f
		var step: int = m.u8(0xa13426)
		if (act == 17 and step == 2) or (act in [6, 7, 13, 16, 20] and step == 1) or act == 19:
			return true
	if d.get("engine") != null and d.engine.get("m") != null:
		if m.u8(0xa15fe5) != 0:
			return true
		var jm = d.engine.m
		var local_turn: bool = (m.u8(0xa133f2) & 1) == 0
		var turn_phase: int = (jm.u8(0xa577fa) >> 1) & 7
		if local_turn and turn_phase == 3 and jm.u8(0xa577fb) == 2 and jm.u8(0xa577fc) in [3, 20, 30, 100]:
			return true
		if local_turn and jm.u8(0xa577fd) == 1 and jm.u8(0xa577ff) == 122:
			return true
		var req: int = jm.u32(0xa57810)
		var local_p: int = int(d.local_native_player) if d.get("local_native_player") != null else 0
		if (req & 2) != 0 and ((req >> 2) & 1) == local_p:
			var req_kind: int = (req >> 3) & 0x3f
			var req_step: int = (req >> 9) & 0x1f
			if (req_kind == 8 and req_step == 2) or (req_kind in [5, 6, 17] and req_step in [1, 2]):
				return true
		return false
	var effect_running: bool = ((m.u8(0xa15fce) & 1) != 0 and (m.u8(0xa15fce) >> 1) in [3, 5]) or ((m.u32(0xa15a44) & 0x8000) != 0 and (m.u16(0xa16092) >> 9) in [4, 5])
	if effect_running and m.u8(0xa15fe5) != 0:
		return true
	var human_turn: bool = (m.u8(0xa133f2) & 1) == 0
	var phase: int = (m.u8(0xa133f2) >> 1) & 7
	var substep: int = (m.u16(0xa133f2) >> 7) & 0xff
	if human_turn and phase == 3 and substep == 2 and m.u8(0xa133f4) in [3, 20, 30, 100]:
		return true
	if human_turn and phase == 1 and m.u8(0xa133fc) == 122:
		return true
	return false

func _ui_label(kind: String) -> String:
	var lang: String = Assets.lang if is_instance_valid(Assets) else "e"
	if lang == "a":
		match kind:
			"close": return "✕ إغلاق"
			"done": return "✓ تم"
			"undo": return "↩ تراجع"
			"choose_action": return "اختر الإجراء"
			"next_filter": return "الفلتر التالي"
			"prev_filter": return "الفلتر السابق"
			"select": return "اختيار"
			"drop": return "إفلات البطاقة"
			"sort": return "ترتيب"
			_: return "✕ إلغاء"
	if lang == "s":
		match kind:
			"close": return "✕ Cerrar"
			"done": return "✓ Listo"
			"undo": return "↩ Deshacer"
			"choose_action": return "Elige acción"
			"next_filter": return "Siguiente filtro"
			"prev_filter": return "Filtro anterior"
			"select": return "Seleccionar"
			"drop": return "Soltar selección"
			"sort": return "Ordenar"
			_: return "✕ Cancelar"
	match kind:
		"close": return "✕ Close"
		"done": return "✓ Done"
		"undo": return "↩ Undo"
		"choose_action": return "Choose action"
		"next_filter": return "Next filter"
		"prev_filter": return "Previous filter"
		"select": return "Select"
		"drop": return "Drop card"
		"sort": return "Sort"
		_: return "✕ Cancel"

func _cancel_context() -> String:
	var scene: Node = Game._screen
	if not is_instance_valid(scene) or not PlatformInput._normal_duel_active() or scene._duel == null:
		return ""
	if _menu.visible:
		return "menu"
	var d = scene._duel
	if not d.list_open.is_empty():
		var lw: Node = scene._list_window
		if is_instance_valid(lw) and not lw.closing:
			if lw.mode == 0:
				return "close"
			if lw.native_selection:
				return "done" if lw.allow_early_close and lw.marks > 0 else ""
			if lw.mode in [2, 3] and lw.marks > 0:
				return "undo"
		return ""
	if not d.dialog_open.is_empty():
		if d.dialog_open.get("closing", false):
			return ""
		var dtype := int(d.dialog_open.get("type", 0))
		if dtype in [8, 9]:
			return "cancel"
		if dtype == 3 and int(d.dialog_open.get("default", -1)) >= 0:
			return "cancel"
		return ""
	if scene._visual != null and scene._visual.busy():
		return ""
	if _target_selection(scene) or _response_selection(scene):
		return "cancel"
	return ""

## Identidad de la pregunta que tiene abierto el boton de cancelar. La esquina se decide UNA vez por
## pregunta y se mantiene: `avoid_top_hand` sale de estado del motor que puede alternar cada fotograma
## (bit 0x10000 de ui_target_selection_mask, o el descubierto de la mano rival), y recalcularlo por
## fotograma hacia que el boton saltara de esquina en esquina a 30 Hz en el movil. Una pregunta nueva
## (otro tipo, otro mensaje, otra lista) vuelve a decidir la esquina.
var _cancel_corner_key := ""
var _cancel_corner_bottom := false

func _cancel_corner_signature(ctx: String) -> String:
	var scene: Node = Game._screen
	if not is_instance_valid(scene) or scene.get("_duel") == null:
		return ctx
	var d = scene._duel
	# `executed` is the engine's command counter: it does not move inside one prompt and has moved by
	# the time a new one opens, so two prompts with the same type and message still get their own corner.
	if not d.dialog_open.is_empty():
		return "%s|dlg%s|msg%s|n%d" % [ctx, str(d.dialog_open.get("type", 0)), str(d.dialog_open.get("msg", -1)), int(d.executed)]
	if not d.list_open.is_empty():
		return "%s|list%d|n%d" % [ctx, d.list_open.size(), int(d.executed)]
	return "%s|n%d" % [ctx, int(d.executed)]


func _update_cancel_button() -> void:
	var ctx := _cancel_context()
	if ctx == "":
		_cancel_btn.hide()
		_cancel_corner_key = ""
		return
	_cancel_btn.text = _ui_label(ctx if ctx in ["close", "done", "undo"] else "cancel")
	var bounds := get_viewport().get_visible_rect()
	var key := _cancel_corner_signature(ctx)
	if key != _cancel_corner_key:
		_cancel_corner_key = key
		var avoid_top_hand := false
		var scene: Node = Game._screen
		if ctx == "cancel" and is_instance_valid(scene) and scene.get("_duel") != null:
			var d = scene._duel
			var mask := int(d.get("ui_target_selection_mask"))
			if (mask & 0x10000) != 0 or (d.has_method("hand_face_up") and d.hand_face_up(1)):
				avoid_top_hand = true
		_cancel_corner_bottom = avoid_top_hand
	if _cancel_corner_bottom:
		_cancel_btn.position = Vector2(bounds.position.x + 12.0, bounds.end.y - _cancel_btn.size.y - 12.0)
	else:
		_cancel_btn.position = Vector2(bounds.end.x - _cancel_btn.size.x - 14.0, bounds.position.y + 12.0)
	_cancel_btn.show()

func _trigger_cancel() -> void:
	var ctx := _cancel_context()
	_menu.hide()
	_selected_card = ""
	_touch_card = ""
	_touch_active = false
	_preparing = false
	_pending_release = false
	_release()
	if ctx in ["", "menu"]:
		return
	# Cuadro de niveles ritual (8/9): no tiene botones, asi que el clic derecho no le llega y el
	# jugador quedaba encerrado. Se cancela en el motor y se le devuelve lo ya ofrecido.
	if ctx == "cancel":
		var scene: Node = Game._screen
		if is_instance_valid(scene) and scene.get("_duel") != null:
			var d = scene._duel
			var dt := int(d.dialog_open.get("type", 0)) if not d.dialog_open.is_empty() else 0
			if dt in [8, 9] and d.has_method("abort_ritual_selection") and d.abort_ritual_selection():
				_update_cancel_button()
				return
			# Ventana de respuesta ("Chain another card?" Si -> elegir carta): el clic derecho sin
			# carta bajo el cursor solo vuelve a la misma pregunta Si/No, asi que Cancelar contesta
			# No y la cadena se resuelve (lo mismo que ya hacia el boton No del cuadro).
			if d.has_method("decline_response") and d.decline_response():
				_update_cancel_button()
				return
	var bounds := get_viewport().get_visible_rect()
	_dispatch_click.call_deferred(MOUSE_BUTTON_RIGHT, bounds.position + Vector2(4, 4))

## Which Tribute the state machine is asking the player for, as the phone hint names it. "" means this
## state asks for nothing and the hint stays hidden.
## STATES 6 AND 0x60 ARE THE THIRD PICK AND THEY WERE MISSING. State 6 decides that a third Tribute is
## needed (duel_port_l.gd, the `6:` arm) and state 0x60 takes the pick (the `0x60:` arm); the walk for a
## three-Tribute summon is 3 -> 4 -> 6 -> 0x60 -> 0x61. Neither state was in this list, so at the exact
## moment the Gods and 2503 ask for a third monster the hint hid and the board sat still with nothing on
## screen - which is what he reported as the duel stopping. The old label also stuck: the ternary chain
## said "second Tribute" for every state that was not 2/3 or 10/11, so the label that did survive the
## transition was the wrong one. Both are fixed by deciding the text from the state that is drawn.
static func tribute_hint_key(state: int) -> String:
	match state:
		2, 3: return "first"
		4, 5: return "second"
		6, 0x60: return "third"
		10, 11: return "one"
	return ""

static func tribute_hint_text(key: String, lang: String) -> String:
	if lang == "a":
		match key:
			"one": return "اضغط على وحش للتضحية به"
			"first": return "اختر التضحية الأولى"
			"second": return "اختر التضحية الثانية"
			"third": return "اختر التضحية الثالثة"
	elif lang == "s":
		match key:
			"one": return "Toca un monstruo para sacrificarlo"
			"first": return "Selecciona el primer sacrificio"
			"second": return "Selecciona el segundo sacrificio"
			"third": return "Selecciona el tercer sacrificio"
	match key:
		"one": return "Tap a monster to Tribute"
		"first": return "Select first Tribute"
		"second": return "Select second Tribute"
		"third": return "Select third Tribute"
	return ""

func _update_tribute_hint() -> void:
	_tribute_hint.hide()
	var scene: Node = Game._screen
	if not is_instance_valid(scene) or not PlatformInput._normal_duel_active() or scene._duel == null: return
	var d = scene._duel
	var action: int = d.m.u32(0xa13408)
	if not _material_selection(scene) or ((action >> 2) & 15) not in [0, 4] or not d.dialog_open.is_empty(): return
	var state: int = d.m.u8(0xa1340d)
	var pick: String = tribute_hint_key(state)
	if pick == "": return
	_tribute_hint.text = tribute_hint_text(pick, Assets.lang if is_instance_valid(Assets) else "e")
	var bounds := get_viewport().get_visible_rect()
	_tribute_hint.position = bounds.position + Vector2(4, 8)
	_tribute_hint.size = Vector2(bounds.size.x - 8, 36)
	_tribute_hint.show()
