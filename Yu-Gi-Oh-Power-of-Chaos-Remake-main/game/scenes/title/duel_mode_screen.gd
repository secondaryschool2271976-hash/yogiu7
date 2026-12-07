extends Node2D
## Pantalla de modo de duelo: se abre al elegir "وضع المبارزة" en el menu principal y ofrece las
## dos formas de jugar que ya existen detras de las filas del menu de duelo: una sola mbaraza
## (Game.start_normal_duel(game)) y la partida completa de tres (start_normal_duel(game, 1)).
##
## No rehace nada del juego: emite la accion y title_screen la enruta a lo que ya corria desde
## las filas "single" y "tournament" de DUEL_ITEMS. La tercera fila lleva al menu de duelo
## original, que conserva repeticiones, tutorial y LAN.
##
## Va como hijo del title_screen y se guarda en su _modal mientras esta visible: asi el menu de
## detras no recibe teclado ni raton (title_screen._unhandled_input y _retail_input salen cuando
## _modal no es null), y esta pantalla consume su propia entrada en _unhandled_input.

signal chosen(action: String)

## Tall enough for the difficulty row on top of the four entries: the panel grows, the row is
## never buried inside another menu.
const PANEL := Rect2(136, 128, 528, 372)
## The five entries the removed selector had (0e1f0c7^), with the auto one reworded because there
## are two progressions now. The eight nl1..nl8 shortcuts are deliberately not here: they were
## level taps, not difficulty.
const TIER_OPTIONS := [
	{"id": "auto", "a": "تلقائي (يمشي على التدرج)", "s": "Automático (sigue la escala)", "e": "Auto (walks the ladder)"},
	{"id": "easy", "a": "سهل (مبتدئ)", "s": "Fácil (Principiante)", "e": "Easy (Beginner)"},
	{"id": "normal", "a": "متوسط (عادي)", "s": "Normal", "e": "Normal"},
	{"id": "hard", "a": "صعب (محترف)", "s": "Difícil (Pro)", "e": "Hard (Pro)"},
	{"id": "expert", "a": "أسطوري (أقصى صعوبة)", "s": "Experto (Máximo)", "e": "Expert (Master)"},
]
const ROW_W := 472.0
const BIG_H := 64.0
const SMALL_H := 38.0
const BACK_H := 34.0

var game := "yugi"
var _sel := 0
var _rows: Array[Dictionary] = []
## The difficulty picker: a list over the panel, opened from row 1.
var _picking := false
var _pick_sel := 0
## The level line comes from the strip's own short form, so this screen and the board badge cannot
## disagree. It is the only place here that reads the counter.
var _level_strip: Node = null


func setup(game_id: String) -> void:
	game = game_id
	var ar := Assets.lang == "a"
	var es := Assets.lang == "s"
	_rows = [
		{
			"action": "difficulty",
			"title": "مستوى صعوبة الخصم" if ar else ("Dificultad del rival" if es else "Opponent difficulty"),
			"sub": _tier_label(),
			"h": 50.0,
		},
		{
			"action": "single",
			"title": "مبارزة فردية" if ar else ("Duelo único" if es else "Single duel"),
			"sub": "مبارزة واحدة ضد الخصم" if ar else ("Un duelo contra el rival" if es else "One duel against the rival"),
			"h": BIG_H,
		},
		{
			"action": "tournament",
			"title": "مباراة كاملة" if ar else ("Partida completa" if es else "Full match"),
			"sub": "ثلاث مباريات متتالية" if ar else ("Tres duelos seguidos" if es else "Three duels in a row"),
			"h": BIG_H,
		},
		{
			"action": "options",
			"title": "خيارات المبارزة" if ar else ("Opciones de duelo" if es else "Duel options"),
			"sub": "إعادة المبارزات والشرح التعليمي" if ar else ("Repeticiones y tutorial" if es else "Replays and tutorial"),
			"h": SMALL_H,
		},
	]
	_sel = 0
	visible = true
	z_index = 200
	queue_redraw()


func _row_rect(i: int) -> Rect2:
	var y := PANEL.position.y + 72.0
	for j in i:
		y += float(_rows[j]["h"]) + 8.0
	return Rect2(PANEL.position.x + 28.0, y, ROW_W, float(_rows[i]["h"]))


func _back_rect() -> Rect2:
	var y := PANEL.position.y + 72.0
	for r in _rows:
		y += float(r["h"]) + 8.0
	return Rect2(PANEL.position.x + 28.0, y + 6.0, ROW_W, BACK_H)


func _row_at(pos: Vector2) -> int:
	for i in _rows.size():
		if _row_rect(i).has_point(pos):
			return i
	if _back_rect().has_point(pos):
		return _rows.size()
	return -1


## The label of the tier currently set for this duelist, in the current UI language.
func _tier_label() -> String:
	var cur := "auto"
	if is_instance_valid(LauncherSettings):
		cur = str(LauncherSettings.get_offline_tier(game))
	var key := "e"
	if Assets.lang == "a":
		key = "a"
	elif Assets.lang == "s":
		key = "s"
	for opt: Dictionary in TIER_OPTIONS:
		if str(opt["id"]) == cur:
			return str(opt[key])
	return str(TIER_OPTIONS[0][key])


func _pick_rect(i: int) -> Rect2:
	var h := 38.0
	var top := PANEL.position.y + 96.0
	return Rect2(PANEL.position.x + 60.0, top + i * (h + 6.0), PANEL.size.x - 120.0, h)


func _open_difficulty() -> void:
	_picking = true
	_pick_sel = 0
	var cur := "auto"
	if is_instance_valid(LauncherSettings):
		cur = str(LauncherSettings.get_offline_tier(game))
	for i in TIER_OPTIONS.size():
		if str(TIER_OPTIONS[i]["id"]) == cur:
			_pick_sel = i
	queue_redraw()


func _choose_tier(i: int) -> void:
	if i < 0 or i >= TIER_OPTIONS.size():
		return
	if is_instance_valid(LauncherSettings):
		LauncherSettings.set_offline_tier(game, str(TIER_OPTIONS[i]["id"]))
	_rows[0]["sub"] = _tier_label()
	_picking = false
	queue_redraw()


func _activate() -> void:
	if _sel >= _rows.size():
		chosen.emit("back")
		return
	if str(_rows[_sel]["action"]) == "difficulty":
		_open_difficulty()
		return
	chosen.emit(str(_rows[_sel]["action"]))


## Punto del evento en coordenadas de esta pantalla. NO se usa get_local_mouse_position(): ese
## lee el puntero del sistema, que en el movil no se mueve con el dedo (emulate_mouse_from_touch
## esta apagado y el toque y el mando llegan como raton sintetico de PlatformInput), asi que la
## pantalla no respondia a ningun toque. Misma cuenta que title_screen._input.
func _pointer(event: InputEvent) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * event.position


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _picking:
		_picker_input(event)
		return
	if event is InputEventMouseMotion:
		var i := _row_at(_pointer(event))
		if i != -1 and i != _sel:
			_sel = i
			queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := _row_at(_pointer(event))
		if i != -1:
			_sel = i
			queue_redraw()
			_activate()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up"):
		_sel = maxi(0, _sel - 1)
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down"):
		_sel = mini(_rows.size(), _sel + 1)
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		_activate()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		chosen.emit("back")
		get_viewport().set_input_as_handled()


## While the picker is open it owns the input: the rows underneath do not react.
func _picker_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		for i in TIER_OPTIONS.size():
			if _pick_rect(i).has_point(get_local_mouse_position()) and i != _pick_sel:
				_pick_sel = i
				queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in TIER_OPTIONS.size():
			if _pick_rect(i).has_point(get_local_mouse_position()):
				_choose_tier(i)
				get_viewport().set_input_as_handled()
				return
		_picking = false
		queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_up"):
		_pick_sel = maxi(0, _pick_sel - 1)
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down"):
		_pick_sel = mini(TIER_OPTIONS.size() - 1, _pick_sel + 1)
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		_choose_tier(_pick_sel)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		_picking = false
		queue_redraw()
		get_viewport().set_input_as_handled()


func _character_name() -> String:
	var ar := Assets.lang == "a"
	match game:
		"kaiba":
			return "كايبا" if ar else "Kaiba"
		"joey":
			return "جوي" if ar else "Joey"
		_:
			return "يوغي" if ar else "Yugi"


## The level and its progress for this duelist, in the short form the board badge prints.
## Open question with him: in a full match of three, does this line show the rank once per match or
## once per duel. When he answers it is a change inside this one function - nothing else on the
## screen reads the counter.
func level_line() -> String:
	if _level_strip == null:
		_level_strip = load("res://scenes/title/duel_level_strip.gd").new()
	_level_strip.set("game", game)
	return str(_level_strip.call("board_line"))


func _draw() -> void:
	draw_rect(Rect2(0, 0, 800, 600), Color(0, 0, 0, 0.58), true)
	draw_rect(PANEL, Color(0.04, 0.06, 0.11, 0.97), true)
	draw_rect(PANEL, Color(0.80, 0.66, 0.30, 0.95), false, 2.0)
	draw_rect(Rect2(PANEL.position + Vector2(4, 4), PANEL.size - Vector2(8, 8)), Color(0.55, 0.45, 0.20, 0.55), false, 1.0)
	var font := Assets.ui_font(700)
	var ar := Assets.lang == "a"
	var title := "وضع المبارزة" if ar else ("Modo de duelo" if Assets.lang == "s" else "Duel mode")
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string(font, Vector2(PANEL.position.x + (PANEL.size.x - tw) * 0.5, PANEL.position.y + 36.0),
			title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(0.98, 0.92, 0.72))
	var who := _character_name()
	var lvl := level_line()
	if lvl != "":
		who = "%s · %s" % [who, lvl]
	# 17 px, no 13: a 13 px el nombre pierde los puntos de ب y ج y "كايبا" se lee "كايسا".
	var who_size := 17
	var ww := font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1, who_size).x
	draw_string(font, Vector2(PANEL.position.x + (PANEL.size.x - ww) * 0.5, PANEL.position.y + 58.0),
			who, HORIZONTAL_ALIGNMENT_LEFT, -1, who_size, Color(0.78, 0.76, 0.66))
	for i in _rows.size():
		_draw_row(_row_rect(i), str(_rows[i]["title"]), str(_rows[i]["sub"]), i == _sel, float(_rows[i]["h"]) >= BIG_H)
	var back_label := "رجوع" if ar else ("Volver" if Assets.lang == "s" else "Back")
	_draw_row(_back_rect(), back_label, "", _sel == _rows.size(), false)
	if _picking:
		_draw_picker()


func _draw_picker() -> void:
	var ar := Assets.lang == "a"
	var es := Assets.lang == "s"
	var font := Assets.ui_font(700)
	var box := Rect2(PANEL.position.x + 44.0, PANEL.position.y + 64.0, PANEL.size.x - 88.0,
			TIER_OPTIONS.size() * 44.0 + 44.0)
	draw_rect(box, Color(0.02, 0.03, 0.07, 0.98), true)
	draw_rect(box, Color(0.95, 0.80, 0.42, 0.95), false, 2.0)
	var head := "مستوى صعوبة الخصم" if ar else ("Dificultad del rival" if es else "Opponent difficulty")
	var hw := font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(font, Vector2(box.position.x + (box.size.x - hw) * 0.5, box.position.y + 26.0),
			head, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.98, 0.92, 0.72))
	var key := "e"
	if ar:
		key = "a"
	elif es:
		key = "s"
	for i in TIER_OPTIONS.size():
		var r := _pick_rect(i)
		var sel := i == _pick_sel
		draw_rect(r, Color(0.16, 0.22, 0.36, 0.95) if sel else Color(0.07, 0.10, 0.17, 0.92), true)
		draw_rect(r, Color(0.95, 0.80, 0.42, 1.0) if sel else Color(0.45, 0.38, 0.20, 0.75), false, 1.0)
		var label := str(TIER_OPTIONS[i][key])
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var base := r.position.y + (r.size.y + font.get_ascent(16) - font.get_descent(16)) * 0.5
		draw_string(font, Vector2(r.position.x + (r.size.x - w) * 0.5, base), label,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 16,
				Color(1.0, 0.96, 0.80) if sel else Color(0.90, 0.87, 0.74))


func _draw_row(r: Rect2, title: String, sub: String, selected: bool, big: bool) -> void:
	var bg := Color(0.16, 0.22, 0.36, 0.95) if selected else Color(0.07, 0.10, 0.17, 0.92)
	var border := Color(0.95, 0.80, 0.42, 1.0) if selected else Color(0.45, 0.38, 0.20, 0.75)
	draw_rect(r, bg, true)
	draw_rect(r, border, false, 1.0)
	var font := Assets.ui_font(700)
	var size := 19 if big else 15
	var color := Color(1.0, 0.96, 0.80) if selected else Color(0.90, 0.87, 0.74)
	if sub == "":
		var w := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var base := r.position.y + (r.size.y + font.get_ascent(size) - font.get_descent(size)) * 0.5
		draw_string(font, Vector2(r.position.x + (r.size.x - w) * 0.5, base), title,
				HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
		return
	var title_y := r.position.y + r.size.y * 0.42
	var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, Vector2(r.position.x + (r.size.x - tw) * 0.5, title_y), title,
			HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	var sub_size := 12
	var sw := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size).x
	draw_string(font, Vector2(r.position.x + (r.size.x - sw) * 0.5, r.position.y + r.size.y * 0.42 + 17.0), sub,
			HORIZONTAL_ALIGNMENT_LEFT, -1, sub_size, Color(0.68, 0.66, 0.56))
