extends Node2D
## وضع المبارزة: the original duel menu, drawn with the original panel art.
##
## The panel, its four rows, the selection glow and the Arabic labels are the same pieces the title
## screen draws for its duel menu (scenes/title/title_screen.gd). They are copied here rather than
## shared on purpose: the title screen is the screen the player opens every time and must not move.
##
## What this screen adds to the original menu, top to bottom:
##   - the level and progress line for the chosen duelist,
##   - the difficulty band, which opens the five-entry tier picker,
##   - the original panel with its four rows,
##   - the رجوع band under the panel (scenes/title/duel_back_row.gd).

signal chosen(action: String)

## The five entries the removed selector had, with the auto one reworded because there are two
## progressions now.
const TIER_OPTIONS := [
	{"id": "auto", "a": "تلقائي (يمشي على التدرج)", "s": "Automático (sigue la escala)", "e": "Auto (walks the ladder)"},
	{"id": "easy", "a": "سهل (مبتدئ)", "s": "Fácil (Principiante)", "e": "Easy (Beginner)"},
	{"id": "normal", "a": "متوسط (عادي)", "s": "Normal", "e": "Normal"},
	{"id": "hard", "a": "صعب (محترف)", "s": "Difícil (Pro)", "e": "Hard (Pro)"},
	{"id": "expert", "a": "أسطوري (أقصى صعوبة)", "s": "Experto (Máximo)", "e": "Expert (Master)"},
]

## The original four rows per duelist, as the game itself lists them.
const DUEL_ITEMS := {
	"yugi": ["single", "tournament", "replay", "tutorial"],
	"kaiba": ["single", "tournament", "replay", "tutorial"],
	"joey": ["single", "tournament", "replay", "lan"],
}

const AR_LABELS := {
	"single": "مبارزة فردية",
	"tournament": "مباراة كاملة",
	"replay": "إعادة المبارزات",
	"tutorial": "الشرح التعليمي",
	"lan": "مبارزة شبكة (LAN)",
}

## Panel base art per duelist, and the six-frame selection glow strip.
const BASE_ART := {
	"yugi": "menu_?_duel.bmp",
	"kaiba": "menu_?_duel.bmp",
	"joey": "menu_?_d_ani0.bmp",
}
const GLOW_PATTERN := "menu_?_d_ani%d.bmp"

const BACK_W := 242.0
const BACK_H := 16.0
const BAND_W := 242.0
const BAND_H := 14.0
## The header band inside the panel, top edge to first row. It carries the duelist's level line and
## the difficulty line together, so neither floats over the art above the panel (his note, 8:21 PM:
## two lines in the band, nothing above the panel). Both his lines fit: 14 px over 12 px.
const HEAD_H := 40.0
const HEAD_LINE1 := 14
const HEAD_LINE2 := 12

var game := "yugi"
var _rows: Array[Dictionary] = []
var _sel := 0
var _picking := false
var _pick_sel := 0
var _level_strip: Node = null

var _layout: Variant = null
var _base_tex: Texture2D = null
var _base_pos := Vector2.ZERO
var _frames: Array[Texture2D] = []
var _glow_pos := Vector2.ZERO


func setup(game_id: String) -> void:
	game = game_id
	var ar := Assets.lang == "a"
	var es := Assets.lang == "s"
	_rows = []
	for key in DUEL_ITEMS.get(game, DUEL_ITEMS["yugi"]):
		var label := str(AR_LABELS.get(String(key), String(key)))
		if not ar:
			label = String(key).capitalize()
			if es:
				label = String(key).capitalize()
		_rows.append({"action": String(key), "title": label})
	_read_art()
	_sel = 0
	visible = true
	z_index = 200
	queue_redraw()


## Base texture, its position, the glow frames and their position, out of the duelist's own layout.
func _read_art() -> void:
	_base_tex = null
	_frames = []
	_layout = Assets.layout(TitleArt.SCRIPT % game)
	if _layout == null:
		return
	var base_name := str(BASE_ART.get(game, "menu_?_duel.bmp"))
	var base_index: int = _layout.index_of(base_name)
	if base_index == -1:
		return
	_base_tex = Assets.texture("%s/title/%s" % [game, _layout.resource(base_index)])
	_base_pos = Vector2(_layout.position(base_index))
	for n in range(1, 7):
		var i: int = _layout.index_of(GLOW_PATTERN % n)
		if i == -1:
			continue
		if _frames.is_empty():
			_glow_pos = Vector2(_layout.position(i))
		_frames.append(Assets.texture("%s/title/%s" % [game, _layout.resource(i)]))
	if game == "joey" and _base_tex != null:
		# Joey's art is five bands: SINGLE DUEL, MATCH DUEL, the baked "DUELIST LV." bar, REPLAY
		# MODE and 2-PLAYER DUEL. The bar is band 2 (scenes/title/title_screen.gd drops the same
		# one). This screen used to cut band 1, which took MATCH DUEL out and left the LV bar in the
		# panel, so the art under the plaques was the wrong four rows.
		var rows: int = _rows.size()
		if rows > 0:
			var cut := _cut_row(_base_tex, 2, 5)
			if cut != null:
				_base_tex = cut
			# The glow strip is the same five bands. Leaving it uncut made _row_height() divide a
			# five-band texture by four rows (62.5 px rows on a 200 px panel): the rows spilled 50 px
			# past the panel's bottom edge, ran over رجوع and hid the panel's frame. His screenshot.
			for i in _frames.size():
				var fcut := _cut_row(_frames[i], 2, 5)
				if fcut != null:
					_frames[i] = fcut


## Removes one row band from a texture (the baked level bar in Joey's art).
func _cut_row(tex: Texture2D, row_index: int, rows: int) -> Texture2D:
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img == null:
		return tex
	img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	var row_h: int = h / rows
	if row_h <= 0 or row_index < 0 or row_index >= rows:
		return tex
	var top: int = row_index * row_h
	var out := Image.create(w, h - row_h, false, Image.FORMAT_RGBA8)
	if top > 0:
		out.blit_rect(img, Rect2i(0, 0, w, top), Vector2i(0, 0))
	if top + row_h < h:
		out.blit_rect(img, Rect2i(0, top + row_h, w, h - top - row_h), Vector2i(0, top))
	return ImageTexture.create_from_image(out)


## Where the first row starts: under the header band.
func _rows_top() -> float:
	return _base_rect().position.y + HEAD_H


## Where the last row ends. Joey's cut panel has no footer and the rows reach its bottom edge; Yugi's
## and Kaiba's art carries a footer band under the last row (33 px and 22 px) and it stays visible.
func _rows_bottom() -> float:
	var end := _base_rect().position.y + _base_rect().size.y
	if not _frames.is_empty() and _frames[0] != null:
		end = _glow_pos.y + _frames[0].get_height()
	# The المستويات and رجوع bands sit in the panel footer. Joey's art has no footer under the last
	# row, so there the rows stop above the bands instead of running under them.
	return minf(end, _bands_y() - 4.0)


func _row_height() -> float:
	var rows := float(maxi(1, _rows.size()))
	return maxf(1.0, (_rows_bottom() - _rows_top()) / rows)


func _row_rect(i: int) -> Rect2:
	var w: float = _frames[0].get_width() if not _frames.is_empty() and _frames[0] != null else 347.0
	return Rect2(Vector2(_glow_pos.x, _rows_top() + _row_height() * i), Vector2(w, _row_height()))


func _base_rect() -> Rect2:
	if _base_tex == null:
		return Rect2(227, 343, 347, 216)
	return Rect2(_base_pos, _base_tex.get_size())


## The two footer bands, left one first. In Arabic the band that reads first in English (المستويات)
## sits rightmost, because the eye enters from the right and the first thing it should meet is the
## first thing to say. The label inside each band never moves.
func _band_pair() -> Array:
	var b := _base_rect()
	var left := Rect2(b.position.x + _inset() + (b.size.x - _inset() * 2.0 - BACK_W) * 0.5,
			_bands_y(), BACK_W * 0.5 - 3.0, BACK_H)
	var right := Rect2(b.position.x + b.size.x * 0.5 + 3.0, _bands_y(), BACK_W * 0.5 - 3.0, BACK_H)
	return [right, left] if Assets.lang == "a" else [left, right]


func _back_rect() -> Rect2:
	return _band_pair()[1]


## The two bands sit in the panel's own footer, not under it: under the panel is the version stamp
## and the edge of the canvas, and a band there is drawn over the stamp.
func _bands_y() -> float:
	var b := _base_rect()
	return b.position.y + b.size.y - BACK_H - 6.0


## المستويات, beside رجوع under the panel: the levels screen is where a stage is picked, so the
## door to it belongs on the screen the player opens to start a duel.
func _levels_rect() -> Rect2:
	return _band_pair()[0]


## Joey's art has a 14 px wood frame inside the panel edge; the plate stops at it so the frame stays
## visible. Yugi's and Kaiba's art reaches the panel edge.
func _inset() -> float:
	return 14.0 if game == "joey" else 0.0


## The header band: inside the panel, from its top edge down to the first row.
func _band_rect() -> Rect2:
	var b := _base_rect()
	return Rect2(b.position.x + _inset(), b.position.y, b.size.x - _inset() * 2.0, HEAD_H)


func _row_at(pos: Vector2) -> int:
	if _band_rect().has_point(pos):
		return -2
	for i in _rows.size():
		if _row_rect(i).has_point(pos):
			return i
	if _levels_rect().has_point(pos):
		return _rows.size() + 1
	if _back_rect().has_point(pos):
		return _rows.size()
	return -1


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


func _picker_box() -> Rect2:
	return Rect2(240.0, 150.0, 320.0, 40.0 + TIER_OPTIONS.size() * 34.0)


func _pick_rect(i: int) -> Rect2:
	var box := _picker_box()
	return Rect2(box.position.x + 10.0, box.position.y + 36.0 + i * 34.0, box.size.x - 20.0, 30.0)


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
	_picking = false
	queue_redraw()


## Punto del evento en coordenadas de esta pantalla. NO se usa get_local_mouse_position(): ese
## lee el puntero del sistema, que en el movil no se mueve con el dedo (emulate_mouse_from_touch
## esta apagado y el toque y el mando llegan como raton sintetico de PlatformInput), asi que la
## pantalla no respondia a ningun toque. Misma cuenta que title_screen._input.
func _pointer(event: InputEvent) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * event.position


func _activate() -> void:
	if _sel == _rows.size() + 1:
		chosen.emit("levels")
		return
	if _sel >= _rows.size():
		chosen.emit("back")
		return
	chosen.emit(str(_rows[_sel]["action"]))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _picking:
		_picker_input(event)
		return
	if event is InputEventMouseMotion:
		var i := _row_at(_pointer(event))
		var want: int = _rows.size() if i == -1 else i
		if i == -2:
			want = _sel
		if i != -1 and i != -2 and i != _sel:
			_sel = i
			queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var i := _row_at(_pointer(event))
		if i == -2:
			_open_difficulty()
			get_viewport().set_input_as_handled()
			return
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
		_sel = mini(_rows.size() + 1, _sel + 1)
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
			if _pick_rect(i).has_point(_pointer(event)) and i != _pick_sel:
				_pick_sel = i
				queue_redraw()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in TIER_OPTIONS.size():
			if _pick_rect(i).has_point(_pointer(event)):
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


func _character_name() -> String:
	var key := "e"
	if Assets.lang == "a":
		key = "a"
	elif Assets.lang == "s":
		key = "s"
	var names := {"yugi": {"a": "يوغي", "s": "Yugi", "e": "Yugi"},
			"kaiba": {"a": "كايبا", "s": "Kaiba", "e": "Kaiba"},
			"joey": {"a": "جوي", "s": "Joey", "e": "Joey"}}
	return str((names.get(game, names["yugi"]) as Dictionary).get(key, "Yugi"))


## The two lines the header band draws, top line first.
func header_lines() -> Array:
	# Each line is one right-to-left run: Arabic-Indic digits, no brackets. A western number beside
	# an Arabic label, or a bracketed hint, splits the line into runs that reorder and mirror, which
	# is what made the second line unreadable. The bracketed hint stays in the settings row.
	var tier := _tier_label()
	var hint := tier.find(" (")
	if hint > 0:
		tier = tier.substr(0, hint)
	var tier_word := "Difficulty"
	if Assets.lang == "a":
		tier_word = "الصعوبة"
	elif Assets.lang == "s":
		tier_word = "Dificultad"
	return ["%s · %s" % [_character_name(), level_line()], "%s · %s" % [tier_word, tier]]


## The baselines the header band draws its two lines at, top line first.
func header_baselines() -> Array:
	return _header_baselines(Assets.ui_font(700))


func _header_baselines(font: Font) -> Array:
	var b := _band_rect()
	var h1: float = font.get_height(HEAD_LINE1)
	var h2: float = font.get_height(HEAD_LINE2)
	var pad: float = maxf(1.0, (b.size.y - (h1 + h2)) * 0.5)
	return [b.position.y + pad + font.get_ascent(HEAD_LINE1),
			b.position.y + pad + h1 + font.get_ascent(HEAD_LINE2)]


func level_line() -> String:
	if _level_strip == null:
		_level_strip = load("res://scenes/title/duel_level_strip.gd").new()
	_level_strip.set("game", game)
	# The tier has its own band on this screen (الصعوبة · <tier>), so the level counter stays. The
	# strip's board_line replaces the counter with the chosen-deck marker, which is right on the
	# board badge and wrong here: it took the level off the screen whenever a tier was set.
	return str(_level_strip.call("mode_screen_line"))


func _draw() -> void:
	# The canvas is wider than 800 on a phone with stretch aspect expand, and the dim has to
	# cover it or the art outside the design box stays bright behind the menu.
	draw_rect(get_viewport_rect(), Color(0, 0, 0, 0.58), true)
	var font := Assets.ui_font(700)
	var ar := Assets.lang == "a"
	var inset := 14.0 if game == "joey" else 0.0

	# 1. The original panel, exactly as the title screen draws it.
	if _base_tex != null:
		draw_texture_rect(_base_tex, Rect2(_base_pos, _base_tex.get_size()), false)

	# 2. The selection glow strip, cut to the selected row, UNDER the plaques: its own row carries
	# the baked English label, which the Arabic plaque has to cover.
	if not _frames.is_empty() and _frames[0] != null and _sel < _rows.size():
		var frame: Texture2D = _frames[0]
		# The strip is one band per row, so the band is the frame's own height over the row count;
		# the row rect says where it goes (Joey's rows are 45.25 px inside a 50 px band).
		var band: float = frame.get_height() / float(maxi(1, _rows.size()))
		var src := Rect2(0, band * _sel, frame.get_width(), band)
		draw_texture_rect_region(frame, _row_rect(_sel), src, Color(1, 1, 1, 1))

	# 3. The Arabic plaques over the baked English, one per row.
	if not _frames.is_empty() and not _rows.is_empty():
		var first_row := _row_rect(0)
		var last_row := _row_rect(_rows.size() - 1)
		var block := Rect2(first_row.position.x + inset, first_row.position.y,
				first_row.size.x - inset * 2.0,
				last_row.position.y + last_row.size.y - first_row.position.y - 2.0)
		draw_rect(block, Color(0.06, 0.09, 0.16), true)
		for i in _rows.size():
			var r := _row_rect(i)
			var is_sel := i == _sel
			var last := i == _rows.size() - 1
			var pill := Rect2(r.position.x + inset, r.position.y,
					r.size.x - inset * 2.0, r.size.y - (2.0 if last else 0.0))
			var bg_col: Color = Color(0.14, 0.25, 0.44) if is_sel else Color(0.06, 0.09, 0.16)
			var border_col: Color = Color(0.98, 0.84, 0.36, 0.96) if is_sel else Color(0.58, 0.48, 0.24, 0.72)
			draw_rect(pill, bg_col, true)
			draw_rect(pill, Color(border_col.r, border_col.g, border_col.b, 1.0) if last else border_col, false, 1.5)
			var ty: float = pill.position.y + (pill.size.y + font.get_ascent(15) - font.get_descent(15)) / 2.0
			draw_string(font, Vector2(pill.position.x + 1, ty + 1), str(_rows[i]["title"]),
					HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, 15, Color(0, 0, 0, 0.9))
			draw_string(font, Vector2(pill.position.x, ty), str(_rows[i]["title"]),
					HORIZONTAL_ALIGNMENT_CENTER, pill.size.x, 15,
					Color(1, 0.96, 0.80) if is_sel else Color(0.90, 0.92, 0.96))

	# 4. The header band inside the panel: the level line over the difficulty line. Both live here so
	# nothing floats over the art above the panel, and the band covers the top of the baked label the
	# cut leaves behind.
	var band := _band_rect()
	var lines := header_lines()
	var bases := _header_baselines(font)
	draw_rect(band, Color(0.06, 0.09, 0.16, 0.96), true)
	draw_rect(band, Color(0.58, 0.48, 0.24, 0.72), false, 1.0)
	var lw := font.get_string_size(str(lines[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, HEAD_LINE1).x
	draw_string(font, Vector2(band.position.x + (band.size.x - lw) * 0.5, float(bases[0])),
			str(lines[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, HEAD_LINE1, Color(0.90, 0.86, 0.66))
	var dw := font.get_string_size(str(lines[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, HEAD_LINE2).x
	draw_string(font, Vector2(band.position.x + (band.size.x - dw) * 0.5, float(bases[1])),
			str(lines[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, HEAD_LINE2, Color(0.90, 0.92, 0.96))

	# 5. المستويات and رجوع, the two bands under the panel.
	var bs := 12
	var bands := [
		{"rect": _levels_rect(), "sel": _sel == _rows.size() + 1,
			"label": "المستويات" if ar else ("Niveles" if Assets.lang == "s" else "Levels")},
		{"rect": _back_rect(), "sel": _sel == _rows.size(),
			"label": "رجوع" if ar else ("Volver" if Assets.lang == "s" else "Back")},
	]
	# the two bands sit on a solid tray: the panel art under them is wood and a baked footer, and
	# a label drawn straight onto it is half hidden
	var tray := _levels_rect().merge(_back_rect())
	tray = tray.grow(3.0)
	draw_rect(tray, Color(0.04, 0.06, 0.11, 0.96), true)
	draw_rect(tray, Color(0.58, 0.48, 0.24, 0.72), false, 1.0)
	for btn: Dictionary in bands:
		var br: Rect2 = btn["rect"]
		var bsel: bool = btn["sel"]
		draw_rect(br, Color(0.14, 0.25, 0.44) if bsel else Color(0.06, 0.09, 0.16), true)
		draw_rect(br, Color(0.98, 0.84, 0.36, 0.96) if bsel else Color(0.58, 0.48, 0.24, 0.72), false, 1.0)
		var label := str(btn["label"])
		var bw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, bs).x
		draw_string(font, Vector2(br.position.x + (br.size.x - bw) * 0.5,
				br.position.y + (br.size.y + font.get_ascent(bs) - font.get_descent(bs)) * 0.5),
				label, HORIZONTAL_ALIGNMENT_LEFT, -1, bs,
				Color(1, 0.96, 0.80) if bsel else Color(0.90, 0.92, 0.96))

	if _picking:
		_draw_picker()


func _draw_picker() -> void:
	var ar := Assets.lang == "a"
	var es := Assets.lang == "s"
	var font := Assets.ui_font(700)
	var box := _picker_box()
	draw_rect(box, Color(0.02, 0.03, 0.07, 0.98), true)
	draw_rect(box, Color(0.98, 0.84, 0.36, 0.96), false, 1.0)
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
		draw_rect(r, Color(0.14, 0.25, 0.44) if sel else Color(0.07, 0.10, 0.17, 0.92), true)
		draw_rect(r, Color(0.98, 0.84, 0.36, 0.96) if sel else Color(0.58, 0.48, 0.24, 0.72), false, 1.0)
		var label := str(TIER_OPTIONS[i][key])
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var base := r.position.y + (r.size.y + font.get_ascent(15) - font.get_descent(15)) * 0.5
		draw_string(font, Vector2(r.position.x + (r.size.x - w) * 0.5, base), label,
				HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
				Color(1.0, 0.96, 0.80) if sel else Color(0.90, 0.87, 0.74))
