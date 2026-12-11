extends Node
## Dev tool: photographs the duel-mode screen (the one that opens after picking a character) and
## proves both of its routes. Shots are taken with each of the two duel options selected, then the
## "single" route is fired and the tool waits for a real duel scene, so a screen that draws but
## does not start a duel fails here instead of on his phone.
##   godot --path game res://tests/duel_mode_shot.tscn -- --data=... --out=/tmp/dm --game=yugi --size=800x600

var _out := "/tmp/duel_mode"
var _game := "yugi"
var _size := Vector2i(800, 600)
var _wait := 1.4
var _saved: Array[String] = []
var _route := "single"


func _arg(name: String, fallback := "") -> String:
	var prefix := "--%s=" % name
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length())
	return fallback


func _ready() -> void:
	_out = _arg("out", _out)
	_game = _arg("game", _game)
	_route = _arg("route", _route)
	var size_arg := _arg("size", "")
	if size_arg != "":
		var parts := size_arg.split("x")
		_size = Vector2i(int(parts[0]), int(parts[1]))
	Assets.lang = "a"
	# Game.open_normal_duel cambia la escena actual y liberaria este nodo (y su espera): el
	# arnes se cuelga de la raiz para sobrevivir al cambio y poder comprobar la ruta.
	if get_tree().current_scene == self:
		get_tree().current_scene = null
	DisplayServer.window_set_size(_size)
	get_tree().root.size = _size
	var title: Node = load("res://scenes/title/title_screen.gd").new(_game, "duel")
	add_child(title)
	await get_tree().create_timer(_wait).timeout
	title.set("_phase", "menu")
	title.call("_open_menu", "main")
	await get_tree().create_timer(0.3).timeout
	title.call("_open_mode_screen")
	await get_tree().create_timer(0.4).timeout
	var screen: Node = title.get("_mode_screen")
	var modal: Variant = title.get("_modal")
	if screen == null or modal != screen or not screen.visible:
		printerr("!! MODE_SHOT screen=%s modal=%s visible=%s" % [str(screen), str(modal), str(screen != null and screen.visible)])
		get_tree().quit(1)
		return
	print("MODE_SHOT screen up, rows=%d" % int(screen.call("_rows").size()) if screen.has_method("_rows") else "MODE_SHOT screen up")
	await _shot("sel0")
	screen.set("_sel", 1)
	screen.call("queue_redraw")
	await get_tree().create_timer(0.25).timeout
	await _shot("sel1")
	if _saved.size() != 2:
		printerr("!! MODE_SHOT expected 2 files, got %d" % _saved.size())
		get_tree().quit(1)
		return
	if _route == "back":
		# Volver tiene que dejar el menu principal usable, no la pantalla colgada encima.
		title.call("_on_mode_chosen", "back")
		for i in 60:
			await get_tree().process_frame
		var still_modal: Variant = title.get("_modal")
		var menu := str(title.get("_menu"))
		var root_visible := bool((title.get("_menu_root") as Node2D).visible)
		if still_modal != null or menu != "main" or not root_visible:
			printerr("!! MODE_SHOT back left modal=%s menu=%s root_visible=%s" % [str(still_modal), menu, str(root_visible)])
			get_tree().quit(1)
			return
		print("MODE_SHOT route back -> menu=%s modal=null root_visible=true" % menu)
		print("MODE_SHOT ok %d files" % _saved.size())
		get_tree().quit()
		return
	if _route == "none":
		print("MODE_SHOT ok %d files (no route check)" % _saved.size())
		get_tree().quit()
		return
	# Ruta: "single" debe arrancar un duelo de verdad.
	# "single" no abre el tablero directamente: start_normal_duel pasa por la escena de bust-up
	# (bust_up_scene.gd) y el tablero llega cuando esa termina. Se comprueba el destino real.
	title.call("_on_mode_chosen", _route)
	var entered: Node = null
	for i in 240:
		await get_tree().process_frame
		for n in get_tree().root.get_children():
			if n == self or n == title:
				continue
			var path := ""
			var scr: Variant = n.get_script()
			if scr is GDScript:
				path = str(scr.resource_path)
			if path.contains("bust_up"):
				entered = n
				break
		if entered != null:
			break
	var want_mode := 1 if _route == "tournament" else 0
	if entered == null or int(Game.duel_mode) != want_mode or str(Game.current_game) != _game:
		printerr("!! MODE_SHOT route %s did not enter a duel: node=%s duel_mode=%d game=%s" % [
			_route, str(entered), int(Game.duel_mode), str(Game.current_game)])
		get_tree().quit(1)
		return
	print("MODE_SHOT route %s -> %s duel_mode=%d game=%s" % [
		_route, entered.name, int(Game.duel_mode), str(Game.current_game)])
	print("MODE_SHOT ok %d files" % _saved.size())
	get_tree().quit()


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path := "%s_%s_%s_%s.png" % [_out, _game, "%dx%d" % [_size.x, _size.y], tag]
	img.save_png(path)
	_saved.append(path)
	print("MODE_SHOT saved ", path, " ", img.get_size())
