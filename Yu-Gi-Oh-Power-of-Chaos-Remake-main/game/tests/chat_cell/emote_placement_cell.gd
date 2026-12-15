extends Node
## Where a PLAYING expression is drawn. Run with Godot 4.7.2, GL Compatibility, --resolution 800x600
## and the data pack on the command line (-- --data=/tmp/data), the same line as duel_emote_cell:
##   xvfb-run -a -s "-screen 0 1024x768x24" godot --path game --rendering-driver opengl3 \
##     --resolution 800x600 res://tests/chat_cell/emote_placement_cell.tscn -- --data=/tmp/data
## Optional -- --emote-capture=DIR saves frames for review.
##
## The product coordinates below are read from the tree, not from duel_emotes.gd: the card preview is
## DuelGeometry.PREVIEW_RECT (5,72)-(205,362), the instructions box starts at y=365
## (replay_viewer.gd _setup_detail: ScrollContainer at Vector2(8,365)) and the board starts at
## DuelGeometry.FIELD_X. The cell asserts the sprite's DRAWN rect against those, so a product that
## agrees with itself cannot pass.

const Chat := preload("res://scenes/duel/duel_chat_panel.gd")
const Geometry := preload("res://scenes/duel/duel_geometry.gd")

## Left edge of the instructions box under the card preview (replay_viewer.gd:365).
const INSTRUCTIONS_TOP := 365.0
## Gap the slot keeps above the instructions box.
const SLOT_GAP := 6.0
## 256 px atlas frame at the 0.75 scale the sprite already used.
const DRAWN := 192.0

var _chat: CanvasLayer
var _e: Control
var _checks := 0
var _fail := 0
var _capture := ""


func _ready() -> void:
	_run.call_deferred()


func _check(what: String, state: bool) -> void:
	_checks += 1
	_fail += int(not state)
	print("%s %s" % ["PASS" if state else "FAIL", what])


func _step(n := 1) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	if _capture.is_empty():
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_capture.path_join(name + ".png"))


func _fmt(rect: Rect2) -> String:
	return "(%.0f,%.0f)-(%.0f,%.0f)" % [rect.position.x, rect.position.y, rect.end.x, rect.end.y]


## The rect the sprite actually paints, in viewport coordinates: the current frame's texture through
## the sprite's own global transform. Not the slot the code meant to use.
func _drawn() -> Rect2:
	var sprite: AnimatedSprite2D = _e._sprite
	if sprite.sprite_frames == null or not sprite.visible:
		return Rect2()
	var tex := sprite.sprite_frames.get_frame_texture(&"default", sprite.frame)
	if tex == null:
		return Rect2()
	var local := Rect2(-tex.get_size() / 2.0, tex.get_size()) if sprite.centered else Rect2(Vector2.ZERO, tex.get_size())
	return sprite.get_global_transform() * local


func _play(id: int) -> Rect2:
	_e._play_sticker(id)
	return _drawn()


func _run() -> void:
	_capture = Paths.cmdline_value("emote-capture")
	Assets.lang = "a"
	var bg := TextureRect.new()
	bg.position = Vector2.ZERO
	bg.size = Vector2(800, 600)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.texture = load("res://assets/backgrounds/joey_duel.png")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_chat = Chat.new()
	add_child(_chat)
	_e = _chat.get("_emotes")
	_e._mute = true # a placement cell must not depend on an audio device
	await _step(5)

	var preview: Rect2 = Geometry.PREVIEW_RECT
	var rest := _play(1)
	await _step(2)
	rest = _drawn()
	print("RECT rest=%s preview=%s instructions_top=%.0f field_x=%d" % [_fmt(rest), _fmt(preview), INSTRUCTIONS_TOP, Geometry.FIELD_X])
	_check("expression is playing while it is measured", _e._sprite.is_playing() and _e._sprite.visible and _e._sprite.sprite_frames != null)
	_check("expression draws inside the left column, right edge at the card preview's (%s)" % _fmt(rest),
		rest.end.x <= preview.end.x + 0.5 and rest.end.x >= preview.end.x - 12.0)
	_check("expression starts inside the canvas (left %.0f)" % rest.position.x, rest.position.x >= 0.0)
	_check("expression is clear of the board (right %.0f < field %d)" % [rest.end.x, Geometry.FIELD_X], rest.end.x < Geometry.FIELD_X)
	_check("expression sits %.0f px above the instructions box (bottom %.0f <= %.0f)" % [SLOT_GAP, rest.end.y, INSTRUCTIONS_TOP - SLOT_GAP],
		rest.end.y <= INSTRUCTIONS_TOP - SLOT_GAP + 0.5)
	_check("expression keeps the atlas frame at the existing 0.75 scale (%.0fx%.0f)" % [rest.size.x, rest.size.y],
		absf(rest.size.x - DRAWN) <= 0.5 and absf(rest.size.y - DRAWN) <= 0.5)
	await _shot("placement-rest")

	# Every sticker, not only the one: the slot must not move with the atlas width.
	var sizes := true
	var slots := true
	var first := Rect2()
	for id in range(1, 32):
		var r := _play(id)
		if absf(r.size.x - DRAWN) > 0.5 or absf(r.size.y - DRAWN) > 0.5:
			sizes = false
		if id == 1:
			first = r
		elif not r.is_equal_approx(first):
			slots = false
	_check("all 31 stickers draw at 192x192", sizes)
	_check("all 31 stickers draw in the same slot (%s)" % _fmt(first), slots)

	# Picker open: the expression lifts above it instead of sitting behind its tiles.
	var emoji: Button = _chat.get("_emoji")
	_chat._toggle_emotes()
	await _step(3)
	rest = _play(1)
	await _step(2)
	var open_rect := _drawn()
	var picker: Rect2 = _e._panel.get_global_rect()
	print("RECT picker-open=%s picker=%s" % [_fmt(open_rect), _fmt(picker)])
	_check("picker is open for the lift (%s)" % _fmt(picker), _e.open())
	_check("expression lifts above the open picker (bottom %.0f <= picker top %.0f)" % [open_rect.end.y, picker.position.y],
		open_rect.end.y <= picker.position.y + 0.5)
	_check("lifted expression stays in the left column (right %.0f)" % open_rect.end.x, open_rect.end.x <= preview.end.x + 0.5)
	await _shot("placement-picker-open")
	_chat._toggle_emotes()
	await _step(3)
	rest = _play(1)
	await _step(2)
	var closed := _drawn()
	_check("closing the picker returns the expression to its resting slot (%s)" % _fmt(closed), closed.is_equal_approx(first))
	_check("expression never covers the emote button", not closed.intersects(emoji.get_global_rect()))

	# A window wider than the board: the canvas is still 800x600, so the slot must not follow the
	# window. This is the reported defect - the sprite was centred on the VIEWPORT.
	get_window().size = Vector2i(1200, 900)
	await _step(4)
	_chat._layout_emoji()
	await _step(2)
	var wide := _play(1)
	await _step(2)
	wide = _drawn()
	var view := get_viewport().get_visible_rect().size
	print("RECT wide-window=%s viewport=%s window=%s" % [_fmt(wide), view, get_window().size])
	_check("a wider window does not recentre the expression (right %.0f, viewport centre %.0f)" % [wide.end.x, view.x / 2.0],
		wide.end.x <= preview.end.x + 0.5 and absf(wide.get_center().x - view.x / 2.0) > 50.0)
	# The slot is placed from the canvas, so a canvas at another origin moves it by that origin.
	_e.place_left_edge(Rect2(Vector2(20, 10), Vector2(800, 600)), Rect2(Vector2(4, 552), Vector2(44, 44)), 6.0)
	await _step(2)
	var moved := _play(1)
	await _step(2)
	moved = _drawn()
	print("RECT canvas-origin=%s canvas=(20,10)" % _fmt(moved))
	_check("the slot follows the canvas it is given (%s)" % _fmt(moved),
		absf(moved.position.x - (wide.position.x + 20.0)) <= 0.5 and absf(moved.position.y - (wide.position.y + 10.0)) <= 0.5)
	get_window().size = Vector2i(800, 600)
	await _step(4)
	_chat._layout_emoji()
	await _step(2)

	# A canvas narrower than the column: the slot is pulled inside it.
	_e.place_left_edge(Rect2(Vector2.ZERO, Vector2(180, 600)), Rect2(Vector2(4, 552), Vector2(44, 44)), 6.0)
	await _step(2)
	var narrow := _play(1)
	await _step(2)
	narrow = _drawn()
	print("RECT narrow-canvas=%s canvas=180" % _fmt(narrow))
	_check("a canvas narrower than the column pulls the expression inside (right %.0f <= 177)" % narrow.end.x,
		narrow.end.x <= 177.5 and absf(narrow.size.x - DRAWN) <= 0.5)
	_chat._layout_emoji()
	await _step(2)
	await _shot("placement-restored")

	print("EMOTE PLACEMENT: %d checks, %d failed" % [_checks, _fail])
	get_tree().quit(int(_fail > 0))
