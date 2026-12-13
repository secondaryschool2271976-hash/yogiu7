extends Node2D
## Escenas11 (créditos) y1 (vídeo), con recursos provisionales autorizados.
## Yugi43f0a0: fondos envueltos a600, velocidades1/2 y3/2 por tick nativo.
## El vídeo provisional dura 360 ticks (12 segundos a 30 Hz); no representa la duración de test.avi.
signal finished

const VIDEO_TICKS := 360
var game: String
var mode: String
var ticks := 0
var _fraction := 0.0
var _blend := NativeBlend.new()
var _done := false
var _font: Font = Assets.ui_font(700)
var _logo: Texture2D

func _init(game_id: String, scene_mode := "credits") -> void:
	game = game_id
	mode = scene_mode

func _ready() -> void:
	Audio.stop_all()
	_logo = TitleArt.logo_texture(game)
	queue_redraw()

func _process(delta: float) -> void:
	if _done: return
	_fraction += NativeClock.ticks(delta)
	var steps := int(_fraction)
	_fraction -= steps
	for _i in steps: _blend.tick()
	_blend.fraction = _fraction
	advance(steps)
	queue_redraw()

func advance(steps: int) -> void:
	if _done: return
	ticks += maxi(0, steps)
	if mode == "video" and ticks >= VIDEO_TICKS: complete()
	queue_redraw()

func complete() -> void:
	if _done: return
	_done = true
	finished.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		complete()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		complete()
		get_viewport().set_input_as_handled()

func _center(text: String, y: float, font_size: int, color := Color.WHITE) -> void:
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(_font, Vector2((800 - width) / 2, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _draw() -> void:
	draw_rect(Rect2(0,0,800,600), Color("101527"))
	if mode == "credits":
		# Los recursos originales faltan: composición temporal, sin nombres inventados.
		# Se mezcla la posicion sin envolver: las copias a +-600 tapan el salto.
		var slow := fposmod(_blend.at("slow", ticks / 2), 600.0)
		var fast := fposmod(_blend.at("fast", ticks * 3 / 2), 600.0)
		for copy in [-600, 0, 600]:
			draw_rect(Rect2(0,slow + copy,800,100), Color("19213b"))
			draw_line(Vector2(0,fast + copy), Vector2(800,fast + copy), Color("354260"), 2)
		_center("قائمة الشكر" if Assets.lang == "a" else ("CRÉDITOS" if Assets.lang == "s" else "CREDITS"), 165, 38)
		_center(Game.TITLES[game], 330, 26)
		_center("موارد مؤقتة" if Assets.lang == "a" else ("Recursos provisionales" if Assets.lang == "s" else "Placeholder resources"), 390, 20, Color("c9cedb"))
		_center("أصوات ملصقات المبارزة" if Assets.lang == "a" else ("Sonidos de los emotes" if Assets.lang == "s" else "Duel sticker sounds"), 421, 18, Color("dec887"))
		_center("13. Slow clap sfx.wav · RAMON850 · freesound.org/s/661707/", 448, 15)
		_center("comical bite and chew · watsnick · freesound.org/s/423479/", 471, 15)
		_center(("مقاطع معدّلة" if Assets.lang == "a" else ("Extractos editados" if Assets.lang == "s" else "Edited excerpts")) + " · \u2066CC BY 4.0 · creativecommons.org/licenses/by/4.0/\u2069", 495, 14, Color("c9cedb"))
	else:
		_center("فيديو مؤقت" if Assets.lang == "a" else ("VÍDEO PROVISIONAL" if Assets.lang == "s" else "PLACEHOLDER VIDEO"), 175, 34)
		var progress := minf(1.0, _blend.at("video", float(ticks)) / VIDEO_TICKS)
		draw_rect(Rect2(170,410,460,4), Color("354260"))
		draw_rect(Rect2(170,410,460 * progress,4), Color("dec887"))
	if _logo != null:
		var size := _logo.get_size()
		var fit := minf(360.0 / size.x, 110.0 / size.y)
		var target := size * fit
		draw_texture_rect(_logo, Rect2(Vector2(400,250) - target / 2, target), false)
	_center("اضغط في أي مكان للعودة" if Assets.lang == "a" else ("Pulsa una tecla o haz clic para volver" if Assets.lang == "s" else "Press any key or tap to return"), 545, 18, Color("c9cedb"))
