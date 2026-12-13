extends Node
## Cell: the sticker button and its picker on the REAL duel screen at a phone aspect.
## A phone uses the "balanced" display mode by default (launcher_settings._default_aspect), and there the
## duel lives in an 800x600 SubViewport inside an EXPAND window (scenes/duel/duel_margins.gd). The button
## must sit at the canvas bottom-left corner and the picker must open along the canvas left edge; on
## "original"/"overlay" the canvas is letterboxed, so the same corner is above the black band and NOT the
## corner of the device. Captures the window, not a node position.
##
##   xvfb-run -a -s "-screen 0 480x1040x24" godot --path game --resolution 480x1040 \
##       res://tests/chat_cell/emote_phone_cell.tscn -- --data=/tmp/data --capture=/tmp/shots-phone [--aspect=balanced|original]
## Exit 1 when the button is not at the canvas corner, the picker is not at the left edge, or the
## button does not open the picker from the point where it is drawn.

const Chat := preload("res://scenes/duel/duel_chat_panel.gd")
const CANVAS := Vector2(800, 600)

var out := "/tmp/shots-phone"
var aspect := "balanced"
var _chat: CanvasLayer
var _duel: Node
var _host: Node
var _fail := 0
var _checks := 0


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _check(what: String, state: bool) -> void:
	_checks += 1
	_fail += int(not state)
	print("%s %s" % ["PASS" if state else "FAIL", what])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(out)
	var img := get_viewport().get_texture().get_image()
	img.save_png(out.path_join(name + ".png"))
	print("SHOT ", out.path_join(name + ".png"), " ", img.get_size())


func _click(at: Vector2) -> void:
	# Same path as the other cells: canvas coordinates into the viewport this node draws in.
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.position = at
		e.global_position = at
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		e.device = InputEvent.DEVICE_ID_EMULATION
		get_viewport().push_input(e, true)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	out = _arg("capture", out)
	aspect = _arg("aspect", aspect)
	Paths.data_dir = _arg("data", "")
	LauncherSettings.fast_play = true
	LauncherSettings.aspect = aspect
	Assets.lang = "a"
	Game.open_card_effect_test({"game": "joey", "hand_p": [1520], "field_p": [1520], "field_o": [81], "grave_o": [81]})
	await _frames(20)
	_duel = Game._screen
	_host = Game._screen_host
	var window := get_viewport().get_visible_rect().size
	print("PHONE aspect=%s window=%s duel=%s host=%s" % [aspect, window, _duel, _host])
	if aspect == "balanced":
		_check("duel runs inside the 800x600 host SubViewport", _host != null and _duel != null and _duel.get_viewport() != get_viewport())
	else:
		_check("duel draws in the letterboxed root canvas", _host == null and _duel != null and _duel.get_viewport() == get_viewport())
	# Same wiring as normal_duel.gd:466 for a LAN duel: the panel is a child of the duel.
	_chat = Chat.new()
	_duel.add_child(_chat)
	# normal_duel keeps its own reference to the panel it created (normal_duel.gd:460); the touch path
	# asks that reference, so the rig hands the same panel to it.
	_duel.set("_chat_panel", _chat)
	await _frames(90)
	var emoji: Button = _chat.get("_emoji")
	var emotes: Control = _chat.get("_emotes")
	var canvas := Rect2(Vector2.ZERO, _chat.get_viewport().get_visible_rect().size)
	var rect := emoji.get_global_rect()
	print("PHONE canvas=%s button_canvas=%s button_screen=%s" % [canvas.size, rect, _to_window(rect.get_center())])
	_check("canvas is the 800x600 duel canvas, not the phone window", canvas.size == CANVAS)
	_check("button at the canvas bottom-left corner (%s)" % rect, rect.position.x <= 8.0 and absf(rect.end.y - (canvas.size.y - 4.0)) <= 0.5 and rect.size == Vector2(44, 44))
	# Where the button is DRAWN: the canvas corner, measured on the screen.
	var screen_point := _to_window(rect.get_center())
	if aspect == "balanced":
		_check("button drawn at the phone's bottom-left (%s of %s)" % [screen_point, window],
				screen_point.x < window.x * 0.15 and screen_point.y > window.y * 0.85)
	else:
		# Letterboxed: the viewport is the canvas itself, so the drawn point is canvas coordinates.
		print("PHONE button_drawn=", screen_point, " of canvas ", canvas.size)
		_check("button drawn at the canvas bottom-left, inside the letterboxed canvas (%s)" % screen_point,
				canvas.has_point(screen_point) and screen_point.x < canvas.size.x * 0.15 and screen_point.y > canvas.size.y * 0.85)
	await _shot("Duel-emotes-%s-closed" % aspect)
	# A real click at the point the button is drawn at, so the shot is of the handler the button binds.
	_click(screen_point)
	await _frames(6)
	_check("the drawn button opens the picker (real click at %s)" % screen_point, emotes.open())
	var picker: Control = emotes.get("_panel")
	var prect := picker.get_global_rect()
	print("PHONE picker_canvas=%s picker_screen=%s" % [prect, _to_window(prect.get_center())])
	_check("picker opens along the canvas left edge (%s)" % prect, prect.position.x <= 8.0 and prect.end.x <= canvas.size.x * 0.5)
	_check("picker sits above the button, not over it", prect.end.y <= rect.position.y and prect.position.y >= 0.0)
	var visible_tiles := 0
	for tile: Button in emotes._tiles:
		if emotes._scroll.get_global_rect().encloses(tile.get_global_rect()):
			visible_tiles += 1
	_check("picker shows its sticker grid (%d whole tiles)" % visible_tiles, visible_tiles >= 6)
	await _shot("Duel-emotes-%s-picker" % aspect)
	# Does a FINGER reach the button at all? Driven the way mobile_pointer drives it: a ScreenTouch in
	# window coordinates into normal_duel.chat_mobile_touch, which forwards a synthetic click.
	emotes.set_open(false)
	await _frames(4)
	var taps := [0]
	emoji.pressed.connect(func() -> void: taps[0] += 1)
	var handled_press := false
	var handled_release := false
	for down in [true, false]:
		var t := InputEventScreenTouch.new()
		t.index = 3
		t.position = screen_point
		t.pressed = down
		var handled: bool = _duel.chat_mobile_touch(t)
		if down:
			handled_press = handled
		else:
			handled_release = handled
		await _frames(4)
	var mapped: Vector2 = _duel._window_point(screen_point)
	print("TAP finger at %s mapped=%s covers=%s handled=%s/%s pressed_signals=%d picker_open=%s" % [screen_point, mapped, _chat.covers(mapped), handled_press, handled_release, taps[0], emotes.open()])
	_check("a finger at the drawn button presses it (%d signal)" % taps[0], taps[0] == 1 and emotes.open())
	# The real device path: the same touch, but pushed into the root viewport where mobile_pointer sees it.
	emotes.set_open(false)
	await _frames(4)
	var before: int = taps[0]
	for down in [true, false]:
		var t2 := InputEventScreenTouch.new()
		t2.index = 7
		t2.position = screen_point
		t2.pressed = down
		get_viewport().push_input(t2, true)
		await _frames(4)
	print("TAP root-path pressed=%d open=%s mobile_pointer=%s" % [taps[0] - before, emotes.open(), Game._mobile_pointer])
	_check("the root-viewport finger path presses it too (%d signal)" % (taps[0] - before), taps[0] - before == 1 and emotes.open())
	_check("chat does not cover the middle of the board", not _chat.covers(CANVAS * 0.5))
	print("EMOTE PHONE: %d checks, %d failed" % [_checks, _fail])
	get_tree().quit(int(_fail > 0))


## Punto del lienzo del duelo -> coordenadas de canvas del viewport raiz.
func _to_window(point: Vector2) -> Vector2:
	if _host != null and _host.has_method("duel_transform"):
		return _host.duel_transform() * point
	return point


## Rectangulo que ocupa el lienzo de 800x600 en pantalla.
func _canvas_on_screen() -> Rect2:
	if _host != null and _host.has_method("duel_transform"):
		var t: Transform2D = _host.duel_transform()
		return Rect2(t * Vector2.ZERO, t * CANVAS - t * Vector2.ZERO).abs()
	var s := get_viewport().get_final_transform().get_scale()
	var origin := get_viewport().get_visible_rect().position + (get_viewport().get_visible_rect().size - CANVAS * s) * 0.5
	return Rect2(origin, CANVAS * s)
