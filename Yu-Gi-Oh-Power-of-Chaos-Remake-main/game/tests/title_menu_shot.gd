extends Node
## Photographs the real title screen of one game (main menu and duel menu) in Arabic so the
## menu labels can be checked pixel by pixel.

var _out := "/tmp/title_shot"
var _wait := 1.6
var _game := "joey"
var _size := Vector2i(800, 600)
var _saved: Array[String] = []


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		elif arg.begins_with("--wait="):
			_wait = float(arg.trim_prefix("--wait="))
		elif arg.begins_with("--game="):
			_game = arg.trim_prefix("--game=")
		elif arg.begins_with("--size="):
			var parts := arg.trim_prefix("--size=").split("x")
			_size = Vector2i(int(parts[0]), int(parts[1]))
	Assets.lang = "a"
	DisplayServer.window_set_size(_size)
	get_tree().root.size = _size
	var title: Node = load("res://scenes/title/title_screen.gd").new(_game, "duel")
	add_child(title)
	await get_tree().create_timer(_wait).timeout
	# Los juegos con intro entran solos; se fuerza el estado de menu para fotografiar ya.
	title.set("_phase", "menu")
	var root: Node2D = title.get("_menu_root")
	root.visible = true
	title.call("_open_menu", "main")
	title.call("_set_selected", 0)
	await get_tree().create_timer(0.5).timeout
	await _shot("main")
	title.call("_open_menu", "duel")
	title.call("_set_selected", 0)
	await get_tree().create_timer(0.5).timeout
	await _shot("duel")
	# El nombre lleva el juego y la pantalla, y el recuento se comprueba: antes los seis
	# disparos se llamaban igual y tres juegos dejaban dos ficheros que parecian seis.
	var expected := 2
	if _saved.size() != expected:
		printerr("!! TITLE_SHOT expected %d files, got %d: %s" % [expected, _saved.size(), str(_saved)])
		get_tree().quit(1)
		return
	print("TITLE_SHOT ok %d files" % _saved.size())
	get_tree().quit()


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path := "%s_%s_%s.png" % [_out, _game, tag]
	img.save_png(path)
	_saved.append(path)
	print("TITLE_SHOT saved ", path, " ", img.get_size())
